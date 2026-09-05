import Foundation

// MARK: - Premium Guard (PG) Filters
//
// Premium Guard Inc. also owns ECOGARD, and the two brands number the same
// filter identically apart from the prefix — PG's PA5107 is ECOGARD's XA5107.
// The app already sends cabin-filter shoppers to ECOGARD, so resolving a PG
// number resolves an ECOGARD number for free, and vice versa.
//
//  ┌──────────────────────┬───────────┬───────────┬──────────────────────────┐
//  │ Category             │ PG format │ ECOGARD   │ Notes                    │
//  ├──────────────────────┼───────────┼───────────┼──────────────────────────┤
//  │ Oil                  │ PG####    │ X####     │ Optimal Protection.      │
//  │ Oil, extended        │ PG####EX  │ X####     │ Up to 10,000 mi on syn.  │
//  │ Oil, ultimate synth. │ (catalog) │ —         │ Up to 20,000 mi, 99.5%.  │
//  │ Engine air           │ PA####    │ XA####    │ HIGHFLOW® on some apps.  │
//  │ Cabin air            │ PC####    │ XC####    │ PUREFLOW® on some apps.  │
//  └──────────────────────┴───────────┴───────────┴──────────────────────────┘
//
// Ultimate Synthetic's numbering is not a published transform of the base
// number, so this file never invents one — it names the line and links to the
// PG part look-up instead.
//
// Source: pgfilters.com product catalog (2026).

// MARK: - PremiumGuardLine

enum PremiumGuardLine: String, CaseIterable, Identifiable {
    case optimal            // Optimal Protection — PG####
    case extended           // Extended Protection — PG####EX
    case ultimateSynthetic  // Ultimate Synthetic — number published in PG's catalog only

    var id: String { rawValue }

    var brandName: String {
        switch self {
        case .optimal:           return "Premium Guard"
        case .extended:          return "Premium Guard Extended"
        case .ultimateSynthetic: return "Premium Guard Ultimate Synthetic"
        }
    }

    var shortName: String {
        switch self {
        case .optimal:           return "Optimal"
        case .extended:          return "Extended"
        case .ultimateSynthetic: return "Ultimate Synthetic"
        }
    }

    var tagline: String {
        switch self {
        case .optimal:           return "Optimal Protection — standard drain intervals"
        case .extended:          return "Extended Protection — up to 10,000 miles with synthetic oil"
        case .ultimateSynthetic: return "Ultimate Synthetic — up to 20,000 miles"
        }
    }

    var media: String {
        switch self {
        case .optimal:
            return "Conventional media sized to the OE service interval"
        case .extended:
            return "Extended-life media that traps up to 99% of contaminants"
        case .ultimateSynthetic:
            return "Full-synthetic media capturing 99.5% of contaminants, silicone anti-drainback valve, HNBR gasket, reinforced steel housing"
        }
    }

    /// Suffix appended to the PG base number, or nil when the line's numbers are
    /// not derivable from the base and must come from PG's catalog.
    var oilFilterSuffix: String? {
        switch self {
        case .optimal:           return ""
        case .extended:          return "EX"
        case .ultimateSynthetic: return nil
        }
    }

    func recommendedFor(isHighMileage: Bool, drivingPattern: DrivingPattern?) -> Bool {
        switch self {
        case .optimal:
            return !isHighMileage && drivingPattern == .highway
        case .extended:
            return drivingPattern == .mixed || drivingPattern == .city || drivingPattern == nil
        case .ultimateSynthetic:
            return isHighMileage || drivingPattern == .severe
        }
    }
}

// MARK: - PremiumGuardPartResolver

struct PremiumGuardPartResolver {

    /// Premium Guard recommendations for a vehicle. Oil filters return the
    /// three consumer lines; air and cabin filters return a single entry.
    static func recommendations(
        for vehicle: VehicleSpec,
        category: FilterCategory,
        oemNumber: String? = nil,
        isHighMileage: Bool = false,
        drivingPattern: DrivingPattern? = nil
    ) -> [FilterRecommendation] {
        // PG's wiper blades are not part-numbered in a way this app can resolve.
        guard category != .wiperBlades else { return [] }

        let base = FilterInterchange.partNumber(brand: "premium guard", oem: oemNumber, category: category)
        let lines: [PremiumGuardLine] = category == .oilFilter
            ? PremiumGuardLine.allCases
            : [.optimal]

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

    // MARK: ECOGARD equivalence

    /// ECOGARD is Premium Guard's sibling brand and keeps the same digits:
    /// PG2500 is X2500, PA5107 is XA5107, PC9954 is XC9954.
    static func ecogardNumber(fromPremiumGuard pg: String) -> String? {
        let upper = pg.uppercased().trimmingCharacters(in: .whitespaces)
        // The three prefixes are the same length and mutually exclusive, so a
        // first-match scan is unambiguous.
        let mapping: [(pgPrefix: String, ecogardPrefix: String)] = [
            ("PG", "X"),
            ("PA", "XA"),
            ("PC", "XC")
        ]
        guard let match = mapping.first(where: { upper.hasPrefix($0.pgPrefix) }) else { return nil }
        let remainder = String(upper.dropFirst(match.pgPrefix.count))
        guard !remainder.isEmpty, remainder.first?.isNumber == true else { return nil }
        return "\(match.ecogardPrefix)\(remainder)"
    }

    // MARK: Recommendation assembly

    private static func recommendation(
        line: PremiumGuardLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        base: String?,
        oemNumber: String?,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> FilterRecommendation {
        let partNumber: String? = {
            guard let base else { return nil }
            guard category == .oilFilter else { return base }
            guard let suffix = line.oilFilterSuffix else { return nil }
            return "\(base)\(suffix)"
        }()

        // ECOGARD mirrors PG's base number only — the line suffix is PG's own,
        // so it is stripped before converting rather than carried across.
        let ecogard = base.flatMap(ecogardNumber(fromPremiumGuard:))

        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|premiumguard_\(line.rawValue)",
            brand: line.brandName,
            filterModel: partNumber,
            oemReference: oemNumber,
            confidence: partNumber == nil ? .verify : .likely,
            note: buildNote(
                line: line,
                category: category,
                partNumber: partNumber,
                ecogardBaseNumber: ecogard,
                oemNumber: oemNumber,
                siblingSummary: FilterInterchange.siblingSummary(
                    excludingBrand: "premium guard", oem: oemNumber, category: category
                ),
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            ),
            merchants: merchantOffers(
                line: line,
                vehicle: vehicle,
                category: category,
                partNumber: partNumber,
                ecogardBaseNumber: ecogard
            ),
            crossReferences: FilterInterchange.crossReferenceList(
                excludingBrand: "premium guard", oem: oemNumber, category: category
            )
        )
    }

    static func buildNote(
        line: PremiumGuardLine,
        category: FilterCategory,
        partNumber: String?,
        ecogardBaseNumber: String?,
        oemNumber: String?,
        siblingSummary: String? = nil,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> String {
        var lines: [String] = [line.tagline, line.media]

        switch category {
        case .engineAirFilter:
            lines.append("PG's HIGHFLOW® engine air filters cover many applications — check which line your fitment offers.")
        case .cabinAirFilter:
            lines.append("PG's PUREFLOW® cabin filters add activated carbon for odour control where offered.")
        default:
            break
        }

        if let ecogardBaseNumber {
            switch line {
            case .optimal:
                lines.append("Same filter as ECOGARD \(ecogardBaseNumber) — Premium Guard and ECOGARD are the same manufacturer and share the number.")
            case .extended, .ultimateSynthetic:
                lines.append("ECOGARD covers this application as \(ecogardBaseNumber); its extended-drain equivalent is the SYNTHETIC+ line, which is numbered separately — check ECOGARD's catalog for it.")
            }
        }

        if line == .ultimateSynthetic && partNumber == nil {
            lines.append("Ultimate Synthetic numbers aren't a variation of the base number — look this vehicle up in the PG catalog below to get it.")
        } else if partNumber == nil {
            if let oemNumber {
                lines.append("No PG number on file for this application. Cross-reference OEM \(oemNumber) in the PG part look-up below.")
            } else {
                lines.append("Use the PG part look-up below — it takes a part number, VIN, or year/make/model.")
            }
        }

        if line.recommendedFor(isHighMileage: isHighMileage, drivingPattern: drivingPattern) {
            lines.append("✓ Recommended for your driving profile.")
        }

        if let siblingSummary {
            lines.append(siblingSummary)
        }

        return lines.joined(separator: "\n")
    }

    // MARK: Merchant offers

    static func merchantOffers(
        line: PremiumGuardLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        partNumber: String?,
        ecogardBaseNumber: String?
    ) -> [MerchantOffer] {
        let vehicleQuery = "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.engine) \(category.searchTerm) Premium Guard"
        let searchQuery = partNumber.map { "Premium Guard \($0) \(category.searchTerm)" } ?? vehicleQuery
        let suffix = "\(line.rawValue)-\(category.rawValue)"

        var offers: [MerchantOffer] = [
            MerchantOffer(
                id: "pg-part-lookup-\(suffix)",
                merchant: "PG Part Look-Up",
                subtitle: "Official — part number, VIN, or vehicle",
                url: ExternalLinks.premiumGuardCatalog,
                isAffiliate: false
            ),
            MerchantOffer(
                id: "pg-line-\(suffix)",
                merchant: "PG \(line.shortName)",
                subtitle: "Product line details",
                url: ExternalLinks.premiumGuardLine(for: category),
                isAffiliate: false
            )
        ]

        if let ecogardBaseNumber {
            offers.append(MerchantOffer(
                id: "ecogard-equivalent-\(suffix)",
                merchant: "ECOGARD",
                subtitle: "Same application — \(ecogardBaseNumber)",
                url: ExternalLinks.sourceSearch(
                    domain: "ecogard.com",
                    query: "\(ecogardBaseNumber) \(category.searchTerm)"
                ),
                isAffiliate: false
            ))
        }

        offers += [
            MerchantOffer(
                id: "amazon-pg-\(suffix)",
                merchant: "Amazon",
                subtitle: partNumber.map { "Search \($0)" } ?? "Affiliate",
                url: partNumber == nil
                    ? ExternalLinks.amazonReferralBase
                    : ExternalLinks.sourceSearch(domain: "amazon.com", query: searchQuery),
                isAffiliate: partNumber == nil
            ),
            MerchantOffer(
                id: "walmart-pg-\(suffix)",
                merchant: "Walmart",
                subtitle: "Widely stocked",
                url: ExternalLinks.sourceSearch(domain: "walmart.com", query: searchQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "rockauto-pg-\(suffix)",
                merchant: "RockAuto",
                subtitle: "Catalog lookup by vehicle",
                url: ExternalLinks.sourceSearch(domain: "rockauto.com", query: vehicleQuery),
                isAffiliate: false
            )
        ]

        if category == .oilFilter, let partNumber {
            offers.append(MerchantOffer(
                id: "pg-cross-reference-\(suffix)",
                merchant: "Cross Reference",
                subtitle: "Equivalents for \(partNumber)",
                url: ExternalLinks.oilFilterCrossReferenceSearch(model: partNumber),
                isAffiliate: false
            ))
        }

        return offers
    }
}
