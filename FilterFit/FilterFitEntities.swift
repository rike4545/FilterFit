import AppIntents
import CoreSpotlight
import Foundation

// MARK: - App entities
//
// Exposing the garage and the filter results as App Intent entities is what
// lets the system answer "what oil filter does my Camry take" without opening
// the app. Both types already had the shape an entity needs — a stable `id` and
// a value semantics struct — so these wrappers stay thin and keep `VehicleSpec`
// and `FilterRecommendation` free of framework dependencies.
//
// Note on schemas: App Intents ships predefined schema domains (Mail, Photos,
// Maps, …) that you adopt with `@AppEntity(schema:)`. None of them describes
// vehicle service parts, so these are plain entities indexed into Spotlight via
// `IndexedEntity` rather than schema-conforming ones. Revisit if Apple adds an
// automotive domain.

// MARK: Category

/// Mirrors `FilterCategory` for Siri and Shortcuts.
///
/// Every case of `FilterCategory` must appear here. Both bridges fall back to
/// `.oilFilter` on an unknown raw value, so a missing case does not fail — it
/// quietly answers the wrong question. `fuelFilter` and `transmissionFilter`
/// were missing, which meant "Hey Siri, what fuel filter does my Camry take?"
/// returned the oil filter. `FilterFitIntentTests` asserts the mapping both
/// ways and on the case count, which is what this restores.
enum FilterCategoryAppEnum: String, AppEnum, CaseIterable {
    case oilFilter
    case engineAirFilter
    case cabinAirFilter
    case fuelFilter
    case transmissionFilter
    case wiperBlades
    case tires

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Filter Type"

    static let caseDisplayRepresentations: [FilterCategoryAppEnum: DisplayRepresentation] = [
        .oilFilter: "Oil Filter",
        .engineAirFilter: "Engine Air Filter",
        .cabinAirFilter: "Cabin Air Filter",
        .fuelFilter: "Fuel Filter",
        .transmissionFilter: "Transmission Filter",
        .wiperBlades: "Wiper Blades",
        .tires: "Tires"
    ]

    var category: FilterCategory {
        FilterCategory(rawValue: rawValue) ?? .oilFilter
    }

    init(_ category: FilterCategory) {
        self = FilterCategoryAppEnum(rawValue: category.rawValue) ?? .oilFilter
    }
}

// MARK: Vehicle

struct VehicleEntity: AppEntity, IndexedEntity {
    let id: String
    let year: Int
    let make: String
    let model: String
    let trim: String
    let engine: String
    /// Carried so `spec` round-trips. Without it the rebuilt spec takes the
    /// `.car` default and a motorcycle comes back from Siri as a car, which
    /// then offers it wiper blades.
    let type: VehicleType

    init(_ spec: VehicleSpec) {
        self.id = spec.id
        self.year = spec.year
        self.make = spec.make
        self.model = spec.model
        self.trim = spec.trim
        self.engine = spec.engine
        self.type = spec.type
    }

    var spec: VehicleSpec {
        VehicleSpec(
            id: id, year: year, make: make, model: model,
            trim: trim, engine: engine, type: type
        )
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Vehicle"
    static let defaultQuery = VehicleEntityQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(year) \(make) \(model)",
            subtitle: "\(trim) • \(engine)",
            image: .init(systemName: type.systemImage)
        )
    }

    /// What Spotlight indexes for this vehicle. Keywords carry the engine and
    /// trim so a search for "2.5L Camry" finds the garage entry.
    var attributeSet: CSSearchableItemAttributeSet {
        let set = defaultAttributeSet
        set.contentDescription = "\(trim) • \(engine)"
        set.keywords = [make, model, trim, engine, String(year)]
        return set
    }
}

/// `EntityStringQuery` already refines `EntityQuery`, so conforming to it
/// covers both the id lookup and the free-text match Siri uses.
struct VehicleEntityQuery: EntityStringQuery {
    /// Intents run outside the app's UI, so they read the garage from its
    /// persisted store rather than the running app's in-memory model.
    private func garageVehicles() -> [VehicleSpec] {
        GarageStore.load().vehicles
    }

    func entities(for identifiers: [String]) async throws -> [VehicleEntity] {
        garageVehicles()
            .filter { identifiers.contains($0.id) }
            .map(VehicleEntity.init)
    }

    func entities(matching string: String) async throws -> [VehicleEntity] {
        let needle = string.lowercased()
        return garageVehicles()
            .filter { vehicle in
                let haystack = "\(vehicle.year) \(vehicle.make) \(vehicle.model) \(vehicle.trim) \(vehicle.engine)".lowercased()
                return haystack.contains(needle)
            }
            .map(VehicleEntity.init)
    }

    func suggestedEntities() async throws -> [VehicleEntity] {
        garageVehicles().map(VehicleEntity.init)
    }
}

// MARK: Filter recommendation

struct FilterRecommendationEntity: AppEntity {
    let id: String
    let brand: String
    let partNumber: String?
    let oemReference: String?
    let confidence: String
    let note: String
    let crossReferences: [String]

    init(_ recommendation: FilterRecommendation) {
        self.id = recommendation.id
        self.brand = recommendation.brand
        self.partNumber = recommendation.filterModel
        self.oemReference = recommendation.oemReference
        self.confidence = recommendation.confidence.label
        self.note = recommendation.note
        self.crossReferences = recommendation.crossReferences
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Filter"
    static let defaultQuery = FilterRecommendationQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(brand) \(partNumber ?? "—")",
            subtitle: "\(confidence) fit",
            image: .init(systemName: "drop.fill")
        )
    }

    /// One line suitable for Siri to speak. Deliberately says when there is no
    /// confirmed number instead of reading out something approximate.
    var spokenSummary: String {
        guard let partNumber else {
            return "\(brand) doesn't have a confirmed part number on file for this vehicle. Check the brand's finder in the app."
        }
        return "\(brand) \(partNumber). Rated \(confidence.lowercased())."
    }
}

/// Recommendations are derived per lookup rather than stored, so there is no
/// durable collection to query — the entity exists to be *returned* by
/// `LookupFilterIntent`, not browsed.
struct FilterRecommendationQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [FilterRecommendationEntity] {
        []
    }

    func suggestedEntities() async throws -> [FilterRecommendationEntity] {
        []
    }
}
