import Foundation

// MARK: - GMTurboOilHousing
//
// The first-generation GM 1.4L turbo (LUV/LUJ) in the Chevrolet Trax, Buick
// Encore, Chevrolet Sonic and 2011–2015 Chevrolet Cruze was built with one of
// two oil filter housings, and they take different cartridges:
//
// - Hengst housing: black, smooth cap (marked HENGST). Bypass valve is in the
//   housing. ACDelco PF2257G.
// - UFI housing: dark brown, ribbed cap. Bypass valve is in the filter.
//   ACDelco PF2263G.
//
// The cartridges are not interchangeable, and GM says the VIN cannot tell the
// housings apart. So the honest answer for these engines is "look at the cap",
// never a single part number — and never the PF64 spin-on that the broader GM
// Ecotec turbo group used to give them.
//
// Sources (retrieved 2026-12-11):
// - GM bulletin 17-NA-184 (Aug 2020), on NHTSA:
//   https://static.nhtsa.gov/odi/tsbs/2020/MC-10180295-9999.pdf
// - WIX product alert (57674 is for the Hengst housing only):
//   https://www.wixfilters.com/content/dam/website/wix/technical-bulletins/GM%201.4L%20Oil%20Filter%20Product%20Alert%20%20English.pdf
// - FRAM CH10246 (Hengst) and CH12246 (UFI) product pages and their
//   interchange tables:
//   https://www.fram.com/fram-extra-guard-oil-filter-cartridge-ch10246
//   https://www.fram.com/fram-extra-guard-oil-filter-cartridge-ch12246
//
// Mobil 1 M1C-257A comes from FRAM's interchange table for CH10246; Mobil's own
// product page lists no applications, so it is shown as a cross-reference to
// confirm, not a verified fit. FRAM lists no Mobil 1 number for the UFI filter.

enum GMTurboOilHousing {

    /// One housing and the cartridges published for it.
    struct Housing: Hashable {
        let cap: String
        let manufacturer: String
        let parts: [CrossRefPart]
    }

    static let hengst = Housing(
        cap: "Black, smooth cap (marked HENGST)",
        manufacturer: "Hengst",
        parts: [
            CrossRefPart(brand: "OEM (ACDelco)", partNumber: "PF2257G"),
            CrossRefPart(brand: "FRAM", partNumber: "CH10246"),
            CrossRefPart(brand: "Mobil 1", partNumber: "M1C-257A"),
            CrossRefPart(brand: "Purolator", partNumber: "L15839"),
            CrossRefPart(brand: "PurolatorONE", partNumber: "PL15839"),
            CrossRefPart(brand: "PurolatorBOSS", partNumber: "PBL15839"),
            CrossRefPart(brand: "WIX", partNumber: "57674"),
            CrossRefPart(brand: "K&N", partNumber: "HP-7027"),
            CrossRefPart(brand: "STP", partNumber: "S10246")
        ]
    )

    static let ufi = Housing(
        cap: "Dark brown, ribbed cap (UFI)",
        manufacturer: "UFI",
        parts: [
            CrossRefPart(brand: "OEM (ACDelco)", partNumber: "PF2263G"),
            CrossRefPart(brand: "FRAM", partNumber: "CH12246"),
            CrossRefPart(brand: "Purolator", partNumber: "L29177"),
            CrossRefPart(brand: "WIX", partNumber: "WL10283")
        ]
    )

    static let housings = [hengst, ufi]

    /// True when this vehicle's engine is the first-generation GM 1.4L turbo
    /// whose oil filter depends on the housing. An unspecified engine counts
    /// only when every engine the model offers that year is that 1.4L turbo
    /// (a Trax or an Encore), so a Sonic with its 1.8L option is left alone.
    static func applies(make: String, model: String, engine: String, year: Int, offeredEngines: [String] = []) -> Bool {
        guard isCoveredModel(make: make, model: model, year: year) else { return false }
        if isUnspecified(engine) {
            let known = offeredEngines.filter { !isUnspecified($0) }
            return !known.isEmpty && known.allSatisfy(isSmallTurbo)
        }
        return isSmallTurbo(engine)
    }

    /// Years past GM's bulletin, which covers 2013–2020 models. FRAM still lists
    /// the Hengst cartridge for 2021, and the engine carried on through 2022.
    static func isBeyondBulletin(year: Int) -> Bool { year > 2020 }

    private static func isCoveredModel(make: String, model: String, year: Int) -> Bool {
        let make = make.lowercased().trimmingCharacters(in: .whitespaces)
        let model = model.lowercased().trimmingCharacters(in: .whitespaces)
        switch (make, model) {
        case ("chevrolet", "trax"), ("buick", "encore"):
            // The 2024+ Trax and the Encore GX use other engines and filters.
            return (2013...2022).contains(year)
        case ("chevrolet", "sonic"):
            return (2012...2020).contains(year)
        case ("chevrolet", "cruze"):
            // The 2016 redesign moved to a different 1.4L turbo.
            return (2011...2015).contains(year)
        case ("chevrolet", "cruze limited"):
            return year == 2016
        default:
            return false
        }
    }

    private static func isSmallTurbo(_ engine: String) -> Bool {
        // "turbo" from the picker or a VIN decode with the turbo flag; the
        // engine codes cover a VIN decode that names the engine but not the
        // turbo.
        let e = engine.lowercased()
        return e.contains("1.4") && (e.contains("turbo") || e.contains("luv") || e.contains("luj"))
    }

    private static func isUnspecified(_ engine: String) -> Bool {
        let e = engine.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return e.isEmpty || e == "unspecified"
    }

    /// The part a brand publishes for a housing, matched the same loose way
    /// CrossReferenceCatalog matches brand display names.
    static func part(in housing: Housing, brand: String) -> String? {
        let key = brand.lowercased()
        if key.contains("oem") || key.contains("acdelco") {
            return housing.parts.first { $0.brand.lowercased().contains("oem") }?.partNumber
        }
        // Exact brand first, so "Purolator" does not pick up PurolatorONE.
        if let exact = housing.parts.first(where: { $0.brand.lowercased() == key }) {
            return exact.partNumber
        }
        return housing.parts.first { part in
            let b = part.brand.lowercased()
            return key.contains(b) || b.contains(key)
        }?.partNumber
    }
}
