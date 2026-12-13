//
//  MileageAndReminderTests.swift
//  FilterFitTests
//
//  Covers mileage and reminder rules: kilometre and mile conversions, the odometer
//  log's pace, the reminder times, and reading profiles and service records that an
//  earlier build saved in miles.
//

import Foundation
import Testing
@testable import FilterFit

struct MileageAndReminderTests {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        var parts = DateComponents()
        parts.year = year
        parts.month = month
        parts.day = day
        parts.hour = hour
        return utc.date(from: parts) ?? Date(timeIntervalSince1970: 0)
    }

    // MARK: Units

    @Test func milesRoundTripThroughKilometresExactly() {
        for miles in [1, 500, 12_345, 62_137, 75_000] {
            let kilometres = Distance.kilometres(fromMiles: miles)
            #expect(Distance.miles(fromKilometres: kilometres) == miles)
        }
        #expect(Distance.kilometres(fromMiles: 62_137) == 100_000)
    }

    @Test func typedValuesConvertToStoredKilometres() {
        #expect(DistanceUnit.kilometres.toKilometres(10) == 10)
        #expect(DistanceUnit.miles.toKilometres(10) == 16)
        #expect(DistanceUnit.miles.fromKilometres(16) == 10)
    }

    @Test func kilometreReadingIsStoredWithoutRounding() {
        let profile = VehicleServiceProfile(
            currentKilometres: 100_002,
            lastOilChangeKilometres: 90_000,
            annualKilometres: 20_000,
            drivingPattern: .mixed,
            climate: .temperate
        )
        #expect(profile.currentKilometres == 100_002)
    }

    // MARK: Older saved data

    @Test func profileSavedInMilesOpensInKilometres() throws {
        let current = VehicleServiceProfile(
            currentMileage: 60_000,
            lastOilChangeMileage: 55_000,
            annualMileage: 12_000,
            drivingPattern: .mixed,
            climate: .temperate
        )
        let encoded = try JSONEncoder().encode(current)
        var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] ?? [:]
        object.removeValue(forKey: "currentKilometres")
        object.removeValue(forKey: "lastOilChangeKilometres")
        object.removeValue(forKey: "annualKilometres")
        object["currentMileage"] = 60_000
        object["lastOilChangeMileage"] = 55_000
        object["annualMileage"] = 12_000
        let legacy = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(VehicleServiceProfile.self, from: legacy)
        #expect(decoded.currentKilometres == Distance.kilometres(fromMiles: 60_000))
        #expect(decoded.currentMileage == 60_000)
        #expect(decoded.lastOilChangeMileage == 55_000)
        #expect(decoded.annualMileage == 12_000)
    }

    @Test func serviceRecordSavedInMilesOpensInKilometres() throws {
        let record = ServiceLogRecord(note: "Oil Change", mileage: 55_000)
        let encoded = try JSONEncoder().encode(record)
        var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] ?? [:]
        object.removeValue(forKey: "kilometres")
        object["mileage"] = 55_000
        let legacy = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(ServiceLogRecord.self, from: legacy)
        #expect(decoded.kilometres == Distance.kilometres(fromMiles: 55_000))
        #expect(decoded.mileage == 55_000)
    }

    // MARK: Odometer log

    @Test func latestReadingIsTheNewestDate() {
        let readings = [
            MileageReading(date: date(2026, 1, 1), kilometres: 100_000),
            MileageReading(date: date(2026, 3, 1), kilometres: 110_000)
        ]
        #expect(MileageLog.latest(in: readings)?.kilometres == 110_000)
        #expect(MileageLog.newestFirst(readings).first?.kilometres == 110_000)
    }

    @Test func paceNeedsReadingsFourteenDaysApart() {
        let short = [
            MileageReading(date: date(2026, 1, 1), kilometres: 100_000),
            MileageReading(date: date(2026, 1, 5), kilometres: 100_400)
        ]
        #expect(MileageLog.kilometresPerMonth(short) == nil)

        let month = [
            MileageReading(date: date(2026, 1, 1), kilometres: 100_000),
            MileageReading(date: date(2026, 1, 31), kilometres: 103_000)
        ]
        #expect(MileageLog.kilometresPerMonth(month) == 3_044)
    }

    // MARK: Reminder times

    @Test func checkInsFollowTheIntervalAtTheChosenTime() {
        let now = date(2026, 1, 10, hour: 12)
        let moments = ReminderPlanner.checkInMoments(
            now: now,
            intervalDays: 14,
            minuteOfDay: 9 * 60,
            count: 3,
            calendar: utc
        )
        #expect(moments == [
            date(2026, 1, 24, hour: 9),
            date(2026, 2, 7, hour: 9),
            date(2026, 2, 21, hour: 9)
        ])
    }

    @Test func checkInsAreOffWhenIntervalIsZero() {
        let moments = ReminderPlanner.checkInMoments(
            now: date(2026, 1, 10),
            intervalDays: 0,
            minuteOfDay: 9 * 60,
            count: 6,
            calendar: utc
        )
        #expect(moments.isEmpty)
    }

    @Test func serviceReminderFiresLeadDaysBeforeDue() {
        let moment = ReminderPlanner.serviceMoment(
            dueDate: date(2026, 3, 1),
            leadDays: 3,
            minuteOfDay: 9 * 60,
            now: date(2026, 1, 10, hour: 12),
            calendar: utc
        )
        #expect(moment == date(2026, 2, 26, hour: 9))
    }

    @Test func overdueServiceReminderFiresAtTheNextChosenTime() {
        let moment = ReminderPlanner.serviceMoment(
            dueDate: date(2026, 1, 11),
            leadDays: 3,
            minuteOfDay: 9 * 60,
            now: date(2026, 1, 10, hour: 12),
            calendar: utc
        )
        #expect(moment == date(2026, 1, 11, hour: 9))
    }
}
