import Foundation
#if canImport(UIKit)
import UIKit
#endif

enum FilterCategory: String, CaseIterable, Identifiable, Codable {
    case oilFilter
    case engineAirFilter
    case cabinAirFilter
    case fuelFilter
    case transmissionFilter
    case wiperBlades
    case tires

    var id: String { rawValue }

    var title: String {
        switch self {
        case .oilFilter: return "Oil Filter"
        case .engineAirFilter: return "Engine Air Filter"
        case .cabinAirFilter: return "Cabin Air Filter"
        case .fuelFilter: return "Fuel Filter"
        case .transmissionFilter: return "Transmission Filter"
        case .wiperBlades: return "Wiper Blades"
        case .tires: return "Tires"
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
}

struct VehicleSpec: Identifiable, Hashable, Codable {
    let id: String // stable key like "2020|Honda|Accord|Sport|1.5T"
    let year: Int
    let make: String
    let model: String
    let trim: String
    let engine: String

    var displayName: String { "\(year) \(make) \(model)" }
    var detailLine: String { "\(trim) • \(engine)" }
}

extension VehicleSpec {
    /// Builds a spec with the canonical stable id used throughout the app,
    /// normalizing blank trim/engine to sensible defaults.
    static func make(year: Int, make: String, model: String, trim: String, engine: String) -> VehicleSpec {
        let cleanMake = make.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTrim = trim.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEngine = engine.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTrim = trimmedTrim.isEmpty ? "Base" : trimmedTrim
        let cleanEngine = trimmedEngine.isEmpty ? "Unspecified" : trimmedEngine
        return VehicleSpec(
            id: "\(year)|\(cleanMake)|\(cleanModel)|\(cleanTrim)|\(cleanEngine)",
            year: year,
            make: cleanMake,
            model: cleanModel,
            trim: cleanTrim,
            engine: cleanEngine
        )
    }
}

enum FitConfidence: String, Codable, CaseIterable {
    case exact
    case likely
    case verify

    var label: String {
        switch self {
        case .exact: return "Exact"
        case .likely: return "Likely"
        case .verify: return "Verify"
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

struct PartFitment: Identifiable, Hashable, Codable {
    let id: String
    let vehicleID: String
    let category: FilterCategory
    let rank: Int // 0 = best match
    let brand: String
    let partNumber: String
    let oemNumber: String?
    let notes: String?
    let confidence: FitConfidence

    var titleLine: String { "\(brand) \(partNumber)" }
}

extension PartFitment {
    /// Brands you want visually paramount.
    var isPriorityBrand: Bool {
        let b = brand.lowercased()
        return b.contains("mobil") || b.contains("purolator") || b.contains("fram")
    }
}

struct LookupRecord: Identifiable, Hashable {
    let id: UUID
    let timestamp: Date
    let vehicle: VehicleSpec
    let category: FilterCategory
    let resultCount: Int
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

struct VehicleServiceProfile: Hashable, Codable {
    var currentMileage: Int
    var lastOilChangeMileage: Int
    var annualMileage: Int
    var drivingPattern: DrivingPattern
    var climate: ClimateProfile
    var lastOilChangeDate: Date = Date()
    var remindersEnabled: Bool = false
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
