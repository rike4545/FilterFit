import Foundation

/// Engine oil type and capacity for a vehicle, taken from the manufacturer's
/// owner's manual where the app has one.
struct OilSpec: Equatable {
    /// The SAE grade the manufacturer specifies, such as "5W-20".
    let viscosity: String
    /// Capacity in US quarts with a new filter.
    let quarts: Double
    /// Capacity in liters with a new filter, as the manual states it.
    let liters: Double
    /// Where the figure comes from. Shown under the spec.
    let source: String

    var capacityText: String {
        String(
            format: String.localized("oil.capacity_value", defaultValue: "%@ qt (%@ L) with a new filter"),
            quarts.formatted(), liters.formatted()
        )
    }
}

/// Oil specs for the engines where the app has a figure it can source. A vehicle
/// that isn't listed gets no spec at all, which is better than a guessed one: the
/// profile tells the owner to check the manual instead.
enum OilSpecCatalog {

    /// The spec for a make, model, year, and engine, or nil when no verified
    /// figure exists for that combination.
    static func spec(make: String, model: String, year: Int, engine: String) -> OilSpec? {
        let makeKey = make.lowercased().trimmingCharacters(in: .whitespaces)
        let modelKey = model.lowercased().trimmingCharacters(in: .whitespaces)
        guard let displacement = displacementKey(engine) else { return nil }
        return table["\(makeKey)|\(modelKey)"]?
            .first { $0.displacement == displacement && $0.years.contains(year) }?
            .spec
    }

    static func spec(for vehicle: VehicleSpec) -> OilSpec? {
        spec(make: vehicle.make, model: vehicle.model, year: vehicle.year, engine: vehicle.engine)
    }

    /// The displacement at the start of an engine name: "5.7" from "5.7L V8 HEMI"
    /// (the VIN decoder's format) or from "5.7L V8 HEMI" (the picker's). Nil when
    /// the name doesn't start with one, such as "Unspecified".
    static func displacementKey(_ engine: String) -> String? {
        let leading = engine.trimmingCharacters(in: .whitespaces)
            .prefix(while: { $0.isNumber || $0 == "." })
        return leading.contains(".") ? String(leading) : nil
    }

    private struct Row {
        let displacement: String
        let years: ClosedRange<Int>
        let spec: OilSpec
    }

    /// Figures from the 2011 and 2016 Ram 1500 owner's manuals ("Engine Oil With Filter").
    /// Each row's source says which manual it came from. Years outside a row are
    /// not listed, rather than guessed.
    private static let table: [String: [Row]] = [
        "ram|1500": [
            Row(
                displacement: "3.7", years: 2011...2011,
                spec: OilSpec(
                    viscosity: "5W-20", quarts: 5, liters: 4.7,
                    source: "Source: 2011 Ram 1500 owner's manual, 3.7L engine. Confirm for your model year."
                )
            ),
            Row(
                displacement: "4.7", years: 2011...2011,
                spec: OilSpec(
                    viscosity: "5W-20", quarts: 6, liters: 5.7,
                    source: "Source: 2011 Ram 1500 owner's manual, 4.7L engine. Confirm for your model year."
                )
            ),
            Row(
                displacement: "3.6", years: 2013...2018,
                spec: OilSpec(
                    viscosity: "5W-20", quarts: 6, liters: 5.6,
                    source: "Source: 2016 Ram 1500 owner's manual, 3.6L engine. Confirm for your model year."
                )
            ),
            Row(
                displacement: "5.7", years: 2011...2018,
                spec: OilSpec(
                    viscosity: "5W-20", quarts: 7, liters: 6.6,
                    source: "Source: 2011 and 2016 Ram 1500 owner's manuals, 5.7L engine. Confirm for your model year."
                )
            ),
        ],
    ]
}
