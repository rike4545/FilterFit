import Foundation

struct PartsCatalog: Codable {
    var vehicles: [VehicleSpec]
    var fitments: [PartFitment]

    static func sample() -> PartsCatalog {
        // NOTE: This is a demo catalog with placeholder part numbers.
        // Replace with a real data source (API or licensed dataset) for production.
        let vehicles: [VehicleSpec] = [
            VehicleSpec(
                id: "2020|Honda|Accord|Sport|1.5T",
                year: 2020, make: "Honda", model: "Accord", trim: "Sport", engine: "1.5T"
            ),
            VehicleSpec(
                id: "2018|Ford|F-150|XLT|3.5 EcoBoost",
                year: 2018, make: "Ford", model: "F-150", trim: "XLT", engine: "3.5 EcoBoost"
            ),
            VehicleSpec(
                id: "2022|Tesla|Model 3|Long Range|Dual Motor",
                year: 2022, make: "Tesla", model: "Model 3", trim: "Long Range", engine: "Dual Motor"
            ),
            VehicleSpec(
                id: "2017|Toyota|Camry|LE|2.5L",
                year: 2017, make: "Toyota", model: "Camry", trim: "LE", engine: "2.5L"
            )
        ]

        func demoNote(_ extra: String = "") -> String {
            let base = "Demo placeholder — replace with a real catalog/API before shipping."
            return extra.isEmpty ? base : "\(base) \(extra)"
        }

        // Helper: quickly add 3 priority oil results for a vehicle
        func priorityOil(vehicleID: String, baseKey: String, rankStart: Int) -> [PartFitment] {
            [
                PartFitment(
                    id: "\(baseKey)|oil|mobil1",
                    vehicleID: vehicleID,
                    category: .oilFilter,
                    rank: rankStart,
                    brand: "Mobil 1",
                    partNumber: "M1-XXX",
                    oemNumber: nil,
                    notes: demoNote("Verify on Mobil 1."),
                    confidence: .verify
                ),
                PartFitment(
                    id: "\(baseKey)|oil|purolator",
                    vehicleID: vehicleID,
                    category: .oilFilter,
                    rank: rankStart + 1,
                    brand: "Purolator",
                    partNumber: "PL-XXXX",
                    oemNumber: nil,
                    notes: demoNote("Verify on Purolator."),
                    confidence: .verify
                ),
                PartFitment(
                    id: "\(baseKey)|oil|fram",
                    vehicleID: vehicleID,
                    category: .oilFilter,
                    rank: rankStart + 2,
                    brand: "FRAM",
                    partNumber: "PH-XXXX",
                    oemNumber: nil,
                    notes: demoNote("Verify on FRAM."),
                    confidence: .verify
                )
            ]
        }

        var fitments: [PartFitment] = []

        // 2020 Accord 1.5T
        fitments += priorityOil(vehicleID: "2020|Honda|Accord|Sport|1.5T", baseKey: "2020accord", rankStart: 0)
        fitments += [
            PartFitment(
                id: "2020accord|oil|oem",
                vehicleID: "2020|Honda|Accord|Sport|1.5T",
                category: .oilFilter,
                rank: 10,
                brand: "OEM",
                partNumber: "15400-PLM-A02",
                oemNumber: "15400-PLM-A02",
                notes: demoNote("OEM shown as example."),
                confidence: .likely
            ),
            PartFitment(
                id: "2020accord|oil|wix",
                vehicleID: "2020|Honda|Accord|Sport|1.5T",
                category: .oilFilter,
                rank: 11,
                brand: "WIX",
                partNumber: "51334",
                oemNumber: nil,
                notes: demoNote("Verify on WIX."),
                confidence: .verify
            ),
            PartFitment(
                id: "2020accord|engineair",
                vehicleID: "2020|Honda|Accord|Sport|1.5T",
                category: .engineAirFilter,
                rank: 0,
                brand: "WIX",
                partNumber: "WA-XXXX",
                oemNumber: nil,
                notes: demoNote(),
                confidence: .verify
            ),
            PartFitment(
                id: "2020accord|cabin",
                vehicleID: "2020|Honda|Accord|Sport|1.5T",
                category: .cabinAirFilter,
                rank: 0,
                brand: "WIX",
                partNumber: "WP-XXXX",
                oemNumber: nil,
                notes: demoNote("Cabin filter locations vary by trim."),
                confidence: .verify
            )
        ]

        // 2018 F-150 3.5 EB
        fitments += priorityOil(vehicleID: "2018|Ford|F-150|XLT|3.5 EcoBoost", baseKey: "2018f150", rankStart: 0)
        fitments += [
            PartFitment(
                id: "2018f150|oil|motorcraft",
                vehicleID: "2018|Ford|F-150|XLT|3.5 EcoBoost",
                category: .oilFilter,
                rank: 10,
                brand: "Motorcraft",
                partNumber: "FL-500S",
                oemNumber: "FL-500S",
                notes: demoNote(),
                confidence: .likely
            ),
            PartFitment(
                id: "2018f150|oil|wix",
                vehicleID: "2018|Ford|F-150|XLT|3.5 EcoBoost",
                category: .oilFilter,
                rank: 11,
                brand: "WIX",
                partNumber: "57502",
                oemNumber: nil,
                notes: demoNote("Verify on WIX."),
                confidence: .verify
            ),
            PartFitment(
                id: "2018f150|engineair",
                vehicleID: "2018|Ford|F-150|XLT|3.5 EcoBoost",
                category: .engineAirFilter,
                rank: 0,
                brand: "WIX",
                partNumber: "WA-YYYY",
                oemNumber: nil,
                notes: demoNote(),
                confidence: .verify
            ),
            PartFitment(
                id: "2018f150|cabin",
                vehicleID: "2018|Ford|F-150|XLT|3.5 EcoBoost",
                category: .cabinAirFilter,
                rank: 0,
                brand: "WIX",
                partNumber: "WP-YYYY",
                oemNumber: nil,
                notes: demoNote("HVAC package can change cabin filter."),
                confidence: .verify
            )
        ]

        // 2022 Model 3 (no oil/engine air; cabin yes)
        fitments += [
            PartFitment(
                id: "2022m3|cabin|oem",
                vehicleID: "2022|Tesla|Model 3|Long Range|Dual Motor",
                category: .cabinAirFilter,
                rank: 0,
                brand: "OEM",
                partNumber: "Cabin Filter Set",
                oemNumber: nil,
                notes: "EV: no oil filter / engine air filter. " + demoNote(),
                confidence: .likely
            )
        ]

        // 2017 Camry 2.5
        fitments += priorityOil(vehicleID: "2017|Toyota|Camry|LE|2.5L", baseKey: "2017camry", rankStart: 0)
        fitments += [
            PartFitment(
                id: "2017camry|oil|oem",
                vehicleID: "2017|Toyota|Camry|LE|2.5L",
                category: .oilFilter,
                rank: 10,
                brand: "Toyota OEM",
                partNumber: "90915-YZZF2",
                oemNumber: "90915-YZZF2",
                notes: demoNote(),
                confidence: .likely
            ),
            PartFitment(
                id: "2017camry|oil|wix",
                vehicleID: "2017|Toyota|Camry|LE|2.5L",
                category: .oilFilter,
                rank: 11,
                brand: "WIX",
                partNumber: "51394",
                oemNumber: nil,
                notes: demoNote("Verify on WIX."),
                confidence: .verify
            ),
            PartFitment(
                id: "2017camry|engineair",
                vehicleID: "2017|Toyota|Camry|LE|2.5L",
                category: .engineAirFilter,
                rank: 0,
                brand: "WIX",
                partNumber: "WA-ZZZZ",
                oemNumber: nil,
                notes: demoNote(),
                confidence: .verify
            ),
            PartFitment(
                id: "2017camry|cabin",
                vehicleID: "2017|Toyota|Camry|LE|2.5L",
                category: .cabinAirFilter,
                rank: 0,
                brand: "WIX",
                partNumber: "WP-ZZZZ",
                oemNumber: nil,
                notes: demoNote(),
                confidence: .verify
            )
        ]

        return PartsCatalog(vehicles: vehicles, fitments: fitments)
    }
}
