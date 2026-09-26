import Foundation

// MARK: - STP Filters
//
// STP filters are built by Champion Laboratories (First Brands Group), the same
// house that builds FRAM and Luber-finer.
//
//  ┌───────────────────┬─────────┬─────────────────────────────────────────────┐
//  │ Line              │ Format  │ Notes                                       │
//  ├───────────────────┼─────────┼─────────────────────────────────────────────┤
//  │ STP Oil Filter    │ S####   │ Spin-on. Conventional media.                │
//  │ STP Extended Life │ S####XL │ Synthetic media, up to 99% efficiency.      │
//  │ STP Engine Air    │ SA####  │ Own number series.                          │
//  │ STP Cabin Air     │ CAF#### │ Shares Luber-finer's CAF series.            │
//  └───────────────────┴─────────┴─────────────────────────────────────────────┘
//
// Only the XL suffix is derived here. An earlier version of this file also
// derived the base number as "S" + the digits of FRAM's spin-on number, on the
// strength of FRAM PH7317 <-> STP S7317. That coincidence does not generalise:
// FRAM PH10575 is STP S10590, not S10575, and Toyota's 90915-YZZF2 is FRAM
// PH4967 / STP S4967 — same digits in one family, different digits in the next.
// Base numbers therefore come only from FilterInterchange, where each one is a
// published cross-reference; anything else defers to the finder.

// MARK: - STPLine

enum STPLine: String, CaseIterable, Identifiable {
    case standard        // STP Oil Filter — S####
    case extendedLife    // STP Extended Life — S####XL

    var id: String { rawValue }

    var brandName: String {
        switch self {
        case .standard:     return "STP"
        case .extendedLife: return "STP Extended Life"
        }
    }

    var tagline: String {
        switch self {
        case .standard:     return "Conventional-media spin-on for standard drain intervals"
        case .extendedLife: return "Synthetic media — up to 99% filtration efficiency"
        }
    }

    /// Suffix appended to the shared numeric base for oil filters.
    var oilFilterSuffix: String {
        switch self {
        case .standard:     return ""
        case .extendedLife: return "XL"
        }
    }

    /// Extended Life earns its premium on long synthetic drains, hard duty and
    /// worn engines; the standard can is the right call for short intervals.
    func recommendedFor(isHighMileage: Bool, drivingPattern: DrivingPattern?) -> Bool {
        switch self {
        case .standard:
            return !isHighMileage && (drivingPattern == .highway || drivingPattern == .mixed)
        case .extendedLife:
            return isHighMileage || drivingPattern == .severe || drivingPattern == .city
        }
    }
}

// MARK: - STPPartResolver

struct STPPartResolver {

    /// STP recommendations for a vehicle. Oil filters return both lines
    /// (standard and Extended Life share a base number, so the choice is a
    /// media/interval decision rather than a fitment one); air and cabin
    /// filters return a single entry.
    ///
    /// `oemNumber` comes from the app's already-resolved, engine-aware data —
    /// passing it in keeps this file from re-deriving fitment and getting it
    /// wrong.
    static func recommendations(
        for vehicle: VehicleSpec,
        category: FilterCategory,
        oemNumber: String? = nil,
        isHighMileage: Bool = false,
        drivingPattern: DrivingPattern? = nil
    ) -> [FilterRecommendation] {
        // Wipers and tires are sized, not part-numbered — nothing here applies.
        guard category.isPartNumbered else { return [] }

        let base = FilterInterchange.partNumber(brand: "stp", oem: oemNumber, category: category)

        guard category == .oilFilter else {
            return [recommendation(
                line: .standard,
                vehicle: vehicle,
                category: category,
                base: base,
                oemNumber: oemNumber,
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            )]
        }

        return STPLine.allCases.map { line in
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

    // MARK: Recommendation assembly

    private static func recommendation(
        line: STPLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        base: String?,
        oemNumber: String?,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> FilterRecommendation {
        let partNumber = base.map { number in
            category == .oilFilter ? "\(number)\(line.oilFilterSuffix)" : number
        }

        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|stp_\(line.rawValue)",
            brand: line.brandName,
            filterModel: partNumber,
            oemReference: oemNumber,
            confidence: partNumber == nil ? .verify : .likely,
            note: buildNote(
                line: line,
                category: category,
                partNumber: partNumber,
                oemNumber: oemNumber,
                siblingSummary: FilterInterchange.siblingSummary(
                    excludingBrand: "stp", oem: oemNumber, category: category
                ),
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            ),
            merchants: merchantOffers(
                line: line, vehicle: vehicle, category: category, partNumber: partNumber
            ),
            crossReferences: FilterInterchange.crossReferenceList(
                excludingBrand: "stp", oem: oemNumber, category: category
            )
        )
    }

    static func buildNote(
        line: STPLine,
        category: FilterCategory,
        partNumber: String?,
        oemNumber: String?,
        siblingSummary: String? = nil,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> String {
        var lines: [String] = [line.tagline]

        if partNumber != nil {
            lines.append("Published STP cross-reference for this application.")
        } else {
            switch category {
            case .engineAirFilter:
                lines.append("STP engine air filters use their own SA number series.")
            case .cabinAirFilter:
                lines.append("STP cabin air filters use the CAF number series shared with Luber-finer.")
            default:
                lines.append("No published STP number on file for this application yet. STP's numbers do not track FRAM's, so there is nothing safe to derive one from.")
            }
            if let oemNumber {
                lines.append("Cross-reference OEM \(oemNumber) at the finder below.")
            }
        }

        if category == .oilFilter {
            switch line {
            case .standard:
                lines.append("Right choice for conventional oil and factory-length intervals.")
            case .extendedLife:
                lines.append("Synthetic media for extended drains. Match the filter's rating to your oil's interval — an extended-life filter does not extend a conventional oil's life.")
            }
        }

        if line.recommendedFor(isHighMileage: isHighMileage, drivingPattern: drivingPattern) {
            lines.append("✓ Recommended for your driving profile.")
        }

        if partNumber == nil {
            lines.append("Use the STP catalog or a retailer's year/make/model lookup to confirm the exact part number.")
        }

        if let siblingSummary {
            lines.append(siblingSummary)
        }

        return lines.joined(separator: "\n")
    }

    // MARK: Merchant offers

    static func merchantOffers(
        line: STPLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        partNumber: String?
    ) -> [MerchantOffer] {
        let vehicleQuery = "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.engine) \(category.searchTerm) STP"
        let searchQuery = partNumber.map { "STP \($0) \(category.searchTerm)" } ?? vehicleQuery
        let suffix = "\(line.rawValue)-\(category.rawValue)"

        var offers: [MerchantOffer] = [
            MerchantOffer(
                id: "stp-products-\(suffix)",
                merchant: "STP Products",
                subtitle: "Official product line reference",
                url: ExternalLinks.stpProducts,
                isAffiliate: false
            ),
            // Walmart is STP's primary retail channel — put it ahead of the rest.
            MerchantOffer(
                id: "walmart-stp-\(suffix)",
                merchant: "Walmart",
                subtitle: partNumber.map { "Search \($0)" } ?? "Widest STP selection",
                url: ExternalLinks.sourceSearch(domain: "walmart.com", query: searchQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "autozone-stp-\(suffix)",
                merchant: "AutoZone",
                subtitle: "In-store pickup available",
                url: ExternalLinks.sourceSearch(domain: "autozone.com", query: searchQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "amazon-stp-\(suffix)",
                merchant: "Amazon",
                subtitle: partNumber.map { "Search \($0)" } ?? "Affiliate",
                url: partNumber == nil
                    ? ExternalLinks.amazonReferralBase
                    : ExternalLinks.sourceSearch(domain: "amazon.com", query: searchQuery),
                isAffiliate: partNumber == nil
            ),
            MerchantOffer(
                id: "advance-stp-\(suffix)",
                merchant: "Advance Auto",
                subtitle: "Same-day pickup",
                url: ExternalLinks.sourceSearch(domain: "advanceautoparts.com", query: searchQuery),
                isAffiliate: false
            ),
            MerchantOffer(
                id: "rockauto-stp-\(suffix)",
                merchant: "RockAuto",
                subtitle: "Catalog lookup by vehicle",
                url: ExternalLinks.sourceSearch(domain: "rockauto.com", query: vehicleQuery),
                isAffiliate: false
            )
        ]

        if category == .oilFilter, let partNumber {
            offers.append(MerchantOffer(
                id: "stp-cross-reference-\(suffix)",
                merchant: "Cross Reference",
                subtitle: "Equivalents for \(partNumber)",
                url: ExternalLinks.oilFilterCrossReferenceSearch(model: partNumber),
                isAffiliate: false
            ))
        }

        return offers
    }
}
