//
//  FilterBrandCatalogTests.swift
//  FilterFitTests
//
//  Covers the part-number derivations behind the STP, WIX and Premium Guard
//  results. These rules are the only places the app turns one brand's number
//  into another's, so they are also the only places it can invent a part
//  number — each test below pins down both what the rule produces and what it
//  refuses to produce.
//

import Foundation
import Testing
@testable import FilterFit

struct FilterBrandCatalogTests {

    private func vehicle(
        year: Int = 2017,
        make: String = "Toyota",
        model: String = "Camry",
        engine: String = "2.5L I4"
    ) -> VehicleSpec {
        VehicleSpec.make(year: year, make: make, model: model, trim: "LE", engine: engine)
    }

    // MARK: STP

    @Test func stpMirrorsFRAMSpinOnNumbersWithAnSPrefix() async throws {
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "PH7317") == "S7317")
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "XG10575") == "S10575")
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "TG7317") == "S7317")
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "ph7317") == "S7317")
    }

    @Test func stpRefusesToDeriveNumbersOutsideTheSpinOnSeries() async throws {
        // Cartridge elements and air filters use unrelated numbering — guessing
        // here would put a wrong part number in front of a buyer.
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "CH10358") == nil)
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "CA12051") == nil)
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "CF10134") == nil)
        #expect(STPPartResolver.derivedOilNumber(fromFRAM: "PH") == nil)
    }

    @Test func stpOilResultsCoverBothLinesAndShareABaseNumber() async throws {
        let results = STPPartResolver.recommendations(
            for: vehicle(),
            category: .oilFilter,
            oemNumber: "90915-YZZF2",
            framNumber: "PH7317"
        )

        #expect(results.count == 2)
        #expect(results.map(\.filterModel) == ["S7317", "S7317XL"])
        #expect(results.allSatisfy { $0.confidence == .likely })
        #expect(results.allSatisfy { $0.oemReference == "90915-YZZF2" })
    }

    @Test func stpCartridgeApplicationsDeferToTheFinderInsteadOfGuessing() async throws {
        let results = STPPartResolver.recommendations(
            for: vehicle(year: 2011, engine: "3.5L V6"),
            category: .oilFilter,
            oemNumber: "04152-YZZA1",
            framNumber: "CH10358"
        )

        #expect(results.allSatisfy { $0.filterModel == nil })
        #expect(results.allSatisfy { $0.confidence == .verify })
    }

    @Test func stpSkipsWiperBladesEntirely() async throws {
        #expect(STPPartResolver.recommendations(for: vehicle(), category: .wiperBlades).isEmpty)
    }

    // MARK: WIX

    @Test func wixNumbersConvertToNAPAGoldAndPlatinum() async throws {
        let gold = try #require(WIXPartResolver.napaGoldNumber(fromWIX: "51348", category: .oilFilter))
        #expect(gold == "1348")
        #expect(WIXPartResolver.napaPlatinumNumber(fromGold: gold) == "41348")
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "57047", category: .oilFilter) == "7047")
    }

    @Test func napaConversionIsLimitedToOilFilterNumbers() async throws {
        // The documented conversion covers oil filters; applying it to a cabin
        // or air number would send someone to a NAPA counter with a bad number.
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "24484", category: .cabinAirFilter) == nil)
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "49137", category: .engineAirFilter) == nil)
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "51348XP", category: .oilFilter) == nil)
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "WL7531", category: .oilFilter) == nil)
    }

    @Test func wixOilResultsCoverBothLinesWithTheirNAPAEquivalents() async throws {
        let results = WIXPartResolver.recommendations(
            for: vehicle(),
            category: .oilFilter,
            oemNumber: "90915-YZZF2"
        )

        #expect(results.map(\.filterModel) == ["51348", "51348XP"])
        #expect(results.map(\.brand) == ["WIX", "WIX XP"])

        let standard = try #require(results.first)
        #expect(standard.note.contains("NAPA Gold 1348"))
        #expect(try #require(results.last).note.contains("NAPA Platinum 41348"))
    }

    @Test func wixNonOilCategoriesReturnOnlyTheStandardLine() async throws {
        let cabin = WIXPartResolver.recommendations(
            for: vehicle(),
            category: .cabinAirFilter,
            oemNumber: "87139-06030"
        )

        #expect(cabin.count == 1)
        let entry = try #require(cabin.first)
        #expect(entry.filterModel == "24484")
        // The official finder covers every category, not just oil.
        #expect(entry.merchants.contains { $0.merchant == "WIX Filter Finder" })
    }

    // MARK: Premium Guard

    @Test func premiumGuardNumbersConvertToTheirECOGARDEquivalents() async throws {
        #expect(PremiumGuardPartResolver.ecogardNumber(fromPremiumGuard: "PG2500") == "X2500")
        #expect(PremiumGuardPartResolver.ecogardNumber(fromPremiumGuard: "PA5107") == "XA5107")
        #expect(PremiumGuardPartResolver.ecogardNumber(fromPremiumGuard: "PC9954") == "XC9954")
        #expect(PremiumGuardPartResolver.ecogardNumber(fromPremiumGuard: "51348") == nil)
        #expect(PremiumGuardPartResolver.ecogardNumber(fromPremiumGuard: "PG") == nil)
    }

    @Test func premiumGuardOilResultsCoverThreeLinesAndOnlyDeriveTwoNumbers() async throws {
        let results = PremiumGuardPartResolver.recommendations(
            for: vehicle(year: 2018, make: "Ford", model: "F-150", engine: "3.5 EcoBoost"),
            category: .oilFilter,
            oemNumber: "FL-500S"
        )

        #expect(results.count == 3)
        #expect(results.map(\.filterModel) == ["PG2500", "PG2500EX", nil])
        // Ultimate Synthetic is not a suffix of the base number, so it is named
        // but never numbered from here.
        let ultimate = try #require(results.last)
        #expect(ultimate.confidence == .verify)
        #expect(ultimate.brand == "Premium Guard Ultimate Synthetic")
    }

    @Test func ecogardEquivalenceUsesTheBaseNumberNotTheLineSuffix() async throws {
        let results = PremiumGuardPartResolver.recommendations(
            for: vehicle(year: 2018, make: "Ford", model: "F-150", engine: "3.5 EcoBoost"),
            category: .oilFilter,
            oemNumber: "FL-500S"
        )

        // "X2500EX" is not a number ECOGARD publishes.
        #expect(results.allSatisfy { !$0.note.contains("X2500EX") })
        #expect(results.allSatisfy { $0.note.contains("X2500") })
    }

    // MARK: Interchange

    @Test func interchangeResolvesBrandsFromAnOEMNumber() async throws {
        #expect(FilterInterchange.partNumber(brand: "STP", oem: "90915-YZZF2", category: .oilFilter) == "S7317")
        #expect(FilterInterchange.partNumber(brand: "Premium Guard", oem: "FL-500S", category: .oilFilter) == "PG2500")
        #expect(FilterInterchange.partNumber(brand: "WIX", oem: "15400-PLM-A02", category: .oilFilter) == "51365")
        // Punctuation and case in the OEM number must not change the answer.
        #expect(FilterInterchange.partNumber(brand: "WIX", oem: "90915YZZF2", category: .oilFilter) == "51348")
        // A number from a different category must not leak across.
        #expect(FilterInterchange.partNumber(brand: "WIX", oem: "90915-YZZF2", category: .cabinAirFilter) == nil)
    }

    @Test func interchangeSiblingsExcludeTheRequestingBrand() async throws {
        let siblings = FilterInterchange.siblingParts(
            excludingBrand: "stp", oem: "90915-YZZF2", category: .oilFilter
        )

        #expect(!siblings.isEmpty)
        #expect(!siblings.contains { $0.brand == "STP" })
        #expect(siblings.contains { $0.brand == "WIX" && $0.partNumber == "51348" })

        let summary = try #require(FilterInterchange.siblingSummary(
            excludingBrand: "stp", oem: "90915-YZZF2", category: .oilFilter
        ))
        #expect(summary.hasPrefix("Also fits this application:"))
        #expect(!summary.contains("STP"))
    }
}
