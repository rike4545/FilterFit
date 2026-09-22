import Foundation

// MARK: - WIX Filters
//
// WIX's number is worth more than the box it comes in, because NAPA sells the
// same filter under its own label with a number derived directly from the WIX
// one. A buyer standing in a NAPA store with a WIX number can walk out with the
// right filter, and that conversion is the single most useful thing this app
// can tell a WIX shopper — so it is computed here rather than tabulated.
//
//  ┌──────────────────┬────────────────────┬──────────────────────────────────┐
//  │ Line             │ Format             │ Notes                            │
//  ├──────────────────┼────────────────────┼──────────────────────────────────┤
//  │ WIX              │ 51394              │ Standard media.                  │
//  │ WIX XP           │ 51394XP            │ Synthetic media, extended drain.  │
//  │ NAPA Gold        │ 1394               │ WIX number, leading digit dropped.│
//  │ NAPA Platinum    │ 41394              │ "4" + the NAPA Gold number.       │
//  └──────────────────┴────────────────────┴──────────────────────────────────┘
//
// Number families by category: oil 51###/57###, cabin air 24###,
// engine air 46###/49###.

// MARK: - WIXLine

enum WIXLine: String, CaseIterable, Identifiable {
    case standard   // WIX
    case xp         // WIX XP

    var id: String { rawValue }

    var brandName: String {
        switch self {
        case .standard: return "WIX"
        case .xp:       return "WIX XP"
        }
    }

    var tagline: String {
        switch self {
        case .standard: return "OE-grade media — the filter NAPA sells as NAPA Gold"
        case .xp:       return "Synthetic media built for extended drain intervals"
        }
    }

    var media: String {
        switch self {
        case .standard: return "Enhanced cellulose media, silicone anti-drainback valve on applications that call for one"
        case .xp:       return "Full-synthetic media with a wire-backed element and silicone anti-drainback valve"
        }
    }

    /// Suffix appended to the WIX base number.
    var partNumberSuffix: String {
        switch self {
        case .standard: return ""
        case .xp:       return "XP"
        }
    }

    /// The NAPA line that carries this WIX line.
    var napaLineName: String {
        switch self {
        case .standard: return "NAPA Gold"
        case .xp:       return "NAPA Platinum"
        }
    }

    func recommendedFor(isHighMileage: Bool, drivingPattern: DrivingPattern?) -> Bool {
        switch self {
        case .standard:
            return !isHighMileage && (drivingPattern == .mixed || drivingPattern == .highway || drivingPattern == nil)
        case .xp:
            return isHighMileage || drivingPattern == .severe || drivingPattern == .city
        }
    }
}

// MARK: - WIXPartResolver

struct WIXPartResolver {

    /// WIX recommendations for a vehicle. Oil filters return both lines; the
    /// XP line is an oil-filter line, so air and cabin filters return a single
    /// standard-line entry.
    ///
    /// `oemNumber` comes from the app's engine-aware resolution, and is what
    /// the WIX number is looked up against.
    static func recommendations(
        for vehicle: VehicleSpec,
        category: FilterCategory,
        oemNumber: String? = nil,
        knownWIXNumber: String? = nil,
        isHighMileage: Bool = false,
        drivingPattern: DrivingPattern? = nil
    ) -> [FilterRecommendation] {
        // Wipers and tires are sized, not part-numbered — nothing here applies.
        guard category.isPartNumbered else { return [] }

        let base = baseNumber(for: category, oemNumber: oemNumber, knownWIXNumber: knownWIXNumber)
        let lines: [WIXLine] = category == .oilFilter ? WIXLine.allCases : [.standard]

        return lines.map { line in
            recommendation(
                line: line,
                vehicle: vehicle,
                category: category,
                base: base,
                oemNumber: oemNumber,
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            )
        }
    }

    // MARK: Part number resolution

    static func baseNumber(for category: FilterCategory, oemNumber: String?, knownWIXNumber: String?) -> String? {
        if let knownWIXNumber, !knownWIXNumber.isEmpty { return knownWIXNumber }
        return FilterInterchange.partNumber(brand: "wix", oem: oemNumber, category: category)
    }

    /// NAPA Gold numbers are the WIX number with the leading digit dropped:
    /// WIX 51394 is NAPA Gold 1394, WIX 57502 is NAPA Gold 7502.
    ///
    /// Only applied to oil filters — that is the application the conversion is
    /// documented for, and a wrong number in a parts store is worse than none.
    static func napaGoldNumber(fromWIX wix: String, category: FilterCategory) -> String? {
        guard category == .oilFilter else { return nil }
        let trimmed = wix.uppercased().trimmingCharacters(in: .whitespaces)
        let digits = trimmed.prefix { $0.isNumber }
        guard digits.count == 5, trimmed.count == digits.count else { return nil }
        return String(digits.dropFirst())
    }

    /// NAPA Platinum — NAPA's name for the WIX XP filter — prefixes the NAPA
    /// Gold number with a 4: WIX 51315XP is NAPA Platinum 41315.
    static func napaPlatinumNumber(fromGold gold: String) -> String {
        "4\(gold)"
    }

    static func napaNumber(forLine line: WIXLine, wixBase: String, category: FilterCategory) -> String? {
        guard let gold = napaGoldNumber(fromWIX: wixBase, category: category) else { return nil }
        switch line {
        case .standard: return gold
        case .xp:       return napaPlatinumNumber(fromGold: gold)
        }
    }

    // MARK: Recommendation assembly

    private static func recommendation(
        line: WIXLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        base: String?,
        oemNumber: String?,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> FilterRecommendation {
        let partNumber = base.map { "\($0)\(line.partNumberSuffix)" }
        let napa = base.flatMap { napaNumber(forLine: line, wixBase: $0, category: category) }

        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|wix_\(line.rawValue)",
            brand: line.brandName,
            filterModel: partNumber,
            oemReference: oemNumber,
            confidence: base == nil ? .verify : .likely,
            note: buildNote(
                line: line,
                category: category,
                partNumber: partNumber,
                napaNumber: napa,
                oemNumber: oemNumber,
                siblingSummary: FilterInterchange.siblingSummary(
                    excludingBrand: "wix", oem: oemNumber, category: category
                ),
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            ),
            merchants: merchantOffers(
                line: line,
                vehicle: vehicle,
                category: category,
                partNumber: partNumber,
                napaNumber: napa
            ),
            crossReferences: FilterInterchange.crossReferenceList(
                excludingBrand: "wix", oem: oemNumber, category: category
            )
        )
    }

    static func buildNote(
        line: WIXLine,
        category: FilterCategory,
        partNumber: String?,
        napaNumber: String?,
        oemNumber: String?,
        siblingSummary: String? = nil,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> String {
        var lines: [String] = [line.tagline, line.media]

        if let napaNumber, let partNumber {
            lines.append("Same filter at NAPA: \(line.napaLineName) \(napaNumber) — NAPA relabels WIX \(partNumber), so either number gets you the same part.")
        } else if partNumber != nil {
            lines.append("NAPA sells this filter as \(line.napaLineName); look the WIX number up at napaonline.com to get NAPA's number for it.")
        }

        if line == .xp {
            lines.append("XP is a media upgrade, not a different fitment — it shares the base number with the standard WIX filter.")
        }

        if line.recommendedFor(isHighMileage: isHighMileage, drivingPattern: drivingPattern) {
            lines.append("✓ Recommended for your driving profile.")
        }

        if partNumber == nil {
            if let oemNumber {
                lines.append("No WIX number on file for this application. Cross-reference OEM \(oemNumber) on the WIX Filter Finder below.")
            } else {
                lines.append("Use the WIX Filter Finder below to confirm the exact part number for this vehicle.")
            }
        } else {
            lines.append("Confirm fitment on the WIX Filter Finder before buying.")
        }

        if let siblingSummary {
            lines.append(siblingSummary)
        }

        return lines.joined(separator: "\n")
    }

    // MARK: Merchant offers

    static func merchantOffers(
        line: WIXLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        partNumber: String?,
        napaNumber: String?
    ) -> [MerchantOffer] {
        let vehicleQuery = "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.engine) \(category.searchTerm) WIX"
        let searchQuery = partNumber.map { "WIX \($0) \(category.searchTerm)" } ?? vehicleQuery
        let suffix = "\(line.rawValue)-\(category.rawValue)"

        var offers: [MerchantOffer] = [
            // The official finder covers every category, not just oil.
            MerchantOffer(
                id: "wix-finder-\(suffix)",
                merchant: "WIX Filter Finder",
                subtitle: "Official — confirm fitment",
                url: ExternalLinks.wixFinder,
                isAffiliate: false
            )
        ]

        // NAPA carries the identical filter; when the number converts, search it
        // directly so the user can price both.
        offers.append(MerchantOffer(
            id: "napa-wix-\(suffix)",
            merchant: "NAPA",
            subtitle: napaNumber.map { "\(line.napaLineName) \($0)" } ?? "Same filter, NAPA label",
            url: ExternalLinks.sourceSearch(
                domain: "napaonline.com",
                query: napaNumber.map { "\(line.napaLineName) \($0) \(category.searchTerm)" } ?? vehicleQuery
            ),
            isAffiliate: false
        ))

        offers += [
            MerchantOffer(
                id: "amazon-wix-\(suffix)",
                merchant: "Amazon",
                subtitle: partNumber.map { "Search \($0)" } ?? "Affiliate",
                url: partNumber == nil
                    ? ExternalLinks.amazonReferralBase
                    : ExternalLinks.sourceSearch(domain: "amazon.com", query: searchQuery),
                isAffiliate: partNumber == nil
            ),
            MerchantOffer(
                id: "advance-wix-\(suffix)",
                merchant: "Advance Auto",
                subtitle: "Carries WIX and Carquest-branded WIX",
                url: ExternalLinks.sourceSearch(domain: "advanceautoparts.com", query: searchQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "rockauto-wix-\(suffix)",
                merchant: "RockAuto",
                subtitle: "Catalog lookup by vehicle",
                url: ExternalLinks.sourceSearch(domain: "rockauto.com", query: vehicleQuery),
                isAffiliate: false
            )
        ]

        if category == .oilFilter, let partNumber {
            offers.append(MerchantOffer(
                id: "wix-cross-reference-\(suffix)",
                merchant: "Cross Reference",
                subtitle: "Equivalents for \(partNumber)",
                url: ExternalLinks.oilFilterCrossReferenceSearch(model: partNumber),
                isAffiliate: false
            ))
        }

        return offers
    }
}
