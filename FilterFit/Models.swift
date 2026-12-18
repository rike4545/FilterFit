import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// What kind of machine a garage entry is.
///
/// This exists because the category list is not universal: a motorcycle has no
/// cabin air filter and no wiper blades, and offering them produces a lookup
/// that can only ever come back empty. The type decides which categories are
/// even askable, and which cross-reference sources are worth showing.
///
/// `atv` covers ATVs, UTVs and side-by-sides together. They are one filter
/// market — Hiflofiltro lists "ATV" and "Side X Side" as separate vehicle
/// filters but sells them the same HF-prefix oil filters — and splitting them
/// would add a choice the user has to make without changing any answer.
enum VehicleType: String, CaseIterable, Identifiable, Codable {
    case car
    case motorcycle
    case atv

    var id: String { rawValue }

    var title: String {
        switch self {
        case .car: return "Car or Truck"
        case .motorcycle: return "Motorcycle"
        case .atv: return "ATV or UTV"
        }
    }

    /// Short form for a results header, where the full title is too long.
    var shortTitle: String {
        switch self {
        case .car: return "Car"
        case .motorcycle: return "Motorcycle"
        case .atv: return "ATV"
        }
    }

    /// Folded into retailer search queries, so a search for a Rebel 500 oil
    /// filter does not come back full of car parts.
    var searchTerm: String {
        switch self {
        case .car: return ""
        case .motorcycle: return "motorcycle"
        case .atv: return "ATV"
        }
    }

    /// True for the types served by the powersports filter catalogs rather
    /// than the automotive ones.
    var isPowersports: Bool { self != .car }

    var systemImage: String {
        switch self {
        case .car: return "car.fill"
        case .motorcycle: return VehicleType.motorcycleSymbolName
        case .atv: return VehicleType.atvSymbolName
        }
    }

    // Resolved at runtime for the same reason as `FilterCategory.tireSymbolName`:
    // an SF Symbol name that does not exist renders as blank space rather than
    // failing, so a wrong guess would ship as an invisible icon. Ask the system
    // which name it actually has instead of betting on one.
    private static let motorcycleSymbolName: String =
        resolveSymbol(["motorcycle.fill", "motorcycle", "bicycle"], fallback: "car.fill")

    private static let atvSymbolName: String =
        resolveSymbol(["car.side.and.exclamationmark", "suv.side.fill", "truck.pickup.side.fill"],
                      fallback: "car.fill")

    private static func resolveSymbol(_ preferences: [String], fallback: String) -> String {
        #if canImport(UIKit)
        return preferences.first { UIImage(systemName: $0) != nil } ?? fallback
        #else
        return fallback
        #endif
    }
}

enum FilterCategory: String, CaseIterable, Identifiable, Codable {
    case oilFilter
    case engineAirFilter
    case cabinAirFilter
    case fuelFilter
    case transmissionFilter
    case wiperBlades
    case tires

    var id: String { rawValue }

    /// Read from the translation tables. The English text used to be returned
    /// directly, and `Text(String)` never translates, so every screen showed
    /// English. The `filter_category.*` keys already existed in all twelve tables.
    var title: String {
        switch self {
        case .oilFilter: return String.localized("filter_category.oil", defaultValue: "Oil Filter")
        case .engineAirFilter: return String.localized("filter_category.engine_air", defaultValue: "Engine Air Filter")
        case .cabinAirFilter: return String.localized("filter_category.cabin_air", defaultValue: "Cabin Air Filter")
        case .fuelFilter: return String.localized("filter_category.fuel", defaultValue: "Fuel Filter")
        case .transmissionFilter: return String.localized("filter_category.transmission", defaultValue: "Transmission Filter")
        case .wiperBlades: return String.localized("filter_category.wipers", defaultValue: "Wiper Blades")
        case .tires: return String.localized("filter_category.tires", defaultValue: "Tires")
        }
    }

    var systemImage: String {
        switch self {
        case .oilFilter: return "drop.fill"
        case .engineAirFilter: return "wind"
        case .cabinAirFilter: return "aqi.low"
        case .fuelFilter: return "fuelpump.fill"
        case .transmissionFilter: return "gearshape.2.fill"
        case .wiperBlades: return "windshield.front.and.wiper"
        case .tires: return FilterCategory.tireSymbolName
        }
    }

    var searchTerm: String {
        switch self {
        case .oilFilter: return "oil filter"
        case .engineAirFilter: return "engine air filter"
        case .cabinAirFilter: return "cabin air filter"
        case .fuelFilter: return "fuel filter"
        case .transmissionFilter: return "transmission filter kit"
        case .wiperBlades: return "wiper blades"
        case .tires: return "tires"
        }
    }

    /// Apple added automotive indicators in SF Symbols 5, but a symbol name
    /// that does not exist renders as blank space rather than failing, so a
    /// wrong guess here would ship unnoticed. This asks the system instead and
    /// takes the first name it actually has, which also keeps the icon working
    /// if the preferred name arrives in a later SF Symbols release.
    static let tireSymbolName: String = {
        let preferences = ["tirepressure", "tire", "steeringwheel"]
        let fallback = "car.fill"   // present since iOS 13
        #if canImport(UIKit)
        return preferences.first { UIImage(systemName: $0) != nil } ?? fallback
        #else
        return fallback
        #endif
    }()

    /// True for the categories identified by a manufacturer part number.
    ///
    /// Wipers and tires are sized rather than part-numbered, so the filter
    /// brand catalogs — which exist to resolve and cross-reference numbers —
    /// have nothing to contribute and sit these out.
    var isPartNumbered: Bool {
        switch self {
        case .oilFilter, .engineAirFilter, .cabinAirFilter, .fuelFilter, .transmissionFilter: return true
        case .wiperBlades, .tires: return false
        }
    }

    /// What the result card calls the value it shows.
    var measurementLabel: String {
        switch self {
        case .wiperBlades: return "Blade Size"
        case .tires: return "Tire Size"
        default: return "Filter Model"
        }
    }

    /// Filters that exist only on combustion drivetrains (skipped for EVs).
    var requiresCombustionDrivetrain: Bool {
        switch self {
        case .oilFilter, .engineAirFilter, .fuelFilter, .transmissionFilter:
            return true
        case .cabinAirFilter, .wiperBlades, .tires:
            return false
        }
    }

    /// Whether this category exists on that kind of machine at all.
    ///
    /// Offering a category a vehicle cannot have is worse than it looks: the
    /// lookup runs, finds nothing, and the empty result reads as "we have no
    /// data for your bike" rather than "your bike has no cabin air filter".
    ///
    /// Motorcycles and ATVs share the exclusions. Neither has a cabin to
    /// filter or a windshield the app can size a blade for. Neither has a
    /// serviceable transmission filter in the automotive sense either — a
    /// motorcycle's gearbox runs on the engine oil the oil filter already
    /// cleans, and ATV/UTV CVTs use a belt, not a filtered fluid circuit.
    func applies(to vehicleType: VehicleType) -> Bool {
        switch vehicleType {
        case .car:
            return true
        case .motorcycle, .atv:
            switch self {
            case .oilFilter, .engineAirFilter, .fuelFilter, .tires:
                return true
            case .cabinAirFilter, .wiperBlades, .transmissionFilter:
                return false
            }
        }
    }

    /// The categories askable for one kind of machine, in the app's usual order.
    static func cases(for vehicleType: VehicleType) -> [FilterCategory] {
        allCases.filter { $0.applies(to: vehicleType) }
    }
}

struct VehicleSpec: Identifiable, Hashable, Codable {
    let id: String // stable key like "2020|Honda|Accord|Sport|1.5T"
    let year: Int
    let make: String
    let model: String
    let trim: String
    let engine: String
    let type: VehicleType

    /// Defaults to `.car` so the bundled catalog's literals, which predate
    /// this field, keep compiling unchanged.
    init(
        id: String,
        year: Int,
        make: String,
        model: String,
        trim: String,
        engine: String,
        type: VehicleType = .car
    ) {
        self.id = id
        self.year = year
        self.make = make
        self.model = model
        self.trim = trim
        self.engine = engine
        self.type = type
    }

    var displayName: String { "\(year) \(make) \(model)" }
    /// The trim to show and to search with. A saved generic placeholder that the
    /// current lineup for this make, model and year does not list reads as Unspecified.
    var currentTrim: String {
        TrimCatalog.displayedTrim(trim, make: make, model: model, year: year)
    }

    /// Trim and engine as the user reads them. An unknown trim and engine share one
    /// "Unspecified" rather than repeating it.
    var detailLine: String {
        let trimText = currentTrim.localizedVehicleValue
        let engineText = engine.localizedVehicleValue
        if currentTrim == AppStrings.unspecified && engine == AppStrings.unspecified {
            return trimText
        }
        return "\(trimText) • \(engineText)"
    }

    /// Joins search words, leaving out empty values and the "Base" and "Unspecified"
    /// placeholders, which no listing uses in a title.
    static func searchWords(_ parts: [String]) -> String {
        parts.map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0 != "Base" && $0 != AppStrings.unspecified }
            .joined(separator: " ")
    }
}

extension VehicleSpec {
    private enum CodingKeys: String, CodingKey {
        case id, year, make, model, trim, engine, type
    }

    /// Hand-written so a garage saved before `type` existed still loads.
    ///
    /// This is not a style preference. Swift's synthesized `init(from:)`
    /// ignores property defaults and throws `keyNotFound` on a missing key,
    /// and `GarageStore.load()` catches every decode error by returning an
    /// empty store — so a synthesized decode here would silently erase the
    /// saved vehicles of everyone who upgrades. `decodeIfPresent` is what
    /// keeps that from happening.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decode(String.self, forKey: .id),
            year: try container.decode(Int.self, forKey: .year),
            make: try container.decode(String.self, forKey: .make),
            model: try container.decode(String.self, forKey: .model),
            trim: try container.decode(String.self, forKey: .trim),
            engine: try container.decode(String.self, forKey: .engine),
            type: try container.decodeIfPresent(VehicleType.self, forKey: .type) ?? .car
        )
    }
}

extension VehicleSpec {
    /// Builds a spec with the canonical stable id used throughout the app,
    /// normalizing blank trim/engine to sensible defaults.
    ///
    /// A car's id keeps its original five-segment shape, byte for byte
    /// ("2020|Honda|Accord|Sport|1.5T"). Saved garage vehicles and service
    /// profiles are keyed by that exact string, so appending a type segment to
    /// every id would silently orphan them. Only the
    /// powersports types carry a sixth segment, which also keeps a motorcycle
    /// from colliding with a car of the same year, make and model.
    static func make(
        year: Int,
        make: String,
        model: String,
        trim: String,
        engine: String,
        type: VehicleType = .car
    ) -> VehicleSpec {
        let cleanMake = make.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTrim = trim.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEngine = engine.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTrim = trimmedTrim.isEmpty ? "Base" : trimmedTrim
        let cleanEngine = trimmedEngine.isEmpty ? "Unspecified" : trimmedEngine
        let base = "\(year)|\(cleanMake)|\(cleanModel)|\(cleanTrim)|\(cleanEngine)"
        return VehicleSpec(
            id: type == .car ? base : "\(base)|\(type.rawValue)",
            year: year,
            make: cleanMake,
            model: cleanModel,
            trim: cleanTrim,
            engine: cleanEngine,
            type: type
        )
    }
}

enum FitConfidence: String, Codable, CaseIterable {
    case exact
    case likely
    case verify

    /// Read from the `fit_confidence.*` keys so the badge is translated.
    var label: String {
        switch self {
        case .exact: return String.localized("fit_confidence.exact", defaultValue: "Exact")
        case .likely: return String.localized("fit_confidence.likely", defaultValue: "Likely")
        case .verify: return String.localized("fit_confidence.verify", defaultValue: "Verify")
        }
    }

    var systemImage: String {
        switch self {
        case .exact: return "checkmark.seal.fill"
        case .likely: return "checkmark.seal"
        case .verify: return "exclamationmark.triangle.fill"
        }
    }
}

struct LookupRecord: Identifiable, Hashable, Codable {
    let id: UUID
    let timestamp: Date
    let vehicle: VehicleSpec
    let category: FilterCategory
    let resultCount: Int
    /// Saved searches are kept until removed. Recent ones are trimmed to the limit.
    var isPinned: Bool = false
    /// An optional label such as Work, Project or Personal, or a typed name.
    var label: SearchLabel? = nil
}

struct LiveLookupSource: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let url: URL
}

struct MerchantOffer: Identifiable, Hashable {
    let id: String
    let merchant: String
    let subtitle: String
    let url: URL
    let isAffiliate: Bool
}

struct FilterRecommendation: Identifiable, Hashable {
    let id: String
    let brand: String
    let filterModel: String?
    let oemReference: String?
    let confidence: FitConfidence
    let note: String
    let merchants: [MerchantOffer]
    /// Other brands' numbers for the same application, as "Brand Number"
    /// strings, never including this card's own brand.
    let crossReferences: [String]
    /// A guidance card rather than a part result — e.g. "which engine is this?".
    /// It carries no part number but must stay at the top of the results and out
    /// of the collapsed "other brands" section.
    var isAdvisory: Bool

    init(
        id: String,
        brand: String,
        filterModel: String?,
        oemReference: String?,
        confidence: FitConfidence,
        note: String,
        merchants: [MerchantOffer],
        crossReferences: [String] = [],
        isAdvisory: Bool = false
    ) {
        self.id = id
        self.brand = brand
        self.filterModel = filterModel
        self.oemReference = oemReference
        self.confidence = confidence
        self.note = note
        self.merchants = merchants
        self.crossReferences = crossReferences
        self.isAdvisory = isAdvisory
    }
}

enum DrivingPattern: String, CaseIterable, Codable, Identifiable {
    case city
    case mixed
    case highway
    case severe

    var id: String { rawValue }

    var title: String {
        switch self {
        case .city: return "City"
        case .mixed: return "Mixed"
        case .highway: return "Highway"
        case .severe: return "Severe Duty"
        }
    }
}

enum ClimateProfile: String, CaseIterable, Codable, Identifiable {
    case cold
    case temperate
    case hot
    case variable

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cold: return "Cold Climate"
        case .temperate: return "Temperate"
        case .hot: return "Hot Climate"
        case .variable: return "Variable"
        }
    }
}

/// A vehicle's service inputs. Odometer figures are stored in kilometres. The
/// `...Mileage` properties are miles views of them, for the interval maths.
struct VehicleServiceProfile: Hashable, Codable {
    var currentKilometres: Int
    var lastOilChangeKilometres: Int
    var annualKilometres: Int
    var drivingPattern: DrivingPattern
    var climate: ClimateProfile
    var lastOilChangeDate: Date = Date()
    var remindersEnabled: Bool = false
    /// Odometer readings, in the order they were saved. See `MileageLog`.
    var readings: [MileageReading] = []
    /// The group whose reminders this vehicle gets. Nil means no group.
    var reminderGroup: VehicleGroup? = nil

    private enum CodingKeys: String, CodingKey {
        case currentKilometres, lastOilChangeKilometres, annualKilometres
        case drivingPattern, climate, lastOilChangeDate, remindersEnabled, readings, reminderGroup
    }

    init(
        currentKilometres: Int,
        lastOilChangeKilometres: Int,
        annualKilometres: Int,
        drivingPattern: DrivingPattern,
        climate: ClimateProfile,
        lastOilChangeDate: Date = Date(),
        remindersEnabled: Bool = false,
        readings: [MileageReading] = []
    ) {
        self.currentKilometres = currentKilometres
        self.lastOilChangeKilometres = lastOilChangeKilometres
        self.annualKilometres = annualKilometres
        self.drivingPattern = drivingPattern
        self.climate = climate
        self.lastOilChangeDate = lastOilChangeDate
        self.remindersEnabled = remindersEnabled
        self.readings = readings
    }

    /// Miles-based initialiser, used by the seeded defaults and existing callers.
    init(
        currentMileage: Int,
        lastOilChangeMileage: Int,
        annualMileage: Int,
        drivingPattern: DrivingPattern,
        climate: ClimateProfile
    ) {
        self.init(
            currentKilometres: Distance.kilometres(fromMiles: currentMileage),
            lastOilChangeKilometres: Distance.kilometres(fromMiles: lastOilChangeMileage),
            annualKilometres: Distance.kilometres(fromMiles: annualMileage),
            drivingPattern: drivingPattern,
            climate: climate
        )
    }

    var currentMileage: Int {
        get { Distance.miles(fromKilometres: currentKilometres) }
        set { currentKilometres = Distance.kilometres(fromMiles: newValue) }
    }

    var lastOilChangeMileage: Int {
        get { Distance.miles(fromKilometres: lastOilChangeKilometres) }
        set { lastOilChangeKilometres = Distance.kilometres(fromMiles: newValue) }
    }

    var annualMileage: Int {
        get { Distance.miles(fromKilometres: annualKilometres) }
        set { annualKilometres = Distance.kilometres(fromMiles: newValue) }
    }
}

extension VehicleServiceProfile {
    private enum LegacyKeys: String, CodingKey {
        case currentMileage, lastOilChangeMileage, annualMileage
    }

    /// Reads the kilometre keys, or the miles keys that earlier builds saved, so a
    /// saved garage is never wiped by a decode failure.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)

        let legacyCurrent = try legacy.decodeIfPresent(Int.self, forKey: .currentMileage) ?? 60_000
        let legacyLastOil = try legacy.decodeIfPresent(Int.self, forKey: .lastOilChangeMileage) ?? 55_000
        let legacyAnnual = try legacy.decodeIfPresent(Int.self, forKey: .annualMileage) ?? 12_000

        currentKilometres = try container.decodeIfPresent(Int.self, forKey: .currentKilometres)
            ?? Distance.kilometres(fromMiles: legacyCurrent)
        lastOilChangeKilometres = try container.decodeIfPresent(Int.self, forKey: .lastOilChangeKilometres)
            ?? Distance.kilometres(fromMiles: legacyLastOil)
        annualKilometres = try container.decodeIfPresent(Int.self, forKey: .annualKilometres)
            ?? Distance.kilometres(fromMiles: legacyAnnual)
        drivingPattern = try container.decode(DrivingPattern.self, forKey: .drivingPattern)
        climate = try container.decode(ClimateProfile.self, forKey: .climate)
        lastOilChangeDate = try container.decodeIfPresent(Date.self, forKey: .lastOilChangeDate) ?? Date()
        remindersEnabled = try container.decodeIfPresent(Bool.self, forKey: .remindersEnabled) ?? false
        readings = try container.decodeIfPresent([MileageReading].self, forKey: .readings) ?? []
        reminderGroup = try container.decodeIfPresent(VehicleGroup.self, forKey: .reminderGroup)
    }
}

struct ServicePlanSnapshot: Hashable {
    let intervalMiles: Int
    let nextDueMileage: Int
    let milesRemaining: Int
    let estimatedMonthsRemaining: Int
    let urgencyLabel: String
    let nextDueDate: Date
}

struct SourceConfidence: Identifiable, Hashable {
    let id: String
    let sourceTitle: String
    let score: Int
    let rationale: [String]
}

struct LeakRiskReport: Hashable {
    let level: String
    let checklist: [String]
}

struct ClimateRecommendation: Hashable {
    let summary: String
    let actionItems: [String]
}
