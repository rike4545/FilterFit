import Foundation

/// One odometer reading, stored in kilometres.
struct MileageReading: Identifiable, Hashable, Codable {
    let id: UUID
    let date: Date
    let kilometres: Int

    init(id: UUID = UUID(), date: Date = Date(), kilometres: Int) {
        self.id = id
        self.date = date
        self.kilometres = kilometres
    }
}

/// Reads a vehicle's odometer history: the newest reading and the average pace.
enum MileageLog {
    /// Readings with the newest date first.
    static func newestFirst(_ readings: [MileageReading]) -> [MileageReading] {
        readings.sorted { $0.date > $1.date }
    }

    /// The reading with the latest date.
    static func latest(in readings: [MileageReading]) -> MileageReading? {
        readings.max { $0.date < $1.date }
    }

    /// Kilometres per month between the oldest and newest readings. Nil until the
    /// readings span at least 14 days, so one short gap does not skew the average.
    static func kilometresPerMonth(_ readings: [MileageReading]) -> Int? {
        guard let oldest = readings.min(by: { $0.date < $1.date }),
              let newest = latest(in: readings) else { return nil }
        let days = newest.date.timeIntervalSince(oldest.date) / 86_400
        let driven = newest.kilometres - oldest.kilometres
        guard days >= 14, driven > 0 else { return nil }
        return Int((Double(driven) / days * 30.44).rounded())
    }
}
