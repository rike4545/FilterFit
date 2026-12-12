//
//  PartNumberExtractionTests.swift
//  FilterFitTests
//
//  The scanner's fallback path reads a part number from printed package text.
//  A wrong fragment or a miss here shows the reader "No part number found", so
//  these cases pin the numbers real packs print.
//

import Foundation
import Testing
@testable import FilterFit

struct PartNumberExtractionTests {

    @Test func aBrandedNumberIsFoundWhole() {
        #expect(PartNumberExtraction.bestCandidate(in: "FRAM PH4967 FULL SYNTHETIC") == "PH4967")
        #expect(PartNumberExtraction.bestCandidate(in: "WIX 51394 SPIN-ON") == "51394")
        #expect(PartNumberExtraction.bestCandidate(in: "Purolator L14476 ServiceTech") == "L14476")
        #expect(PartNumberExtraction.bestCandidate(in: "CA11501 ENGINE AIR FILTER") == "CA11501")
    }

    @Test func aHyphenatedNumberIsNotCutAtTheHyphen() {
        #expect(PartNumberExtraction.bestCandidate(in: "90915-YZZF2 TOYOTA OEM") == "90915-YZZF2")
        #expect(PartNumberExtraction.bestCandidate(in: "Mobil 1 M1-103") == "M1-103")
        #expect(PartNumberExtraction.bestCandidate(in: "K&N HP-1003 HIGH FLOW") == "HP-1003")
    }

    @Test func aPrefixPrintedApartFromItsNumberIsJoined() {
        #expect(PartNumberExtraction.bestCandidate(in: "FRAM PH 4967") == "PH4967")
        #expect(PartNumberExtraction.bestCandidate(in: "PG 2500 PREMIUM GUARD") == "PG2500")
    }

    @Test func aViscosityGradeIsNeverTheNumber() {
        #expect(PartNumberExtraction.bestCandidate(in: "SAE 5W-30 SYNTHETIC") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "SAE5W30 SYNTHETIC") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "SAE 5W-30 FRAM PH4967") == "PH4967")
    }

    @Test func labelledLotDateStandardAndBarcodeAreSkipped() {
        #expect(PartNumberExtraction.bestCandidate(in: "LOT 20251201") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "MADE IN USA LOT 20251201 2025") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "UPC 012345678905") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "012345678905") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "2019 HONDA CIVIC") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "ISO 9001 CERTIFIED") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "QTY 2 PACK ML 500") == nil)
    }

    @Test func aCatalogueNumberBeatsAnEarlierUnknownOne() {
        // 12345 is not catalogued and comes first; PH4967 is, so it wins.
        #expect(PartNumberExtraction.bestCandidate(in: "12345 FRAM PH4967") == "PH4967")
    }

    @Test func emptyOrUnreadableTextFindsNothing() {
        #expect(PartNumberExtraction.bestCandidate(in: "") == nil)
        #expect(PartNumberExtraction.bestCandidate(in: "FILTER OIL SYNTHETIC") == nil)
    }
}
