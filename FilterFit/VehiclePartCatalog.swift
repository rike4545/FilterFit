import Foundation

/// Blade part numbers from one brand, for each position on a vehicle.
struct WiperPartNumbers: Hashable {
    let brand: String   // as the card names it: "GM" or "ACDelco"
    let driver: String
    let passenger: String
    let rear: String?

    var display: String {
        var text = "\(brand) driver \(driver) · passenger \(passenger)"
        if let rear { text += " · rear \(rear)" }
        return text
    }
}

/// Wiper blade lengths for a vehicle (front pair, plus optional rear), with the
/// part numbers brands publish for those blades.
struct WiperSizes: Hashable {
    let driver: String
    let passenger: String
    let rear: String?
    /// Keyed by lowercased brand: "oem" for GM, "acdelco" for ACDelco.
    var partNumbers: [String: WiperPartNumbers] = [:]

    var display: String {
        var text = "\(driver) driver / \(passenger) passenger"
        if let rear { text += " / \(rear) rear" }
        return text
    }
}

/// Factory tire sizes for a vehicle generation.
///
/// Unlike a filter, a tire is not identified by a part number — it is a size,
/// and which size a given car has depends on the wheels its trim shipped with.
/// So a generation usually has several correct answers, and the authority is
/// never a catalog: it is the placard on the driver's door jamb, which also
/// carries the inflation pressures the sizes are rated at. The UI says so.
struct TireFitment: Hashable {
    /// Sizes fitted from the factory across this generation, most common first.
    let sizes: [String]

    var display: String {
        sizes.joined(separator: " or ")
    }
}

/// A curated, year-aware parts entry for a vehicle generation.
struct VehiclePartEntry {
    let makes: [String]                    // lowercased
    let models: [String]                   // lowercased tokens; matched by `contains`
    let years: ClosedRange<Int>
    let category: FilterCategory
    let oem: String?
    let crossReferences: [String: String]  // lowercased brand key -> part number
    let wiper: WiperSizes?
    let tire: TireFitment?
    let note: String?

    init(
        makes: [String],
        models: [String],
        years: ClosedRange<Int>,
        category: FilterCategory,
        oem: String? = nil,
        crossReferences: [String: String] = [:],
        wiper: WiperSizes? = nil,
        tire: TireFitment? = nil,
        note: String? = nil
    ) {
        self.makes = makes
        self.models = models
        self.years = years
        self.category = category
        self.oem = oem
        self.crossReferences = crossReferences
        self.wiper = wiper
        self.tire = tire
        self.note = note
    }
}

/// Curated per-vehicle parts data for popular vehicles. Values are widely
/// published references rated "Likely" — the UI always asks the user to confirm
/// the exact year/trim/engine before buying. Easy to extend by adding entries.
enum VehiclePartCatalog {
    static func entry(make: String, model: String, year: Int, category: FilterCategory) -> VehiclePartEntry? {
        let make = make.lowercased()
        let model = model.lowercased()
        return entries.first { entry in
            entry.category == category &&
            entry.years.contains(year) &&
            entry.makes.contains(make) &&
            entry.models.contains { model.contains($0) }
        }
    }

    /// Returns the cross-reference number for a given brand, if present.
    static func crossReference(_ entry: VehiclePartEntry, brand: String) -> String? {
        let key = brand.lowercased()
        if let exact = entry.crossReferences[key] { return exact }
        return entry.crossReferences.first { key.contains($0.key) || $0.key.contains(key) }?.value
    }

    static let entries: [VehiclePartEntry] = cabinAir + engineAir + wipers + tires

    // MARK: Cabin air filters

    // Web-verified (2026): OEM numbers confirmed against the manufacturers' parts
    // catalogs. FRAM cross kept only where confirmed (Honda CF11966); unverified
    // aftermarket numbers were dropped so the app defers to the brand finder
    // rather than asserting a guess.
    private static let cabinAir: [VehiclePartEntry] = [
        VehiclePartEntry(
            makes: ["honda"], models: ["civic"], years: 2016...2021, category: .cabinAirFilter,
            oem: "80292-TBA-A11", crossReferences: ["fram": "CF11966"]
        ),
        VehiclePartEntry(
            makes: ["honda"], models: ["cr-v", "crv"], years: 2017...2022, category: .cabinAirFilter,
            oem: "80292-TBA-A11", crossReferences: ["fram": "CF11966"]
        ),
        VehiclePartEntry(
            makes: ["toyota"], models: ["camry"], years: 2018...2024, category: .cabinAirFilter,
            oem: "87139-0E040",
            note: "Charcoal element 87139-0E040 for this generation. Verify the FRAM/aftermarket number on the brand finder."
        ),
        VehiclePartEntry(
            makes: ["toyota"], models: ["rav4"], years: 2019...2024, category: .cabinAirFilter,
            oem: "87139-0E040",
            note: "Charcoal element 87139-0E040 for this generation. Verify the FRAM/aftermarket number on the brand finder."
        )
    ]

    // MARK: Engine air filters

    // Web-verified (2026). The Honda engine air filter differs by engine — the
    // listed parts are the 2.0L; the 1.5L turbo uses a different element. The
    // Camry OEM was corrected (the old 17801-0H080 is the 2012–2017 part).
    private static let engineAir: [VehiclePartEntry] = [
        VehiclePartEntry(
            makes: ["honda"], models: ["civic"], years: 2016...2021, category: .engineAirFilter,
            oem: "17220-5BA-A00", crossReferences: ["fram": "CA12060"],
            note: "Listed parts fit the 2.0L. The 1.5L Turbo uses OEM 17220-5AA-A00 — confirm your engine before buying."
        ),
        VehiclePartEntry(
            // FRAM lists CA11501 for the 1.4L turbo Trax 2013–2022. The 2024+
            // Trax has a 1.2L turbo and a different filter, so it is not covered.
            makes: ["chevrolet"], models: ["trax"], years: 2013...2022, category: .engineAirFilter,
            oem: "95021102",
            crossReferences: ["fram": "CA11501", "acdelco": "A3184C", "wix": "WA10255", "stp": "SA11501"],
            note: "Fits the 1.4L turbo Trax (2013–2022), per FRAM's catalog. Confirm on the brand finder before buying."
        ),
        VehiclePartEntry(
            makes: ["toyota"], models: ["camry"], years: 2018...2024, category: .engineAirFilter,
            oem: "17801-F0050",
            note: "Element 17801-F0050 fits the 2.5L (A25A) and 3.5L V6 (2GR-FKS). Verify the aftermarket number on the brand finder."
        )
    ]

    // MARK: Wiper blades

    private static let wipers: [VehiclePartEntry] = [
        VehiclePartEntry(makes: ["honda"], models: ["civic"], years: 2016...2021, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "18\"", rear: nil)),
        VehiclePartEntry(makes: ["honda"], models: ["cr-v", "crv"], years: 2017...2022, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "17\"", rear: "12\"")),
        VehiclePartEntry(makes: ["honda"], models: ["accord"], years: 2018...2022, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "16\"", rear: nil)),
        VehiclePartEntry(makes: ["toyota"], models: ["camry"], years: 2018...2024, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "20\"", rear: nil)),
        VehiclePartEntry(makes: ["toyota"], models: ["corolla"], years: 2014...2019, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "16\"", rear: nil)),
        VehiclePartEntry(makes: ["toyota"], models: ["rav4"], years: 2019...2024, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "16\"", rear: "12\"")),
        VehiclePartEntry(makes: ["ford"], models: ["f-150", "f150"], years: 2015...2020, category: .wiperBlades,
                         wiper: WiperSizes(driver: "22\"", passenger: "22\"", rear: nil)),
        VehiclePartEntry(makes: ["tesla"], models: ["model 3"], years: 2017...2023, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "19\"", rear: nil)),
        VehiclePartEntry(makes: ["tesla"], models: ["model y"], years: 2020...2024, category: .wiperBlades,
                         wiper: WiperSizes(driver: "26\"", passenger: "19\"", rear: nil)),
        VehiclePartEntry(
            makes: ["chevrolet"], models: ["trax"], years: 2015...2022, category: .wiperBlades,
            wiper: WiperSizes(
                driver: "26\"", passenger: "14\"", rear: "9–9.6\"",
                partNumbers: [
                    // GM: the revised blades that GM bulletin 19-NA-274 calls for.
                    "oem": WiperPartNumbers(brand: "GM", driver: "42765836", passenger: "42765840", rear: "95915137"),
                    // ACDelco lists its GM Original Equipment blades under the same numbers.
                    "acdelco": WiperPartNumbers(brand: "ACDelco", driver: "42765836", passenger: "42765840", rear: "95915137")
                ]
            ),
            note: "Covers the 2015–2022 Trax. GM bulletin 19-NA-274 (2017–2020) calls for the revised blades listed here in place of 42733851 (driver) and 42733852 (passenger). ACDelco lists the rear at 9 in and some GM sellers at 9.6 in, so measure the old blade. Confirm fit by VIN on the brand finder."
        )
    ]

    // MARK: Tires
    //
    // Factory sizes per generation, most common first. Several are correct for
    // one generation because the size follows the wheel, and the wheel follows
    // the trim — so these narrow the choice rather than settle it. Every tire
    // result tells the reader to read the door-jamb placard, which is the only
    // authority for both size and pressure.

    private static let tires: [VehiclePartEntry] = [
        VehiclePartEntry(makes: ["honda"], models: ["civic"], years: 2016...2021, category: .tires,
                         tire: TireFitment(sizes: ["215/55R16", "215/50R17", "235/40R18"]),
                         note: "16\" on LX, 17\" on EX, 18\" on Sport and Touring."),
        VehiclePartEntry(makes: ["honda"], models: ["cr-v", "crv"], years: 2017...2022, category: .tires,
                         tire: TireFitment(sizes: ["235/65R17", "235/60R18"]),
                         note: "17\" on LX, 18\" on EX and above."),
        VehiclePartEntry(makes: ["honda"], models: ["accord"], years: 2018...2022, category: .tires,
                         tire: TireFitment(sizes: ["225/50R17", "235/40R19"]),
                         note: "17\" on LX and EX, 19\" on Sport and Touring."),
        VehiclePartEntry(makes: ["toyota"], models: ["camry"], years: 2018...2024, category: .tires,
                         tire: TireFitment(sizes: ["205/65R16", "235/45R18"]),
                         note: "16\" on L and LE, 18\" on SE and XSE."),
        VehiclePartEntry(makes: ["toyota"], models: ["corolla"], years: 2014...2019, category: .tires,
                         tire: TireFitment(sizes: ["205/55R16", "225/40R18"]),
                         note: "16\" on L and LE, 18\" on SE."),
        VehiclePartEntry(makes: ["toyota"], models: ["rav4"], years: 2019...2024, category: .tires,
                         tire: TireFitment(sizes: ["225/65R17", "235/55R19"]),
                         note: "17\" on LE and XLE, 19\" on Limited."),
        VehiclePartEntry(makes: ["ford"], models: ["f-150", "f150"], years: 2015...2020, category: .tires,
                         tire: TireFitment(sizes: ["245/70R17", "275/65R18", "275/55R20"]),
                         note: "Varies widely by trim, bed and package — the placard is the only reliable answer on this truck."),
        VehiclePartEntry(makes: ["tesla"], models: ["model 3"], years: 2017...2023, category: .tires,
                         tire: TireFitment(sizes: ["235/45R18", "235/40R19"]),
                         note: "18\" Aero or 19\" Sport wheels."),
        VehiclePartEntry(makes: ["tesla"], models: ["model y"], years: 2020...2024, category: .tires,
                         tire: TireFitment(sizes: ["255/45R19", "255/40R20"]),
                         note: "19\" Gemini or 20\" Induction wheels.")
    ]
}
