import Foundation

// MARK: - STP Filters
//
// STP filters are built by Champion Laboratories (First Brands Group) — the
// same house that builds FRAM and Luber-finer. That shared parentage is what
// makes STP resolvable at all: STP's spin-on oil filters carry the Champion/
// FRAM spin-on number with an "S" prefix (FRAM PH7317 -> STP S7317, verified
// against AutoZone's catalog), and STP's cabin filters carry Luber-finer's
// CAF numbering.
//
//  ┌───────────────────┬─────────┬─────────────────────────────────────────────┐
//  │ Line              │ Format  │ Notes                                       │
//  ├───────────────────┼─────────┼─────────────────────────────────────────────┤
//  │ STP Oil Filter    │ S####   │ Spin-on. Conventional media.                │
//  │ STP Extended Life │ S####XL │ Synthetic media, up to 99% efficiency.      │
//  │ STP Engine Air    │ SA####  │ Own number series — NOT the FRAM CA number. │
//  │ STP Cabin Air     │ CAF#### │ Shares Luber-finer's CAF series.           │
//  └───────────────────┴─────────┴─────────────────────────────────────────────┘
//
// The "S" + FRAM-digits rule holds for spin-on canisters only. Cartridge
// elements (FRAM "CH") and both air series use their own numbering, so this
// file refuses to derive those and sends the user to the finder instead.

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
    /// `oemNumber` and `framNumber` come from the app's already-resolved,
    /// engine-aware data — passing them in keeps this file from re-deriving
    /// fitment and getting it wrong.
    static func recommendations(
        for vehicle: VehicleSpec,
        category: FilterCategory,
        oemNumber: String? = nil,
        framNumber: String? = nil,
        isHighMileage: Bool = false,
        drivingPattern: DrivingPattern? = nil
    ) -> [FilterRecommendation] {
        // STP does not make wiper blades.
        guard category != .wiperBlades else { return [] }

        let resolved = resolvePartNumber(for: category, oemNumber: oemNumber, framNumber: framNumber)

        guard category == .oilFilter else {
            return [recommendation(
                line: .standard,
                vehicle: vehicle,
                category: category,
                resolved: resolved,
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
                resolved: resolved,
                oemNumber: oemNumber,
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            )
        }
    }

    // MARK: Part number resolution

    /// How an STP number was arrived at, so the note and the confidence rating
    /// can tell the truth about it.
    enum Source {
        case published          // STP's own catalogued number
        case derivedFromFRAM(String)   // "S" + the shared Champion/FRAM spin-on digits
        case unknown
    }

    struct Resolved {
        let base: String?
        let source: Source
    }

    static func resolvePartNumber(for category: FilterCategory, oemNumber: String?, framNumber: String?) -> Resolved {
        if let published = FilterInterchange.partNumber(brand: "stp", oem: oemNumber, category: category) {
            return Resolved(base: published, source: .published)
        }
        // The "S" + FRAM-digits rule is a spin-on-only relationship.
        if category == .oilFilter, let framNumber, let derived = derivedOilNumber(fromFRAM: framNumber) {
            return Resolved(base: derived, source: .derivedFromFRAM(framNumber))
        }
        return Resolved(base: nil, source: .unknown)
    }

    /// Converts a FRAM spin-on number to its STP equivalent, or returns nil when
    /// the FRAM number is not a spin-on canister (cartridges and air filters do
    /// not follow this pattern and must not be guessed).
    static func derivedOilNumber(fromFRAM framNumber: String) -> String? {
        let upper = framNumber.uppercased().trimmingCharacters(in: .whitespaces)
        let spinOnPrefixes = ["XG", "TG", "PH"]   // Ultra Synthetic, Tough Guard, Extra Guard
        guard let matchedPrefix = spinOnPrefixes.first(where: { upper.hasPrefix($0) }) else { return nil }

        let remainder = String(upper.dropFirst(matchedPrefix.count))
        // STP mirrors the digits only; a trailing letter (PH7317A) marks a
        // FRAM-specific variant that does not carry across.
        let digits = remainder.prefix { $0.isNumber }
        guard digits.count >= 3 else { return nil }
        return "S\(digits)"
    }

    // MARK: Recommendation assembly

    private static func recommendation(
        line: STPLine,
        vehicle: VehicleSpec,
        category: FilterCategory,
        resolved: Resolved,
        oemNumber: String?,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> FilterRecommendation {
        let partNumber = resolved.base.map { base in
            category == .oilFilter ? "\(base)\(line.oilFilterSuffix)" : base
        }

        return FilterRecommendation(
            id: "\(vehicle.id)|\(category.rawValue)|stp_\(line.rawValue)",
            brand: line.brandName,
            filterModel: partNumber,
            oemReference: oemNumber,
            confidence: confidence(for: resolved.source),
            note: buildNote(
                line: line,
                category: category,
                partNumber: partNumber,
                source: resolved.source,
                oemNumber: oemNumber,
                siblingSummary: FilterInterchange.siblingSummary(
                    excludingBrand: "stp", oem: oemNumber, category: category
                ),
                isHighMileage: isHighMileage,
                drivingPattern: drivingPattern
            ),
            merchants: merchantOffers(
                line: line, vehicle: vehicle, category: category, partNumber: partNumber
            )
        )
    }

    private static func confidence(for source: Source) -> FitConfidence {
        switch source {
        case .published:        return .likely
        case .derivedFromFRAM:  return .likely
        case .unknown:          return .verify
        }
    }

    static func buildNote(
        line: STPLine,
        category: FilterCategory,
        partNumber: String?,
        source: Source,
        oemNumber: String?,
        siblingSummary: String? = nil,
        isHighMileage: Bool,
        drivingPattern: DrivingPattern?
    ) -> String {
        var lines: [String] = [line.tagline]

        switch source {
        case .published:
            lines.append("Published STP number for this application.")
        case .derivedFromFRAM(let framNumber):
            lines.append("STP and FRAM are both built by Champion Laboratories, and STP mirrors the spin-on number with an S prefix — so FRAM \(framNumber) is STP \(partNumber ?? "S…"). Confirm before buying.")
        case .unknown:
            switch category {
            case .engineAirFilter:
                lines.append("STP engine air filters use their own SA number series rather than a cross of the oil-filter number, so it can't be derived here.")
            case .cabinAirFilter:
                lines.append("STP cabin air filters use the CAF number series shared with Luber-finer.")
            default:
                lines.append("No STP number on file for this application yet.")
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
