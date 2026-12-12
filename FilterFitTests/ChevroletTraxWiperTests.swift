//
//  ChevroletTraxWiperTests.swift
//  FilterFitTests
//
//  First-generation Trax wiper blades (2015–2022). The GM numbers are the
//  revised blades that GM bulletin 19-NA-274 calls for, and ACDelco lists the
//  same numbers. These tests pin the sizes and numbers, and check that a model
//  year outside the covered range gets no blade numbers.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct ChevroletTraxWiperTests {

    private func makeModel(_ suite: String) throws -> AppModel {
        let name = "ChevroletTraxWiperTests.\(suite)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return AppModel(defaults: defaults, session: .shared)
    }

    private func trax(_ year: Int) -> VehicleSpec {
        VehicleSpec(
            id: "\(year)|Chevrolet|Trax|LT|1.4L Turbo I4",
            year: year, make: "Chevrolet", model: "Trax", trim: "LT", engine: "1.4L Turbo I4"
        )
    }

    // MARK: Catalog

    @Test func traxBladeSizesAreListedForTheFirstGeneration() {
        let wiper = VehiclePartCatalog.entry(
            make: "Chevrolet", model: "Trax", year: 2019, category: .wiperBlades
        )?.wiper
        #expect(wiper?.driver == "26\"")
        #expect(wiper?.passenger == "14\"")
        #expect(wiper?.rear == "9–9.6\"")
    }

    @Test func traxBladesCarryTheGMAndACDelcoNumbers() {
        let numbers = VehiclePartCatalog.entry(
            make: "Chevrolet", model: "Trax", year: 2019, category: .wiperBlades
        )?.wiper?.partNumbers
        #expect(numbers?["oem"]?.display == "GM driver 42765836 · passenger 42765840 · rear 95915137")
        #expect(numbers?["acdelco"]?.display == "ACDelco driver 42765836 · passenger 42765840 · rear 95915137")
    }

    @Test func traxBladeNumbersStopAtTheCoveredYears() {
        // Years outside 2015–2022 have no entry: 2023 has no lineup in this
        // catalog, and the 2024–2025 blades are a different generation whose
        // positions and sizes are not verified yet.
        for year in [2014, 2023, 2024] {
            let wiper = VehiclePartCatalog.entry(
                make: "Chevrolet", model: "Trax", year: year, category: .wiperBlades
            )?.wiper
            #expect(wiper?.partNumbers.isEmpty ?? true, "\(year) should have no blade numbers")
        }
    }

    // MARK: Result cards

    @Test func traxWiperCardsShowTheNumbersForTheirBrand() throws {
        let model = try makeModel("cards")
        let results = model.filterRecommendations(for: trax(2019), category: .wiperBlades)

        #expect(results.first?.brand == "OEM")
        #expect(results.first { $0.brand == "OEM" }?.oemReference
            == "GM driver 42765836 · passenger 42765840 · rear 95915137")
        #expect(results.first { $0.brand == "ACDelco" }?.oemReference
            == "ACDelco driver 42765836 · passenger 42765840 · rear 95915137")
        #expect(results.first { $0.brand == "Bosch" }?.oemReference
            == "GM driver 42765836 · passenger 42765840 · rear 95915137")
        #expect(results.first { $0.brand == "ACDelco" }?.filterModel
            == "26\" driver / 14\" passenger / 9–9.6\" rear")
    }

    @Test func traxPastTheCoveredYearsGetNoGMOrACDelcoCards() throws {
        let model = try makeModel("uncovered")
        let results = model.filterRecommendations(for: trax(2023), category: .wiperBlades)

        #expect(!results.contains { $0.brand == "OEM" || $0.brand == "ACDelco" })
        #expect(results.allSatisfy { $0.oemReference?.contains("42765836") != true })
    }
}
