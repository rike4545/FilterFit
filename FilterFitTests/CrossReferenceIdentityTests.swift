//
//  CrossReferenceIdentityTests.swift
//  FilterFitTests
//
//  Cross-reference results are shown in a ForEach keyed by each row's id. Two
//  rows with the same id make SwiftUI drop one of them, so every row must be unique.
//

import Foundation
import Testing
@testable import FilterFit

struct CrossReferenceIdentityTests {

    @Test func everyEngineAirRowHasItsOwnIdentity() {
        let ids = ACCAirFilterCrossReference.entries.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func aFramNumberOnTwoApplicationsShowsBothRows() {
        let rows = ACCAirFilterCrossReference.entries.filter { $0.framPartNumber == "CA11251" }
        #expect(rows.count == 2)
        #expect(Set(rows.map(\.id)).count == 2)
    }

    @Test func everyFramCoreRowHasItsOwnIdentity() {
        let ids = FramCoreCrossReference.equivalents.map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}
