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

        // Curated real-world engines for the make/model, with "Unspecified" kept
        // as a final option for buyers who aren't sure which engine they have.
        // Checked before the seeded demo rows below: `PartsCatalog.sample()` holds
        // four placeholder vehicles with a single engine each, and letting those
        // win meant a 2018 F-150 offered only "3.5 EcoBoost" instead of its five
        // real engines — which also blocked any engine-aware filter match.
        if let curated = EngineCatalog.engines(make: make, model: model, year: year), !curated.isEmpty {
            return curated + ["Unspecified"]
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

    /// Trim options for the picker: demo-catalog trims first (when present), then
    /// the curated real-world trim lineup for this make/model. Returns an empty
    /// array only when we have nothing — the caller then shows a generic list.
    /// Curated trims keep their authored order (e.g. LX → Sport → Touring).
    func trimOptions(year: Int, make: String, model: String) -> [String] {
        let catalogTrims = availableTrims(year: year, make: make, model: model)
        if !catalogTrims.isEmpty { return catalogTrims }
        return TrimCatalog.trims(make: make, model: model, year: year) ?? []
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
    /// Memoized because `VehiclePickerView` reaches for this three times per body
    /// evaluation (`baseModels`, then `submodels` twice) and re-evaluates on every
    /// selection change, while the underlying model list only changes when the
    /// year or make does.
    @ObservationIgnored
    private var groupedModelsCache: (key: [String], value: [(base: String, submodels: [String])])?

    func groupedModels(_ models: [String]) -> [(base: String, submodels: [String])] {
        if let cache = groupedModelsCache, cache.key == models { return cache.value }
        let grouped = Self.computeGroupedModels(models)
        groupedModelsCache = (models, grouped)
        return grouped
    }

    private static func computeGroupedModels(_ models: [String]) -> [(base: String, submodels: [String])] {
        let unique = Set(models)
        let sorted = unique
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

        // The longest other entry that is a space-delimited prefix of `name`.
        // Walking this name's own prefixes (longest first) against a set is
        // O(words); comparing against every other entry was O(models), which on a
        // 200-model make cost milliseconds on every keystroke.
        func parentBase(of name: String) -> String? {
            let words = name.split(separator: " ")
            guard words.count > 1 else { return nil }
            for cut in stride(from: words.count - 1, through: 1, by: -1) {
                let candidate = words[0..<cut].joined(separator: " ")
                if candidate != name, unique.contains(candidate) { return candidate }
            }
            return nil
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
        // Electric powertrains have no oil, fuel, engine-air, or transmission filter.
        if category.requiresCombustionDrivetrain, !isOilFilterApplicable(for: vehicle) {
            return [electricNotApplicable(for: vehicle, category: category)]
        }

        let brands = recommendedBrands(for: category)
        let mileageSuffix = mileageQuerySuffix(for: vehicle)
        let oemNumber = knownOEMNumber(for: vehicle, category: category)
        let profile = serviceProfile(for: vehicle)
        let isHighMileage = profile.currentMileage > 75_000

        var results: [FilterRecommendation] = []
        // When the right filter depends on an engine we weren't told, ask for it
        // instead of silently picking one of the candidates.
        if let advisory = engineDisambiguation(for: vehicle, category: category) {
            results.append(advisory)
        }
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
                query: query, category: category, brand: brand, vehicle: vehicle,
                partNumber: match.model, oemReference: match.oemReference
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
        return rankedResults(results)
    }

    /// Orders results so the screen answers the question immediately: brands the
    /// catalog could actually resolve come first (OEM leads, since every other
    /// number is cross-referenced from it, then by descending confidence), and
    /// brands with no number sink to the bottom where the UI collapses them into
    /// a single "other brands" section instead of a wall of dead cards.
    private func rankedResults(_ results: [FilterRecommendation]) -> [FilterRecommendation] {
        func rank(_ recommendation: FilterRecommendation) -> Int {
            if recommendation.isAdvisory { return -1 }
            guard recommendation.filterModel != nil else { return 100 }
            if recommendation.brand == "OEM" { return 0 }
            switch recommendation.confidence {
            case .exact: return 1
            case .likely: return 2
            case .verify: return 3
            }
        }
        // Sort on (rank, original index) so brands within a tier keep the
        // curated order from `recommendedBrands` — Swift's sort isn't stable.
        return results.enumerated()
            .sorted { lhs, rhs in
                let lhsRank = rank(lhs.element)
                let rhsRank = rank(rhs.element)
                return lhsRank == rhsRank ? lhs.offset < rhs.offset : lhsRank < rhsRank
            }
            .map(\.element)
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

        // 1a. Engine-aware verified oil-filter interchange (Toyota/Lexus, Honda/
        //     Acura, Ford/Lincoln platforms). Matched by engine so a 2.5L I4 and a
        //     3.5L V6 of the same model get their correct, different filters.
        if category == .oilFilter,
           let group = CrossReferenceCatalog.oilFitment(
               make: vehicle.make, model: vehicle.model, engine: vehicle.engine, year: vehicle.year
           ),
           let part = CrossReferenceCatalog.part(in: group, brand: brand) {
            return ResolvedModel(
                model: part,
                oemReference: CrossReferenceCatalog.part(in: group, brand: "OEM") ?? oemNumber,
                confidence: .likely,
                note: "Verified interchange for the \(group.application). Confirm your exact engine and gasket diameter before installing."
            )
        }

        // 1a-bis. The engine wasn't specified, but every engine this year/make/
        //         model is known to offer takes the same filter — a 2019 Camry's
        //         2.5L and 3.5L V6 share one cartridge. That is not a guess, so
        //         answer it instead of deferring to the brand finder.
        if category == .oilFilter,
           let unambiguous = unambiguousOilGroup(for: vehicle),
           let part = CrossReferenceCatalog.part(in: unambiguous.group, brand: brand) {
            return ResolvedModel(
                model: part,
                oemReference: CrossReferenceCatalog.part(in: unambiguous.group, brand: "OEM") ?? oemNumber,
                confidence: .likely,
                note: "Covers these engines for this model: \(unambiguous.engines.joined(separator: ", ")). Confirm your engine and gasket diameter before installing."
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
        if category == .oilFilter,
           let unambiguous = unambiguousOilGroup(for: vehicle),
           let oem = CrossReferenceCatalog.part(in: unambiguous.group, brand: "OEM") {
            return oem
        }

        if let engineSpecific = engineSpecificOEMNumber(for: vehicle, category: category) {
            return engineSpecific
        }
        }
        if let oem = VehiclePartCatalog.entry(
            make: vehicle.make, model: vehicle.model, year: vehicle.year, category: category
        )?.oem {
            return oem
        }
        return nil
    }

    /// True when the engine field was left at the picker's default, so any
    /// engine-keyed interchange match would be a guess.
    private func isEngineUnknown(_ engine: String) -> Bool {
        let normalized = engine.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return normalized.isEmpty || normalized == "unspecified"
    }

    private func isEngineUnknown(_ vehicle: VehicleSpec) -> Bool {
        isEngineUnknown(vehicle.engine)
    }

    /// When the engine is unknown, the engines this year/make/model is known to
    /// offer may nonetheless all take the same filter. Returns that group plus
    /// the engines it covers, or nil when they disagree (genuinely ambiguous) or
    /// when there is nothing to go on.
    private func unambiguousOilGroup(for vehicle: VehicleSpec) -> (group: PartCrossReference, engines: [String])? {
        guard isEngineUnknown(vehicle) else { return nil }
        let engines = engineOptions(year: vehicle.year, make: vehicle.make, model: vehicle.model)
            .filter { !isEngineUnknown($0) }
        guard engines.count > 1 else { return nil }

        var matched: PartCrossReference?
        var covered: [String] = []
        for engine in engines {
            guard let group = CrossReferenceCatalog.oilFitment(
                make: vehicle.make, model: vehicle.model, engine: engine, year: vehicle.year
            ) else { continue }
            // Any disagreement means the engine genuinely decides the part.
            if let matched, matched.id != group.id { return nil }
            matched = group
            covered.append(engine)
        }
        guard let matched, covered.count > 1 else { return nil }
        return (matched, covered)
    }

    /// A 2019 Camry takes a cartridge or a spin-on depending on which engine it
    /// has — physically different filters. When the engine is unknown, naming the
    /// choice is far more useful (and honest) than picking one and calling it
    /// exact.
    ///
    /// Candidates come from this exact year/make/model's own engine list rather
    /// than from the interchange groups directly: groups are keyed by engine
    /// family and ignore the model, so a Camry would otherwise be offered the
    /// BMW B58/B48 groups (which legitimately include Toyota, for the GR Supra).
    private func engineDisambiguation(for vehicle: VehicleSpec, category: FilterCategory) -> FilterRecommendation? {
        guard category == .oilFilter, isEngineUnknown(vehicle) else { return nil }

        let engines = engineOptions(year: vehicle.year, make: vehicle.make, model: vehicle.model)
            .filter { !isEngineUnknown($0) }
        guard engines.count > 1 else { return nil }

        // Group the engines by the filter they resolve to. If they all take the
        // same part there is nothing to disambiguate — answer normally instead.
        var enginesByPart: [String: [String]] = [:]
        var partOrder: [String] = []
        var applicationForPart: [String: String] = [:]
        for engine in engines {
            guard let group = CrossReferenceCatalog.oilFitment(
                make: vehicle.make, model: vehicle.model, engine: engine, year: vehicle.year
            ) else { continue }
            let part = CrossReferenceCatalog.part(in: group, brand: "OEM") ?? group.application
            if enginesByPart[part] == nil {
                partOrder.append(part)
                applicationForPart[part] = group.application
            }
            enginesByPart[part, default: []].append(engine)
        }
        guard partOrder.count > 1 else { return nil }

        let options = partOrder.map { part -> String in
            "• \(enginesByPart[part, default: []].joined(separator: ", ")) — OEM \(part)"
        }
        let intro = String.localized(
            "results.engine.needed.body",
            defaultValue: "This vehicle takes a different oil filter depending on its engine. Set the engine on the vehicle to get the exact part:"
        )
        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|engine-needed",
            brand: String.localized("results.engine.needed.title", defaultValue: "Which engine?"),
            filterModel: nil,
            oemReference: nil,
            confidence: .verify,
            note: intro + "\n\n" + options.joined(separator: "\n"),
            merchants: [],
            isAdvisory: true
        )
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
            return ["OEM", "Mobil 1", "Purolator", "FRAM", "WIX", "STP", "Premium Guard", "K&N", "ACDelco", "AMSOIL", "NAPA", "Pennzoil"]
        case .engineAirFilter:
            return ["OEM", "FRAM", "WIX", "Purolator", "STP", "Premium Guard", "K&N", "Baldwin", "Luber-finer"]
        case .cabinAirFilter:
            return ["OEM", "EcoGard", "FRAM", "Bosch", "Purolator", "WIX", "STP", "Premium Guard", "Interfil"]
        case .fuelFilter:
            return ["OEM", "WIX", "FRAM", "Bosch", "ACDelco", "Baldwin", "NAPA", "Luber-finer"]
        case .transmissionFilter:
            return ["OEM", "WIX", "FRAM", "ACDelco", "Beck/Arnley"]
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

    /// Make/model-keyed OEM numbers. Deliberately OEM-only; engine-sensitive
    /// applications are resolved before this fallback.
    private var knownModelMap: [String: String] {
        [
            "toyota|camry|oilFilter|oem": "90915-YZZF2",
            "honda|accord|oilFilter|oem": "15400-PLM-A02",
            "ford|f-150|oilFilter|oem": "FL-500S"
        ]
    }

    private var oemCrossReferenceMap: [String: [String: String]] {
        [
            // Toyota / Lexus 1.8–2.5L spin-on.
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
                "mobil": "M1-212A",
                "wix": "57502",
                "fram": "PH10575",
                "purolator": "L22500"
            ]
        ]
    ]

    /// The phrase a retailer search should actually run for one result card: the
    /// exact part number plus the filter type when the catalog resolved one,
    /// otherwise the vehicle plus the filter type. Returns nil only when there is
    /// neither — the caller then falls back to a generic destination.
    private func partSearchQuery(partNumber: String?, category: FilterCategory, vehicle: VehicleSpec?) -> String? {
        // Wiper "part numbers" are blade lengths (26" / 18"), not SKUs, so they
        // search terribly on their own — fall through to the vehicle query.
        if category != .wiperBlades,
           let raw = partNumber?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty {
            let sku = ExternalLinks.primaryPartNumber(raw)
            if !sku.isEmpty { return "\(sku) \(category.searchTerm)" }
        }
        guard let vehicle else { return nil }
        return "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(category.searchTerm)"
    }

    /// The Amazon destination for one result card, in descending order of
    /// usefulness: the curated product page for that exact part, a tagged search
    /// for the part number, then a tagged search for the vehicle and filter type.
    /// The generic referral page is no longer reachable from a result — a button
    /// that reads "Buy PH6607" has to land on PH6607.
    private func amazonBuyURL(partNumber: String?, category: FilterCategory, vehicle: VehicleSpec?) -> URL {
        if let direct = ExternalLinks.amazonProductLink(forPartNumber: partNumber) {
            return direct
        }
        guard let query = partSearchQuery(partNumber: partNumber, category: category, vehicle: vehicle) else {
            return ExternalLinks.amazonReferralBase
        }
        return ExternalLinks.amazonSearch(query)
    }

    /// The eBay equivalent: a campaign-tagged eBay search for the same phrase.
    /// There are no curated eBay product pages, so this is the only rung.
    private func ebayBuyURL(partNumber: String?, category: FilterCategory, vehicle: VehicleSpec?) -> URL {
        guard let query = partSearchQuery(partNumber: partNumber, category: category, vehicle: vehicle) else {
            return ExternalLinks.ebayCoupon
        }
        return ExternalLinks.ebaySearch(query)
    }

    private func merchantLinksForRecommendation(query: String, category: FilterCategory, brand: String, vehicle: VehicleSpec? = nil, partNumber: String? = nil, oemReference: String? = nil) -> [MerchantOffer] {
        var links: [MerchantOffer] = []

        if category == .tires {
            return tireMerchantLinks(query: query, brand: brand, vehicle: vehicle)
        }

        if category == .oilFilter,
           let oem = oemReference?.trimmingCharacters(in: .whitespaces),
           !oem.isEmpty {
            links.append(
                MerchantOffer(
                    id: "crossref-all",
                    merchant: "All Cross-References",
                    subtitle: "Every brand for OEM \(oem)",
                    url: ExternalLinks.oilFilterCrossReferenceSearch(model: oem),
                    isAffiliate: false
                )
            )
        }
                )
            )
        }

        // Official brand finder (when the brand publishes one). Applies to any
        // category the brand is recommended for — e.g. K&N covers oil and engine
        // air, Rain-X/Bosch cover wiper blades.
        if let finder = brandFinderOffer(brand: brand, vehicle: vehicle, category: category) {
            links.append(finder)
        }

        // Curated product page when we have one, else a tagged search for the
        // exact part — never the generic landing page.
        let amazonURL = amazonBuyURL(partNumber: partNumber, category: category, vehicle: vehicle)

        links += [
            MerchantOffer(
                id: "amazon-affiliate",
                merchant: "Amazon",
                subtitle: "Affiliate",
                url: amazonURL,
                isAffiliate: true
            ),
            MerchantOffer(
                id: "ebay",
                merchant: "eBay",
                subtitle: "Affiliate",
                url: ebayBuyURL(partNumber: partNumber, category: category, vehicle: vehicle),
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
                id: "oreilly",
                merchant: "O'Reilly Auto",
                subtitle: "Buy Link",
                url: ExternalLinks.sourceSearch(domain: "oreillyauto.com", query: query),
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
                    subtitle: "Filter catalog",
                    url: ExternalLinks.ecogardCatalog,
                    isAffiliate: false
                ),
                at: 2
            )
        }

        if category == .wiperBlades {
            links.insert(
                MerchantOffer(
                    id: "findmywipers",
                    merchant: "FindMyWipers",
                    subtitle: "Blade size lookup",
                    url: ExternalLinks.findMyWipers,
                    isAffiliate: false
                ),
                at: 1
            )
        }

        return links
    }

    /// The official manufacturer finder for a brand, if it publishes one. Returns
    /// nil for brands without a dedicated finder (the buy links still apply).
    private func brandFinderOffer(brand: String, vehicle: VehicleSpec?, category: FilterCategory) -> MerchantOffer? {
        let b = brand.lowercased()

        // Wiper blades use their own brand finders (size-based, not part-number).
        if category == .wiperBlades {
            if b.contains("rain") {
                return MerchantOffer(id: "rainx-finder", merchant: "Rain-X Size Finder", subtitle: "Find your blade sizes", url: ExternalLinks.rainXBladeFinder, isAffiliate: false)
            }
            if b.contains("bosch") {
                return MerchantOffer(id: "bosch-wiper", merchant: "Bosch Wipers", subtitle: "Official wiper catalog", url: ExternalLinks.boschWiperBlades, isAffiliate: false)
            }
            if b.contains("michelin") {
                return MerchantOffer(id: "michelin-wiper", merchant: "Michelin Wipers", subtitle: "Find your blade", url: ExternalLinks.michelinWiperFinder, isAffiliate: false)
            }
            return nil
        }

        if b.contains("oem"), let v = vehicle, let url = ExternalLinks.oemPartsFinder(make: v.make) {
            return MerchantOffer(id: "oem-parts", merchant: "Genuine \(v.make) Parts", subtitle: "Official OEM parts store", url: url, isAffiliate: false)
        }
        if b.contains("mobil") {
            let url = vehicle.flatMap(mobilRecommendationURL(for:)) ?? ExternalLinks.mobilOilFinder
            return MerchantOffer(id: "mobil-oem-finder", merchant: "Mobil 1 Finder", subtitle: "Official oil filter lookup", url: url, isAffiliate: false)
        }
        if b.contains("purolator") {
            return MerchantOffer(id: "purolator-finder", merchant: "Purolator Finder", subtitle: "Official part finder", url: ExternalLinks.purolatorFinder, isAffiliate: false)
        }
        if b.contains("fram") {
            return MerchantOffer(id: "fram-finder", merchant: "FRAM Finder", subtitle: "Official parts search", url: ExternalLinks.framFinder, isAffiliate: false)
        }
        if b.contains("wix") {
            return MerchantOffer(id: "wix-finder", merchant: "WIX Finder", subtitle: "Official filter finder", url: ExternalLinks.wixFinder, isAffiliate: false)
        }
        if b.contains("k&n") || b.contains("k and n") {
            return MerchantOffer(id: "kn-finder", merchant: "K&N Finder", subtitle: "Search by manufacturer", url: ExternalLinks.knFilterFinder, isAffiliate: false)
        }
        if b.contains("amsoil") {
            return MerchantOffer(id: "amsoil-finder", merchant: "AMSOIL Cross-Ref", subtitle: "Master filter cross-reference", url: ExternalLinks.amsoilFilterCrossRef, isAffiliate: false)
        }
        if b.contains("napa") {
            return MerchantOffer(id: "napa-finder", merchant: "NAPA Finder", subtitle: "Official filter lookup", url: ExternalLinks.napaFilterFinder, isAffiliate: false)
        }
        if b.contains("baldwin") {
            return MerchantOffer(id: "baldwin-finder", merchant: "Baldwin Finder", subtitle: "Official filter finder", url: ExternalLinks.baldwinFilterFinder, isAffiliate: false)
        }
        if b.contains("pennzoil") {
            return MerchantOffer(id: "pennzoil-finder", merchant: "Pennzoil Selector", subtitle: "Official filter selector", url: ExternalLinks.pennzoilFilterSelector, isAffiliate: false)
        }
        if b.contains("interfil") {
            return MerchantOffer(id: "interfil-finder", merchant: "Interfil Catalog", subtitle: "Product catalog lookup", url: ExternalLinks.interfilCatalog, isAffiliate: false)
        }
        if b.contains("luber") {
            return MerchantOffer(id: "luberfiner-finder", merchant: "Luber-finer", subtitle: "Heavy-duty filter catalog", url: ExternalLinks.luberFinerFilters, isAffiliate: false)
        }
        if b.contains("acdelco") || b.contains("ac delco") {
            return MerchantOffer(id: "acdelco-finder", merchant: "GM / ACDelco Parts", subtitle: "Genuine ACDelco filters", url: ExternalLinks.gmGenuineParts, isAffiliate: false)
        }
        return nil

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
                url: ExternalLinks.amazonSearch(query),
                isAffiliate: true
            ),
            MerchantOffer(
                id: "ebay",
                merchant: "eBay",
                subtitle: "Deals and listings for this vehicle",
                url: ExternalLinks.ebaySearch(query),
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
                url: ExternalLinks.amazonSearch(
                    "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(FilterCategory.cabinAirFilter.searchTerm)"
                )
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
