//
//  VINInputTests.swift
//  FilterFitTests
//
//  A VIN becomes part of a request URL, so only letters and digits may get
//  through.
//

import Testing
@testable import FilterFit

struct VINInputTests {

    @Test func dropsSpacesHyphensAndCharactersThatAlterAURL() async throws {
        #expect(VINInput.normalize("1ftfw1e5 4ka-12345") == "1FTFW1E54KA12345")
        #expect(VINInput.normalize("1FT/FW1?#%") == "1FTFW1")
    }

    @Test func uppercasesAndKeepsOnlyASCIILettersAndDigits() async throws {
        #expect(VINInput.normalize("abc123") == "ABC123")
        #expect(VINInput.normalize("ÄBC123") == "BC123")
    }
}
