//
//  PurolatorBaseResolutionTests.swift
//  FilterFitTests
//
//  Pins the behaviour left behind after the make/model `knownBases` table was
//  removed. The point of these tests is the negative case: a vehicle whose OEM
//  number the app does not know must get *no* Purolator number, because the
//  table that used to answer from make and model alone was wrong 21 times out
//  of 25 where it could be checked.
//

import Foundation
import Testing
@testable import FilterFit

struct PurolatorBaseResolutionTests {

    private func vehicle(
        year: Int = 2019,
        make: String,
        model: String,
        engine: String = "2.5L I4"
    ) -> VehicleSpec {
        VehicleSpec.make(year: year, make: make, model: model, trim: "LE", engine: engine)
    }

    // MARK: Resolution comes from the OEM number

    @Test func anOEMNumberOnFileResolvesToItsPublishedBase() async throws {
        #expect(PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry"),
            category: .oilFilter,
            oemNumber: "90915-YZZF2"
        ) == "14476")

        #expect(PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry", engine: "3.5L V6"),
            category: .oilFilter,
            oemNumber: "04152-YZZA1"
        ) == "25608")

        // Published Purolator interchanges also resolve for engine-air and cabin filters.
        #expect(PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Honda", model: "Civic"),
            category: .engineAirFilter,
            oemNumber: "17220-5BA-A00"
        ) == "29151")

        #expect(PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry"),
            category: .cabinAirFilter,
            oemNumber: "87139-06030"
        ) == "35479")

        #expect(PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry"),
            category: .cabinAirFilter,
            oemNumber: "87139-50100"
        ) == "35667")
    }

    @Test func theSameModelResolvesDifferentlyPerEngine() async throws {
        // This is the whole reason the make/model table had to go: one key
        // cannot be right for both engines.
        let fourCylinder = PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry", engine: "2.5L I4"),
            category: .oilFilter,
            oemNumber: "90915-YZZF2"
        )
        let v6 = PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry", engine: "3.5L V6"),
            category: .oilFilter,
            oemNumber: "04152-YZZA1"
        )
        #expect(fourCylinder != nil)
        #expect(v6 != nil)
        #expect(fourCylinder != v6)
    }

    // MARK: No OEM number means no answer

    @Test func noOEMNumberYieldsNoBaseRatherThanAMakeModelGuess() async throws {
        // Every one of these used to receive a base from the make/model table.
        let cases: [(make: String, model: String, category: FilterCategory)] = [
            (make: "Toyota", model: "Camry", category: .oilFilter),
            (make: "Honda", model: "Accord", category: .oilFilter),
            (make: "Ford", model: "F-150", category: .oilFilter),
            (make: "Chevrolet", model: "Silverado 1500", category: .oilFilter),
            (make: "Hyundai", model: "Elantra", category: .oilFilter),
            (make: "BMW", model: "3 Series", category: .oilFilter),
            (make: "Nissan", model: "Altima", category: .engineAirFilter),
            (make: "Toyota", model: "Camry", category: .cabinAirFilter)
        ]
        for (make, model, category) in cases {
            #expect(
                PurolatorPartResolver.baseNumber(
                    for: vehicle(make: make, model: model),
                    category: category,
                    oemNumber: nil
                ) == nil,
                "\(make) \(model) \(category.rawValue) must not resolve without an OEM number"
            )
        }
    }

    @Test func purolatorTechEngineAirIsLimitedToItsPublishedApplication() async throws {
        let supported = PurolatorPartResolver.recommendations(
            for: vehicle(year: 2017, make: "Honda", model: "Civic", engine: "2.0L I4"),
            category: .engineAirFilter,
            oemNumber: "17220-5BA-A00"
        )
        #expect(supported.count == 1)
        #expect(supported.first?.brand == "PurolatorTECH™")
        #expect(supported.first?.filterModel == "TA29151")

        let laterYear = PurolatorPartResolver.recommendations(
            for: vehicle(year: 2020, make: "Honda", model: "Civic", engine: "2.0L I4"),
            category: .engineAirFilter,
            oemNumber: "17220-5BA-A00"
        )
        #expect(laterYear.count == 1)
        #expect(laterYear.first?.filterModel == nil)
        #expect(laterYear.first?.confidence == .verify)

        let unknownEngine = PurolatorPartResolver.recommendations(
            for: vehicle(year: 2017, make: "Honda", model: "Civic", engine: "Unspecified"),
            category: .engineAirFilter,
            oemNumber: "17220-5BA-A00"
        )
        #expect(unknownEngine.first?.filterModel == nil)
    }

    @Test func anUnknownOEMNumberYieldsNoBase() async throws {
        #expect(PurolatorPartResolver.baseNumber(
            for: vehicle(make: "Toyota", model: "Camry"),
            category: .oilFilter,
            oemNumber: "NOT-A-REAL-NUMBER"
        ) == nil)
    }

    @Test func anotherBrandsNumberIsNeverReadAsAPurolatorBase() async throws {
        // FilterInterchange is keyed by OEM number, so passing an aftermarket
        // number must not resolve to anything.
        for number in ["WL10010", "51394", "PH4967", "S4967", "CH9972"] {
            #expect(
                PurolatorPartResolver.baseNumber(
                    for: vehicle(make: "Toyota", model: "Camry"),
                    category: .oilFilter,
                    oemNumber: number
                ) == nil,
                "\(number) is not an OEM number and must not resolve"
            )
        }
    }

    // MARK: The 20K tier offers nothing until real LX data exists

    @Test func the20KTierProducesNoPartNumber() async throws {
        // Its base -> LX map was FRAM numbers with an LX prefix, with LX7317
        // assigned to four different bases. Removed, so the tier is silent.
        for base in ["14476", "25608", "22500", "14612"] {
            #expect(
                PurolatorPartResolver.formattedPartNumber(
                    tier: .twentyK, category: .oilFilter, base: base
                ) == nil,
                "20K must not offer a number for base \(base)"
            )
        }
    }

    @Test func theOtherTiersStillBuildFromTheBase() async throws {
        // Removing the LX map must not have disturbed the prefix-based tiers.
        let classic = PurolatorPartResolver.formattedPartNumber(
            tier: .classic, category: .oilFilter, base: "14476"
        )
        #expect(classic == "L14476")

        // Every non-20K oil tier yields a number ending in the base.
        for tier in PurolatorTier.allCases where tier != .twentyK {
            let number = PurolatorPartResolver.formattedPartNumber(
                tier: tier, category: .oilFilter, base: "14476"
            )
            #expect(number?.hasSuffix("14476") == true, "\(tier) should build from the base")
        }
    }

    @Test func aNilBaseProducesNoPartNumberForAnyTier() async throws {
        for tier in PurolatorTier.allCases {
            #expect(PurolatorPartResolver.formattedPartNumber(
                tier: tier, category: .oilFilter, base: nil
            ) == nil)
        }
    }

    // MARK: Round-tripping a published number

    @Test func basesRecoveredFromPublishedNumbersDropOnlyThePrefix() async throws {
        let expected: [String: String] = [
            "L14476": "14476",
            "PL14476": "14476",
            "PBL14476": "14476",
            "TL14476": "14476",
            "A46297": "46297",     // engine air
            "TA29151": "29151",    // PurolatorTECH engine air
            "TC35667": "35667",    // PurolatorTECH cabin air
            "L25608": "25608"
        ]
        for (number, base) in expected {
            #expect(
                PurolatorPartResolver.base(fromPurolatorNumber: number) == base,
                "\(number) should reduce to \(base)"
            )
        }
    }
}
