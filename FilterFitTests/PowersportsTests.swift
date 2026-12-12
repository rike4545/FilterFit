//
//  PowersportsTests.swift
//  FilterFitTests
//
//  Motorcycle and ATV support. Three of these guard failures that would be
//  invisible at the call site:
//
//    1. A garage saved before `VehicleSpec.type` existed must still decode.
//       `GarageStore.load()` turns any decode error into an empty store, so a
//       synthesized decode — which throws on a missing key rather than using
//       the property default — would erase every saved vehicle on upgrade.
//    2. A car's id must keep its exact five-segment shape. The bundled catalog
//       keys fitments by that string, so a sixth segment would quietly stop
//       every car matching.
//    3. The Siri enum must cover every category. Both bridges fall back to
//       `.oilFilter`, so a gap answers the wrong question instead of failing.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct PowersportsTests {

    private func makeModel(_ suite: String) throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "FilterFitTests.\(suite)"))
        defaults.removePersistentDomain(forName: "FilterFitTests.\(suite)")
        return AppModel(defaults: defaults)
    }

    private func bike() -> VehicleSpec {
        VehicleSpec.make(
            year: 2021, make: "Honda", model: "Rebel 500",
            trim: "Base", engine: "471cc", type: .motorcycle
        )
    }

    private func car() -> VehicleSpec {
        VehicleSpec.make(year: 2017, make: "Toyota", model: "Camry", trim: "LE", engine: "2.5L")
    }

    /// The same car with its engine as the picker spells it. The number
    /// lookups are keyed by engine code, and a bare "2.5L" names none.
    private func pickedCar() -> VehicleSpec {
        VehicleSpec.make(year: 2017, make: "Toyota", model: "Camry", trim: "LE", engine: "2.5L I4 (2AR-FE)")
    }

    // MARK: Migration

    @Test func aGarageSavedBeforeVehicleTypeExistedStillDecodes() async throws {
        // The exact shape persisted by earlier builds: no `type` key at all.
        let legacy = """
        {"vehicles":[{"id":"2017|Toyota|Camry|LE|2.5L","year":2017,"make":"Toyota",
        "model":"Camry","trim":"LE","engine":"2.5L"}]}
        """.data(using: .utf8)!

        let store = try JSONDecoder().decode(GarageStore.self, from: legacy)
        #expect(store.vehicles.count == 1, "the saved vehicle must survive the upgrade")
        #expect(store.vehicles.first?.type == .car, "an untyped entry is a car")
        #expect(store.vehicles.first?.id == "2017|Toyota|Camry|LE|2.5L", "its id must not be rewritten")
    }

    @Test func aTypedVehicleSurvivesAFullEncodeDecodeRoundTrip() async throws {
        var store = GarageStore()
        store.add(bike())
        let data = try JSONEncoder().encode(store)
        let restored = try JSONDecoder().decode(GarageStore.self, from: data)
        #expect(restored.vehicles.first?.type == .motorcycle)
        #expect(restored.vehicles.first == bike())
    }

    // MARK: Identity

    @Test func aCarKeepsTheExactIdTheCatalogIsKeyedBy() async throws {
        // Catalog.swift uses "2017|Toyota|Camry|LE|2.5L" literally. Five
        // segments, no type. Appending one would break every car lookup.
        #expect(car().id == "2017|Toyota|Camry|LE|2.5L")
        #expect(car().id.split(separator: "|").count == 5)
    }

    @Test func aPowersportsMachineCannotCollideWithACarOfTheSameName() async throws {
        let bikeSpec = VehicleSpec.make(
            year: 2021, make: "Honda", model: "Rebel 500",
            trim: "Base", engine: "471cc", type: .motorcycle
        )
        let carSpec = VehicleSpec.make(
            year: 2021, make: "Honda", model: "Rebel 500",
            trim: "Base", engine: "471cc"
        )
        #expect(bikeSpec.id != carSpec.id, "same name, different machine, different key")
        #expect(bikeSpec.id.hasSuffix("|motorcycle"))
        #expect(bikeSpec != carSpec)
    }

    // MARK: Which categories exist on which machine

    @Test func aCarStillOffersEveryCategory() async throws {
        #expect(FilterCategory.cases(for: .car).count == FilterCategory.allCases.count)
    }

    @Test func powersportsMachinesDropThePartsTheyDoNotHave() async throws {
        for type in [VehicleType.motorcycle, .atv] {
            let offered = FilterCategory.cases(for: type)
            #expect(!offered.contains(.cabinAirFilter), "\(type) has no cabin to filter")
            #expect(!offered.contains(.wiperBlades), "\(type) has no windshield wiper to size")
            #expect(!offered.contains(.transmissionFilter), "\(type) has no filtered gearbox circuit")
            #expect(offered.contains(.oilFilter))
            #expect(offered.contains(.engineAirFilter))
            #expect(offered.contains(.fuelFilter))
        }
    }

    @Test func theOfferedCategoriesKeepTheAppsUsualOrder() async throws {
        // Filtering must not reshuffle: the grid reads in a fixed order and a
        // category moving between vehicles would look like a different app.
        let offered = FilterCategory.cases(for: .motorcycle)
        let expected = FilterCategory.allCases.filter { offered.contains($0) }
        #expect(offered == expected)
    }

    // MARK: Siri

    @Test func everyCategoryRoundTripsThroughTheSiriEnum() async throws {
        // Regression: fuelFilter and transmissionFilter were absent, so both
        // bridges fell through to .oilFilter and Siri answered the wrong
        // question for them without erroring.
        for category in FilterCategory.allCases {
            #expect(
                FilterCategoryAppEnum(category).category == category,
                "\(category.rawValue) does not survive the Siri round trip"
            )
        }
        #expect(FilterCategoryAppEnum.allCases.count == FilterCategory.allCases.count)
    }

    @Test func aVehicleEntityPreservesItsTypeThroughSiri() async throws {
        // Without this the rebuilt spec takes the .car default and the bike
        // comes back offering wiper blades.
        let entity = VehicleEntity(bike())
        #expect(entity.spec.type == .motorcycle)
        #expect(entity.spec == bike())
    }

    // MARK: Sources
    //
    // These go through `filterRecommendations`, the function the results
    // screen actually calls. `AppModel.merchantOffers(for:category:)` reads
    // like the right entry point and is not — nothing in the app calls it.

    private func cards(
        _ model: AppModel, _ vehicle: VehicleSpec, _ category: FilterCategory
    ) -> [FilterRecommendation] {
        model.filterRecommendations(for: vehicle, category: category)
    }

    @Test func aMotorcycleNeverGetsACarPartNumber() async throws {
        // The whole point of the early return. Every brand the catalogs
        // resolve — Purolator, STP, WIX, PremiumGuard — is automotive, so
        // letting a Rebel 500 reach them produces confident-looking numbers
        // for parts that do not fit it.
        let model = try makeModel("powersports.nonumbers")
        for category in FilterCategory.cases(for: .motorcycle) {
            for card in cards(model, bike(), category) {
                #expect(
                    card.filterModel == nil,
                    "\(category.rawValue) offered part number \(card.filterModel ?? "") for a motorcycle"
                )
                #expect(card.confidence == .verify)
            }
        }
    }

    @Test func aMotorcycleLookupIsOneAdvisoryCardWithTheRightCatalogs() async throws {
        let model = try makeModel("powersports.sources")
        let result = cards(model, bike(), .oilFilter)
        #expect(result.count == 1, "one honest card, not a page of car brands")

        let card = try #require(result.first)
        #expect(card.isAdvisory, "it must sort above results and out of 'other brands'")

        let ids = card.merchants.map(\.id)
        #expect(ids.contains("hiflofiltro"), "the primary powersports filter catalogue")
        #expect(ids.contains("rocky-mountain-atvmc"))
        #expect(ids.contains("amazon-affiliate"), "the affiliate path still applies")
    }

    @Test func theOilOnlyChartIsNotOfferedForAirOrFuel() async throws {
        // The calsci chart has no air or fuel data, so showing it there sends
        // the reader to a page that cannot hold their answer.
        let model = try makeModel("powersports.chart")
        let oil = cards(model, bike(), .oilFilter).flatMap { $0.merchants.map(\.id) }
        #expect(oil.contains("calsci-moto-oil-xref"))

        for category in [FilterCategory.engineAirFilter, .fuelFilter] {
            let ids = cards(model, bike(), category).flatMap { $0.merchants.map(\.id) }
            #expect(
                !ids.contains("calsci-moto-oil-xref"),
                "\(category.rawValue) is not on that chart"
            )
        }
    }

    @Test func anATVGetsTheSameTreatmentAsAMotorcycle() async throws {
        let model = try makeModel("powersports.atv")
        let quad = VehicleSpec.make(
            year: 2020, make: "Polaris", model: "Sportsman 570",
            trim: "Base", engine: "567cc", type: .atv
        )
        let card = try #require(cards(model, quad, .oilFilter).first)
        #expect(card.filterModel == nil)
        #expect(card.merchants.map(\.id).contains("hiflofiltro"))
        #expect(card.note.contains("Sportsman 570"), "the note should name the machine")
    }

    @Test func aCarLookupIsUnchanged() async throws {
        // The powersports branch must not touch the car path.
        let model = try makeModel("powersports.car")
        let result = cards(model, pickedCar(), .oilFilter)
        #expect(result.count > 1, "a car still gets its full brand list")

        let ids = result.flatMap { $0.merchants.map(\.id) }
        #expect(!ids.contains("hiflofiltro"))
        #expect(!ids.contains("rocky-mountain-atvmc"))
        #expect(!ids.contains("calsci-moto-oil-xref"))
        #expect(result.contains { $0.filterModel != nil }, "a known car still resolves numbers")
    }

    @Test func theSearchQueryNamesTheMachineType() async throws {
        // Honda sells both a Rebel and a Civic; without the word "motorcycle"
        // the retailer search competes with car parts.
        let model = try makeModel("powersports.query")
        let card = try #require(cards(model, bike(), .oilFilter).first)
        let amazon = try #require(card.merchants.first { $0.id == "amazon-affiliate" })
        let url = amazon.url.absoluteString.lowercased()
        #expect(url.contains("motorcycle"))
        #expect(url.contains("rebel"))
        // "Base" and "Unspecified" are placeholders, not search terms.
        #expect(!url.contains("unspecified"))
    }
}
