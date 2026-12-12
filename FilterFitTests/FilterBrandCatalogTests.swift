//
//  FilterBrandCatalogTests.swift
//  FilterFitTests
//
//  Covers the part-number rules behind the STP, WIX and Premium Guard results.
//  These are the only places the app turns one brand's number into another's,
//  so they are also the only places it can invent a part number — each test
//  below pins down both what a rule produces and what it refuses to produce.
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

    @Test func stpOilResultsCoverBothLinesAndShareABaseNumber() async throws {
        let results = STPPartResolver.recommendations(
            for: vehicle(),
            category: .oilFilter,
            oemNumber: "90915-YZZF2"
        )

        #expect(results.count == 2)
        #expect(results.map(\.filterModel) == ["S4967", "S4967XL"])
        #expect(results.allSatisfy { $0.confidence == .likely })
        #expect(results.allSatisfy { $0.oemReference == "90915-YZZF2" })
    }

    @Test func stpNumbersComeOnlyFromPublishedCrossReferences() async throws {
        // STP's numbers do not track FRAM's: FRAM PH7317 is STP S7317, but FRAM
        // PH10575 is STP S10590. There is no digit rule to fall back on, so an
        // application with no single published STP entry must produce no number.
        // Honda 15400-PLM-A01 is listed against three different filters in the
        // ACC interchange, so the number alone doesn't say which STP fits.
        let ambiguousApplication = STPPartResolver.recommendations(
            for: vehicle(year: 2010, make: "Honda", model: "Civic", engine: "1.8L I4 (R18)"),
            category: .oilFilter,
            oemNumber: "15400-PLM-A01"
        )

        #expect(!ambiguousApplication.isEmpty)
        #expect(ambiguousApplication.allSatisfy { $0.filterModel == nil })
        #expect(ambiguousApplication.allSatisfy { $0.confidence == .verify })

        // Subaru 15208AA160 does have one: the ACC interchange lists it on the
        // PH7317 row, whose STP number is S7317.
        let publishedApplication = STPPartResolver.recommendations(
            for: vehicle(make: "Subaru", model: "Outback", engine: "2.5L H4"),
            category: .oilFilter,
            oemNumber: "15208AA160"
        )

        #expect(publishedApplication.map(\.filterModel) == ["S7317", "S7317XL"])
    }

    @Test func stpCartridgeApplicationsUseThePublishedCartridgeNumber() async throws {
        // 04152-YZZA1 is the Toyota V6 cartridge. Both the curated interchange
        // and the ACC table list STP S9972 for it, so the cartridge gets its own
        // number rather than the four-cylinder spin-on's.
        let results = STPPartResolver.recommendations(
            for: vehicle(year: 2011, engine: "3.5L V6 (2GR-FE)"),
            category: .oilFilter,
            oemNumber: "04152-YZZA1"
        )

        #expect(results.map(\.filterModel) == ["S9972", "S9972XL"])
        #expect(results.allSatisfy { $0.confidence == .likely })
        #expect(!results.contains { $0.filterModel?.hasPrefix("S4967") == true })
    }

    @Test func stpSkipsWiperBladesEntirely() async throws {
        #expect(STPPartResolver.recommendations(for: vehicle(), category: .wiperBlades).isEmpty)
    }

    // MARK: WIX

    @Test func wixNumbersConvertToNAPAGoldAndPlatinum() async throws {
        let gold = try #require(WIXPartResolver.napaGoldNumber(fromWIX: "51394", category: .oilFilter))
        #expect(gold == "1394")
        #expect(WIXPartResolver.napaPlatinumNumber(fromGold: gold) == "41394")
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "57502", category: .oilFilter) == "7502")
    }

    @Test func napaConversionIsLimitedToOilFilterNumbers() async throws {
        // The documented conversion covers oil filters; applying it to a cabin
        // or air number would send someone to a NAPA counter with a bad number.
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "24484", category: .cabinAirFilter) == nil)
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "49137", category: .engineAirFilter) == nil)
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "51394XP", category: .oilFilter) == nil)
        #expect(WIXPartResolver.napaGoldNumber(fromWIX: "WL7531", category: .oilFilter) == nil)
    }

    @Test func wixOilResultsCoverBothLinesWithTheirNAPAEquivalents() async throws {
        let results = WIXPartResolver.recommendations(
            for: vehicle(),
            category: .oilFilter,
            oemNumber: "90915-YZZF2"
        )

        #expect(results.map(\.filterModel) == ["51394", "51394XP"])
        #expect(results.map(\.brand) == ["WIX", "WIX XP"])

        let standard = try #require(results.first)
        #expect(standard.note.contains("NAPA Gold 1394"))
        #expect(try #require(results.last).note.contains("NAPA Platinum 41394"))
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
        #expect(PremiumGuardPartResolver.ecogardNumber(fromPremiumGuard: "51394") == nil)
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

    // MARK: Purolator

    @Test func purolatorBaseIsRecoveredFromAnyLinesPartNumber() async throws {
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "L14476") == "14476")
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "PL25608") == "25608")
        // PBL must not be read as an L.
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "PBL25608") == "25608")
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "LX10295") == "10295")
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "TL14610") == "14610")
        // Another brand's number must never be mistaken for a Purolator base.
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "WL10010") == nil)
        #expect(PurolatorPartResolver.base(fromPurolatorNumber: "51394") == nil)
    }

    @Test func purolatorResolvesFromTheOEMNumberRatherThanMakeAndModel() async throws {
        // The make/model table gives one base per model, so on a platform where
        // the engine decides the filter it can only ever be right for one of
        // them. These two Camrys take different filter families.
        let spinOn = PurolatorPartResolver.baseNumber(
            for: vehicle(), category: .oilFilter, oemNumber: "90915-YZZF2"
        )
        let cartridge = PurolatorPartResolver.baseNumber(
            for: vehicle(year: 2011, engine: "3.5L V6"), category: .oilFilter, oemNumber: "04152-YZZA1"
        )

        #expect(spinOn == "14476")
        #expect(cartridge == "25608")
        #expect(spinOn != cartridge)
    }

    @Test func stellantisEnginesResolveToTheirOwnFilterFamilies() async throws {
        // These rows used to map every Stellantis model to 10575 — FRAM's Ford
        // number, belonging to neither engine.
        let ram = vehicle(make: "Ram", model: "1500", engine: "3.6L Pentastar V6")
        let hemi = vehicle(make: "Ram", model: "1500", engine: "5.7L HEMI V8")

        #expect(PurolatorPartResolver.baseNumber(for: ram, category: .oilFilter, oemNumber: "68191349AC") == "36296")
        #expect(PurolatorPartResolver.baseNumber(for: hemi, category: .oilFilter, oemNumber: "MO-899") == "24651")
        // With no OEM number and no make/model row, it declines rather than
        // borrowing one of the two.
        #expect(PurolatorPartResolver.baseNumber(for: ram, category: .oilFilter, oemNumber: nil) == nil)
    }

    @Test func purolatorSitsOutTheSizedCategories() async throws {
        #expect(PurolatorPartResolver.recommendations(for: vehicle(), category: .tires).isEmpty)
        #expect(PurolatorPartResolver.recommendations(for: vehicle(), category: .wiperBlades).isEmpty)
    }

    // MARK: Motorcraft

    @Test func motorcraftOilFilterResolvesForPublishedFordApplication() async throws {
        let group = try #require(CrossReferenceCatalog.oilFitment(
            make: "Ford",
            model: "F-150",
            engine: "3.5L EcoBoost V6",
            year: 2018
        ))
        #expect(CrossReferenceCatalog.part(in: group, brand: "Motorcraft") == "FL-500S")
    }

    @Test func motorcraftNumbersAreNotBorrowedForHondaApplications() async throws {
        #expect(FilterInterchange.partNumber(
            brand: "Motorcraft",
            oem: "15400-PLM-A02",
            category: .oilFilter
        ) == nil)
    }

    // MARK: Interchange

    @Test func interchangeResolvesBrandsFromAnOEMNumber() async throws {
        #expect(FilterInterchange.partNumber(brand: "STP", oem: "90915-YZZF2", category: .oilFilter) == "S4967")
        #expect(FilterInterchange.partNumber(brand: "Premium Guard", oem: "FL-500S", category: .oilFilter) == "PG2500")
        // WIX's own catalog lists 51356 for the Honda/Acura application; 51365
        // is a different filter (Mazda, Subaru, Kubota).
        #expect(FilterInterchange.partNumber(brand: "WIX", oem: "15400-PLM-A02", category: .oilFilter) == "51356")
        // Punctuation and case in the OEM number must not change the answer.
        #expect(FilterInterchange.partNumber(brand: "WIX", oem: "90915YZZF2", category: .oilFilter) == "51394")
        // A number from a different category must not leak across.
        #expect(FilterInterchange.partNumber(brand: "WIX", oem: "90915-YZZF2", category: .cabinAirFilter) == nil)
    }

    @Test func interchangeKeepsToyotaAndHondaSpinOnFamiliesApart() async throws {
        // These two were conflated in an earlier revision: PH7317/S7317 is the
        // Honda family, PH4967/S4967 the Toyota one.
        #expect(FilterInterchange.partNumber(brand: "FRAM", oem: "90915-YZZF2", category: .oilFilter) == "PH4967")
        #expect(FilterInterchange.partNumber(brand: "FRAM", oem: "15400-PLM-A02", category: .oilFilter) == "PH7317")
        #expect(FilterInterchange.partNumber(brand: "STP", oem: "15400-PLM-A02", category: .oilFilter) == "S7317")
    }

    @Test func interchangeSiblingsExcludeTheRequestingBrand() async throws {
        let siblings = FilterInterchange.siblingParts(
            excludingBrand: "stp", oem: "90915-YZZF2", category: .oilFilter
        )

        #expect(!siblings.isEmpty)
        #expect(!siblings.contains { $0.brand == "STP" })
        #expect(siblings.contains { $0.brand == "WIX" && $0.partNumber == "51394" })

        let summary = try #require(FilterInterchange.siblingSummary(
            excludingBrand: "stp", oem: "90915-YZZF2", category: .oilFilter
        ))
        #expect(summary.hasPrefix("Also fits this application:"))
        #expect(!summary.contains("STP"))
    }

    @Test func crossReferenceListLeadsWithTheOEMNumberForAftermarketBrands() async throws {
        let forWIX = FilterInterchange.crossReferenceList(
            excludingBrand: "wix", oem: "90915-YZZF2", category: .oilFilter
        )
        #expect(forWIX.first == "OEM 90915-YZZF2")
        #expect(forWIX.contains("FRAM PH4967"))
        #expect(!forWIX.contains { $0.hasPrefix("WIX ") })

        // The OEM card should not list itself.
        let forOEM = FilterInterchange.crossReferenceList(
            excludingBrand: "OEM", oem: "90915-YZZF2", category: .oilFilter
        )
        #expect(!forOEM.contains { $0.hasPrefix("OEM ") })
        #expect(forOEM.contains("WIX 51394"))
    }
}
