import Foundation

// MARK: - FilterInterchange
//
// A single OEM part number identifies an *application* far more precisely than
// a make/model string does: two Camrys of the same year take different filters
// depending on engine, but every vehicle that calls for 90915-YZZF2 takes the
// same filter. So the brand resolvers key off the OEM number the app has
// already established for a vehicle rather than re-deriving fitment from
// make/model, which keeps engine precision intact.
//
// Every number below is a published interchange, verified against
// oilfilter-crossreference.com plus at least one independent listing
// (FinditParts, AutoZone, or a manufacturer catalogue). Nothing here is derived
// or inferred — brand-internal derivations (WIX XP, NAPA Gold, STP Extended
// Life, PG Extended Performance) live in the brand catalogs, which mark them
// as such.
//
// This file is the source-verified core, and it is now the only thing behind
// Purolator's part numbers: the make/model table that used to back them up
// (PurolatorCatalog.knownBases) was audited against 432 published Purolator
// numbers, failed comprehensively, and was removed. A vehicle whose OEM number
// is unknown gets no Purolator number rather than a guessed one.

/// The aftermarket equivalents of one OEM filter part number.
struct FilterInterchangeGroup: Identifiable, Hashable {
    /// OEM part number, uppercased, as the app stores it.
    let oem: String
    let category: FilterCategory
    /// Human-readable description of the engine family this covers.
    let application: String
    /// Lowercased brand key -> part number.
    let parts: [String: String]

    var id: String { "\(oem)|\(category.rawValue)" }
}

enum FilterInterchange {

    /// The interchange group for an OEM number, if the app has one on file.
    static func group(forOEM oem: String?, category: FilterCategory) -> FilterInterchangeGroup? {
        guard let oem else { return nil }
        let key = normalize(oem)
        return groups.first { $0.category == category && normalize($0.oem) == key }
    }

    /// The part number a brand publishes for an OEM application, if known.
    /// Brand matching is fuzzy in the same way the rest of the app is: a
    /// display name like "PurolatorONE™" or "Premium Guard" resolves to its key.
    /// Falls back to the ACC table for oil filter applications the curated set
    /// does not cover. That table declines where its listings for a brand are
    /// different parts rather than tiers of one filter, so this can still return
    /// nil for an application ACC covers — see ACCOilInterchange.
    static func partNumber(brand: String, oem: String?, category: FilterCategory) -> String? {
        guard let group = group(forOEM: oem, category: category) else {
            guard category == .oilFilter else { return nil }
            return ACCOilInterchange.basePartNumber(brand: brand, oem: oem)
        }
        let brandKey = brand.lowercased()
        if let exact = group.parts[brandKey] { return exact }
        if let fuzzy = group.parts.first(where: { brandKey.contains($0.key) })?.value { return fuzzy }
        guard category == .oilFilter else { return nil }
        return ACCOilInterchange.basePartNumber(brand: brand, oem: oem)
    }

    /// Every brand/part pair for an OEM application except the caller's own
    /// brand — used to show a buyer what else fits the same application.
    ///
    /// The curated groups win where they cover an application. Otherwise an oil
    /// filter falls back to the ACC table, whose rows carry several numbers per
    /// brand; those are joined with a slash rather than reduced to one.
    static func siblingParts(excludingBrand brand: String, oem: String?, category: FilterCategory) -> [(brand: String, partNumber: String)] {
        guard let group = group(forOEM: oem, category: category) else {
            guard category == .oilFilter else { return [] }
            return ACCOilInterchange.siblingParts(excludingBrand: brand, oem: oem)
                .map { (brand: $0.brand, partNumber: $0.partNumbers.joined(separator: " / ")) }
        }
        let brandKey = brand.lowercased()
        return group.parts
            .filter { !brandKey.contains($0.key) }
            .map { (brand: displayName(forKey: $0.key), partNumber: $0.value) }
            .sorted { $0.brand.localizedCaseInsensitiveCompare($1.brand) == .orderedAscending }
    }

    /// Every other brand's number for an application, formatted "Brand Number"
    /// for display on a result card. The OEM number leads the list when known,
    /// since it is the one a dealer counter will recognise.
    static func crossReferenceList(excludingBrand brand: String, oem: String?, category: FilterCategory) -> [String] {
        let siblings = siblingParts(excludingBrand: brand, oem: oem, category: category)
        guard !siblings.isEmpty else { return [] }
        // The curated group's own spelling of the OEM number when it has one,
        // otherwise the number the caller looked up.
        guard let oemNumber = group(forOEM: oem, category: category)?.oem ?? oem else { return [] }
        let brandKey = brand.lowercased()
        var entries: [String] = []
        if !brandKey.contains("oem") {
            entries.append("OEM \(oemNumber)")
        }
        entries += siblings.map { "\($0.brand) \($0.partNumber)" }
        return entries
    }

    /// A one-line "what else fits this" summary for a brand's result card,
    /// or nil when the app has no other brands on file for the application.
    static func siblingSummary(excludingBrand brand: String, oem: String?, category: FilterCategory, limit: Int = 4) -> String? {
        let siblings = siblingParts(excludingBrand: brand, oem: oem, category: category)
        guard !siblings.isEmpty else { return nil }
        let listed = siblings.prefix(limit).map { "\($0.brand) \($0.partNumber)" }.joined(separator: ", ")
        let overflow = siblings.count - min(siblings.count, limit)
        let suffix = overflow > 0 ? ", +\(overflow) more" : ""
        return "Also fits this application: \(listed)\(suffix)."
    }

    private static func normalize(_ raw: String) -> String {
        raw.uppercased().unicodeScalars
            .filter { CharacterSet.alphanumerics.contains($0) }
            .map(String.init)
            .joined()
    }

    private static func displayName(forKey key: String) -> String {
        switch key {
        case "fram":          return "FRAM"
        case "wix":           return "WIX"
        case "stp":           return "STP"
        case "premium guard": return "Premium Guard"
        case "mobil":         return "Mobil 1"
        case "bosch":         return "Bosch"
        case "k&n":           return "K&N"
        case "purolator":     return "Purolator"
        case "acdelco":       return "ACDelco"
        default:              return key.capitalized
        }
    }

    // MARK: - Groups

    static let groups: [FilterInterchangeGroup] = [

        // MARK: Oil filters

        FilterInterchangeGroup(
            oem: "90915-YZZF2",
            category: .oilFilter,
            application: "Toyota / Lexus 1.8–2.5L spin-on (Camry 2AR-FE, Corolla, RAV4, Prius, ES)",
            parts: [
                "fram": "PH4967",
                "wix": "51394",
                "purolator": "L14476",
                "mobil": "M1-103",
                "bosch": "72167",
                "k&n": "HP-1003",
                "stp": "S4967"
            ]
        ),
        FilterInterchangeGroup(
            oem: "04152-YZZA1",
            category: .oilFilter,
            application: "Toyota / Lexus 3.5L V6 cartridge (2GR-FE/FKS — Camry V6, Highlander, RX)",
            parts: [
                "fram": "CH9972",
                "wix": "57047",
                "purolator": "L25608",
                "mobil": "M1C-251A",
                "stp": "S9972",
                "premium guard": "PG5608",
                "k&n": "HP-7020",
                "napa": "7047",
                "acdelco": "PF2259",
                "denso": "150-3020"
            ]
        ),
        FilterInterchangeGroup(
            oem: "15400-PLM-A02",
            category: .oilFilter,
            application: "Honda / Acura 1.5–2.4L spin-on (Civic, Accord, CR-V, HR-V)",
            parts: [
                "fram": "PH7317",
                "wix": "51356",
                "purolator": "L14610",
                "mobil": "M1-110A",
                "bosch": "3330",
                "stp": "S7317",
                "premium guard": "PG4610",
                "k&n": "HP-1010",
                "napa": "1356",
                "acdelco": "PF2057",
                "denso": "150-2003",
                "super tech": "ST7317"
            ]
        ),
        FilterInterchangeGroup(
            oem: "FL-500S",
            category: .oilFilter,
            application: "Ford 2.7L/3.5L EcoBoost, 3.3L Ti-VCT, 5.0L Coyote (F-150, Mustang, Explorer, Edge)",
            parts: [
                "fram": "PH10575",
                "wix": "57502",
                "purolator": "L22500",
                "stp": "S10590",
                "premium guard": "PG2500"
            ]
        ),

        FilterInterchangeGroup(
            oem: "68191349AC",
            category: .oilFilter,
            application: "Stellantis 3.6L Pentastar V6 cartridge (Ram 1500, Wrangler, Grand Cherokee, Charger, Durango)",
            parts: [
                "fram": "CH11665",
                "wix": "WL10010",
                "purolator": "L36296"
            ]
        ),
        FilterInterchangeGroup(
            oem: "MO-899",
            category: .oilFilter,
            application: "Stellantis 5.7L HEMI V8 spin-on (Ram 1500, Charger R/T, Durango R/T, Grand Cherokee)",
            parts: [
                "wix": "57899",
                "purolator": "L24651"
            ]
        ),

        // MARK: Cabin air filters

        FilterInterchangeGroup(
            oem: "80292-TBA-A11",
            category: .cabinAirFilter,
            application: "Honda Civic / CR-V cabin air (2016+ platform)",
            parts: [
                "fram": "CF11966",
                "wix": "24513"
            ]
        ),
        FilterInterchangeGroup(
            oem: "87139-06030",
            category: .cabinAirFilter,
            application: "Toyota / Lexus cabin air applications using OEM 87139-06030",
            parts: [
                "fram": "CF10134",
                "wix": "24484",
                // Purolator C35479 is listed as an interchange for this OEM application.
                // Source: https://newparts.com/product/denso/4531011
                "purolator": "C35479"
            ]
        ),
        FilterInterchangeGroup(
            oem: "87139-50100",
            category: .cabinAirFilter,
            application: "Toyota / Lexus cabin air applications using OEM 87139-50100",
            parts: [
                // Purolator lists C35667 and its C / BOSS variants for this OEM family.
                // Cross-reference: https://filterverified.com/brands/toyota/cabin-air-filters/
                "purolator": "C35667"
            ]
        ),

        // MARK: Engine air filters

        FilterInterchangeGroup(
            oem: "17801-0H080",
            category: .engineAirFilter,
            application: "Toyota Camry 2.5L engine air (2018+ A25A)",
            parts: [
                "fram": "CA12051",
                "wix": "49137"
            ]
        ),
        FilterInterchangeGroup(
            // GM 1.4L turbo engine air, Chevrolet Trax and Buick Encore
            // 2013–2022. Source: FRAM CA11501 product page and its interchange
            // table (ACDelco A3184C, GM 95021102, Purolator A26319, WIX WA10255,
            // STP SA11501), https://www.fram.com/fram-extra-guard-air-filter-flex-panel-ca11501
            oem: "95021102",
            category: .engineAirFilter,
            application: "GM 1.4L turbo engine air (Chevrolet Trax, Buick Encore 2013–2022)",
            parts: [
                "fram": "CA11501",
                "acdelco": "A3184C",
                "purolator": "A26319",
                "wix": "WA10255",
                "stp": "SA11501"
            ]
        ),
        FilterInterchangeGroup(
            oem: "17220-5BA-A00",
            category: .engineAirFilter,
            application: "Honda Civic engine air (2016–2018 catalog application)",
            parts: [
                "fram": "CA12060",
                // PurolatorTECH catalog identifies TA29151 for Honda OEM 17220-5BA-A00.
                // Source: https://www.mayasa.com.mx/descargas/catalogos/purolator/purolator_2018_catalogo_filtros.pdf
                "purolator": "TA29151"
            ]
        )
    ]
}
