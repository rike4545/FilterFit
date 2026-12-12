//
//  ChevroletImpalaTrimTests.swift
//  FilterFitTests
//
//  The Impala's LTZ became Premier with the 2017 model year, the LS was dropped
//  for 2020, and production ended in February 2020. These tests pin the trim
//  lists the picker is given.
//

import Testing
@testable import FilterFit

@MainActor
struct ChevroletImpalaTrimTests {

    @Test func impalaTrimsFollowTheLineupForEachModelYear() {
        // 2015 and 2016: LS, LT and LTZ.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Impala", year: 2015) == ["LS", "LT", "LTZ"])
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Impala", year: 2016) == ["LS", "LT", "LTZ"])

        // 2017 to 2019: LTZ was renamed Premier.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Impala", year: 2017) == ["LS", "LT", "Premier"])
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Impala", year: 2019) == ["LS", "LT", "Premier"])

        // 2020: the LS was dropped.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Impala", year: 2020) == ["LT", "Premier"])

        // No Impala was sold after the 2020 model year.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Impala", year: 2021) == [])
    }
}
