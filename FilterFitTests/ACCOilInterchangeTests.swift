//
//  ACCOilInterchangeTests.swift
//  FilterFitTests
//
//  Covers the ACC Barcodes oil filter table and how FilterInterchange consults
//  it. Two things matter here and nothing else really does: that the curated
//  groups still win wherever they cover an application, and that the table
//  declines rather than guesses when its listings for a brand are different
//  parts instead of tiers of one filter. Each test below pins one of those.
//

import Foundation
import Testing
@testable import FilterFit

struct ACCOilInterchangeTests {

    // MARK: Curated precedence

    @Test func curatedGroupsWinWhereTheyCoverAnApplication() async throws {
        // 90915-YZZF2 is in both tables. ACC lists five WIX numbers against its
        // core; the curated set names one, and that one must be the answer.
        let accListing = ACCOilInterchange.partNumbers(brand: "WIX", oem: "90915-YZZF2")
        #expect(accListing.count > 1)

        #expect(FilterInterchange.partNumber(
            brand: "WIX", oem: "90915-YZZF2", category: .oilFilter
        ) == "51394")
    }

    @Test func theToyotaV6FramNumberIsTheCartridgeForItsOwnOEMNumber() async throws {
        // CH10358 belongs to the core whose Toyota numbers are 04152-37010,
        // 04152-B1010 and 04152-YZZA6 — a different application. 04152-YZZA1
        // takes CH9972, which is the core carrying the WIX, Purolator and Mobil
        // numbers this group already had.
        #expect(FilterInterchange.partNumber(
            brand: "FRAM", oem: "04152-YZZA1", category: .oilFilter
        ) == "CH9972")

        let core = ACCOilInterchange.core(forOEM: "04152-YZZA1")
        #expect(core?.parts["fram"]?.contains("CH9972") == true)
        #expect(core?.parts["fram"]?.contains("CH10358") == false)
    }

    @Test func theHondaWixNumberMatchesItsOwnOEMNumberNotTheNeighbouringOne() async throws {
        // 51365 belongs to the core for Honda 15400-PLM-A01. A02 is a different
        // core, whose WIX number is 51356.
        #expect(FilterInterchange.partNumber(
            brand: "WIX", oem: "15400-PLM-A02", category: .oilFilter
        ) == "51356")

        let a02 = ACCOilInterchange.core(forOEM: "15400-PLM-A02")
        #expect(a02?.core == "PH7317")
        #expect(a02?.parts["wix"]?.contains("51356") == true)

        // A01 is listed against three cores, so it resolves to nothing on its
        // own — but 51365 is one of their numbers, which is why it could be
        // mistaken for A02's.
        let a01 = ACCOilInterchange.matchingCores(forOEM: "15400-PLM-A01")
        #expect(a01.count == 3)
        #expect(ACCOilInterchange.core(forOEM: "15400-PLM-A01") == nil)
        #expect(a01.contains { $0.parts["wix"]?.contains("51365") == true })
    }

    // MARK: The fallback fills gaps

    @Test func applicationsOutsideTheCuratedSetResolveThroughACC() async throws {
        // 90915-YZZD1 is not a curated group, so this can only come from ACC.
        #expect(FilterInterchange.group(forOEM: "90915-YZZD1", category: .oilFilter) == nil)

        #expect(FilterInterchange.partNumber(
            brand: "FRAM", oem: "90915-YZZD1", category: .oilFilter
        ) == "PH3614")
        #expect(FilterInterchange.partNumber(
            brand: "Purolator", oem: "90915-YZZD1", category: .oilFilter
        ) == "L10241")
        #expect(FilterInterchange.partNumber(
            brand: "STP", oem: "90915-YZZD1", category: .oilFilter
        ) == "S3614")
    }

    @Test func brandNamesStillMatchFuzzilyThroughTheFallback() async throws {
        // A display name has to resolve the same way it does for curated groups.
        for name in ["Purolator", "PurolatorONE™", "Purolator Boss"] {
            #expect(FilterInterchange.partNumber(
                brand: name, oem: "90915-YZZD1", category: .oilFilter
            ) == "L10241", "\(name) should resolve to the Purolator listing")
        }
    }

    // MARK: Product tiers versus different parts

    @Test func tiersOfOneFilterResolveToTheBaseLine() async throws {
        // Each of these lists several numbers sharing one digit stem, so they
        // are one filter in several tiers and the base is well defined.
        #expect(ACCOilInterchange.basePartNumber(brand: "FRAM", oem: "MO-349") == "CH11665")
        #expect(ACCOilInterchange.basePartNumber(brand: "STP", oem: "MO-349") == "S11665")
        #expect(ACCOilInterchange.basePartNumber(brand: "WIX", oem: "MO-349") == "WL10010")
        #expect(ACCOilInterchange.basePartNumber(brand: "Mobil 1", oem: "90915-YZZD1") == "M1-102")
        #expect(ACCOilInterchange.basePartNumber(brand: "K&N", oem: "90915-YZZD1") == "HP-1002")
    }

    @Test func differentPartsAreDeclinedRatherThanChosenBetween() async throws {
        // These listings have different digit stems, so they are genuinely
        // different parts and there is no basis for picking one.
        let ambiguous: [(brand: String, oem: String)] = [
            (brand: "WIX", oem: "90915-YZZD1"),          // 51348, 51762, 57000, 57023
            (brand: "NAPA", oem: "90915-YZZD1"),         // 1269, 1348, 1374, 41348
            (brand: "Denso", oem: "90915-YZZD1"),        // 150-1002, -1003, -2010
            (brand: "Premium Guard", oem: "MO-349")      // PG6296, PG9925EX
        ]
        for (brand, oem) in ambiguous {
            let listed = ACCOilInterchange.partNumbers(brand: brand, oem: oem)
            #expect(listed.count > 1, "\(brand) for \(oem) should list several numbers")
            #expect(
                Set(listed.map(ACCOilInterchange.digitStem)).count > 1,
                "\(brand) for \(oem) should have differing stems"
            )
            #expect(
                ACCOilInterchange.basePartNumber(brand: brand, oem: oem) == nil,
                "\(brand) for \(oem) must decline, not choose"
            )
        }
    }

    @Test func digitStemTakesTheLongestRunOfDigits() async throws {
        #expect(ACCOilInterchange.digitStem("PH3614") == "3614")
        #expect(ACCOilInterchange.digitStem("M1C-251A") == "251")
        #expect(ACCOilInterchange.digitStem("150-2010") == "2010")
        #expect(ACCOilInterchange.digitStem("WL10010XP") == "10010")
        #expect(ACCOilInterchange.digitStem("B-3387") == "3387")
        #expect(ACCOilInterchange.digitStem("") == "")
    }

    // MARK: Boundaries

    @Test func onlyOilFiltersReachTheACCTable() async throws {
        // The table is oil filters only, so no other category may consult it
        // even for an OEM number it happens to cover.
        for category in FilterCategory.allCases where category != .oilFilter {
            #expect(
                FilterInterchange.partNumber(
                    brand: "FRAM", oem: "90915-YZZD1", category: category
                ) == nil,
                "\(category.rawValue) must not resolve through the oil table"
            )
        }
        // And a curated non-oil group still answers normally.
        #expect(FilterInterchange.partNumber(
            brand: "WIX", oem: "87139-06030", category: .cabinAirFilter
        ) == "24484")
    }

    @Test func unknownAndMissingOEMNumbersResolveToNothing() async throws {
        #expect(ACCOilInterchange.core(forOEM: nil) == nil)
        #expect(ACCOilInterchange.core(forOEM: "NOT-A-PART-NUMBER") == nil)
        #expect(FilterInterchange.partNumber(
            brand: "FRAM", oem: nil, category: .oilFilter
        ) == nil)
        #expect(FilterInterchange.partNumber(
            brand: "FRAM", oem: "NOT-A-PART-NUMBER", category: .oilFilter
        ) == nil)
    }

    @Test func oemNumbersMatchRegardlessOfPunctuationAndCase() async throws {
        let canonical = ACCOilInterchange.core(forOEM: "90915-YZZD1")
        #expect(canonical != nil)
        for spelling in ["90915YZZD1", "90915-yzzd1", " 90915-YZZD1 "] {
            #expect(
                ACCOilInterchange.core(forOEM: spelling)?.core == canonical?.core,
                "\(spelling) should reach the same core"
            )
        }
    }

    // MARK: Sibling lists

    @Test func siblingListsExcludeTheAskingBrandAndKeepEveryListing() async throws {
        let siblings = FilterInterchange.siblingParts(
            excludingBrand: "WIX", oem: "90915-YZZD1", category: .oilFilter
        )
        #expect(!siblings.isEmpty)
        #expect(siblings.allSatisfy { $0.brand.lowercased() != "wix" })
        // Purolator's three tiers are shown, not reduced to one.
        let purolator = siblings.first { $0.brand == "Purolator" }?.partNumber
        #expect(purolator?.contains("L10241") == true)
        #expect(purolator?.contains("TL10241") == true)
    }

    @Test func theCrossReferenceListLeadsWithTheOEMNumberForACCApplications() async throws {
        // This used to be unreachable for ACC applications: the method returned
        // early when there was no curated group to read an OEM number from.
        let entries = FilterInterchange.crossReferenceList(
            excludingBrand: "WIX", oem: "90915-YZZD1", category: .oilFilter
        )
        #expect(entries.first == "OEM 90915-YZZD1")
        #expect(entries.count > 1)
    }

    // MARK: Table shape

    @Test func everyRowCarriesAtLeastOneOEMNumberAndOneBrand() async throws {
        #expect(!ACCOilInterchange.cores.isEmpty)
        for core in ACCOilInterchange.cores {
            #expect(!core.oemNumbers.isEmpty, "\(core.core) has no OEM number to key on")
            #expect(!core.parts.isEmpty, "\(core.core) has no brand listings")
            #expect(
                core.parts.values.allSatisfy { !$0.isEmpty },
                "\(core.core) has a brand with an empty list"
            )
        }
    }

    // MARK: OEM numbers claimed by more than one row

    @Test func anOEMNumberOnSeveralRowsIsReportedAsSeveral() async throws {
        // Subaru 15208-AA100 is listed against two cores whose FRAM numbers are
        // PH6607 and PH9688 — different filters, so the OEM number alone cannot
        // decide. matchingCores must surface both.
        let claiming = ACCOilInterchange.matchingCores(forOEM: "15208-AA100")
        #expect(claiming.count == 2)
        #expect(Set(claiming.map(\.core)) == ["COR6607ACC", "COR9688ACC"])
    }

    @Test func anOEMNumberOnSeveralRowsResolvesToNothing() async throws {
        // Everything downstream of core(forOEM:) has to decline, rather than
        // take whichever row happens to sort first.
        #expect(ACCOilInterchange.core(forOEM: "15208-AA100") == nil)
        #expect(ACCOilInterchange.partNumbers(brand: "FRAM", oem: "15208-AA100").isEmpty)
        #expect(ACCOilInterchange.basePartNumber(brand: "FRAM", oem: "15208-AA100") == nil)
        #expect(ACCOilInterchange.siblingParts(
            excludingBrand: "WIX", oem: "15208-AA100"
        ).isEmpty)
        #expect(FilterInterchange.partNumber(
            brand: "FRAM", oem: "15208-AA100", category: .oilFilter
        ) == nil)
        #expect(FilterInterchange.crossReferenceList(
            excludingBrand: "WIX", oem: "15208-AA100", category: .oilFilter
        ).isEmpty)
    }

    @Test func everySingleClaimantNumberStillResolves() async throws {
        // The decline above must not swallow the unambiguous majority: every OEM
        // number claimed by exactly one row has to reach that row.
        var single = 0, multiple = 0
        for core in ACCOilInterchange.cores {
            for oem in core.oemNumbers {
                let claiming = ACCOilInterchange.matchingCores(forOEM: oem)
                #expect(!claiming.isEmpty, "\(oem) should reach the row that lists it")
                if claiming.count == 1 {
                    single += 1
                    #expect(ACCOilInterchange.core(forOEM: oem)?.core == core.core)
                } else {
                    multiple += 1
                    #expect(ACCOilInterchange.core(forOEM: oem) == nil)
                }
            }
        }
        #expect(single > multiple, "most OEM numbers should be unambiguous")
        #expect(single > 100, "expected the great majority to resolve; got \(single)")
    }
}
