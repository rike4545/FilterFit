import Foundation

// MARK: - Purolator Product Lines (Oil Filters)
//
// Five consumer tiers as of 2025. Part numbers share a numeric base;
// only the prefix changes by tier. All numbers verified against
// Walmart, Advance Auto Parts, FinditParts, and oilfilter-crossreference.com.
//
//  ┌──────────────────┬────────┬────────────────────────────────────────────────┐
//  │ Line             │ Prefix │ Notes                                          │
//  ├──────────────────┼────────┼────────────────────────────────────────────────┤
//  │ Purolator®       │ L      │ Classic. 96.5% efficiency. Up to 10k mi.       │
//  │ PurolatorONE™    │ PL     │ Synthetic-blend. 99%. Up to 15k mi.            │
//  │ PurolatorBOSS®   │ PBL    │ Full synthetic. 99.9% @ 20μm. Up to 20k mi.   │
//  │ Purolator 20K    │ LX     │ Walmart-exclusive. Dual-layer synthetic blend. │
//  │                  │        │ PuroSEAL gasket, PuroSTEEL casing. 20k mi.    │
//  │ PurolatorTECH™   │ TL     │ Professional/shop line. OE-replacement quality.│
//  └──────────────────┴────────┴────────────────────────────────────────────────┘
//
//  CABIN AIR FILTERS
//  ┌──────────────────┬────────┬────────────────────────────────────────────────┐
//  │ Purolator®       │ C      │ Classic multi-fiber.                           │
//  │ PurolatorONE™    │ C (C suffix) │ Electrostat. + activated carbon.        │
//  │ PurolatorBOSS®   │ PBC    │ 99%+ fine particles, virus aerosols, Febreze. │
//  │ PurolatorTECH™   │ TC     │ Professional OE-quality.                      │
//  └──────────────────┴────────┴────────────────────────────────────────────────┘

// MARK: - PurolatorTier

enum PurolatorTier: String, CaseIterable, Identifiable {
    case classic    // Purolator® — L prefix
    case one        // PurolatorONE™ — PL prefix
    case boss       // PurolatorBOSS® — PBL prefix
    case twentyK    // Purolator 20K — LX prefix (Walmart exclusive, 2025)

    var id: String { rawValue }

    var brandName: String {
        switch self {
        case .classic:  return "Purolator Classic"
        case .one:      return "PurolatorONE™"
        case .boss:     return "PurolatorBOSS®"
        case .twentyK:  return "Purolator 20K"
        }
    }

    var shortName: String {
        switch self {
        case .classic:  return "Classic"
        case .one:      return "ONE"
        case .boss:     return "BOSS"
        case .twentyK:  return "20K"
        }
    }

    var tagline: String {
        switch self {
        case .classic:  return "Proven Protection — up to 10,000 mi"
        case .one:      return "Advanced Protection — up to 15,000 mi"
        case .boss:     return "Maximum Protection — up to 20,000 mi"
        case .twentyK:  return "Extended Endurance — up to 20,000 mi (Walmart exclusive)"
        }
    }

    var recommendedBadge: String? {
        switch self {
        case .classic:  return nil
        case .one:      return "Most Popular"
        case .boss:     return "Best Protection"
        case .twentyK:  return "Best Value / Extended"
        }
    }

    // MARK: Oil filter specifics

    var oilFilterPrefix: String {
        switch self {
        case .classic:  return "L"
        case .one:      return "PL"
        case .boss:     return "PBL"
        case .twentyK:  return "LX"
        }
    }

    var oilFilterEfficiency: String {
        switch self {
        case .classic:  return "96.5% Dirt Removal Power™"
        case .one:      return "99% Dirt Removal Power™"
        case .boss:     return "99.9% efficiency at 20 microns"
        case .twentyK:  return "99%+ with dual-layer synthetic blend media"
        }
    }

    var oilFilterMedia: String {
        switch self {
        case .classic:  return "Multi-Fiber High-Density media"
        case .one:      return "Synthetic-Blend filter media, PTFE gasket"
        case .boss:     return "Full Synthetic media, wire-backed, silicone anti-drainback"
        case .twentyK:  return "Dual-layer synthetic blend, PuroSEAL gasket, PuroSTEEL casing, silicone anti-drainback"
        }
    }

    var oilIntervalMiles: Int {
        switch self {
        case .classic:  return 10_000
        case .one:      return 15_000
        case .boss:     return 20_000
        case .twentyK:  return 20_000
        }
    }

    // MARK: Cabin air filter specifics

    var cabinFilterPrefix: String {
        switch self {
        case .classic:  return "C"
        case .one:      return "C"
        case .boss:     return "PBC"
        case .twentyK:  return "C"   // 20K is oil-only; fallback to ONE for cabin
        }
    }

    var cabinFilterSuffix: String {
        switch self {
        case .one:      return "C"   // activated carbon variant
        default:        return ""
        }
    }

    var cabinFilterFeatures: [String] {
        switch self {
        case .classic:
            return ["Multi-fiber media", "Blocks dust, pollen, mold spores"]
        case .one:
            return ["Electrostatically charged micro-woven fibers", "Activated carbon blocks odors", "Up to 99% dirt removal"]
        case .boss:
            return ["99%+ fine particle capture (brake dust, soot, pollen)", "Blocks virus aerosols", "Anti-mold/bacteria treatment", "Febreze® Freshness"]
        case .twentyK:
            return ["Use PurolatorONE or BOSS for cabin air — 20K is an oil-filter-only line"]
        }
    }

    // MARK: Engine air filter specifics

    var engineAirPrefix: String {
        switch self {
        case .classic:  return "A"
        case .one:      return "A"
        case .boss:     return "PA"
        case .twentyK:  return "A"   // 20K is oil-only
        }
    }

    // MARK: Driving profile suitability

    func recommendedFor(isHighMileage: Bool, drivingPattern: DrivingPattern?) -> Bool {
        switch self {
        case .classic:
            return !isHighMileage && drivingPattern == .highway
        case .one:
            return drivingPattern == .mixed || drivingPattern == .city || drivingPattern == nil
        case .boss:
            return isHighMileage || drivingPattern == .severe
        case .twentyK:
            return isHighMileage || drivingPattern == .severe || drivingPattern == .highway
        }
    }
}

// MARK: - PurolatorPartResolver

struct PurolatorPartResolver {

    /// All four tiers as `FilterRecommendation` entries, ordered Classic → ONE → BOSS → 20K.
    static func recommendations(
        for vehicle: VehicleSpec,
        category: FilterCategory,
        oemNumber: String? = nil,
        isHighMileage: Bool = false,
        drivingPattern: DrivingPattern? = nil
    ) -> [FilterRecommendation] {
        guard category.isPartNumbered else { return [] }

        // PurolatorTECH engine-air part numbers use the TA prefix, not the
        // consumer A / PA prefixes. When the curated OEM interchange explicitly
        // names a TA number, show that published part directly instead of
        // manufacturing consumer-tier numbers from its numeric suffix.
        if category == .engineAirFilter,
           let exact = FilterInterchange.partNumber(brand: "purolator", oem: oemNumber, category: category),
           exact.uppercased().hasPrefix("TA") {
            let isPublishedApplication =
                vehicle.make.caseInsensitiveCompare("Honda") == .orderedSame &&
                vehicle.model.caseInsensitiveCompare("Civic") == .orderedSame &&
                (2016...2018).contains(vehicle.year) &&
                vehicle.engine.localizedCaseInsensitiveContains("2.0")

            // The cited PurolatorTECH catalog only establishes the 2016–2018
            // Civic application. Do not extend that part number to later years
            // or an unknown / 1.5L Turbo engine just because the OEM field matches.
            if isPublishedApplication {
                return [techEngineAirRecommendation(
                    partNumber: exact, vehicle: vehicle, oemNumber: oemNumber
                )]
            }
            return [engineAirFinderGuidance(for: vehicle, oemNumber: oemNumber)]
        }

        // A published Purolator engine-air number (A prefix) is shown as the
        // one part it is. The tier prefixes are not derived from it: no
        // published BOSS or ONE engine-air number is on file to back that up.
        if category == .engineAirFilter,
           let exact = FilterInterchange.partNumber(brand: "purolator", oem: oemNumber, category: category) {
            return [publishedEngineAirRecommendation(partNumber: exact, vehicle: vehicle, oemNumber: oemNumber)]
        }

        // 20K is oil-only; skip it for other categories.
        let tiers: [PurolatorTier] = category == .oilFilter
            ? PurolatorTier.allCases
            : PurolatorTier.allCases.filter { $0 != .twentyK }

        return tiers.map { tier in
            recommendation(tier: tier, vehicle: vehicle, category: category, oemNumber: oemNumber,
                           isHighMileage: isHighMileage, drivingPattern: drivingPattern)
        }
    }

    private static func engineAirFinderGuidance(
        for vehicle: VehicleSpec,
        oemNumber: String?
    ) -> FilterRecommendation {
        FilterRecommendation(
            id: "\(vehicle.id)|\(FilterCategory.engineAirFilter.rawValue)|purolator_verify",
            brand: "Purolator",
            filterModel: nil,
            oemReference: oemNumber,
            confidence: .verify,
            note: "The curated PurolatorTECH reference does not confirm this exact year and engine. Use Purolator's official finder rather than assuming the same filter fits.",
            merchants: [
                MerchantOffer(
                    id: "purolator-finder-engine-air",
                    merchant: "Purolator Part Finder",
                    subtitle: "Official — confirm engine-air fitment",
                    url: ExternalLinks.purolatorFinder,
                    isAffiliate: false
                )
            ]
        )
    }

    private static func publishedEngineAirRecommendation(
        partNumber: String,
        vehicle: VehicleSpec,
        oemNumber: String?
    ) -> FilterRecommendation {
        let query = "\(vehicle.year) \(vehicle.make) \(vehicle.model) Purolator \(partNumber) engine air filter"
        return FilterRecommendation(
            id: "\(vehicle.id)|\(FilterCategory.engineAirFilter.rawValue)|purolator_published",
            brand: "Purolator",
            filterModel: partNumber,
            oemReference: oemNumber,
            confidence: .likely,
            note: "Published Purolator engine-air interchange for this OEM number. Confirm the year and engine in Purolator's official finder before buying.",
            merchants: [
                MerchantOffer(
                    id: "purolator-finder-engine-air",
                    merchant: "Purolator Part Finder",
                    subtitle: "Official — confirm engine-air fitment",
                    url: ExternalLinks.purolatorFinder,
                    isAffiliate: false
                ),
                MerchantOffer(
                    id: "amazon-purolator-air",
                    merchant: "Amazon",
                    subtitle: "Search \(partNumber)",
                    url: ExternalLinks.amazonSearch("Purolator \(partNumber)"),
                    isAffiliate: true
                ),
                MerchantOffer(
                    id: "autozone-purolator-air",
                    merchant: "AutoZone",
                    subtitle: "Search part number",
                    url: ExternalLinks.sourceSearch(domain: "autozone.com", query: query),
                    isAffiliate: false
                )
            ]
        )
    }

    private static func techEngineAirRecommendation(
        partNumber: String,
        vehicle: VehicleSpec,
        oemNumber: String?
    ) -> FilterRecommendation {
        let query = "\(vehicle.year) \(vehicle.make) \(vehicle.model) PurolatorTECH \(partNumber) engine air filter"
        return FilterRecommendation(
            id: "\(vehicle.id)|\(FilterCategory.engineAirFilter.rawValue)|purolator_tech",
            brand: "PurolatorTECH™",
            filterModel: partNumber,
            oemReference: oemNumber,
            confidence: .likely,
            note: "Published PurolatorTECH engine-air interchange for this OEM number. Confirm the exact year, engine and fitment in Purolator's official catalog before purchase.",
            merchants: [
                MerchantOffer(
                    id: "purolator-tech-finder",
                    merchant: "Purolator Part Finder",
                    subtitle: "Official — confirm TECH fitment",
                    url: ExternalLinks.purolatorFinder,
                    isAffiliate: false
                ),
                MerchantOffer(
                    id: "amazon-purolator-tech",
                    merchant: "Amazon",
                    subtitle: "Search \(partNumber)",
                    url: ExternalLinks.amazonSearch("Purolator \(partNumber)"),
                    isAffiliate: true
                ),
                MerchantOffer(
                    id: "autozone-purolator-tech",
                    merchant: "AutoZone",
                    subtitle: "Search part number",
                    url: ExternalLinks.sourceSearch(domain: "autozone.com", query: query),
                    isAffiliate: false
                ),
                MerchantOffer(
                    id: "advance-purolator-tech",
                    merchant: "Advance Auto",
                    subtitle: "Search part number",
                    url: ExternalLinks.sourceSearch(domain: "advanceautoparts.com", query: query),
                    isAffiliate: false
                )
            ]
        )
    }

    static func recommendation(
        tier: PurolatorTier,
        vehicle: VehicleSpec,
        category: FilterCategory,
        oemNumber: String? = nil,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> FilterRecommendation {
        let baseNumber = baseNumber(for: vehicle, category: category, oemNumber: oemNumber)
        let partNumber = formattedPartNumber(tier: tier, category: category, base: baseNumber)
        let note = buildNote(tier: tier, category: category, partNumber: partNumber,
                             isHighMileage: isHighMileage, drivingPattern: drivingPattern)

        // Cross-references: the other tiers' part numbers for same base
        let crossRefs: [String] = PurolatorTier.allCases
            .filter { $0 != tier && ($0 != .twentyK || category == .oilFilter) }
            .compactMap { otherTier in
                formattedPartNumber(tier: otherTier, category: category, base: baseNumber)
            }

        let confidence: FitConfidence = (tier == .classic) ? .verify : .likely
        let merchants = merchantOffers(tier: tier, vehicle: vehicle, category: category,
                                       partNumber: partNumber)

        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|purolator_\(tier.rawValue)",
            brand: tier.brandName,
            filterModel: partNumber,
            oemReference: crossRefs.isEmpty ? nil : crossRefs.joined(separator: ", "),
            confidence: confidence,
            note: note,
            merchants: merchants
        )
    }

    // MARK: Part Number Construction

    /// The shared numeric base, resolved from the vehicle's OEM part number.
    ///
    /// There used to be a `knownBases` make/model table behind this as a
    /// fallback. It is gone, because it was wrong rather than merely imprecise.
    /// Audited against 432 published Purolator numbers (the ACC Barcodes oil and
    /// engine-air cross-reference tables), 13 of its 17 bases did not appear
    /// anywhere, and of the 25 engine-air rows 21 were directly contradicted by
    /// the real number for that vehicle with not one match — `25682` was claimed
    /// for Toyota, Honda, Nissan, Subaru and Hyundai alike where the real
    /// numbers are A24297, A26282, A46297, A35592 and A26166. The four bases
    /// that were real numbers were attached to makes the published tables put on
    /// a different filter.
    ///
    /// Being keyed by make/model, it also could not be right for both engines on
    /// any platform where the engine decides the filter: it gave every Camry the
    /// V6 cartridge base and every Stellantis model a base belonging to neither
    /// of their engines.
    ///
    /// An OEM number is engine-specific by construction, so resolving through
    /// `FilterInterchange` is both correct and self-maintaining as that table
    /// grows — it now reaches 128 applications. A vehicle whose OEM number is
    /// unknown gets no number and defers to the part finder, which is the same
    /// choice already made for Dodge/Ram/Jeep.
    static func baseNumber(for vehicle: VehicleSpec, category: FilterCategory, oemNumber: String?) -> String? {
        guard let published = FilterInterchange.partNumber(brand: "purolator", oem: oemNumber, category: category),
              let base = base(fromPurolatorNumber: published)
        else { return nil }
        return base
    }

    /// Recovers the shared base from any line's part number by dropping its
    /// prefix — L14476, PL14476 and PBL14476 are all base 14476. Longest
    /// prefixes are tested first so PBL is not read as an L.
    static func base(fromPurolatorNumber number: String) -> String? {
        let upper = number.uppercased().trimmingCharacters(in: .whitespaces)
        for prefix in ["PBL", "PL", "LX", "TL", "PA", "PBC", "TC", "TA", "A", "C", "L"] where upper.hasPrefix(prefix) {
            let remainder = upper.dropFirst(prefix.count)
            if remainder.count >= 4, remainder.allSatisfy(\.isNumber) {
                return String(remainder)
            }
        }
        return nil
    }

    static func formattedPartNumber(tier: PurolatorTier, category: FilterCategory, base: String?) -> String? {
        guard let base else { return nil }
        switch category {
        case .oilFilter:
            // 20K uses confirmed LX part numbers directly — not a simple prefix+base pattern
            if tier == .twentyK {
                return twentyKPartNumber(base: base)
            }
            return "\(tier.oilFilterPrefix)\(base)"
        case .cabinAirFilter:
            if tier == .twentyK { return nil }   // 20K is oil-only
            return "\(tier.cabinFilterPrefix)\(base)\(tier.cabinFilterSuffix)"
        case .engineAirFilter:
            if tier == .twentyK { return nil }
            return "\(tier.engineAirPrefix)\(base)"
        case .fuelFilter, .transmissionFilter, .wiperBlades, .tires:
            return nil   // Not covered by Purolator's tiered filter catalog
        }
    }

    /// The Purolator 20K (LX) part number for a base — currently always nil.
    ///
    /// This held a base -> LX map said to come from Walmart listings. It was
    /// derived, not sourced: every value was a FRAM number with `LX` in front of
    /// it (`LX7317` / FRAM `PH7317`, `LX4967` / `PH4967`, `LX10295` / `CH10295`),
    /// `LX7317` was assigned to four different bases at once — impossible, since
    /// one part cannot be the 20K counterpart of four distinct filters — and of
    /// 133 published Purolator numbers in the ACC cross-reference not one begins
    /// with `LX`. That is the same unsound "prefix plus FRAM digits" rule that
    /// was removed from the STP resolver.
    ///
    /// The 20K tier therefore offers no number until real LX data is on file.
    /// Callers already handle nil here: the map returned nil for the Ford,
    /// Stellantis and BMW bases too.
    private static func twentyKPartNumber(base: String) -> String? {
        nil
    }

    // MARK: Note Builder

    static func buildNote(
        tier: PurolatorTier,
        category: FilterCategory,
        partNumber: String?,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> String {
        var lines: [String] = [tier.tagline]

        switch category {
        case .oilFilter:
            lines.append(tier.oilFilterMedia)
            lines.append(tier.oilFilterEfficiency)
            if tier == .twentyK {
                lines.append("Walmart-exclusive. Features PuroSEAL gasket and PuroSTEEL casing for turbo and towing duty.")
            }
        case .cabinAirFilter:
            lines += tier.cabinFilterFeatures.prefix(2)
        case .engineAirFilter:
            lines.append("Verify exact filter dimensions in Purolator's online catalog.")
        case .fuelFilter, .transmissionFilter, .wiperBlades, .tires:
            break   // Not covered by Purolator's tiered filter catalog
        }

        if tier.recommendedFor(isHighMileage: isHighMileage, drivingPattern: drivingPattern) {
            lines.append("✓ Recommended for your driving profile.")
        }

        if partNumber != nil {
            lines.append("Part number is a known candidate — always verify fitment at purolatornow.com before purchase.")
        } else {
            lines.append("Use the Purolator Part Finder to confirm the exact part number for your vehicle.")
        }

        return lines.joined(separator: "\n")
    }

    // MARK: Merchant Offers

    static func merchantOffers(
        tier: PurolatorTier,
        vehicle: VehicleSpec,
        category: FilterCategory,
        partNumber: String?
    ) -> [MerchantOffer] {
        let searchQuery = buildSearchQuery(tier: tier, vehicle: vehicle, category: category, partNumber: partNumber)
        var offers: [MerchantOffer] = []

        // 1. Official Purolator Part Finder — always first
        offers.append(MerchantOffer(
            id: "purolator-finder-\(tier.rawValue)",
            merchant: "Purolator Part Finder",
            subtitle: "Official — confirm \(tier.shortName) fitment",
            url: ExternalLinks.purolatorFinder,
            isAffiliate: false
        ))

        // 2. Walmart — first for 20K (exclusive), secondary for others
        let walmartURL = partNumber.map {
            ExternalLinks.sourceSearch(domain: "walmart.com", query: "Purolator \($0)")
        } ?? ExternalLinks.sourceSearch(domain: "walmart.com", query: searchQuery)

        if tier == .twentyK {
            // 20K is Walmart-exclusive — make it the primary buy link
            offers.append(MerchantOffer(
                id: "walmart-purolator-20k",
                merchant: "Walmart (Exclusive)",
                subtitle: partNumber.map { "Search \($0) — 20K exclusive" } ?? "Purolator 20K exclusive",
                url: walmartURL,
                isAffiliate: false
            ))
        }

        // 3. Amazon (affiliate) — skip for 20K since it's Walmart-exclusive
        if tier != .twentyK {
            // Previously a DuckDuckGo `site:amazon.com` search: it dropped the
            // user on a search engine rather than Amazon, and carried no
            // associate tag, so these taps earned nothing.
            let amazonURL = partNumber.map {
                ExternalLinks.amazonSearch("Purolator \(ExternalLinks.primaryPartNumber($0))")
            } ?? ExternalLinks.amazonReferralBase
            offers.append(MerchantOffer(
                id: "amazon-purolator-\(tier.rawValue)",
                merchant: "Amazon",
                subtitle: partNumber.map { "Search \($0)" } ?? "Affiliate",
                url: amazonURL,
                isAffiliate: true
            ))
        }

        // 4. AutoZone
        offers.append(MerchantOffer(
            id: "autozone-purolator-\(tier.rawValue)",
            merchant: "AutoZone",
            subtitle: "In-store pickup available",
            url: ExternalLinks.sourceSearch(domain: "autozone.com", query: searchQuery),
            isAffiliate: false
        ))

        // 5. Advance Auto Parts
        offers.append(MerchantOffer(
            id: "advance-purolator-\(tier.rawValue)",
            merchant: "Advance Auto",
            subtitle: "Same-day pickup",
            url: ExternalLinks.sourceSearch(domain: "advanceautoparts.com", query: searchQuery),
            isAffiliate: false
        ))

        // 6. Walmart for non-20K tiers
        if tier != .twentyK {
            offers.append(MerchantOffer(
                id: "walmart-purolator-\(tier.rawValue)",
                merchant: "Walmart",
                subtitle: "Widely stocked",
                url: walmartURL,
                isAffiliate: false
            ))
        }

        // 7. RockAuto
        offers.append(MerchantOffer(
            id: "rockauto-purolator-\(tier.rawValue)",
            merchant: "RockAuto",
            subtitle: "Bulk pricing",
            url: ExternalLinks.sourceSearch(domain: "rockauto.com", query: searchQuery),
            isAffiliate: false
        ))

        return offers
    }

    private static func buildSearchQuery(
        tier: PurolatorTier,
        vehicle: VehicleSpec,
        category: FilterCategory,
        partNumber: String?
    ) -> String {
        if let pn = partNumber {
            return "Purolator \(pn) \(category.searchTerm)"
        }
        return "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(category.searchTerm) \(tier.brandName)"
    }

    // MARK: - Known Base Number Map
    //
    // Numeric base shared across Classic / ONE / BOSS tiers.
    // 20K uses a separate lookup (twentyKPartNumber).
    // Key: "make|model|filterCategory" — all lowercase.
    //
    // Sources: finditparts.com, oilfilter-crossreference.com,
    //          advanceautoparts.com, purolatornow.com (2024–2025).
    // ALL entries are reference-quality. Verify at purolatornow.com/part-finder.

    // The make/model `knownBases` table that used to sit here is gone. It held
    // ~155 rows over 17 numeric bases, and an audit against 432 published
    // Purolator numbers found 13 of those bases absent from the published
    // catalogue entirely, while 21 of its 25 engine-air rows were contradicted
    // outright by the real number for that vehicle — no row matched. The full
    // reasoning is on `baseNumber(for:category:oemNumber:)`, which now resolves
    // from the OEM part number alone.
}
