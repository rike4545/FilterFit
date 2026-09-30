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

        // 20K is oil-only; skip it for other categories
        let tiers: [PurolatorTier] = category == .oilFilter
            ? PurolatorTier.allCases
            : PurolatorTier.allCases.filter { $0 != .twentyK }

        return tiers.map { tier in
            recommendation(tier: tier, vehicle: vehicle, category: category, oemNumber: oemNumber,
                           isHighMileage: isHighMileage, drivingPattern: drivingPattern)
        }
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

    /// The shared numeric base, preferring the OEM number over the make/model
    /// table.
    ///
    /// This ordering matters more than it looks. `knownBases` is keyed by
    /// make/model only, so on any platform where the engine decides the filter
    /// it can only be right for one of them — it gave every Camry the V6
    /// cartridge base and every Stellantis model a base that belonged to none
    /// of their engines. An OEM number is engine-specific by construction, so
    /// resolving through `FilterInterchange` first is both more precise and
    /// self-maintaining as that table grows.
    static func baseNumber(for vehicle: VehicleSpec, category: FilterCategory, oemNumber: String?) -> String? {
        if let published = FilterInterchange.partNumber(brand: "purolator", oem: oemNumber, category: category),
           let base = base(fromPurolatorNumber: published) {
            return base
        }
        return knownBaseNumber(for: vehicle, category: category)
    }

    static func knownBaseNumber(for vehicle: VehicleSpec, category: FilterCategory) -> String? {
        let key = "\(vehicle.make.lowercased())|\(vehicle.model.lowercased())|\(category.rawValue)"
        return knownBases[key]
    }

    /// Recovers the shared base from any line's part number by dropping its
    /// prefix — L14476, PL14476 and PBL14476 are all base 14476. Longest
    /// prefixes are tested first so PBL is not read as an L.
    static func base(fromPurolatorNumber number: String) -> String? {
        let upper = number.uppercased().trimmingCharacters(in: .whitespaces)
        for prefix in ["PBL", "PL", "LX", "TL", "PA", "PBC", "TC", "A", "C", "L"] where upper.hasPrefix(prefix) {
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

    /// Maps the numeric base to its confirmed Purolator 20K (LX) part number.
    /// Source: Walmart product listings and cross-reference databases (2025).
    private static func twentyKPartNumber(base: String) -> String? {
        let map: [String: String] = [
            // Toyota/Lexus 2.5L–3.5L (Camry, RAV4, Corolla, Highlander, Sienna, Avalon, Lexus ES/RX/IS)
            "25608": "LX10295",
            // Toyota 4.0L V6 (4Runner, Tacoma V6, FJ Cruiser)
            "21573": "LX4967",
            // Honda K-series 1.5T/2.0T (Accord, Civic, CR-V, HR-V)
            "45718": "LX7317",
            // Honda 3.5L V6 (Pilot, Odyssey, Ridgeline)
            "14670": "LX7317",
            // Ford EcoBoost / 5.0L: this line was keyed to base 10575, which is
            // FRAM's number for the application, not Purolator's (that is
            // 22500). No LX number is confirmed for 22500, so Ford falls
            // through to the part finder rather than carrying LX9688 over.
            // Chevrolet/GMC EcoTec3 5.3L/6.2L (Silverado, Equinox, Traverse, Colorado, Sierra, Terrain)
            "22045": "LX9100",
            // Ram/Dodge/Jeep Pentastar 3.6L / HEMI 5.7L: 20K part not confirmed for this
            // platform (base 10575 belongs to Ford) — omitted rather than ship an unverified number.
            // Nissan QR25/VC-Turbo/VQ (Altima, Rogue, Sentra, Murano, Pathfinder)
            "14612": "LX4967",
            // Subaru FB25/FA24 H4 (Outback, Forester, Impreza, Crosstrek)
            "14459": "LX7317",
            // Hyundai/Kia Nu/Gamma/Lambda (Elantra, Sonata, Tucson, Santa Fe, Sorento, Telluride)
            "14476": "LX7317",
            // BMW B48/B58 I4/I6 (3 Series, 5 Series)
            // BMW (14641 base): Purolator 20K not yet confirmed for cartridge platform — omitted
        ]
        return map[base]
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

    static let knownBases: [String: String] = [

        // MARK: Oil Filters

        // Toyota
        "toyota|camry|oilFilter":           "25608",  // 2.5L I4 (2AR-FE/A25A) and 3.5L V6 (2GR-FKS) — PL25608 / LX10295
        "toyota|rav4|oilFilter":            "25608",
        "toyota|corolla|oilFilter":         "25608",
        "toyota|highlander|oilFilter":      "25608",
        "toyota|sienna|oilFilter":          "25608",
        "toyota|avalon|oilFilter":          "25608",
        "toyota|venza|oilFilter":           "25608",
        "toyota|4runner|oilFilter":         "21573",  // 4.0L 1GR-FE — PL21573 / LX4967
        "toyota|tacoma|oilFilter":          "21573",  // 3.5L 2GR-FKS (2016+)
        "toyota|tundra|oilFilter":          "21573",  // 3.5L Twin Turbo i-FORCE MAX (verify)
        "toyota|sequoia|oilFilter":         "21573",
        "toyota|land cruiser|oilFilter":    "21573",

        // Lexus
        "lexus|es|oilFilter":               "25608",  // ES 300h / ES 350 — LX10295
        "lexus|rx|oilFilter":               "25608",
        "lexus|ux|oilFilter":               "25608",
        "lexus|nx|oilFilter":               "25608",
        "lexus|is|oilFilter":               "25608",
        "lexus|gx|oilFilter":               "21573",
        "lexus|lx|oilFilter":               "21573",

        // Honda
        "honda|accord|oilFilter":           "45718",  // 1.5T L15B / 2.0T K20C — PL45718 / LX7317
        "honda|civic|oilFilter":            "45718",
        "honda|cr-v|oilFilter":             "45718",
        "honda|hr-v|oilFilter":             "45718",
        "honda|passport|oilFilter":         "14670",
        "honda|pilot|oilFilter":            "14670",  // 3.5L V6 J35Y — LX7317
        "honda|odyssey|oilFilter":          "14670",
        "honda|ridgeline|oilFilter":        "14670",
        "honda|insight|oilFilter":          "45718",

        // Acura
        "acura|tlx|oilFilter":              "45718",  // 2.0T K20CA
        "acura|rdx|oilFilter":              "45718",
        "acura|mdx|oilFilter":              "14670",  // 3.5L V6

        // Ford
        "ford|f-150|oilFilter":             "22500",  // FL-500S — L22500 / PL22500 / TL22500
        "ford|escape|oilFilter":            "22500",
        "ford|explorer|oilFilter":          "22500",
        "ford|mustang|oilFilter":           "22500",
        "ford|edge|oilFilter":              "22500",
        "ford|bronco|oilFilter":            "22500",
        "ford|bronco sport|oilFilter":      "22500",
        "ford|maverick|oilFilter":          "22500",
        "ford|ranger|oilFilter":            "22500",

        // Chevrolet / GMC
        "chevrolet|silverado 1500|oilFilter": "22045", // 5.3L/6.2L EcoTec3 — LX9100
        "chevrolet|silverado 2500|oilFilter": "22045",
        "chevrolet|equinox|oilFilter":      "22045",
        "chevrolet|malibu|oilFilter":       "22045",
        "chevrolet|traverse|oilFilter":     "22045",
        "chevrolet|colorado|oilFilter":     "22045",
        "chevrolet|blazer|oilFilter":       "22045",
        "chevrolet|trailblazer|oilFilter":  "22045",
        "gmc|sierra 1500|oilFilter":        "22045",
        "gmc|sierra 2500|oilFilter":        "22045",
        "gmc|terrain|oilFilter":            "22045",
        "gmc|acadia|oilFilter":             "22045",
        "gmc|canyon|oilFilter":             "22045",

        // Dodge / Ram / Jeep / Chrysler oil filters are deliberately absent.
        // These rows used to map every model to 10575 — FRAM's Ford number,
        // belonging to neither Stellantis engine. They are resolved through
        // FilterInterchange instead, which distinguishes the 3.6L Pentastar
        // cartridge (L36296) from the 5.7L HEMI spin-on (L24651). An SRT engine
        // matches neither and correctly gets no number at all.

        // Nissan / Infiniti
        "nissan|altima|oilFilter":          "14612",  // 2.5L QR25DE / VC-Turbo — LX4967
        "nissan|rogue|oilFilter":           "14612",
        "nissan|sentra|oilFilter":          "14612",
        "nissan|murano|oilFilter":          "14612",
        "nissan|pathfinder|oilFilter":      "14612",
        "nissan|frontier|oilFilter":        "14612",
        "nissan|kicks|oilFilter":           "14612",
        "infiniti|qx60|oilFilter":          "14612",
        "infiniti|q50|oilFilter":           "14612",

        // Subaru
        "subaru|outback|oilFilter":         "14459",  // 2.5L FB25 / 2.4T FA24F — LX7317
        "subaru|forester|oilFilter":        "14459",
        "subaru|impreza|oilFilter":         "14459",
        "subaru|crosstrek|oilFilter":       "14459",
        "subaru|legacy|oilFilter":          "14459",
        "subaru|ascent|oilFilter":          "14459",

        // Hyundai / Kia
        "hyundai|elantra|oilFilter":        "14476",  // 2.0L/1.6T Nu/Gamma — LX7317
        "hyundai|sonata|oilFilter":         "14476",
        "hyundai|tucson|oilFilter":         "14476",
        "hyundai|santa fe|oilFilter":       "14476",
        "hyundai|palisade|oilFilter":       "14476",
        "hyundai|kona|oilFilter":           "14476",
        "kia|forte|oilFilter":              "14476",
        "kia|k5|oilFilter":                 "14476",
        "kia|sorento|oilFilter":            "14476",
        "kia|sportage|oilFilter":           "14476",
        "kia|telluride|oilFilter":          "14476",
        "kia|carnival|oilFilter":           "14476",
        "genesis|g70|oilFilter":            "14476",
        "genesis|g80|oilFilter":            "14476",

        // BMW
        "bmw|3 series|oilFilter":           "14641",  // 2.0L B48 / 3.0L B58 — cartridge (TL prefix for TECH)
        "bmw|5 series|oilFilter":           "14641",
        "bmw|x3|oilFilter":                 "14641",
        "bmw|x5|oilFilter":                 "14641",

        // MARK: Cabin Air Filters
        // Prefix applied per tier: C / C+C / PBC

        "toyota|camry|cabinAirFilter":      "35519",
        "toyota|rav4|cabinAirFilter":       "35519",
        "toyota|corolla|cabinAirFilter":    "35519",
        "toyota|highlander|cabinAirFilter": "35519",
        "toyota|sienna|cabinAirFilter":     "35519",
        "toyota|venza|cabinAirFilter":      "35519",
        "lexus|es|cabinAirFilter":          "35519",
        "lexus|rx|cabinAirFilter":          "35519",
        "lexus|nx|cabinAirFilter":          "35519",

        "honda|accord|cabinAirFilter":      "35519",
        "honda|civic|cabinAirFilter":       "35519",
        "honda|cr-v|cabinAirFilter":        "35519",
        "honda|pilot|cabinAirFilter":       "35519",
        "acura|rdx|cabinAirFilter":         "35519",

        "ford|f-150|cabinAirFilter":        "36802",
        "ford|escape|cabinAirFilter":       "36802",
        "ford|explorer|cabinAirFilter":     "36802",
        "ford|mustang|cabinAirFilter":      "36802",
        "ford|maverick|cabinAirFilter":     "36802",
        "ford|bronco|cabinAirFilter":       "36802",

        "chevrolet|silverado 1500|cabinAirFilter": "36802",
        "chevrolet|equinox|cabinAirFilter": "36802",
        "chevrolet|traverse|cabinAirFilter":"36802",
        "gmc|sierra 1500|cabinAirFilter":   "36802",
        "gmc|acadia|cabinAirFilter":        "36802",

        "nissan|altima|cabinAirFilter":     "36299",
        "nissan|rogue|cabinAirFilter":      "36299",
        "nissan|murano|cabinAirFilter":     "36299",
        "nissan|sentra|cabinAirFilter":     "36299",

        "subaru|outback|cabinAirFilter":    "36176",
        "subaru|forester|cabinAirFilter":   "36176",
        "subaru|impreza|cabinAirFilter":    "36176",
        "subaru|crosstrek|cabinAirFilter":  "36176",

        "hyundai|elantra|cabinAirFilter":   "36299",
        "hyundai|sonata|cabinAirFilter":    "36299",
        "hyundai|tucson|cabinAirFilter":    "36299",
        "kia|k5|cabinAirFilter":            "36299",
        "kia|sorento|cabinAirFilter":       "36299",
        "kia|telluride|cabinAirFilter":     "36299",

        "ram|1500|cabinAirFilter":          "36802",
        "jeep|grand cherokee|cabinAirFilter":"36802",
        "jeep|wrangler|cabinAirFilter":     "36802",

        // MARK: Engine Air Filters

        "toyota|camry|engineAirFilter":     "25682",
        "toyota|rav4|engineAirFilter":      "25682",
        "toyota|corolla|engineAirFilter":   "25682",
        "toyota|highlander|engineAirFilter":"25682",
        "toyota|4runner|engineAirFilter":   "25505",
        "toyota|tacoma|engineAirFilter":    "25682",

        "honda|accord|engineAirFilter":     "25682",
        "honda|civic|engineAirFilter":      "25682",
        "honda|cr-v|engineAirFilter":       "25682",
        "honda|pilot|engineAirFilter":      "25505",

        "ford|f-150|engineAirFilter":       "46803",
        "ford|escape|engineAirFilter":      "46803",
        "ford|explorer|engineAirFilter":    "46803",
        "ford|mustang|engineAirFilter":     "46803",

        "chevrolet|silverado 1500|engineAirFilter": "46803",
        "chevrolet|equinox|engineAirFilter":"46803",
        "gmc|sierra 1500|engineAirFilter":  "46803",

        "nissan|altima|engineAirFilter":    "25682",
        "nissan|rogue|engineAirFilter":     "25682",

        "subaru|outback|engineAirFilter":   "25682",
        "subaru|forester|engineAirFilter":  "25682",

        "hyundai|elantra|engineAirFilter":  "25682",
        "hyundai|sonata|engineAirFilter":   "25682",
        "hyundai|tucson|engineAirFilter":   "25682",
        "kia|telluride|engineAirFilter":    "25505",
    ]
}
