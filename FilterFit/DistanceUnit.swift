import Foundation

/// The unit mileage is shown and typed in. Mileage is stored in kilometres, so a
/// reading typed in kilometres comes back exactly. Miles are converted on the way in
/// and out.
enum DistanceUnit: String, CaseIterable, Identifiable {
    case kilometres
    case miles

    /// UserDefaults key for the chosen unit.
    static let storageKey = "distance_unit"

    var id: String { rawValue }

    /// Kilometres where the device region is metric, otherwise miles. Used until the
    /// person chooses a unit in Settings.
    static var deviceDefault: DistanceUnit {
        Locale.current.measurementSystem == .metric ? .kilometres : .miles
    }

    /// The unit the person chose. Code outside the model, such as App Intents, reads this.
    static var current: DistanceUnit {
        let saved = UserDefaults.standard.string(forKey: storageKey)
        return saved.flatMap(DistanceUnit.init(rawValue:)) ?? deviceDefault
    }

    /// The abbreviation: "km" or "mi".
    var shortName: String {
        switch self {
        case .kilometres: return String.localized("distance.km_short", defaultValue: "km")
        case .miles: return String.localized("distance.mi_short", defaultValue: "mi")
        }
    }

    /// A whole number in this unit with its abbreviation, such as "12,345 km".
    func label(_ value: Int) -> String {
        let number = value.formatted()
        return String(
            format: String.localized("distance.value_with_unit", defaultValue: "%@ %@"),
            number,
            shortName
        )
    }

    /// A distance stored in kilometres, shown in this unit.
    func label(kilometres: Int) -> String {
        label(fromKilometres(kilometres))
    }

    /// A distance held in miles, shown in this unit. The service plan works in miles.
    func label(miles: Int) -> String {
        label(fromMiles(miles))
    }

    /// This unit's number for a distance stored in kilometres.
    func fromKilometres(_ kilometres: Int) -> Int {
        switch self {
        case .kilometres: return kilometres
        case .miles: return Distance.miles(fromKilometres: kilometres)
        }
    }

    /// This unit's number for a distance held in miles.
    func fromMiles(_ miles: Int) -> Int {
        switch self {
        case .kilometres: return Distance.kilometres(fromMiles: miles)
        case .miles: return miles
        }
    }

    /// The kilometres for a number typed in this unit.
    func toKilometres(_ value: Int) -> Int {
        switch self {
        case .kilometres: return value
        case .miles: return Distance.kilometres(fromMiles: value)
        }
    }
}

/// Miles and kilometres. Each conversion rounds to a whole number.
enum Distance {
    static let kilometresPerMile = 1.609344

    static func kilometres(fromMiles miles: Int) -> Int {
        Int((Double(miles) * kilometresPerMile).rounded())
    }

    static func miles(fromKilometres kilometres: Int) -> Int {
        Int((Double(kilometres) / kilometresPerMile).rounded())
    }
}

extension AppModel {
    /// Saves the distance unit. Views read it through the model, so they update at once.
    func setDistanceUnit(_ unit: DistanceUnit) {
        distanceUnit = unit
        UserDefaults.standard.set(unit.rawValue, forKey: DistanceUnit.storageKey)
    }
}
