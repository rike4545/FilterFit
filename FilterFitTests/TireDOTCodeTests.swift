import Foundation
import Testing
@testable import FilterFit

/// The DOT code parser and age assessment. Dates are pinned so the tests do
/// not age along with the tires they describe.
struct TireDOTCodeTests {

    private let now = TireDOTParser.utcCalendar.date(from: DateComponents(year: 2026, month: 11, day: 8))!

    private func parse(_ text: String, prefix: Bool = true) -> TireDOTCode? {
        TireDOTParser.parse(text, requiresDOTPrefix: prefix, now: now)
    }

    // MARK: Format

    @Test func readsCurrentThirteenSymbolTIN() throws {
        let code = try #require(parse("DOT XB9 R4M2LL 2419"))
        #expect(code.plantCode == "XB9")
        #expect(code.manufacturerCode == "R4M2LL")
        #expect(code.week == 24)
        #expect(code.year == 2019)
        #expect(code.compactTIN == "XB9R4M2LL2419")
    }

    @Test func readsLegacyTwoSymbolPlantCode() throws {
        let code = try #require(parse("DOT U2 LL LMLR 5107"))
        #expect(code.plantCode == "U2")
        #expect(code.week == 51)
        #expect(code.year == 2007)
    }

    @Test func readsRetreadSevenSymbolTIN() throws {
        let code = try #require(parse("DOT ABC 0322"))
        #expect(code.plantCode == "ABC")
        #expect(code.manufacturerCode.isEmpty)
        #expect(code.year == 2022)
    }

    @Test func splitsDOTGluedToTheCode() throws {
        let code = try #require(parse("DOTXB9R4M2LL2419"))
        #expect(code.compactTIN == "XB9R4M2LL2419")
    }

    @Test func ignoresTextAfterTheDateCode() throws {
        let code = try #require(parse("D0T XB 9R 4M2 2419 MAX LOAD 615 KG"))
        #expect(code.year == 2019)
        #expect(code.dateCode == "2419")
    }

    @Test func correctsLettersATINCannotContain() throws {
        // O, I, S and Z are never TIN symbols, so OCR's O/0 and I/1 mix-ups
        // can only mean the digit.
        let code = try #require(parse("DOT XB9 R4M2LL 24I9"))
        #expect(code.dateCode == "2419")
        let plant = try #require(parse("DOT XBO R4M2LL 2419"))
        #expect(plant.plantCode == "XB0")
    }

    @Test func keepsSidewallGroupingForDisplay() throws {
        let code = try #require(parse("DOT 4B1T 7JD 0109"))
        #expect(code.displayString == "DOT 4B1T 7JD 0109")
    }

    @Test func manualEntryMayOmitDOT() throws {
        #expect(parse("XB9 R4M2LL 2419") == nil)
        let code = try #require(parse("XB9 R4M2LL 2419", prefix: false))
        #expect(code.year == 2019)
    }

    // MARK: Rejection

    @Test func rejectsNumbersWithoutDOT() {
        #expect(parse("MAX LOAD 1520 LBS 44 PSI") == nil)
    }

    @Test func rejectsImpossibleWeeks() {
        #expect(parse("DOT XB9 R4M2LL 5925") == nil)
        #expect(parse("DOT XB9 R4M2LL 0019") == nil)
    }

    @Test func rejectsDatesInTheFuture() {
        #expect(parse("DOT XB9 R4M2LL 4627") == nil)
        #expect(parse("DOT XB9 R4M2LL 0130") == nil)
    }

    @Test func prefersFourDigitDateOverPre2000() throws {
        let code = try #require(parse("DOT XB9 R4M2LL 2419"))
        #expect(!code.isPre2000)
        let old = try #require(parse("DOT XB 9R 4M2 241"))
        #expect(old.isPre2000)
        #expect(old.week == 24)
    }

    // MARK: Calendar

    @Test func weekOneIsFirstFullSundayWeek() throws {
        // 49 CFR 574.5: 0109 is January 4–10, 2009.
        let start = try #require(TireDOTParser.startOfWeek(1, year: 2009))
        let parts = TireDOTParser.utcCalendar.dateComponents([.year, .month, .day, .weekday], from: start)
        #expect(parts.year == 2009 && parts.month == 1 && parts.day == 4)
        #expect(parts.weekday == 1)
    }

    @Test func weekOneWhenJanuaryFirstIsSunday() throws {
        // January 1, 2023 was a Sunday.
        let start = try #require(TireDOTParser.startOfWeek(1, year: 2023))
        #expect(TireDOTParser.utcCalendar.component(.day, from: start) == 1)
    }

    // MARK: Age

    @Test func ageThresholds() throws {
        func status(_ text: String) throws -> TireAgeAssessment.Status {
            TireAgeAssessment(code: try #require(parse(text)), now: now).status
        }
        #expect(try status("DOT XB9 R4M2LL 0124") == .good)
        #expect(try status("DOT XB9 R4M2LL 0121") == .inspectAnnually)
        #expect(try status("DOT XB9 R4M2LL 2419") == .pastSixYears)
        #expect(try status("DOT XB9 R4M2LL 0109") == .replace)
        #expect(try status("DOT XB 9R 4M2 241") == .replace)
    }

    @Test func describesAge() throws {
        let code = try #require(parse("DOT XB9 R4M2LL 2419"))
        let assessment = TireAgeAssessment(code: code, now: now)
        #expect(assessment.ageDescription == "7 years, 4 months old")
    }

    @Test func describesVeryNewAndPre2000Tires() throws {
        let fresh = try #require(parse("DOT XB9 R4M2LL 4426"))
        #expect(TireAgeAssessment(code: fresh, now: now).ageDescription == "Less than 1 month old")
        let old = try #require(parse("DOT XB 9R 4M2 241"))
        #expect(TireAgeAssessment(code: old, now: now).ageDescription == "Over 25 years old")
    }

    @Test func everyVerdictSaysWhatToDo() throws {
        for text in ["DOT XB9 R4M2LL 0124", "DOT XB9 R4M2LL 0121", "DOT XB9 R4M2LL 2419", "DOT XB9 R4M2LL 0109", "DOT XB 9R 4M2 241"] {
            let assessment = TireAgeAssessment(code: try #require(parse(text)), now: now)
            #expect(!assessment.title.isEmpty)
            #expect(!assessment.meaning.isEmpty)
            #expect(!assessment.action.isEmpty)
        }
    }
}
