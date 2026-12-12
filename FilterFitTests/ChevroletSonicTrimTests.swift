//
//  ChevroletSonicTrimTests.swift
//  FilterFitTests
//
//  The Sonic lineup changed with the 2017 model year, and US production ended
//  in October 2020. These tests pin the trim lists the picker is given.
//

import Testing
@testable import FilterFit

@MainActor
struct ChevroletSonicTrimTests {

    @Test func sonicTrimsFollowTheLineupForEachModelYear() {
        // 2015 and 2016: LS, LT, LTZ and RS.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Sonic", year: 2016) == ["LS", "LT", "LTZ", "RS"])

        // 2017 onward: LS, LT and Premier. LTZ and RS were not trims then.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Sonic", year: 2017) == ["LS", "LT", "Premier"])
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Sonic", year: 2020) == ["LS", "LT", "Premier"])

        // No Sonic was built after the 2020 model year, so no lineup is offered.
        #expect(TrimCatalog.trims(make: "Chevrolet", model: "Sonic", year: 2021) == [])
    }
}
