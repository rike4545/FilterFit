import SwiftUI
import Observation

@MainActor
@Observable
final class AppModel {
    /// Where this model reads and writes its stored state.
    ///
    /// Injectable because the test target already assumed it was: three test
    /// files construct `AppModel(defaults:)`, which did not exist, so the
    /// whole target failed to compile and none of its tests could run.
    private let defaults: UserDefaults

    /// The session used for NHTSA requests. Injectable so tests can simulate
    /// an offline device without touching the network.
    private let session: URLSession

    init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
        self.defaults = defaults
        self.session = session
        self.garage = GarageStore.load(from: defaults)
        self.recentLookups = SearchHistory.load(from: defaults)
        self.savedParts = SavedPartRules.load(from: defaults)
    }

    // State
    var garage: GarageStore
    /// Recent and saved searches. Written to the device on every change.
    var recentLookups: [LookupRecord] = [] {
        didSet { SearchHistory.save(recentLookups, to: defaults) }
    }
    var selectedVehicle: VehicleSpec? = nil
    /// The distance unit shown and typed across the app. Change it with `setDistanceUnit(_:)`.
    var distanceUnit: DistanceUnit = DistanceUnit.current
    var shouldAutoOpenOilResults = false
    var liveVehicleMatches: [VehicleSpec] = []
    var isLoadingLiveVehicles = false
    var liveVehicleError: String?
    var liveMakes: [String] = []
    var liveModelsForSelection: [String] = []
    var isLoadingLiveMakes = false
    var isLoadingLiveModels = false
    var liveMakeModelError: String?
    private var serviceProfiles: [String: VehicleServiceProfile] = AppModel.loadCodable("service_profiles_v1")
    private var cachedLiveMakes: [String] = []
    private var cachedLiveModelsByKey: [String: [String]] = [:]
    private var cachedVehicleVariableNames: [Int: String] = [:]

    // Preferences, saved parts, deals, and service log
    var favoriteBrands: Set<String> = []
    var hiddenBrands: Set<String> = []
    var preferredRetailers: Set<String> = []
    /// Parts saved from Results. Written to the device on every change.
    var savedParts: [SavedPart] = [] {
        didSet { SavedPartRules.save(savedParts, to: defaults) }
    }
    var fitmentFeedback: [FitmentRecord] = []
    var savedDeals: [DealRecord] = []
    var serviceLog: [String: [ServiceLogRecord]] = AppModel.loadCodable("service_log_v1")

    // MARK: Vehicle pickers

    func engineOptions(year: Int, make: String, model: String) -> [String] {
        let mapped = mappedEngineOptions(year: year, make: make, model: model)
        if !mapped.isEmpty {
            return mapped
        }

        // Curated real-world engines for the make/model, with "Unspecified" kept
        // as a final option for buyers who aren't sure which engine they have.
        if let curated = EngineCatalog.engines(make: make, model: model, year: year), !curated.isEmpty {
            return curated + ["Unspecified"]
        }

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

    /// Trim options for the picker: the curated real-world trim lineup for this
    /// make/model/year. Returns an empty array only when we have nothing — the
    /// caller then shows a generic list. Curated trims keep their authored order
    /// (e.g. LX → Sport → Touring).
    func trimOptions(year: Int, make: String, model: String) -> [String] {
        TrimCatalog.trims(make: make, model: model, year: year) ?? []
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

        // Motorcycles and ATVs leave before the brand catalogs run. Every
        // brand below this point is an automotive one — Purolator, STP, WIX
        // and PremiumGuard resolve through car catalogs keyed by car
        // applications — so letting a Rebel 500 through would produce a page
        // of confident-looking card numbers for parts that do not fit it.
        // Offering nothing but the right catalogs is the honest answer.
        if vehicle.type.isPowersports {
            return [powersportsGuidance(for: vehicle, category: category)]
        }

        let brands = recommendedBrands(for: category, vehicle: vehicle)

        // The first-generation GM 1.4L turbo (Trax, Encore, Sonic, early Cruze)
        // takes one of two cartridges depending on its oil filter housing, and
        // GM says the VIN can't tell which. Show both, keyed to the cap.
        if category == .oilFilter,
           GMTurboOilHousing.applies(
               make: vehicle.make, model: vehicle.model, engine: vehicle.engine, year: vehicle.year,
               offeredEngines: engineOptions(year: vehicle.year, make: vehicle.make, model: vehicle.model)
           ) {
            return rankedResults(gmTurboHousingResults(for: vehicle, brands: brands))
        }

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
            // Purolator is resolved through the tiered catalog (Classic / ONE / BOSS / 20K),
            // which returns its own FilterRecommendation entries with cross-references.
            if brand.lowercased().contains("purolator") {
                results.append(contentsOf: PurolatorPartResolver.recommendations(
                    for: vehicle,
                    category: category,
                    // An engine picked for an oil filter clears the vehicle-level number,
                    // so the engine's fitment group supplies it, as it does for WIX, STP
                    // and Premium Guard.
                    oemNumber: category == .oilFilter ? (oilFitmentOEM(for: vehicle) ?? oemNumber) : oemNumber,
                    isHighMileage: isHighMileage,
                    drivingPattern: profile.drivingPattern
                ))
                continue
            }

            // For oil filters, WIX, STP and Premium Guard list one card per
            // consumer line (WIX XP, STP Extended Life, Premium Guard Extended
            // and Ultimate Synthetic), each with its own number. Their resolvers
            // build those cards, so they skip the single-card path below. They
            // take their OEM number from the engine's fitment group
            // (`oilFitmentOEM`), because the vehicle-level `oemNumber` is nil once an
            // engine is picked. Using it alone dropped STP's number and WIX's
            // cross-reference list for a known engine.
            if category == .oilFilter {
                let brandKey = brand.lowercased()
                if brandKey == "wix" {
                    results.append(contentsOf: WIXPartResolver.recommendations(
                        for: vehicle,
                        category: category,
                        oemNumber: oilFitmentOEM(for: vehicle) ?? oemNumber,
                        knownWIXNumber: resolveModel(
                            for: vehicle, category: category, brand: brand, oemNumber: oemNumber
                        ).model,
                        isHighMileage: isHighMileage,
                        drivingPattern: profile.drivingPattern
                    ))
                    continue
                }
                if brandKey == "stp" {
                    results.append(contentsOf: STPPartResolver.recommendations(
                        for: vehicle,
                        category: category,
                        oemNumber: oilFitmentOEM(for: vehicle) ?? oemNumber,
                        isHighMileage: isHighMileage,
                        drivingPattern: profile.drivingPattern
                    ))
                    continue
                }
                if brandKey == "premium guard" {
                    results.append(contentsOf: PremiumGuardPartResolver.recommendations(
                        for: vehicle,
                        category: category,
                        oemNumber: oilFitmentOEM(for: vehicle) ?? oemNumber,
                        isHighMileage: isHighMileage,
                        drivingPattern: profile.drivingPattern
                    ))
                    continue
                }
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
                // Every other brand's number for the same application, so a
                // card (and the Shortcuts result built from it) can answer
                // "what else fits?" without another lookup.
                crossReferences: FilterInterchange.crossReferenceList(
                    excludingBrand: brand, oem: match.oemReference ?? oemNumber, category: category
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
                // A brand with blade numbers on file answers with its own. Every
                // other card shows GM's as the OEM reference, as filter cards do.
                return ResolvedModel(
                    model: wiper.display,
                    oemReference: (wiper.partNumbers[brand.lowercased()] ?? wiper.partNumbers["oem"])?.display,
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
        //    An engine picked for an oil filter clears the vehicle-level number, so
        //    the engine's fitment group supplies it.
        let fitmentOEM = oemNumber ?? (category == .oilFilter ? oilFitmentOEM(for: vehicle) : nil)
        if let fitmentOEM, let cross = oemCrossReferenceModel(forBrand: brand, oemModel: fitmentOEM) {
            return ResolvedModel(
                model: cross,
                oemReference: fitmentOEM,
                confidence: .likely,
                note: "Cross-referenced from OEM \(fitmentOEM). Verify on the \(brand) finder below."
            )
        }

        // 4b. The verified interchange for that OEM number: the curated groups first,
        //     then the ACC table for oil filters. STP, WIX, Premium Guard and Purolator
        //     have their own resolvers and never reach this step.
        if let fitmentOEM, let verified = FilterInterchange.partNumber(brand: brand, oem: fitmentOEM, category: category) {
            return ResolvedModel(
                model: verified,
                oemReference: fitmentOEM,
                confidence: .likely,
                note: "Cross-referenced from OEM \(fitmentOEM). Verify on the \(brand) finder below."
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

    /// The OEM number of this vehicle's engine-matched oil fitment group, or nil
    /// when no group matches the engine. The brand resolvers read FilterInterchange
    /// by OEM number, and `knownOEMNumber` is nil for a picked engine, so they
    /// take this number instead.
    private func oilFitmentOEM(for vehicle: VehicleSpec) -> String? {
        guard let group = CrossReferenceCatalog.oilFitment(
            make: vehicle.make, model: vehicle.model, engine: vehicle.engine, year: vehicle.year
        ) else { return nil }
        return CrossReferenceCatalog.part(in: group, brand: "OEM")
    }

    private func knownOEMNumber(for vehicle: VehicleSpec, category: FilterCategory) -> String? {
        if category == .oilFilter,
           let unambiguous = unambiguousOilGroup(for: vehicle),
           let oem = CrossReferenceCatalog.part(in: unambiguous.group, brand: "OEM") {
            return oem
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

    /// The housing question first, then one card per brand that names its
    /// number for each cap. No card carries a single part number, because
    /// either one could be wrong for this car.
    private func gmTurboHousingResults(for vehicle: VehicleSpec, brands: [String]) -> [FilterRecommendation] {
        let category = FilterCategory.oilFilter
        let housingLines = GMTurboOilHousing.housings.map { housing -> String in
            let parts = housing.parts.map { "\($0.brand) \($0.partNumber)" }.joined(separator: ", ")
            return "• \(housing.cap): \(parts)"
        }
        var body = """
        This 1.4L turbo was built with one of two oil filter housings, and they take \
        different cartridges that are not interchangeable. GM says the VIN can't \
        tell them apart, so look at the cap on the filter housing:
        """
        body += "\n\n" + housingLines.joined(separator: "\n")
        body += "\n\nWIX says its 57674 fits the black cap only. The Mobil 1 number comes from FRAM's cross-reference; confirm it on Mobil's finder."
        if GMTurboOilHousing.isBeyondBulletin(year: vehicle.year) {
            body += " GM's bulletin covers 2013–2020 models, so confirm a \(vehicle.year) on the official finder too."
        }

        let advisory = FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|gm-1.4t-housing",
            brand: "Check the oil filter cap",
            filterModel: nil,
            oemReference: nil,
            confidence: .verify,
            note: body,
            merchants: [
                MerchantOffer(id: "fram-finder", merchant: "FRAM Part Finder",
                              subtitle: "Official — confirm fitment", url: ExternalLinks.framFinder, isAffiliate: false),
                MerchantOffer(id: "purolator-finder", merchant: "Purolator Part Finder",
                              subtitle: "Official — confirm fitment", url: ExternalLinks.purolatorFinder, isAffiliate: false),
                MerchantOffer(id: "mobil-finder", merchant: "Mobil 1 Motor Oil Finder",
                              subtitle: "Official — confirm fitment", url: ExternalLinks.mobilOilFinder, isAffiliate: false)
            ],
            isAdvisory: true
        )

        let cards = brands.map { brand -> FilterRecommendation in
            let black = GMTurboOilHousing.part(in: GMTurboOilHousing.hengst, brand: brand)
            let brown = GMTurboOilHousing.part(in: GMTurboOilHousing.ufi, brand: brand)
            let note: String
            switch (black, brown) {
            case let (black?, brown?):
                note = "Black cap: \(black). Brown cap: \(brown). Check your cap before buying."
            case let (black?, nil):
                note = "Black cap: \(black). No \(brand) number on file for the brown cap; use the official finder."
            case let (nil, brown?):
                note = "Brown cap: \(brown). No \(brand) number on file for the black cap; use the official finder."
            case (nil, nil):
                note = "Depends on your oil filter cap. Use the \(brand) finder below with the cap color in hand."
            }
            let query = [String(vehicle.year), vehicle.make, vehicle.model, "1.4L turbo", category.searchTerm, brand]
                .joined(separator: " ")
            return FilterRecommendation(
                id: "\(vehicle.id)|\(category.rawValue)|\(brand.lowercased())",
                brand: brand,
                filterModel: nil,
                oemReference: nil,
                confidence: .verify,
                note: note,
                merchants: merchantLinksForRecommendation(
                    query: query, category: category, brand: brand, vehicle: vehicle
                )
            )
        }
        return [advisory] + cards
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

    private func recommendedBrands(for category: FilterCategory, vehicle: VehicleSpec) -> [String] {
        switch category {
        case .oilFilter:
            let brands = ["OEM", "Mobil 1", "Purolator", "FRAM", "WIX", "K&N", "ACDelco", "AMSOIL", "NAPA", "Pennzoil", "STP", "Premium Guard"]
            // Motorcraft is a Ford-family OE brand, not a universal aftermarket
            // brand. Show it only where its official catalog is relevant.
            let make = vehicle.make.lowercased()
            return ["ford", "lincoln", "mercury"].contains(make)
                ? brands + ["Motorcraft"]
                : brands
        case .engineAirFilter:
            return ["OEM", "FRAM", "WIX", "Purolator", "K&N", "Baldwin", "Luber-finer"]
        case .cabinAirFilter:
            // K&N sells vehicle-specific washable/reusable cabin filters.
            // Exact K&N numbers are deferred to its official finder unless a
            // published interchange is present in the curated cross-reference.
            return ["OEM", "K&N", "EcoGard", "FRAM", "Bosch", "Purolator", "Interfil"]
        case .fuelFilter:
            return ["OEM", "WIX", "FRAM", "Bosch", "ACDelco", "Baldwin", "NAPA", "Luber-finer"]
        case .transmissionFilter:
            return ["OEM", "WIX", "FRAM", "ACDelco", "Beck/Arnley"]
        case .wiperBlades:
            // A vehicle with blade numbers on file gets GM and ACDelco cards for them.
            let numbers = VehiclePartCatalog.entry(
                make: vehicle.make, model: vehicle.model, year: vehicle.year, category: .wiperBlades
            )?.wiper?.partNumbers ?? [:]
            var brands: [String] = []
            if numbers["oem"] != nil { brands.append("OEM") }
            if numbers["acdelco"] != nil { brands.append("ACDelco") }
            return brands + ["Bosch", "Rain-X", "Trico", "PIAA", "Michelin"]
        case .tires:
            return ["Michelin", "Goodyear", "Bridgestone", "Continental", "Cooper"]
        }
    }

    private func oemCrossReferenceModel(forBrand brand: String, oemModel: String) -> String? {
        let brandKey = brand.lowercased()
        let oemKey = oemModel.uppercased()
        let map = Self.oemCrossReferenceMap[oemKey] ?? [:]
        if brandKey.contains("mobil") { return map["mobil"] }
        if brandKey.contains("purolator") { return map["purolator"] }
        if brandKey.contains("fram") { return map["fram"] }
        if brandKey.contains("wix") { return map["wix"] }
        return nil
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

        return nil
    }

    private static let oemCrossReferenceMap: [String: [String: String]] = [
            // Toyota / Honda small spin-on (1.8–2.5L four-cylinder)
            // Values match the verified interchange groups for each OEM number
            // (FilterInterchange and CrossReferenceCatalog).
            "90915-YZZF2": [
                "mobil": "M1-103",
                "fram": "PH4967",
                "wix": "51394",
                "purolator": "L14476"
            ],
            "15400-PLM-A02": [
                "mobil": "M1-110A",
                "fram": "PH7317",
                "wix": "51356",
                "purolator": "L14610"
            ],
            // Ford EcoBoost / 5.0L Coyote (others omitted pending verification)
            "FL-500S": [
                "mobil": "M1-212A",
                "wix": "57502"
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

        // A precise gateway to every brand equivalent, keyed on the reliable OEM
        // number — so even cards without a confident brand number still lead the
        // user to the full, authoritative cross-reference list.
        if category == .oilFilter, let oem = oemReference?.trimmingCharacters(in: .whitespaces), !oem.isEmpty {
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
            if b.contains("oem"), let v = vehicle, let url = ExternalLinks.oemPartsFinder(make: v.make) {
                return MerchantOffer(id: "oem-parts", merchant: "Genuine \(v.make) Parts", subtitle: "Official OEM parts store", url: url, isAffiliate: false)
            }
            if b.contains("acdelco") {
                return MerchantOffer(id: "acdelco-finder", merchant: "GM / ACDelco Parts", subtitle: "Genuine ACDelco parts", url: ExternalLinks.gmGenuineParts, isAffiliate: false)
            }
            return nil
        }

        if b.contains("oem"), let v = vehicle, let url = ExternalLinks.oemPartsFinder(make: v.make) {
            return MerchantOffer(id: "oem-parts", merchant: "Genuine \(v.make) Parts", subtitle: "Official OEM parts store", url: url, isAffiliate: false)
        }
        if b.contains("motorcraft") {
            return MerchantOffer(
                id: "motorcraft-finder",
                merchant: "Motorcraft / Ford Parts",
                subtitle: "Official Ford-family parts catalog",
                url: ExternalLinks.motorcraftParts,
                isAffiliate: false
            )
        }
        if b.contains("mobil") {
            // Mobil's finder is a motor-oil selector, not a filter catalogue, so the
            // name and subtitle say that.
            let url = vehicle.flatMap(mobilRecommendationURL(for:)) ?? ExternalLinks.mobilOilFinder
            return MerchantOffer(id: "mobil-oem-finder", merchant: "Mobil 1 Motor Oil Finder", subtitle: "Official motor-oil finder", url: url, isAffiliate: false)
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
            let url = category == .oilFilter ? ExternalLinks.knFilterFinder : ExternalLinks.knVehicleFinder
            let subtitle: String
            switch category {
            case .oilFilter:
                subtitle = "Official oil-filter lookup"
            case .engineAirFilter:
                subtitle = "Find engine-air filters by vehicle"
            case .cabinAirFilter:
                subtitle = "Find cabin-air filters by vehicle"
            default:
                subtitle = "Official K&N vehicle and product finder"
            }
            return MerchantOffer(id: "kn-finder", merchant: "K&N Finder", subtitle: subtitle, url: url, isAffiliate: false)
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
        let query = VehicleSpec.searchWords([
            String(vehicle.year), vehicle.make, vehicle.model, vehicle.currentTrim, category.searchTerm
        ])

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

    /// The single card a motorcycle or ATV lookup returns.
    ///
    /// It carries no part number, and that is the point. The app has no
    /// bundled powersports interchange, and the automotive catalogs it does
    /// have cannot answer for a bike — so the card says so plainly and hands
    /// over the catalogs that can. A wrong oil filter on a motorcycle is a
    /// seized engine at speed, not a wasted trip to the parts store, which is
    /// why this declines to guess rather than offering a near match.
    private func powersportsGuidance(
        for vehicle: VehicleSpec,
        category: FilterCategory
    ) -> FilterRecommendation {
        let query = [
            String(vehicle.year), vehicle.make, vehicle.model,
            vehicle.engine, vehicle.type.searchTerm, category.searchTerm
        ]
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty && $0 != "Unspecified" && $0 != "Base" }
        .joined(separator: " ")

        var merchants = powersportsOffers(category: category, query: query)
        merchants += [
            MerchantOffer(
                id: "amazon-affiliate",
                merchant: "Amazon",
                subtitle: "Affiliate",
                url: ExternalLinks.amazonSearch(query),
                isAffiliate: true
            ),
            MerchantOffer(
                id: "ebay",
                merchant: "eBay",
                subtitle: "Listings for this machine",
                url: ExternalLinks.ebaySearch(query),
                isAffiliate: true
            )
        ]

        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|powersports",
            brand: "Look Up by Machine",
            filterModel: nil,
            oemReference: nil,
            confidence: .verify,
            note: """
            FilterFit has no interchange data for motorcycles and ATVs, and its car \
            filter catalogs do not cover \(vehicle.displayName). Use a powersports \
            catalog below and confirm the fitment there before buying.
            """,
            merchants: merchants,
            isAdvisory: true
        )
    }

    /// Sources that actually carry motorcycle, ATV and UTV fitment.
    ///
    /// Lookup links only — there is no interchange table behind them.
    private func powersportsOffers(
        category: FilterCategory,
        query: String
    ) -> [MerchantOffer] {
        var offers: [MerchantOffer] = [
            MerchantOffer(
                id: "hiflofiltro",
                merchant: "Hiflofiltro",
                subtitle: "Search by make, model and engine size",
                url: ExternalLinks.hiflofiltroCatalogue,
                isAffiliate: false
            ),
            MerchantOffer(
                id: "rocky-mountain-atvmc",
                merchant: "Rocky Mountain ATV/MC",
                subtitle: "Powersports retailer with per-machine fitment",
                url: ExternalLinks.sourceSearch(domain: "rockymountainatvmc.com", query: query),
                isAffiliate: false
            )
        ]

        // The calsci chart is oil filters only — it has no air or fuel data —
        // so offering it elsewhere would send the reader to a page that
        // cannot contain their answer.
        if category == .oilFilter {
            offers.append(
                MerchantOffer(
                    id: "calsci-moto-oil-xref",
                    merchant: "Motorcycle Oil Filter Cross-Reference",
                    subtitle: "Community chart: HiFlo, Fram, WIX, K&N, Purolator, Bosch",
                    url: ExternalLinks.motorcycleFilterCrossRef,
                    isAffiliate: false
                )
            )
        }

        return offers
    }

    func oilLookupSources(for vehicle: VehicleSpec) -> [LiveLookupSource] {
        let vehicleWords = VehicleSpec.searchWords([
            String(vehicle.year), vehicle.make, vehicle.model, vehicle.currentTrim, vehicle.engine
        ])
        let query = "\"\(vehicleWords)\" oil filter"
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
                id: "stp",
                title: "STP",
                subtitle: "Search STP with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "stp.com", query: query)
            ),
            LiveLookupSource(
                id: "premium-guard",
                title: "Premium Guard",
                subtitle: "Search Premium Guard with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "pgfilters.com", query: query)
            ),
            LiveLookupSource(
                id: "napa-gold",
                title: "NAPA Gold",
                subtitle: "Search NAPA Gold with this exact vehicle",
                url: ExternalLinks.sourceSearch(domain: "napaonline.com", query: query)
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
        let vehicleWords = VehicleSpec.searchWords([
            String(vehicle.year), vehicle.make, vehicle.model, vehicle.currentTrim, vehicle.engine
        ])
        let query = "\"\(vehicleWords)\" cabin air filter"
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
        AppModel.persistCodable(serviceProfiles, "service_profiles_v1")
    }

    // MARK: Codable persistence helpers

    static func loadCodable<T: Decodable>(_ key: String) -> T where T: ExpressibleByDictionaryLiteral {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode(T.self, from: data) else {
            return [:]
        }
        return decoded
    }

    static func persistCodable<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func persistServiceLog() {
        AppModel.persistCodable(serviceLog, "service_log_v1")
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

        if ["mobil1", "purolator", "fram", "wix"].contains(source.id) {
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

    /// The part number printed on a scanned package. The selection rules live in
    /// `PartNumberExtraction`, which prefers numbers the catalogue lists.
    func extractPartNumber(from recognizedText: String) -> String? {
        PartNumberExtraction.bestCandidate(in: recognizedText)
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
                guard let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetMakesForVehicleType/\(encodedType)?format=json") else {
                    throw URLError(.badURL)
                }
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
                liveMakeModelError = String.localized("vehicle_picker.error.makes", defaultValue: "Could not load makes. Check your connection, then try again.")
            }
        }
    }

    func loadLiveModels(year: Int, make: String) async {
        guard !make.isEmpty else { return }
        let cacheKey = "\(year)|\(make.lowercased())"
        if let cached = cachedLiveModelsByKey[cacheKey] {
            await MainActor.run {
                liveModelsForSelection = cached
                liveMakeModelError = cached.isEmpty
                    ? String(format: String.localized("vehicle_picker.no_models", defaultValue: "No models found for %@ %lld."), make, year)
                    : nil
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
                guard let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMakeYear/make/\(encodedMake)/modelyear/\(year)/vehicletype/\(encodedType)?format=json") else {
                    throw URLError(.badURL)
                }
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
                    liveMakeModelError = String(format: String.localized("vehicle_picker.no_models", defaultValue: "No models found for %@ %lld."), make, year)
                }
            }
        } catch {
            await MainActor.run {
                liveModelsForSelection = []
                isLoadingLiveModels = false
                liveMakeModelError = String(format: String.localized("vehicle_picker.error.models", defaultValue: "Could not load models for %@ %lld. Check your connection, then try again."), make, year)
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

        // Escape the make so a typed value cannot add path segments, a query
        // or a fragment to the request.
        let makeSegment = CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/?#"))
        let encodedMake = make.addingPercentEncoding(withAllowedCharacters: makeSegment) ?? make

        let modelNames: [String]
        if let year = parsedYear {
            guard let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMakeYear/make/\(encodedMake)/modelyear/\(year)?format=json") else {
                throw URLError(.badURL)
            }
            let response: NHTSAModelResponse = try await fetchJSON(url: url)
            modelNames = response.Results.map(\.Model_Name)
        } else {
            guard let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMake/\(encodedMake)?format=json") else {
                throw URLError(.badURL)
            }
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
        let (data, response) = try await session.data(for: request)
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
        AppEvents.vehicleSaved()
        garage.add(vehicle)
        garage.persist(to: defaults)
    }

    func removeFromGarage(_ vehicle: VehicleSpec) {
        garage.remove(vehicle)
        garage.persist(to: defaults)
        if selectedVehicle?.id == vehicle.id {
            selectedVehicle = nil
        }
    }

    func removeFromGarage(at offsets: IndexSet) {
        let removed = offsets.map { garage.vehicles[$0] }
        garage.remove(at: offsets)
        garage.persist(to: defaults)
        if let selected = selectedVehicle, removed.contains(where: { $0.id == selected.id }) {
            selectedVehicle = nil
        }
    }

    func updateGarageVehicle(_ original: VehicleSpec, with updated: VehicleSpec) {
        garage.update(original, with: updated)
        garage.persist(to: defaults)
        if selectedVehicle?.id == original.id {
            selectedVehicle = updated
        }
    }

    // MARK: Recents

    func recordLookup(vehicle: VehicleSpec, category: FilterCategory, resultCount: Int) {
        AppEvents.lookup(category: category, resultCount: resultCount)
        let record = LookupRecord(
            id: UUID(),
            timestamp: Date(),
            vehicle: vehicle,
            category: category,
            resultCount: resultCount
        )
        recentLookups = SearchHistory.recording(record, in: recentLookups)
    }

    /// Saves a search without running it, for a vehicle and category the person picked.
    func addSearch(vehicle: VehicleSpec, category: FilterCategory, label: SearchLabel?) {
        let record = LookupRecord(
            id: UUID(),
            timestamp: Date(),
            vehicle: vehicle,
            category: category,
            resultCount: 0,
            isPinned: true,
            label: label
        )
        recentLookups = SearchHistory.recording(record, in: recentLookups)
    }

    /// Keeps a search, or moves a saved one back to the recent list.
    func togglePinned(_ record: LookupRecord) {
        guard let index = recentLookups.firstIndex(where: { $0.id == record.id }) else { return }
        recentLookups[index].isPinned.toggle()
        recentLookups = SearchHistory.trimmed(recentLookups)
    }

    /// Sets or removes the label on a search. A label keeps the search, so it is saved too.
    func setLabel(_ label: SearchLabel?, for record: LookupRecord) {
        recentLookups = SearchHistory.labeled(recentLookups, id: record.id, label: label)
    }

    /// Changes the vehicle, category and label of a saved or recent search.
    func updateRecent(_ record: LookupRecord, vehicle: VehicleSpec, category: FilterCategory, label: SearchLabel?) {
        recentLookups = SearchHistory.edited(
            recentLookups,
            id: record.id,
            vehicle: vehicle,
            category: category,
            label: label
        )
    }

    func removeRecent(_ record: LookupRecord) {
        recentLookups.removeAll { $0.id == record.id }
    }

    func removeRecents(ids: Set<UUID>) {
        recentLookups.removeAll { ids.contains($0.id) }
    }

    /// Clears the unsaved searches. Saved searches are kept.
    func clearRecents() {
        recentLookups.removeAll { !$0.isPinned }
    }

    // MARK: VIN decode

    func decodeVIN(_ vin: String) async -> VehicleSpec? {
        await decodeVINDetailed(vin)?.vehicle
    }

    private func normalizeVIN(_ vin: String) -> String {
        // The VIN becomes part of a request path, so keep ASCII letters and
        // digits only. Spaces, hyphens and anything that could alter the URL
        // are dropped.
        VINInput.normalize(vin)
    }

    /// Decodes a VIN via NHTSA vPIC and returns the resolved vehicle plus a
    /// labeled breakdown of the trim/engine attributes worth surfacing. Field
    /// labels come from the vPIC data dictionary (GetVehicleVariableList).
    func decodeVINDetailed(_ vin: String) async -> VINDecodeResult? {
        if case .decoded(let result) = await decodeVINOutcome(vin) { return result }
        return nil
    }

    /// Decodes a VIN and says why it could not, so the screen can tell the person
    /// what to do next. The VIN is checked on the device first, so a mistyped VIN
    /// never reaches NHTSA.
    func decodeVINOutcome(_ vin: String) async -> VINDecodeOutcome {
        let check = VINChecker.check(vin)
        guard check.allowsDecode else { return .invalidInput(check) }

        let normalized = normalizeVIN(vin)
        guard let url = URL(string: "https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinExtended/\(normalized)?format=json") else {
            return .serviceUnavailable
        }

        let response: NHTSAVinExtendedResponse
        do {
            response = try await fetchJSON(url: url)
        } catch let error as URLError {
            // Only a lost connection means "offline". A timeout or a bad answer from
            // NHTSA is the service's problem, so the message should say that instead.
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
                return .offline
            default:
                return .serviceUnavailable
            }
        } catch {
            return .serviceUnavailable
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
        // A make without a model (or the reverse) can't be matched to a catalog, so
        // it counts as not recognised rather than being shown as "Unknown".
        guard !rawMake.isEmpty, !rawModel.isEmpty else {
            return .notRecognized
        }

        let currentYear = Calendar.current.component(.year, from: Date())
        let make = rawMake.capitalized
        let model = rawModel.capitalized
        // The tenth character is the model year, so it is the fallback when NHTSA omits it.
        let tenth = normalized.dropFirst(9).first
        let year = valueByName["Model Year"].flatMap { Int($0) }
            ?? tenth.flatMap { VINChecker.modelYear(tenthCharacter: $0, now: currentYear) }
            ?? currentYear
        let trim = valueByName["Trim"] ?? valueByName["Series"] ?? "Base"
        let engine = formatEngine(
            displacementL: valueByName["Displacement (L)"],
            cylinders: valueByName["Engine Number of Cylinders"],
            configuration: valueByName["Engine Configuration"],
            engineModel: valueByName["Engine Model"],
            isTurbo: valueByName["Turbo"]?.caseInsensitiveCompare("Yes") == .orderedSame
        ) ?? "Unspecified"

        let vehicle = VehicleSpec(
            id: "\(year)|\(make)|\(model)|\(trim)|\(engine)",
            year: year,
            make: make,
            model: model,
            trim: trim,
            engine: engine
        )

        // NHTSA's own complaint about the VIN, such as a check digit error. The vehicle
        // is still returned, so the warning travels with it.
        var warning: String?
        if let code = valueByName["Error Code"], code != "0" {
            let text = valueByName["Error Text"] ?? ""
            warning = text.isEmpty ? nil : text
        }

        let attributes = await decodedAttributes(valueByID: valueByID)
        return .decoded(VINDecodeResult(vehicle: vehicle, attributes: attributes, warning: warning))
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
        "Plant Country",
        "Doors",
        "Drive Type",
        "Displacement (L)",
        "Engine Number of Cylinders",
        "Engine Configuration",
        "Engine Model",
        "Fuel Type - Primary",
        "Other Engine Info"
    ]

    /// Formats a decoded engine the way the picker writes it ("1.4L Turbo I4"),
    /// so a VIN-decoded car matches the same turbo-specific filter data as one
    /// picked by hand. Without the turbo flag a Trax's 1.4L turbo read as a
    /// plain "1.4L I4" and matched nothing.
    private func formatEngine(displacementL: String?, cylinders: String?, configuration: String?, engineModel: String?, isTurbo: Bool = false) -> String? {
        var parts: [String] = []

        if let raw = displacementL, let liters = Double(raw) {
            parts.append(String(format: "%.1fL", liters))
        }
        if isTurbo {
            parts.append("Turbo")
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
    /// NHTSA's own complaint about the VIN, such as a check digit error, if it gave one.
    var warning: String? = nil
}

/// What a VIN decode produced, or why it could not produce a vehicle.
enum VINDecodeOutcome {
    /// NHTSA identified the vehicle. The result may still carry a warning.
    case decoded(VINDecodeResult)
    /// The VIN failed the on-device checks, so NHTSA was never asked.
    case invalidInput(VINCheck)
    /// NHTSA answered, but without a make and model to match a vehicle to.
    case notRecognized
    /// The device has no connection, so the VIN could not be sent.
    case offline
    /// NHTSA could not be reached, or answered in a form the app does not understand.
    case serviceUnavailable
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
