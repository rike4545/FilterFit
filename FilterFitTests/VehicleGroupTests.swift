//
//  VehicleGroupTests.swift
//  FilterFitTests
//
//  Covers vehicle groups for reminders: how a group is typed and stored, which
//  vehicles the choice in Settings includes, and that a profile keeps its group and
//  reads as no group when an earlier build saved it without one.
//

import Foundation
import Testing
@testable import FilterFit

struct VehicleGroupTests {

    // MARK: Typing and storage

    @Test func storedGroupReadsBackUnchanged() {
        for group in [VehicleGroup.work, VehicleGroup.personal, VehicleGroup.custom("Farm truck")] {
            #expect(VehicleGroup(storageValue: group.storageValue) == group)
        }
    }

    @Test func emptyOrUnknownStoredTextMeansNoGroup() {
        #expect(VehicleGroup(storageValue: "") == nil)
        #expect(VehicleGroup(storageValue: "project") == nil)
        #expect(VehicleGroup(storageValue: "custom:") == nil)
        #expect(VehicleGroup(storageValue: "custom:   ") == nil)
    }

    @Test func typedNameIsTrimmedAndCappedAt24Characters() {
        #expect(VehicleGroup.fromTyped("  Boat  ") == VehicleGroup.custom("Boat"))
        #expect(VehicleGroup.fromTyped("   ") == nil)
        let long = VehicleGroup.fromTyped(String(repeating: "a", count: 40))
        #expect(long?.customName?.count == 24)
    }

    // MARK: Settings choice

    @Test func customNamesMatchWithoutRegardToCase() {
        #expect(VehicleGroup.custom("farm").matches(VehicleGroup.custom("Farm")))
        #expect(!VehicleGroup.custom("Farm").matches(VehicleGroup.custom("Boat")))
        #expect(!VehicleGroup.work.matches(VehicleGroup.personal))
        #expect(!VehicleGroup.work.matches(VehicleGroup.custom("Work")))
    }

    @Test func noChosenGroupIncludesEveryVehicle() {
        #expect(ReminderPlanner.includes(VehicleGroup.work, selected: nil))
        #expect(ReminderPlanner.includes(VehicleGroup.custom("Farm"), selected: nil))
        #expect(ReminderPlanner.includes(nil, selected: nil))
    }

    @Test func chosenGroupIncludesOnlyItsVehicles() {
        #expect(ReminderPlanner.includes(VehicleGroup.work, selected: VehicleGroup.work))
        #expect(!ReminderPlanner.includes(VehicleGroup.personal, selected: VehicleGroup.work))
        #expect(!ReminderPlanner.includes(nil, selected: VehicleGroup.work))
        #expect(ReminderPlanner.includes(VehicleGroup.custom("FARM"), selected: VehicleGroup.custom("farm")))
    }

    // MARK: Saved profiles

    @Test func profileKeepsItsGroupThroughSaving() throws {
        var profile = VehicleServiceProfile(
            currentMileage: 60_000,
            lastOilChangeMileage: 55_000,
            annualMileage: 12_000,
            drivingPattern: .mixed,
            climate: .temperate
        )
        profile.reminderGroup = VehicleGroup.custom("Farm")

        let encoded = try JSONEncoder().encode(profile)
        let decoded = try JSONDecoder().decode(VehicleServiceProfile.self, from: encoded)
        #expect(decoded.reminderGroup == VehicleGroup.custom("Farm"))
    }

    @Test func profileSavedBeforeGroupsReadsAsNoGroup() throws {
        let profile = VehicleServiceProfile(
            currentMileage: 60_000,
            lastOilChangeMileage: 55_000,
            annualMileage: 12_000,
            drivingPattern: .mixed,
            climate: .temperate
        )
        let encoded = try JSONEncoder().encode(profile)
        var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] ?? [:]
        object.removeValue(forKey: "reminderGroup")
        let legacy = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(VehicleServiceProfile.self, from: legacy)
        #expect(decoded.reminderGroup == nil)
        #expect(decoded.currentMileage == 60_000)
    }
}
