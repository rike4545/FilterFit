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
        let recommendations = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4"), category: .oilFilter)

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

    // MARK: Engine-specific filter families
    //
    // A Camry's four-cylinder takes the 90915-YZZF2 spin-on and its V6 takes the
    // 04152-YZZA1 cartridge. Resolving from make/model alone hands every brand
    // the wrong family, which is what used to happen here.

    @Test func camryFourCylinderResolvesTheSpinOnFamily() async throws {
        let model = try makeModel("camryI4")
        let recommendations = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4"), category: .oilFilter)

        let oem = try #require(recommendations.first { $0.brand == "OEM" })
        let wix = try #require(recommendations.first { $0.brand == "WIX" })
        let stp = try #require(recommendations.first { $0.brand == "STP" })

        #expect(oem.filterModel == "90915-YZZF2")
        #expect(wix.filterModel == "51394")
        #expect(stp.filterModel == "S4967")
    }

    @Test func camryV6ResolvesTheCartridgeFamilyNotTheFourCylinderSpinOn() async throws {
        let model = try makeModel("camryV6")
        let recommendations = model.filterRecommendations(for: camry(year: 2011, engine: "3.5L V6", trim: "Base"), category: .oilFilter)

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
        let brands = model.filterRecommendations(for: camry(year: 2017, engine: "2.5L I4"), category: .oilFilter).map(\.brand)

        #expect(brands.contains("OEM"))
        #expect(brands.contains("WIX"))
        #expect(brands.contains("WIX XP"))
        #expect(brands.contains("STP"))
        #expect(brands.contains("STP Extended Life"))
        #expect(brands.contains("Premium Guard"))
    }

    @Test func oilLookupSourcesCoverTheBrandsTheAppResolves() async throws {
        let model = try makeModel("lookupSources")
        let ids = Set(model.oilLookupSources(for: camry(year: 2017, engine: "2.5L I4")).map(\.id))

        #expect(ids.contains("wix"))
        #expect(ids.contains("stp"))
        #expect(ids.contains("premium-guard"))
        #expect(ids.contains("napa-gold"))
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
