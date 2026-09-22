import AppIntents
import CoreSpotlight
import SwiftUI
import Observation

@MainActor
@Observable
final class AppModel {
    // Data
    private(set) var catalog: PartsCatalog = PartsCatalog.sample()

    // State
    var garage: GarageStore = GarageStore.load()
    var recentLookups: [LookupRecord] = []
    var selectedVehicle: VehicleSpec? = nil
    var shouldAutoOpenOilResults = false
    var liveVehicleMatches: [VehicleSpec] = []
    var isLoadingLiveVehicles = false
    var liveVehicleError: String?
    var liveMakes: [String] = []
    var liveModelsForSelection: [String] = []
    var isLoadingLiveMakes = false
    var isLoadingLiveModels = false
    var liveMakeModelError: String?
    /// Injectable so tests can run against a throwaway suite instead of the
    /// shared standard defaults, where they would leak state into each other.
    private let defaults: UserDefaults
    private var serviceProfiles: [String: VehicleServiceProfile]
    private var cachedLiveMakes: [String] = []
    private var cachedLiveModelsByKey: [String: [String]] = [:]
    private var cachedVehicleVariableNames: [Int: String] = [:]

    // Preferences, saved parts, deals, and service log
    var favoriteBrands: Set<String> = []
    var hiddenBrands: Set<String> = []
    var preferredRetailers: Set<String> = []
    var savedParts: [SavedPart] = []
    var fitmentFeedback: [FitmentRecord] = []
    var savedDeals: [DealRecord] = []
    var serviceLog: [String: [ServiceLogRecord]]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.serviceProfiles = AppModel.loadCodable("service_profiles_v1", from: defaults)
        self.serviceLog = AppModel.loadCodable("service_log_v1", from: defaults)
    }

    // MARK: Vehicle pickers

    func availableYears() -> [Int] {
        Array(Set(catalog.vehicles.map { $0.year })).sorted()
    }

    func availableMakes(year: Int) -> [String] {
        Array(Set(catalog.vehicles.filter { $0.year == year }.map { $0.make }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func availableModels(year: Int, make: String) -> [String] {
        Array(Set(catalog.vehicles.filter { $0.year == year && $0.make == make }.map { $0.model }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func engineOptions(year: Int, make: String, model: String) -> [String] {
        let mapped = mappedEngineOptions(year: year, make: make, model: model)
        if !mapped.isEmpty {
            return mapped
        }

        let seeded = Array(Set(catalog.vehicles.filter {
            $0.year == year && $0.make.caseInsensitiveCompare(make) == .orderedSame &&
            $0.model.caseInsensitiveCompare(model) == .orderedSame
        }.map { $0.engine }))
        .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

        if !seeded.isEmpty { return seeded }
        return ["Unspecified"]
    }

    private func mappedEngineOptions(year: Int, make: String, model: String) -> [String] {
        let key = "\(year)|\(make.lowercased())|\(model.lowercased())"
        switch key {
        case "2011|toyota|camry":
            return ["2.5L I4 (2AR-FE)", "3.5L V6 (2GR-FE)"]
        case "2010|toyota|camry", "2012|toyota|camry":
            return ["2.5L I4", "3.5L V6"]
        default:
            return []
        }
    }

    func availableTrims(year: Int, make: String, model: String) -> [String] {
        Array(Set(catalog.vehicles.filter { $0.year == year && $0.make == make && $0.model == model }.map { $0.trim }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func availableEngines(year: Int, make: String, model: String, trim: String) -> [String] {
        Array(Set(catalog.vehicles.filter {
            $0.year == year && $0.make == make && $0.model == model && $0.trim == trim
        }.map { $0.engine }))
        .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// NHTSA returns submodels (e.g. "Civic Si", "Mustang Mach-E") as flat
    /// siblings of their base model. This groups them so the picker can present
    /// a base Model and then its Submodels. A base whose name is a space-delimited
    /// prefix of another entry "adopts" that entry as a submodel.
    func groupedModels(_ models: [String]) -> [(base: String, submodels: [String])] {
        let sorted = Array(Set(models))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

        // For a name, find the longest other entry that is a space-delimited prefix.
        func parentBase(of name: String) -> String? {
            var best: String?
            for other in sorted where other != name {
                if name.hasPrefix(other + " "), best == nil || other.count > best!.count {
                    best = other
                }
            }
            return best
        }

        var groups: [String: [String]] = [:]
        var baseOrder: [String] = []
        for name in sorted {
            if let base = parentBase(of: name) {
                groups[base, default: [base]].append(name)
            } else if groups[name] == nil {
                groups[name] = [name]
                baseOrder.append(name)
            }
        }

        return baseOrder.map { base in
            let submodels = Array(Set(groups[base] ?? [base]))
                .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            return (base: base, submodels: submodels)
        }
    }

    func allVehicles() -> [VehicleSpec] {
        catalog.vehicles.sorted {
            if $0.year != $1.year { return $0.year > $1.year }
            if $0.make != $1.make { return $0.make < $1.make }
            if $0.model != $1.model { return $0.model < $1.model }
            if $0.trim != $1.trim { return $0.trim < $1.trim }
            return $0.engine < $1.engine
        }
    }

    // MARK: Parts query (curated, confidence-rated)
    //
    // Precision rule: never fabricate a part number. We return a curated/OEM-
    // cross-referenced number with an honest confidence rating, or — when we have
    // no confident match — we send the user to the brand's official finder rather
    // than guessing from scraped search text.

    func filterRecommendations(for vehicle: VehicleSpec, category: FilterCategory) -> [FilterRecommendation] {
        // Electric powertrains have no engine oil filter or engine air filter.
        if (category == .oilFilter || category == .engineAirFilter), !isOilFilterApplicable(for: vehicle) {
            return [electricNotApplicable(for: vehicle, category: category)]
        }

        let brands = recommendedBrands(for: category)
        let mileageSuffix = mileageQuerySuffix(for: vehicle)
        let oemNumber = knownOEMNumber(for: vehicle, category: category)
        let profile = serviceProfile(for: vehicle)
        let isHighMileage = profile.currentMileage > 75_000

        var results: [FilterRecommendation] = []
        for brand in brands {
            let brandKey = brand.lowercased()

            // Brands with distinct consumer product lines resolve through their
            // own catalogs, which return one entry per line along with the
            // sibling-brand numbers that fit the same application.

            // Purolator: Classic / ONE / BOSS / 20K.
            if brandKey.contains("purolator") {
                results.append(contentsOf: PurolatorPartResolver.recommendations(
                    for: vehicle,
                    category: category,
                    oemNumber: oemNumber,
                    isHighMileage: isHighMileage,
                    drivingPattern: profile.drivingPattern
                ))
                continue
            }

            // WIX: standard / XP, plus the NAPA Gold and Platinum equivalents.
            if brandKey.contains("wix") {
                results.append(contentsOf: WIXPartResolver.recommendations(
                    for: vehicle,
                    category: category,
                    oemNumber: oemNumber,
                    knownWIXNumber: resolveModel(
                        for: vehicle, category: category, brand: "WIX", oemNumber: oemNumber
                    ).model,
                    isHighMileage: isHighMileage,
                    drivingPattern: profile.drivingPattern
                ))
                continue
            }

            // STP: standard / Extended Life.
            if brandKey.contains("stp") {
                results.append(contentsOf: STPPartResolver.recommendations(
                    for: vehicle,
                    category: category,
                    oemNumber: oemNumber,
                    isHighMileage: isHighMileage,
                    drivingPattern: profile.drivingPattern
                ))
                continue
            }

            // Premium Guard: Optimal / Extended / Ultimate Synthetic, plus the
            // matching ECOGARD number.
            if brandKey.contains("premium guard") {
                results.append(contentsOf: PremiumGuardPartResolver.recommendations(
                    for: vehicle,
                    category: category,
                    oemNumber: oemNumber,
                    isHighMileage: isHighMileage,
                    drivingPattern: profile.drivingPattern
                ))
                continue
            }

            let match = resolveModel(for: vehicle, category: category, brand: brand, oemNumber: oemNumber)
            let query = [
                String(vehicle.year), vehicle.make, vehicle.model, vehicle.engine,
                category.searchTerm, brand, match.model ?? "", mileageSuffix
            ]
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

            let merchants = merchantLinksForRecommendation(
                query: query, category: category, brand: brand, vehicle: vehicle
            )

            results.append(FilterRecommendation(
                id: "\(vehicle.id)|\(category.rawValue)|\(brand.lowercased())",
                brand: brand,
                filterModel: match.model,
                oemReference: match.oemReference,
                confidence: match.confidence,
                note: match.note,
                merchants: merchants,
                crossReferences: FilterInterchange.crossReferenceList(
                    excludingBrand: brand, oem: oemNumber, category: category
                )
            ))
        }
        return results
    }

    private struct ResolvedModel {
        let model: String?
        let oemReference: String?
        let confidence: FitConfidence
        let note: String
    }

    /// Resolves a part number for a brand using a strict precision ladder:
    /// 1) validated exact fitment, 2) curated brand entry, 3) OEM number,
    /// 4) OEM cross-reference (likely), 5) defer to the official finder (verify).
    private func resolveModel(
        for vehicle: VehicleSpec,
        category: FilterCategory,
        brand: String,
        oemNumber: String?
    ) -> ResolvedModel {
        // 1. Lab/user-validated exact fitment for this specific engine.
        if let authoritative = authoritativeFilterModel(for: vehicle, category: category, brand: brand) {
            return ResolvedModel(
                model: authoritative,
                oemReference: oemNumber,
                confidence: .exact,
                note: "Validated fitment for this engine. Confirm gasket diameter before install."
            )
        }

        // 1b. Year-aware curated catalog (cabin air, engine air, wipers, …).
        if let entry = VehiclePartCatalog.entry(
            make: vehicle.make, model: vehicle.model, year: vehicle.year, category: category
        ) {
            if category == .wiperBlades, let wiper = entry.wiper {
                return ResolvedModel(
                    model: wiper.display,
                    oemReference: nil,
                    confidence: .likely,
                    note: entry.note ?? "Standard blade lengths for this generation. Confirm the rear wiper and clip/arm type before buying."
                )
            }
            if category == .tires, let tire = entry.tire {
                var lines = ["Factory sizes for this generation."]
                if let note = entry.note { lines.append(note) }
                lines.append(placardAdvice)
                return ResolvedModel(
                    model: tire.display,
                    oemReference: nil,
                    // Never better than "likely": the size follows the wheel,
                    // and only the car itself says which wheel it has.
                    confidence: .likely,
                    note: lines.joined(separator: "\n")
                )
            }
            if brand == "OEM", let oem = entry.oem {
                return ResolvedModel(
                    model: oem,
                    oemReference: oem,
                    confidence: .likely,
                    note: entry.note ?? "OEM part for this generation. Verify the exact year/trim/engine."
                )
            }
            if let cross = VehiclePartCatalog.crossReference(entry, brand: brand) {
                return ResolvedModel(
                    model: cross,
                    oemReference: entry.oem,
                    confidence: .likely,
                    note: entry.note ?? "Catalog cross-reference for this generation. Verify before buying."
                )
            }
        }

        let make = vehicle.make.lowercased()
        let model = vehicle.model.lowercased()
        let brandKey = brand.lowercased()

        // 2. Direct brand entry in the curated map. Skipped when the engine
        //    decides the filter family: this map is keyed by make/model only,
        //    so on those platforms it hands back the other engine's part.
        if engineSpecificOEMNumber(for: vehicle, category: category) == nil,
           let direct = knownModelMap["\(make)|\(model)|\(category.rawValue)|\(brandKey)"] {
            return ResolvedModel(
                model: direct,
                oemReference: oemNumber,
                confidence: .exact,
                note: "Catalog-confirmed for this make/model. Verify the year/engine variant."
            )
        }

        // 3. OEM brand request.
        if brand == "OEM" {
            if let oemNumber {
                return ResolvedModel(
                    model: oemNumber,
                    oemReference: oemNumber,
                    confidence: .exact,
                    note: "OEM part number — a safe baseline for cross-referencing aftermarket equivalents."
                )
            }
            return ResolvedModel(
                model: nil, oemReference: nil, confidence: .verify,
                note: "OEM number not on file for this vehicle. Use the official finder to confirm."
            )
        }

        // 4. Cross-reference from a known OEM number (high-likelihood, not guaranteed).
        if let oemNumber, let cross = oemCrossReferenceModel(forBrand: brand, oemModel: oemNumber, category: category) {
            return ResolvedModel(
                model: cross,
                oemReference: oemNumber,
                confidence: .likely,
                note: "Cross-referenced from OEM \(oemNumber). Verify on the \(brand) finder below."
            )
        }

        // 5. No confident number — defer to the official finder instead of guessing.
        if category == .tires {
            return ResolvedModel(
                model: nil,
                oemReference: nil,
                confidence: .verify,
                note: "No factory size on file for this vehicle yet. \(placardAdvice)"
            )
        }
        return ResolvedModel(
            model: nil,
            oemReference: oemNumber,
            confidence: .verify,
            note: oemNumber == nil
                ? "No confirmed \(brand) number yet. Use the official finder below to confirm fitment."
                : "Cross-reference \(brand) against OEM \(oemNumber ?? "") on the official finder below."
        )
    }

    /// The only authority for tire size and pressure, and the answer the app
    /// can always give even with no data on file.
    private var placardAdvice: String {
        "Check the placard on the driver's door jamb — it lists the exact size your car left the factory with, and the pressures those sizes are rated at."
    }

    private func knownOEMNumber(for vehicle: VehicleSpec, category: FilterCategory) -> String? {
        // Engine first: a make/model key cannot tell a Camry's four-cylinder
        // from its V6, and they take different filter families.
        if let engineSpecific = engineSpecificOEMNumber(for: vehicle, category: category) {
            return engineSpecific
        }
        if let oem = VehiclePartCatalog.entry(
            make: vehicle.make, model: vehicle.model, year: vehicle.year, category: category
        )?.oem {
            return oem
        }
        let make = vehicle.make.lowercased()
        let model = vehicle.model.lowercased()
        return knownModelMap["\(make)|\(model)|\(category.rawValue)|oem"]
    }

    /// Platforms whose filter family is decided by the engine rather than the
    /// year, where resolving from make/model alone hands every brand the wrong
    /// number. The Toyota/Lexus 3.5L V6 takes the 04152-YZZA1 cartridge while
    /// the four-cylinder takes the 90915-YZZF2 spin-on — the app already knows
    /// this for Mobil 1 and Purolator (see `authoritativeFilterModel`), so this
    /// makes the same distinction available to every brand.
    private func engineSpecificOEMNumber(for vehicle: VehicleSpec, category: FilterCategory) -> String? {
        guard category == .oilFilter else { return nil }
        let make = vehicle.make.lowercased()
        let engine = vehicle.engine.lowercased()

        let isToyotaFamily = (make == "toyota" || make == "lexus")
        let isV6 = engine.contains("3.5") || engine.contains("v6") || engine.contains("2gr")
        if isToyotaFamily && isV6 { return "04152-YZZA1" }

        // Stellantis has the same split across a dozen shared model names: the
        // 3.6L Pentastar takes a cartridge and the 5.7L HEMI a spin-on. The SRT
        // 6.2L and 6.4L engines take their own filters, which are not on file —
        // they fall through and defer rather than borrow one of these.
        let isStellantis = ["ram", "dodge", "jeep", "chrysler"].contains(make)
        if isStellantis {
            if engine.contains("3.6") || engine.contains("pentastar") { return "68191349AC" }
            if engine.contains("5.7") { return "MO-899" }
        }

        return nil
    }

    private func electricNotApplicable(for vehicle: VehicleSpec, category: FilterCategory) -> FilterRecommendation {
        FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|na-ev",
            brand: "Not Applicable",
            filterModel: nil,
            oemReference: nil,
            confidence: .verify,
            note: "\(vehicle.displayName) appears to be electric, so it has no \(category.title.lowercased()). Check the Cabin Air Filter category instead.",
            merchants: []
        )
    }

    private func recommendedBrands(for category: FilterCategory) -> [String] {
        switch category {
        case .oilFilter:
            return ["OEM", "Mobil 1", "Purolator", "FRAM", "WIX", "STP", "Premium Guard"]
        case .engineAirFilter:
            return ["OEM", "FRAM", "WIX", "Purolator", "STP", "Premium Guard", "K&N"]
        case .cabinAirFilter:
            return ["OEM", "EcoGard", "FRAM", "Bosch", "Purolator", "WIX", "STP", "Premium Guard"]
        case .wiperBlades:
            return ["Bosch", "Rain-X", "Trico", "PIAA", "Michelin"]
        case .tires:
            // Sizes come from the vehicle, not the brand, so every card shows
            // the same fitment and differs only in where it sends you. Ordered
            // by how widely each brand is stocked for mainstream fitments.
            return ["Michelin", "Goodyear", "Bridgestone", "Continental", "Cooper"]
        }
    }

    private func oemCrossReferenceModel(forBrand brand: String, oemModel: String, category: FilterCategory) -> String? {
        let brandKey = brand.lowercased()
        let oemKey = oemModel.uppercased()
        let map = oemCrossReferenceMap[oemKey] ?? [:]
        // This legacy map wins where it has an answer. A miss falls through to
        // the shared interchange instead of returning nil, so the four brands
        // named below are resolvable from OEM numbers the map never listed.
        if brandKey.contains("mobil"), let hit = map["mobil"] { return hit }
        if brandKey.contains("purolator"), let hit = map["purolator"] { return hit }
        if brandKey.contains("fram"), let hit = map["fram"] { return hit }
        if brandKey.contains("wix"), let hit = map["wix"] { return hit }
        return FilterInterchange.partNumber(brand: brand, oem: oemModel, category: category)
    }

    private func authoritativeFilterModel(for vehicle: VehicleSpec, category: FilterCategory, brand: String) -> String? {
        guard category == .oilFilter else { return nil }
        let make = vehicle.make.lowercased()
        let model = vehicle.model.lowercased()
        let engine = vehicle.engine.lowercased()
        let brandKey = brand.lowercased()

        // User-validated fitment:
        // 2011 Toyota Camry 3.5L V6 (2GRFE) GAS FI => Mobil 1 EP M1C-251A
        if vehicle.year == 2011 &&
            make == "toyota" &&
            model == "camry" &&
            brandKey.contains("mobil") &&
            (engine.contains("3.5") || engine.contains("v6") || engine.contains("2gr")) {
            return "M1C-251A"
        }

        // User-provided Purolator options for same platform/engine.
        if vehicle.year == 2011 &&
            make == "toyota" &&
            model == "camry" &&
            brandKey.contains("purolator") &&
            (engine.contains("3.5") || engine.contains("v6") || engine.contains("2gr")) {
            return "PL25608 (alts: PBL25608, L25608)"
        }

        return nil
    }

    /// Make/model-keyed OEM numbers. Deliberately OEM-only: per-brand rows here
    /// bypass the OEM cross-reference, and being keyed by make/model they cannot
    /// see the engine — the two Camry brand rows that used to live here named
    /// the wrong filter family for the vehicle they matched.
    private var knownModelMap: [String: String] {
        [
            "toyota|camry|oilFilter|oem": "90915-YZZF2",
            "honda|accord|oilFilter|oem": "15400-PLM-A02",
            "ford|f-150|oilFilter|oem": "FL-500S"
        ]
    }

    private var oemCrossReferenceMap: [String: [String: String]] {
        [
            // Toyota / Lexus 1.8–2.5L spin-on. Verified against
            // oilfilter-crossreference.com and FRAM/WIX interchange listings;
            // an earlier revision carried the Honda family's numbers here.
            "90915-YZZF2": [
                "mobil": "M1-103",
                "fram": "PH4967",
                "wix": "51394",
                "purolator": "L14476"
            ],
            "15400-PLM-A02": [
                "mobil": "M1-110A",
                "fram": "PH7317",
                "wix": "51365",
                "purolator": "L14610"
            ],
            // Ford EcoBoost / 3.3L Ti-VCT / 5.0L Coyote. WIX 57502 is the
            // 4.09" canister that crosses to FL-500S; 51372 (carried here
            // previously) is a different can.
            "FL-500S": [
                "wix": "57502",
                "fram": "PH10575",
                "purolator": "L22500"
            ]
        ]
    }

    private func merchantLinksForRecommendation(query: String, category: FilterCategory, brand: String, vehicle: VehicleSpec? = nil) -> [MerchantOffer] {
        var links: [MerchantOffer] = []

        // Tires are bought fitted, so the useful links are installers rather
        // than the parts retailers the filter categories use.
        if category == .tires {
            return tireMerchantLinks(query: query, brand: brand, vehicle: vehicle)
        }

        if category == .oilFilter {
            let loweredBrand = brand.lowercased()
            if loweredBrand.contains("mobil") {
                let mobilURL = vehicle.flatMap(mobilRecommendationURL(for:)) ?? ExternalLinks.mobilOilFilters
                links.append(
                    MerchantOffer(
                        id: "mobil-oem-finder",
                        merchant: "Mobil 1 Finder",
                        subtitle: "Official oil filter lookup",
                        url: mobilURL,
                        isAffiliate: false
                    )
                )
            } else if loweredBrand.contains("purolator") {
                links.append(
                    MerchantOffer(
                        id: "purolator-finder",
                        merchant: "Purolator Finder",
                        subtitle: "Official part finder",
                        url: ExternalLinks.purolatorFinder,
                        isAffiliate: false
                    )
                )
            } else if loweredBrand.contains("fram") {
                links.append(
                    MerchantOffer(
                        id: "fram-finder",
                        merchant: "FRAM Finder",
                        subtitle: "Official parts search",
                        url: ExternalLinks.framFinder,
                        isAffiliate: false
                    )
                )
            } else if loweredBrand.contains("wix") {
                links.append(
                    MerchantOffer(
                        id: "wix-finder",
                        merchant: "WIX Finder",
                        subtitle: "Official filter finder",
                        url: ExternalLinks.wixFinder,
                        isAffiliate: false
                    )
                )
            }
        }

        links += [
            MerchantOffer(
                id: "amazon-affiliate",
                merchant: "Amazon",
                subtitle: "Affiliate",
                url: ExternalLinks.amazonReferralBase,
                isAffiliate: true
            ),
            MerchantOffer(
                id: "ebay",
                merchant: "eBay",
                subtitle: "Affiliate",
                url: ExternalLinks.sourceSearch(domain: "ebay.com", query: query),
                isAffiliate: true
            ),
            MerchantOffer(
                id: "autozone",
                merchant: "AutoZone",
                subtitle: "Buy Link",
                url: ExternalLinks.sourceSearch(domain: "autozone.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "rockauto",
                merchant: "RockAuto",
                subtitle: "Buy Link",
                url: ExternalLinks.sourceSearch(domain: "rockauto.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "walmart",
                merchant: "Walmart",
                subtitle: "Buy Link",
                url: ExternalLinks.sourceSearch(domain: "walmart.com", query: query),
                isAffiliate: false
            )
        ]

        if category == .cabinAirFilter {
            links.insert(
                MerchantOffer(
                    id: "ecogard",
                    merchant: "EcoGard",
                    subtitle: "Lookup",
                    url: ExternalLinks.sourceSearch(domain: "ecogard.com", query: "\(query) filter lookup search catalog"),
                    isAffiliate: false
                ),
                at: 2
            )
        }

        return links
    }

    /// Where to buy tires, installers first. NTB leads because it is the
    /// affiliate partner and it fits what it sells; the rest are there so the
    /// reader can price the same size elsewhere.
    private func tireMerchantLinks(query: String, brand: String, vehicle: VehicleSpec?) -> [MerchantOffer] {
        let vehicleQuery = vehicle.map { "\($0.year) \($0.make) \($0.model) tires \(brand)" } ?? query

        return [
            MerchantOffer(
                id: "ntb-tires",
                merchant: "NTB",
                subtitle: "Brand-name tires at the guaranteed lowest price, fitted",
                url: ExternalLinks.ntbTires,
                isAffiliate: true
            ),
            MerchantOffer(
                id: "tire-rack",
                merchant: "Tire Rack",
                subtitle: "Specs, test data and reviews by size",
                url: ExternalLinks.sourceSearch(domain: "tirerack.com", query: vehicleQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "discount-tire",
                merchant: "Discount Tire",
                subtitle: "Fitting and rotation included",
                url: ExternalLinks.sourceSearch(domain: "discounttire.com", query: vehicleQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "costco-tires",
                merchant: "Costco",
                subtitle: "Members — install and lifetime balance",
                url: ExternalLinks.sourceSearch(domain: "costco.com", query: vehicleQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "walmart-tires",
                merchant: "Walmart",
                subtitle: "Budget fitting",
                url: ExternalLinks.sourceSearch(domain: "walmart.com", query: vehicleQuery),
                isAffiliate: false
            )
        ]
    }

    private func mobilRecommendationURL(for vehicle: VehicleSpec) -> URL? {
        let make = vehicle.make.lowercased()
        let model = vehicle.model.lowercased()
        let engine = vehicle.engine.lowercased()

        if vehicle.year == 2011 &&
            make == "toyota" &&
            model == "camry" &&
            (engine.contains("3.5") || engine.contains("v6") || engine.contains("2gr")) {
            return URL(string: "https://www.mobil.com/en/lubricants/what-to-buy/find-the-right-motor-oil/product-recommendations?query=api/v1/en-US/motorpvl/recommendation/7643/22311/0-2011/Toyota/Camry")
        }
        return nil
    }

    func merchantOffers(for vehicle: VehicleSpec, category: FilterCategory) -> [MerchantOffer] {
        let query = "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.trim) \(category.searchTerm)"

        var offers: [MerchantOffer] = [
            MerchantOffer(
                id: "amazon-affiliate",
                merchant: "Amazon",
                subtitle: "Affiliate link",
                url: ExternalLinks.amazonReferralBase,
                isAffiliate: true
            ),
            MerchantOffer(
                id: "ebay",
                merchant: "eBay",
                subtitle: "Deals and listings for this vehicle",
                url: ExternalLinks.sourceSearch(domain: "ebay.com", query: query),
                isAffiliate: true
            ),
            MerchantOffer(
                id: "walmart",
                merchant: "Walmart",
                subtitle: "Retail listings",
                url: ExternalLinks.sourceSearch(domain: "walmart.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "advance-auto",
                merchant: "Advance Auto Parts",
                subtitle: "Vehicle-specific parts search",
                url: ExternalLinks.sourceSearch(domain: "advanceautoparts.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "autozone",
                merchant: "AutoZone",
                subtitle: "Vehicle-specific parts search",
                url: ExternalLinks.sourceSearch(domain: "autozone.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "oreilly",
                merchant: "O'Reilly Auto Parts",
                subtitle: "Vehicle-specific parts search",
                url: ExternalLinks.sourceSearch(domain: "oreillyauto.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "napa",
                merchant: "NAPA",
                subtitle: "Vehicle-specific parts search",
                url: ExternalLinks.sourceSearch(domain: "napaonline.com", query: query),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "rockauto",
                merchant: "RockAuto",
                subtitle: "Catalog lookup for selected vehicle",
                url: ExternalLinks.sourceSearch(domain: "rockauto.com", query: query),
                isAffiliate: false
            )
        ]

        if category == .cabinAirFilter {
            offers.insert(
                MerchantOffer(
                    id: "ecogard-cabin",
                    merchant: "EcoGard Lookup",
                    subtitle: "Use catalog lookup for cabin filter guidance",
                    url: ExternalLinks.sourceSearch(domain: "ecogard.com", query: "\(query) filter lookup search catalog"),
                    isAffiliate: false
                ),
                at: 1
            )
        }

        if category == .oilFilter {
            offers.append(
                MerchantOffer(
                    id: "carcarekiosk-oil",
                    merchant: "CarCareKiosk",
                    subtitle: "Oil filter replacement instructions",
                    url: ExternalLinks.sourceSearch(domain: "carcarekiosk.com", query: "\(query) replacement"),
                    isAffiliate: false
                )
            )
        } else if category == .cabinAirFilter {
            offers.append(
                MerchantOffer(
                    id: "carcarekiosk-cabin",
                    merchant: "CarCareKiosk",
                    subtitle: "Cabin filter replacement instructions",
                    url: ExternalLinks.sourceSearch(domain: "carcarekiosk.com", query: "\(query) replacement"),
                    isAffiliate: false
                )
            )
        }

        return offers
    }

    func parts(for vehicle: VehicleSpec, category: FilterCategory) -> [PartFitment] {
        // Exact vehicle/category fitments first.
        let exact = catalog.fitments
            .filter { $0.vehicleID == vehicle.id && $0.category == category }
        if !exact.isEmpty {
            return sortedPriority(exact)
        }

        // Fallback: same make/model in catalog, nearest year/trim/engine.
        let compatibleVehicles = catalog.vehicles.filter {
            $0.make.caseInsensitiveCompare(vehicle.make) == .orderedSame &&
            $0.model.caseInsensitiveCompare(vehicle.model) == .orderedSame
        }
        guard !compatibleVehicles.isEmpty else { return [] }

        let fallbackVehicle = compatibleVehicles.min {
            fallbackScore(candidate: $0, selected: vehicle) < fallbackScore(candidate: $1, selected: vehicle)
        }
        guard let fallbackVehicle else { return [] }

        let fallbackFitments = catalog.fitments.filter {
            $0.vehicleID == fallbackVehicle.id && $0.category == category
        }
        let annotated = fallbackFitments.enumerated().map { index, item in
            PartFitment(
                id: "\(item.id)|fallback|\(vehicle.id)|\(index)",
                vehicleID: vehicle.id,
                category: item.category,
                rank: item.rank,
                brand: item.brand,
                partNumber: item.partNumber,
                oemNumber: item.oemNumber,
                notes: appendedApproximationNote(existing: item.notes, fallbackVehicle: fallbackVehicle),
                confidence: .verify
            )
        }
        return sortedPriority(annotated)
    }

    private func sortedPriority(_ items: [PartFitment]) -> [PartFitment] {
        let pri = items.filter { $0.isPriorityBrand }.sorted { $0.rank < $1.rank }
        let rest = items.filter { !$0.isPriorityBrand }.sorted { $0.rank < $1.rank }
        return pri + rest
    }

    private func fallbackScore(candidate: VehicleSpec, selected: VehicleSpec) -> Int {
        var score = abs(candidate.year - selected.year) * 4

        if candidate.trim.caseInsensitiveCompare(selected.trim) == .orderedSame {
            score -= 3
        } else if candidate.trim.lowercased().contains(selected.trim.lowercased()) ||
                    selected.trim.lowercased().contains(candidate.trim.lowercased()) {
            score -= 1
        }

        if candidate.engine.caseInsensitiveCompare(selected.engine) == .orderedSame {
            score -= 3
        } else if candidate.engine.lowercased().contains(selected.engine.lowercased()) ||
                    selected.engine.lowercased().contains(candidate.engine.lowercased()) {
            score -= 1
        }

        return score
    }

    private func appendedApproximationNote(existing: String?, fallbackVehicle: VehicleSpec) -> String {
        let prefix = "Closest catalog match used: \(fallbackVehicle.displayName) • \(fallbackVehicle.detailLine). Verify before purchase."
        guard let existing, !existing.isEmpty else { return prefix }
        return "\(existing) \(prefix)"
    }

    func oilLookupSources(for vehicle: VehicleSpec) -> [LiveLookupSource] {
        let query = "\"\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.trim) \(vehicle.engine)\" oil filter"
        var sources: [LiveLookupSource] = [
            LiveLookupSource(
                id: "mobil1",
                title: "Mobil 1",
                subtitle: "Search Mobil 1 with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "mobil.com", query: query)
            ),
            LiveLookupSource(
                id: "purolator",
                title: "Purolator",
                subtitle: "Search Purolator with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "purolatornow.com", query: query)
            ),
            LiveLookupSource(
                id: "fram",
                title: "FRAM",
                subtitle: "Search FRAM with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "fram.com", query: query)
            ),
            LiveLookupSource(
                id: "wix",
                title: "WIX",
                subtitle: "Search WIX with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "wixfilters.com", query: query)
            ),
            LiveLookupSource(
                id: "napa-gold",
                title: "NAPA Gold",
                subtitle: "WIX filters relabelled by NAPA — often the easier one to find in stock",
                url: ExternalLinks.sourceSearch(domain: "napaonline.com", query: query)
            ),
            LiveLookupSource(
                id: "stp",
                title: "STP",
                subtitle: "Champion Labs spin-ons — standard and Extended Life",
                url: ExternalLinks.sourceSearch(domain: "stp.com", query: query)
            ),
            LiveLookupSource(
                id: "premium-guard",
                title: "Premium Guard",
                subtitle: "PG part look-up by part number, VIN, or vehicle",
                url: ExternalLinks.premiumGuardCatalog
            ),
            LiveLookupSource(
                id: "crossref",
                title: "Cross Reference",
                subtitle: "Search cross-reference databases for equivalents",
                url: ExternalLinks.sourceSearch(domain: "oilfilter-crossreference.com", query: query)
            )
        ]

        if isOilFilterApplicable(for: vehicle) {
            sources.append(
                LiveLookupSource(
                    id: "carcarekiosk",
                    title: "CarCareKiosk Instructions",
                    subtitle: "Step-by-step oil filter change guide for this vehicle",
                    url: ExternalLinks.sourceSearch(domain: "carcarekiosk.com", query: "\(query) replacement")
                )
            )
        }

        return sources
    }

    func cabinLookupSources(for vehicle: VehicleSpec) -> [LiveLookupSource] {
        let query = "\"\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.trim) \(vehicle.engine)\" cabin air filter"
        return [
            LiveLookupSource(
                id: "amazon-affiliate-cabin",
                title: "Amazon (Affiliate)",
                subtitle: "Primary shopping path via your affiliate link",
                url: ExternalLinks.amazonReferralBase
            ),
            LiveLookupSource(
                id: "ecogard-cabin",
                title: "EcoGard Filter Lookup",
                subtitle: "Search EcoGard catalog for this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "ecogard.com", query: "\(query) filter lookup search catalog")
            ),
            LiveLookupSource(
                id: "premium-guard-cabin",
                title: "Premium Guard / PUREFLOW",
                subtitle: "PG cabin filters — the same part ECOGARD sells under an XC number",
                url: ExternalLinks.premiumGuardCabinAirFilters
            ),
            LiveLookupSource(
                id: "wix-cabin",
                title: "WIX Filter Finder",
                subtitle: "Official cabin filter lookup for this vehicle",
                url: ExternalLinks.wixFinder
            ),
            LiveLookupSource(
                id: "stp-cabin",
                title: "STP Cabin Filters",
                subtitle: "STP cabin filters use the CAF number series",
                url: ExternalLinks.stpProducts
            ),
            LiveLookupSource(
                id: "carcarekiosk-cabin",
                title: "CarCareKiosk Cabin Guide",
                subtitle: "Find cabin filter location/replacement steps",
                url: ExternalLinks.sourceSearch(domain: "carcarekiosk.com", query: "\(query) replacement")
            )
        ]
    }

    func isOilFilterApplicable(for vehicle: VehicleSpec) -> Bool {
        let make = vehicle.make.lowercased()
        let combined = "\(vehicle.make) \(vehicle.model) \(vehicle.engine)".lowercased()

        // Known battery-electric makes have no engine oil filter.
        let electricMakes: Set<String> = ["tesla", "rivian", "lucid", "polestar"]
        if electricMakes.contains(make) { return false }

        // Match whole words/phrases — NOT substrings. A plain `contains("ev")`
        // wrongly flags makes like "Chevrolet" (ch-EV-rolet) as electric, which
        // tells every Chevy owner their car has no oil filter.
        let tokens = Set(
            combined.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        )
        if tokens.contains("ev") || tokens.contains("bev") || tokens.contains("electric") {
            return false
        }
        if combined.contains("dual motor") || combined.contains("electric motor") {
            return false
        }

        return true
    }

    func serviceProfile(for vehicle: VehicleSpec) -> VehicleServiceProfile {
        if let existing = serviceProfiles[vehicle.id] { return existing }
        let seeded = VehicleServiceProfile(
            currentMileage: 60000,
            lastOilChangeMileage: 55000,
            annualMileage: 12000,
            drivingPattern: .mixed,
            climate: .temperate
        )
        serviceProfiles[vehicle.id] = seeded
        return seeded
    }

    func updateServiceProfile(_ profile: VehicleServiceProfile, for vehicle: VehicleSpec) {
        serviceProfiles[vehicle.id] = profile
        persistCodable(serviceProfiles, "service_profiles_v1")
    }

    // MARK: Codable persistence helpers

    static func loadCodable<T: Decodable>(_ key: String, from defaults: UserDefaults) -> T where T: ExpressibleByDictionaryLiteral {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(T.self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func persistCodable<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    func persistServiceLog() {
        persistCodable(serviceLog, "service_log_v1")
    }

    func applyMileagePreference(over75k: Bool, for vehicle: VehicleSpec) {
        var profile = serviceProfile(for: vehicle)
        if over75k {
            profile.currentMileage = max(profile.currentMileage, 80000)
        } else {
            profile.currentMileage = min(profile.currentMileage, 74000)
        }
        if profile.lastOilChangeMileage >= profile.currentMileage {
            profile.lastOilChangeMileage = max(0, profile.currentMileage - 5000)
        }
        updateServiceProfile(profile, for: vehicle)
    }

    private func mileageQuerySuffix(for vehicle: VehicleSpec) -> String {
        serviceProfile(for: vehicle).currentMileage > 75000 ? "high mileage" : ""
    }

    func servicePlan(for vehicle: VehicleSpec) -> ServicePlanSnapshot {
        let profile = serviceProfile(for: vehicle)
        let intervalMiles = recommendedOilInterval(for: profile.drivingPattern, climate: profile.climate)
        let nextDueMileage = profile.lastOilChangeMileage + intervalMiles
        let milesRemaining = max(0, nextDueMileage - profile.currentMileage)
        let monthsRemaining = max(0, Int((Double(milesRemaining) / Double(max(1, profile.annualMileage))) * 12.0))

        let urgencyLabel: String
        if milesRemaining == 0 {
            urgencyLabel = "Due now"
        } else if milesRemaining <= 500 {
            urgencyLabel = "Due soon"
        } else {
            urgencyLabel = "On track"
        }

        return ServicePlanSnapshot(
            intervalMiles: intervalMiles,
            nextDueMileage: nextDueMileage,
            milesRemaining: milesRemaining,
            estimatedMonthsRemaining: monthsRemaining,
            urgencyLabel: urgencyLabel,
            nextDueDate: Calendar.current.date(byAdding: .month, value: monthsRemaining, to: Date()) ?? Date()
        )
    }

    func confidence(for source: LiveLookupSource, vehicle: VehicleSpec) -> SourceConfidence {
        var score = 45
        var rationale: [String] = []

        if ["mobil1", "purolator", "fram", "wix", "stp", "premium-guard"].contains(source.id) {
            score += 35
            rationale.append("Official manufacturer source")
        } else if source.id == "carcarekiosk" {
            score += 25
            rationale.append("Vehicle-specific service instructions")
        } else {
            score += 10
            rationale.append("Cross-reference source")
        }

        if isOilFilterApplicable(for: vehicle) {
            score += 10
            rationale.append("Oil system applicable for selected vehicle")
        } else {
            score -= 20
            rationale.append("Powertrain suggests no standard oil-filter workflow")
        }

        let profile = serviceProfile(for: vehicle)
        if profile.drivingPattern == .severe {
            score -= 5
            rationale.append("Severe-duty usage increases verification needs")
        }
        if profile.climate == .variable {
            score -= 5
            rationale.append("Variable climate adds maintenance complexity")
        }

        return SourceConfidence(
            id: source.id,
            sourceTitle: source.title,
            score: max(0, min(100, score)),
            rationale: rationale
        )
    }

    func leakRiskReport(for vehicle: VehicleSpec) -> LeakRiskReport {
        var checklist: [String] = []
        var risk = 0
        let profile = serviceProfile(for: vehicle)
        let plan = servicePlan(for: vehicle)

        if !isOilFilterApplicable(for: vehicle) {
            checklist.append("Vehicle appears EV/hybrid-like; confirm oil filter is applicable before purchase.")
            risk += 2
        }
        if plan.urgencyLabel == "Due now" {
            checklist.append("Service is overdue; verify last service records before proceeding.")
            risk += 1
        }
        if profile.drivingPattern == .severe {
            checklist.append("Severe-duty driving: tighten change interval and verify filter specs carefully.")
            risk += 1
        }
        if profile.currentMileage > 150000 {
            checklist.append("High mileage: pre-lube gasket and inspect for leaks after first heat cycle.")
            risk += 1
        }
        checklist.append("Before install: confirm old gasket removed, gasket size matches, and torque is within spec.")

        let level: String
        switch risk {
        case 0...1: level = "Low"
        case 2: level = "Moderate"
        default: level = "High"
        }
        return LeakRiskReport(level: level, checklist: checklist)
    }

    func climateRecommendation(for vehicle: VehicleSpec) -> ClimateRecommendation {
        let profile = serviceProfile(for: vehicle)
        var summary = "Standard oil-filter interval guidance."
        var actions: [String] = []

        switch profile.climate {
        case .cold:
            summary = "Cold climate strategy"
            actions.append("Prioritize quick cold-flow oil grades recommended by OEM.")
            actions.append("Inspect seal condition after cold starts.")
        case .hot:
            summary = "Hot climate strategy"
            actions.append("Monitor oil condition more frequently under heat stress.")
            actions.append("Use quality filter media to handle high-temperature cycles.")
        case .variable:
            summary = "Variable climate strategy"
            actions.append("Use conservative intervals across seasonal temperature swings.")
            actions.append("Recheck for seepage after large temperature changes.")
        case .temperate:
            summary = "Temperate climate strategy"
            actions.append("Use normal OEM interval unless driving pattern is severe.")
        }

        if profile.drivingPattern == .city || profile.drivingPattern == .severe {
            actions.append("Frequent short trips/idling: shorten interval by 10-20%.")
        }

        return ClimateRecommendation(summary: summary, actionItems: actions)
    }

    /// Picks the most part-number-shaped token out of recognised package text.
    ///
    /// This is a heuristic and is named honestly as one: it takes the first
    /// token with letters and digits in a plausible shape, which on a real box
    /// also describes lot codes and thread sizes. `PartScanIntelligence` prefers
    /// the on-device reader precisely because this cannot tell them apart.
    func extractPartNumber(from recognizedText: String) -> String? {
        let upper = recognizedText.uppercased()
        let tokenPattern = /\b[A-Z]{1,4}[- ]?[A-Z0-9]{2,8}\b/

        for match in upper.matches(of: tokenPattern) {
            let token = String(match.output).replacingOccurrences(of: " ", with: "-")
            if token.count >= 4, token.contains(where: \.isNumber) {
                return token
            }
        }
        return nil
    }

    private func recommendedOilInterval(for driving: DrivingPattern, climate: ClimateProfile) -> Int {
        var base = 6000
        switch driving {
        case .highway: base += 1000
        case .mixed: break
        case .city: base -= 1000
        case .severe: base -= 2000
        }

        switch climate {
        case .cold, .hot, .variable: base -= 500
        case .temperate: break
        }
        return max(3000, base)
    }

    // MARK: Live vehicle search (NHTSA VPIC)

    func searchLiveVehicles(query: String) async {
        let cleaned = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            await MainActor.run {
                liveVehicleMatches = []
                liveVehicleError = nil
            }
            return
        }

        await MainActor.run {
            isLoadingLiveVehicles = true
            liveVehicleError = nil
        }

        do {
            let vehicles = try await fetchVehiclesFromNHTSA(query: cleaned)
            await MainActor.run {
                liveVehicleMatches = vehicles
                if vehicles.isEmpty {
                    liveVehicleError = "No matches found. Try '2020 Honda Accord' format."
                }
                isLoadingLiveVehicles = false
            }
        } catch {
            await MainActor.run {
                liveVehicleMatches = []
                liveVehicleError = "Vehicle search unavailable right now."
                isLoadingLiveVehicles = false
            }
        }
    }

    func loadLiveMakesIfNeeded() async {
        if !liveMakes.isEmpty || isLoadingLiveMakes {
            return
        }
        await loadLiveMakes()
    }

    func loadLiveMakes() async {
        if !cachedLiveMakes.isEmpty {
            await MainActor.run {
                liveMakes = cachedLiveMakes
                liveMakeModelError = nil
            }
            return
        }

        await MainActor.run {
            isLoadingLiveMakes = true
            liveMakeModelError = nil
        }
        do {
            let vehicleTypes = ["car", "truck", "multipurpose passenger vehicle"]
            var merged = Set<String>()

            for vehicleType in vehicleTypes {
                let encodedType = vehicleType.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? vehicleType
                let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetMakesForVehicleType/\(encodedType)?format=json")!
                let response: NHTSAMakeResponse = try await fetchJSON(url: url)
                for make in response.Results {
                    if let name = make.value, !name.isEmpty {
                        merged.insert(name)
                    }
                }
            }

            let makes = Array(merged)
                .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

            await MainActor.run {
                liveMakes = makes
                cachedLiveMakes = makes
                isLoadingLiveMakes = false
            }
        } catch {
            await MainActor.run {
                isLoadingLiveMakes = false
                liveMakeModelError = "Could not load makes from national vehicle database."
            }
        }
    }

    func loadLiveModels(year: Int, make: String) async {
        guard !make.isEmpty else { return }
        let cacheKey = "\(year)|\(make.lowercased())"
        if let cached = cachedLiveModelsByKey[cacheKey] {
            await MainActor.run {
                liveModelsForSelection = cached
                liveMakeModelError = cached.isEmpty ? "No models found for \(make) \(year)." : nil
            }
            return
        }

        await MainActor.run {
            isLoadingLiveModels = true
            liveModelsForSelection = []
            liveMakeModelError = nil
        }
        do {
            let encodedMake = make.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? make
            let vehicleTypes = ["car", "truck", "multipurpose passenger vehicle"]
            var merged = Set<String>()

            for vehicleType in vehicleTypes {
                let encodedType = vehicleType.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? vehicleType
                let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMakeYear/make/\(encodedMake)/modelyear/\(year)/vehicletype/\(encodedType)?format=json")!
                let response: NHTSAModelResponse = try await fetchJSON(url: url)
                for model in response.Results {
                    if !model.Model_Name.isEmpty {
                        merged.insert(model.Model_Name)
                    }
                }
            }

            let models = Array(merged)
                .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            await MainActor.run {
                liveModelsForSelection = models
                cachedLiveModelsByKey[cacheKey] = models
                isLoadingLiveModels = false
                if models.isEmpty {
                    liveMakeModelError = "No models found for \(make) \(year)."
                }
            }
        } catch {
            await MainActor.run {
                liveModelsForSelection = []
                isLoadingLiveModels = false
                liveMakeModelError = "Could not load models for \(make) \(year)."
            }
        }
    }

    func makeLiveVehicle(year: Int, make: String, model: String) -> VehicleSpec {
        VehicleSpec(
            id: "\(year)|\(make)|\(model)|Base|Unspecified",
            year: year,
            make: make,
            model: model,
            trim: "Base",
            engine: "Unspecified"
        )
    }

    private func fetchVehiclesFromNHTSA(query: String) async throws -> [VehicleSpec] {
        let tokens = query
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
        guard !tokens.isEmpty else { return [] }

        let parsedYear = tokens.first.flatMap { Int($0) }
        let remainder = parsedYear == nil ? tokens : Array(tokens.dropFirst())
        guard let makeToken = remainder.first else { return [] }
        let modelHint = remainder.dropFirst().joined(separator: " ").lowercased()
        let make = makeToken.lowercased()

        let modelNames: [String]
        if let year = parsedYear {
            let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMakeYear/make/\(make)/modelyear/\(year)?format=json")!
            let response: NHTSAModelResponse = try await fetchJSON(url: url)
            modelNames = response.Results.map(\.Model_Name)
        } else {
            let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMake/\(make)?format=json")!
            let response: NHTSAModelResponse = try await fetchJSON(url: url)
            modelNames = response.Results.map(\.Model_Name)
        }

        let year = parsedYear ?? Calendar.current.component(.year, from: Date())
        let filtered = modelNames
            .filter { modelHint.isEmpty || $0.lowercased().contains(modelHint) }
            .prefix(50)

        return filtered.map { modelName in
            VehicleSpec(
                id: "\(year)|\(make.capitalized)|\(modelName)|Base|Unspecified",
                year: year,
                make: make.capitalized,
                model: modelName,
                trim: "Base",
                engine: "Unspecified"
            )
        }
    }

    private func fetchJSON<T: Decodable>(url: URL) async throws -> T {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private struct NHTSAModelResponse: Decodable {
        struct NHTSAModel: Decodable {
            let Model_Name: String
        }
        let Results: [NHTSAModel]
    }

    private struct NHTSAMakeResponse: Decodable {
        struct NHTSAMake: Decodable {
            let Make_Name: String?
            let MakeName: String?

            var value: String? { MakeName ?? Make_Name }
        }
        let Results: [NHTSAMake]
    }

    // MARK: Garage

    func saveToGarage(_ vehicle: VehicleSpec) {
        garage.add(vehicle)
        garage.persist()
        reindexGarageForSpotlight()
    }

    func removeFromGarage(_ vehicle: VehicleSpec) {
        garage.remove(vehicle)
        garage.persist()
        if selectedVehicle?.id == vehicle.id {
            selectedVehicle = nil
        }
        reindexGarageForSpotlight()
    }

    func removeFromGarage(at offsets: IndexSet) {
        let removed = offsets.map { garage.vehicles[$0] }
        garage.remove(at: offsets)
        garage.persist()
        if let selected = selectedVehicle, removed.contains(where: { $0.id == selected.id }) {
            selectedVehicle = nil
        }
        reindexGarageForSpotlight()
    }

    func updateGarageVehicle(_ original: VehicleSpec, with updated: VehicleSpec) {
        garage.update(original, with: updated)
        garage.persist()
        if selectedVehicle?.id == original.id {
            selectedVehicle = updated
        }
        reindexGarageForSpotlight()
    }

    /// Publishes the garage to Spotlight so a vehicle is findable from system
    /// search, and so `LookupFilterIntent` can be offered against it there.
    /// Fire-and-forget: a failed index is a missing search result, not a failed
    /// save, so it must never surface as an error over the garage edit.
    func reindexGarageForSpotlight() {
        let entities = garage.vehicles.map(VehicleEntity.init)
        Task {
            try? await CSSearchableIndex.default().indexAppEntities(entities)
        }
    }

    // MARK: Recents

    func recordLookup(vehicle: VehicleSpec, category: FilterCategory, resultCount: Int) {
        let record = LookupRecord(
            id: UUID(),
            timestamp: Date(),
            vehicle: vehicle,
            category: category,
            resultCount: resultCount
        )
        recentLookups.removeAll { $0.vehicle.id == vehicle.id && $0.category == category }
        recentLookups.insert(record, at: 0)
        if recentLookups.count > 25 { recentLookups = Array(recentLookups.prefix(25)) }
    }

    func removeRecent(_ record: LookupRecord) {
        recentLookups.removeAll { $0.id == record.id }
    }

    func removeRecents(at offsets: IndexSet) {
        recentLookups.remove(atOffsets: offsets)
    }

    func clearRecents() {
        recentLookups.removeAll()
    }

    /// Replaces the vehicle on a recent lookup (e.g. correcting trim/engine).
    func updateRecentVehicle(_ record: LookupRecord, with vehicle: VehicleSpec) {
        guard let index = recentLookups.firstIndex(where: { $0.id == record.id }) else { return }
        let existing = recentLookups[index]
        recentLookups[index] = LookupRecord(
            id: existing.id,
            timestamp: Date(),
            vehicle: vehicle,
            category: existing.category,
            resultCount: existing.resultCount
        )
    }

    // MARK: VIN decode

    func decodeVIN(_ vin: String) async -> VehicleSpec? {
        await decodeVINDetailed(vin)?.vehicle
    }

    private func normalizeVIN(_ vin: String) -> String {
        vin.uppercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
    }

    private func decodeVINDemoPrefix(_ vin: String) -> VehicleSpec? {
        if vin.hasPrefix("1HGCM") {
            return catalog.vehicles.first(where: { $0.make == "Honda" && $0.model == "Accord" })
        }
        if vin.hasPrefix("5YJ3E") {
            return catalog.vehicles.first(where: { $0.make == "Tesla" && $0.model == "Model 3" })
        }
        if vin.hasPrefix("1FTFW") {
            return catalog.vehicles.first(where: { $0.make == "Ford" && $0.model == "F-150" })
        }
        return nil
    }

    /// Decodes a VIN via NHTSA vPIC and returns the resolved vehicle plus a
    /// labeled breakdown of the trim/engine attributes worth surfacing. Field
    /// labels come from the vPIC data dictionary (GetVehicleVariableList).
    func decodeVINDetailed(_ vin: String) async -> VINDecodeResult? {
        let normalized = normalizeVIN(vin)
        guard normalized.count >= 11 else { return nil }

        guard
            let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinExtended/\(normalized)?format=json"),
            let response: NHTSAVinExtendedResponse = try? await fetchJSON(url: url)
        else {
            return decodeVINDemoPrefix(normalized).map { VINDecodeResult(vehicle: $0, attributes: []) }
        }

        // Index non-empty decoded values by both variable name and id.
        var valueByName: [String: String] = [:]
        var valueByID: [Int: String] = [:]
        for row in response.Results {
            let value = (row.Value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, value != "0",
                  value.caseInsensitiveCompare("Not Applicable") != .orderedSame else { continue }
            valueByName[row.Variable] = value
            valueByID[row.VariableId] = value
        }

        let rawMake = valueByName["Make"] ?? ""
        let rawModel = valueByName["Model"] ?? ""
        guard !rawMake.isEmpty || !rawModel.isEmpty else {
            return decodeVINDemoPrefix(normalized).map { VINDecodeResult(vehicle: $0, attributes: []) }
        }

        let make = rawMake.isEmpty ? "Unknown" : rawMake.capitalized
        let model = rawModel.isEmpty ? "Unknown" : rawModel.capitalized
        let year = valueByName["Model Year"].flatMap { Int($0) } ?? Calendar.current.component(.year, from: Date())
        let trim = valueByName["Trim"] ?? valueByName["Series"] ?? "Base"
        let engine = formatEngine(
            displacementL: valueByName["Displacement (L)"],
            cylinders: valueByName["Engine Number of Cylinders"],
            configuration: valueByName["Engine Configuration"],
            engineModel: valueByName["Engine Model"]
        ) ?? "Unspecified"

        let vehicle = VehicleSpec(
            id: "\(year)|\(make)|\(model)|\(trim)|\(engine)",
            year: year,
            make: make,
            model: model,
            trim: trim,
            engine: engine
        )

        let attributes = await decodedAttributes(valueByID: valueByID)
        return VINDecodeResult(vehicle: vehicle, attributes: attributes)
    }

    /// Builds the labeled attribute rows for display. The vPIC data dictionary
    /// supplies canonical labels; `surfacedVariableNames` curates which fields
    /// (and in what order) are shown.
    private func decodedAttributes(valueByID: [Int: String]) async -> [VINAttribute] {
        let dictionary = await vehicleVariableNames()
        guard !dictionary.isEmpty else { return [] }

        var idByName: [String: Int] = [:]
        for (id, name) in dictionary { idByName[name] = id }

        var attributes: [VINAttribute] = []
        for name in Self.surfacedVariableNames {
            guard let id = idByName[name], let value = valueByID[id] else { continue }
            var display = value
            // NHTSA reports displacement with excessive precision (e.g. 2.998832712).
            if name == "Displacement (L)", let liters = Double(value) {
                display = String(format: "%.1f", liters)
            }
            attributes.append(VINAttribute(id: id, label: name, value: display))
        }
        return attributes
    }

    /// Fetches and caches the vPIC data dictionary (variable id -> canonical name).
    func vehicleVariableNames() async -> [Int: String] {
        if !cachedVehicleVariableNames.isEmpty { return cachedVehicleVariableNames }
        guard
            let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetVehicleVariableList?format=json"),
            let response: NHTSAVariableListResponse = try? await fetchJSON(url: url)
        else {
            return [:]
        }
        var mapping: [Int: String] = [:]
        for variable in response.Results {
            mapping[variable.ID] = variable.Name
        }
        cachedVehicleVariableNames = mapping
        return mapping
    }

    /// Trim/engine attributes surfaced after a VIN decode, in display order.
    private static let surfacedVariableNames: [String] = [
        "Trim",
        "Series",
        "Body Class",
        "Doors",
        "Drive Type",
        "Displacement (L)",
        "Engine Number of Cylinders",
        "Engine Configuration",
        "Engine Model",
        "Fuel Type - Primary",
        "Other Engine Info"
    ]

    private func formatEngine(displacementL: String?, cylinders: String?, configuration: String?, engineModel: String?) -> String? {
        var parts: [String] = []

        if let raw = displacementL, let liters = Double(raw) {
            parts.append(String(format: "%.1fL", liters))
        }

        let cyl = cylinders?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if let config = configuration?.uppercased(), !cyl.isEmpty {
            let prefix = config.contains("V") ? "V" : (config.contains("INLINE") || config.contains("IN-LINE") ? "I" : "")
            parts.append(prefix.isEmpty ? "\(cyl)-cyl" : "\(prefix)\(cyl)")
        } else if !cyl.isEmpty {
            parts.append("\(cyl)-cyl")
        }

        if let model = engineModel?.trimmingCharacters(in: .whitespacesAndNewlines), !model.isEmpty {
            parts.append("(\(model))")
        }

        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }
}

/// The resolved vehicle plus the labeled trim/engine attributes from a VIN decode.
struct VINDecodeResult {
    let vehicle: VehicleSpec
    let attributes: [VINAttribute]
}

/// A single labeled attribute (e.g. "Trim" = "EX-V6") surfaced after decoding.
struct VINAttribute: Identifiable, Hashable {
    let id: Int
    let label: String
    let value: String
}

private struct NHTSAVinExtendedResponse: Decodable {
    struct Row: Decodable {
        let Variable: String
        let VariableId: Int
        let Value: String?
    }
    let Results: [Row]
}

private struct NHTSAVariableListResponse: Decodable {
    struct Variable: Decodable {
        let ID: Int
        let Name: String
    }
    let Results: [Variable]
}
