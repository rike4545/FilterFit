//
//  FilterFitTests.swift
//  FilterFitTests
//
//  Created by Bryan on 2/13/26.
//
//  These tests describe the app as it is built today. An earlier revision of
//  this file specified a considerably larger app — per-trim engine tables,
//  ACDelco/Motorcraft brands, a search-backed resolver, an affiliate deals
//  system — and referenced APIs that do not exist here, so the whole test
//  target failed to compile and nothing in it ever ran. Those expectations are
//  preserved in PendingSpecs.md rather than deleted; restore each one alongside
//  the feature it describes.
//

import Foundation
import Testing
@testable import FilterFit

@MainActor
struct FilterFitTests {

    /// A model backed by a throwaway defaults suite, so tests cannot leak
    /// persisted service profiles into each other or into the simulator.
    private func makeModel(_ suite: String) throws -> AppModel {
        let defaults = try #require(UserDefaults(suiteName: "FilterFitTests.\(suite)"))
        defaults.removePersistentDomain(forName: "FilterFitTests.\(suite)")
        return AppModel(defaults: defaults)
    }

    private func camry(year: Int, engine: String, trim: String = "LE") -> VehicleSpec {
        VehicleSpec.make(year: year, make: "Toyota", model: "Camry", trim: trim, engine: engine)
    }

    // MARK: Service planning

    @Test func servicePlanReflectsMileageAndUsage() async throws {
        let vehicle = camry(year: 2011, engine: "3.5L V6", trim: "Base")
        let model = try makeModel("servicePlan")

        model.updateServiceProfile(
            VehicleServiceProfile(
                currentMileage: 62000,
                lastOilChangeMileage: 58000,
                annualMileage: 12000,
                drivingPattern: .severe,
                climate: .hot
            ),
            for: vehicle
        )

        let plan = model.servicePlan(for: vehicle)

        #expect(plan.intervalMiles == 3500)
        #expect(plan.nextDueMileage == 61500)
        #expect(plan.milesRemaining == 0)
        #expect(plan.urgencyLabel == "Due now")
    }

    // MARK: Cross-references on result cards

    @Test func oilRecommendationsCarryTheOtherBrandsForTheSameApplication() async throws {
        let model = try makeModel("crossReferences")
        let recommendations = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4 (2AR-FE)"), category: .oilFilter)

        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })

        #expect(oem.crossReferences.contains("WIX 51394"))
        #expect(oem.crossReferences.contains("FRAM PH4967"))
        // A card never lists its own brand back to the reader.
        #expect(!oem.crossReferences.contains { $0.hasPrefix("OEM ") })
        #expect(!wix.crossReferences.contains { $0.hasPrefix("WIX ") })
        // The OEM number leads an aftermarket card's list.
        #expect(wix.crossReferences.first == "OEM 90915-YZZF2")
    }

    @Test func mobil1NumbersAgreeBetweenItsCardAndTheCrossReferences() async throws {
        // A buyer must never see one Mobil 1 number on its own card and another in
        // the "also fits" list of a different brand's card for the same car.
        let model = try makeModel("mobilAgreement")

        let v6 = model.filterRecommendations(for: camry(year: 2011, engine: "3.5L V6 (2GR-FE)", trim: "Base"), category: .oilFilter)
        let mobilV6 = try #require(v6.first { $0.brand == "Mobil 1" })
        let wixV6 = try #require(v6.first { $0.brand == "WIX" })
        #expect(mobilV6.filterModel == "M1C-251A")
        #expect(wixV6.crossReferences.contains("Mobil 1 M1C-251A"))

        let i4 = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4 (2AR-FE)"), category: .oilFilter)
        let mobilI4 = try #require(i4.first { $0.brand == "Mobil 1" })
        let wixI4 = try #require(i4.first { $0.brand == "WIX" })
        #expect(mobilI4.filterModel == "M1-103")
        #expect(wixI4.crossReferences.contains("Mobil 1 M1-103"))
    }

    @Test func mobil1HasNoMakerCaption() {
        // Highline Warren supplies Mobil 1 filters; no source on file says it makes them.
        #expect(FilterBrandInfo.manufacturer(for: "Mobil 1") == nil)
    }

    // MARK: Engine-specific filter families
    //
    // A Camry's four-cylinder takes the 90915-YZZF2 spin-on and its V6 takes the
    // 04152-YZZA1 cartridge. Resolving from make/model alone hands every brand
    // the wrong family, which is what used to happen here. The engines are
    // spelled the way the vehicle picker offers them, because the lookup is
    // keyed on the engine code in that string.

    @Test func camryFourCylinderResolvesTheSpinOnFamily() async throws {
        let model = try makeModel("camryI4")
        let recommendations = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4 (2AR-FE)"), category: .oilFilter)

        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })
        let stp = try #require(recommendations.first { $0.brand == "STP" })

        #expect(oem.filterModel == "90915-YZZF2")
        #expect(wix.filterModel == "51394")
        #expect(stp.filterModel == "S4967")
    }

    @Test func camryV6ResolvesTheCartridgeFamilyNotTheFourCylinderSpinOn() async throws {
        // WIX's own catalog lists 57047 for the 2GR-FE in the 2006–2017 Camry.
        let model = try makeModel("camryV6")
        let recommendations = model.filterRecommendations(for: camry(year: 2011, engine: "3.5L V6 (2GR-FE)", trim: "Base"), category: .oilFilter)

        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })

        #expect(oem.filterModel == "04152-YZZA1")
        #expect(wix.filterModel == "57047")
        // The four-cylinder's numbers must not appear anywhere on a V6 lookup.
        #expect(!recommendations.contains { $0.filterModel == "90915-YZZF2" })
        #expect(!recommendations.contains { $0.filterModel == "51394" })
    }

    @Test func userValidatedCamryV6PartsAreStillHonoured() async throws {
        let model = try makeModel("camryV6Validated")
        let recommendations = model.filterRecommendations(for: camry(year: 2011, engine: "3.5L V6", trim: "Base"), category: .oilFilter)

        let mobil = try #require(recommendations.first { $0.brand == "Mobil 1" })
        #expect(mobil.filterModel == "M1C-251A")
        #expect(mobil.confidence == .exact)
    }

    // MARK: Brand coverage

    @Test func purolatorResultsArriveAsProductTiersRatherThanOneCard() async throws {
        let model = try makeModel("purolatorTiers")
        let brands = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4"), category: .oilFilter).map(\.brand)

        #expect(brands.contains("Purolator Classic"))
        #expect(brands.contains("PurolatorONE™"))
        #expect(brands.contains("PurolatorBOSS®"))
        // The tiered catalog replaces the single "Purolator" card entirely.
        #expect(!brands.contains("Purolator"))
    }

    @Test func oilResultsCoverEveryResolvedBrandFamily() async throws {
        let model = try makeModel("brandCoverage")
        let results = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4 (2AR-FE)"), category: .oilFilter)

        for brand in ["OEM", "WIX", "STP"] {
            let card = try #require(results.first { $0.brand == brand }, "\(brand) should have a card")
            #expect(card.filterModel != nil, "\(brand) should resolve a number for a 2AR-FE Camry")
        }
        // WIX, STP and Premium Guard each list their consumer lines by name.
        let brands = results.map(\.brand)
        for line in ["WIX XP", "STP Extended Life", "Premium Guard"] {
            #expect(brands.contains(line), "\(line) should be listed")
        }
    }

    @Test func oilLookupSourcesCoverTheBrandsTheAppResolves() async throws {
        let model = try makeModel("lookupSources")
        let ids = Set(model.oilLookupSources(for: camry(year: 2017, engine: "2.5L I4 (2AR-FE)")).map(\.id))

        for id in ["mobil1", "purolator", "fram", "wix", "stp", "premium-guard", "napa-gold", "crossref"] {
            #expect(ids.contains(id), "missing lookup source \(id)")
        }
    }

    // MARK: Tires

    @Test func tireResultsReportFactorySizesAndPointAtThePlacard() async throws {
        let model = try makeModel("tires")
        let results = model.filterRecommendations(for: camry(year: 2020, engine: "2.5L I4"), category: .tires)

        #expect(!results.isEmpty)
        let first = try #require(results.first)
        #expect(first.filterModel == "205/65R16 or 235/45R18")
        // The placard is the only authority for size and pressure, so every
        // tire result has to say so.
        #expect(results.allSatisfy { $0.note.contains("door jamb") })
        // A size that follows the wheel can never be claimed as exact.
        #expect(results.allSatisfy { $0.confidence != .exact })
    }

    @Test func vehiclesWithNoTireDataStillGetTheAnswerThatAlwaysWorks() async throws {
        let model = try makeModel("tiresUnknown")
        let obscure = VehicleSpec.make(
            year: 1998, make: "Saab", model: "900", trim: "S", engine: "2.3L I4"
        )
        let results = model.filterRecommendations(for: obscure, category: .tires)

        #expect(!results.isEmpty)
        #expect(results.allSatisfy { $0.filterModel == nil })
        #expect(results.allSatisfy { $0.note.contains("door jamb") })
    }

    @Test func filterBrandCatalogsSitOutTheSizedCategories() async throws {
        let model = try makeModel("sizedCategories")
        let vehicle = camry(year: 2020, engine: "2.5L I4")

        for category in [FilterCategory.tires, .wiperBlades] {
            let brands = model.filterRecommendations(for: vehicle, category: category).map(\.brand)
            #expect(!brands.contains { $0.contains("Purolator") }, "\(category) should not offer filter lines")
            #expect(!brands.contains("STP"))
            #expect(!brands.contains("WIX"))
        }
    }

    @Test func electricVehiclesStillGetTireResults() async throws {
        // The powertrain check must not swallow a category every car has.
        let model = try makeModel("evTires")
        let tesla = VehicleSpec.make(year: 2022, make: "Tesla", model: "Model 3", trim: "Base", engine: "Electric")

        let results = model.filterRecommendations(for: tesla, category: .tires)
        #expect(!results.contains { $0.brand == "Not Applicable" })
        #expect(results.first?.filterModel == "235/45R18 or 235/40R19")
    }

    // MARK: Powertrain applicability

    @Test func electricVehiclesReportNoOilFilterInsteadOfGuessingOne() async throws {
        let model = try makeModel("electric")
        let tesla = VehicleSpec.make(year: 2024, make: "Tesla", model: "Model 3", trim: "Base", engine: "Electric")

        let recommendations = model.filterRecommendations(for: tesla, category: .oilFilter)

        #expect(recommendations.count == 1)
        #expect(recommendations.first?.brand == "Not Applicable")
        #expect(recommendations.allSatisfy { $0.filterModel == nil })
    }

    @Test func chevroletIsNotMistakenForAnElectricVehicle() async throws {
        // "Chevrolet" contains the letters "ev"; a substring check here would
        // tell every Chevy owner their truck has no oil filter.
        let model = try makeModel("chevrolet")
        let silverado = VehicleSpec.make(
            year: 2020, make: "Chevrolet", model: "Silverado 1500", trim: "LT", engine: "5.3L V8"
        )

        #expect(model.isOilFilterApplicable(for: silverado))
        #expect(!model.filterRecommendations(for: silverado, category: .oilFilter)
            .contains { $0.brand == "Not Applicable" })
    }
}
