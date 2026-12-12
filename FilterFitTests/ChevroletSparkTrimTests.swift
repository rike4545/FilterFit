//
//  ChevroletSparkTrimTests.swift
//  FilterFitTests
//
//  The Spark gained the ACTIV trim with the 2017 model year, and 2022 was the
//  last model year sold in the US. These tests pin the trim lists the picker is given.
//

import Testing
@testable import FilterFit

@MainActor
struct ChevroletSparkTrimTests {

    @Test func sparkTrimsFollowTheLineupForEachModelYear() {
        // 2015 and 2016: LS, 1LT and 2LT.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Spark", year: 2015) == ["LS", "1LT", "2LT"])
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Spark", year: 2016) == ["LS", "1LT", "2LT"])

        // 2017 onward: ACTIV was added to LS, 1LT and 2LT.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Spark", year: 2017) == ["LS", "1LT", "2LT", "ACTIV"])
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Spark", year: 2022) == ["LS", "1LT", "2LT", "ACTIV"])

        // No Spark was sold after the 2022 model year, so no lineup is offered.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Spark", year: 2023) == [])
    }
}
