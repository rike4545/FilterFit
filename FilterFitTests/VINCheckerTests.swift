import Foundation
import Testing
@testable import FilterFit

/// Pure checks on a VIN as it is typed or scanned. No network and no UI.
struct VINCheckerTests {

    // MARK: Check digit

    @Test func theStandardExampleHasXAsItsCheckDigit() {
        #expect(VINChecker.checkDigit(for: "1M8GDM9AXKP042788") == "X")
    }

    @Test func aStandardVINHasThreeAsItsCheckDigit() {
        #expect(VINChecker.checkDigit(for: "1HGCM82633A004352") == "3")
    }

    @Test func anotherVINHasFiveAsItsCheckDigit() {
        #expect(VINChecker.checkDigit(for: "3GNCJLSB5HL100000") == "5")
    }

    @Test func noCheckDigitIsGivenForTextThatIsNotSeventeenCharacters() {
        #expect(VINChecker.checkDigit(for: "1HGCM82633A") == nil)
    }

    // MARK: Checking a typed VIN

    @Test func aValidVINPassesTheCheck() {
        #expect(VINChecker.check("1HGCM82633A004352") == .checkDigitMatches)
    }

    @Test func spacesHyphensAndLowerCaseAreTidiedBeforeChecking() {
        #expect(VINChecker.check("1hg cm8 2633-a004352") == .checkDigitMatches)
    }

    @Test func aWrongCheckDigitNamesTheDigitItShouldBe() {
        // The ninth character of 1HGCM82633A004352 is 3. Here it is 4.
        #expect(VINChecker.check("1HGCM82643A004352") == .checkDigitMismatch(expected: "3", northAmerican: true))
    }

    @Test func aWrongCheckDigitOutsideNorthAmericaIsOnlyAWarning() {
        // Starts with K, so it is not North American. Its check digit should be 0.
        #expect(VINChecker.check("KHGCM82633A004352") == .checkDigitMismatch(expected: "0", northAmerican: false))
    }

    @Test func lettersIOAndQAreNeverAllowed() {
        #expect(VINChecker.check("1HGCM8263IA004352") == .invalidCharacters("I"))
        #expect(VINChecker.check("1HGCM82633AO04352") == .invalidCharacters("O"))
    }

    @Test func punctuationIsNotAllowed() {
        #expect(VINChecker.check("1HG/CM82633A004352") == .invalidCharacters("/"))
    }

    @Test func aVINThatIsTooShortReportsHowManyCharactersItHas() {
        #expect(VINChecker.check("1HG") == .tooShort(count: 3))
        #expect(VINChecker.check("1HGCM82633") == .tooShort(count: 10))
    }

    @Test func elevenToSixteenCharactersIsAcceptedWithAWarning() {
        #expect(VINChecker.check("1HGCM82633A") == .shortOfFull(count: 11))
        #expect(VINChecker.check("1HGCM82633A0043") == .shortOfFull(count: 15))
    }

    @Test func aVINThatIsTooLongReportsHowManyCharactersItHas() {
        #expect(VINChecker.check("1HGCM82633A004352X") == .tooLong(count: 18))
    }

    @Test func nothingTypedOrOnlyPunctuationIsEmpty() {
        #expect(VINChecker.check("") == .empty)
        #expect(VINChecker.check("  - ") == .empty)
    }

    @Test func onlyVINsThatCanBeDecodedAreSentToNHTSA() {
        #expect(VINCheck.empty.allowsDecode == false)
        #expect(VINCheck.invalidCharacters("I").allowsDecode == false)
        #expect(VINCheck.tooShort(count: 3).allowsDecode == false)
        #expect(VINCheck.tooLong(count: 18).allowsDecode == false)
        #expect(VINCheck.shortOfFull(count: 11).allowsDecode)
        #expect(VINCheck.checkDigitMatches.allowsDecode)
        #expect(VINCheck.checkDigitMismatch(expected: "3", northAmerican: true).allowsDecode)
    }

    // MARK: Model year

    @Test func theTenthCharacterGivesTheModelYear() {
        #expect(VINChecker.modelYear(tenthCharacter: "H", now: 2026) == 2017)
        #expect(VINChecker.modelYear(tenthCharacter: "A", now: 2026) == 2010)
        #expect(VINChecker.modelYear(tenthCharacter: "Y", now: 2026) == 2000)
        #expect(VINChecker.modelYear(tenthCharacter: "1", now: 2026) == 2001)
    }

    @Test func aCharacterThatIsNotAModelYearCodeGivesNothing() {
        #expect(VINChecker.modelYear(tenthCharacter: "U", now: 2026) == nil)
    }

    // MARK: Reading a VIN out of scanned text

    @Test func aVINIsFoundInsideLabelledText() {
        #expect(VINChecker.extractVIN(fromScannedText: "VIN1HGCM82633A004352") == "1HGCM82633A004352")
    }

    @Test func anOInAScannedVINIsReadAsZero() {
        #expect(VINChecker.extractVIN(fromScannedText: "1HGCM82633AO04352") == "1HGCM82633A004352")
    }

    @Test func aVINWithATypoIsStillReturnedSoTheCheckerCanFlagIt() {
        #expect(VINChecker.extractVIN(fromScannedText: "VIN 1HGCM82643A004352") == "1HGCM82643A004352")
    }

    @Test func textWithNoVINInItGivesNothing() {
        #expect(VINChecker.extractVIN(fromScannedText: "Hello world") == nil)
    }
}

/// The decode path in the app model. The network is replaced by stubs, so each
/// case runs offline and must produce exactly the outcome named in its test.
@MainActor
struct VINDecodeOutcomeTests {

    private func makeModel(_ suite: String, stub: AnyClass? = nil) throws -> AppModel {
        let name = "VINDecodeOutcomeTests.\(suite)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        let configuration = URLSessionConfiguration.ephemeral
        if let stub {
            configuration.protocolClasses = [stub]
        }
        return AppModel(defaults: defaults, session: URLSession(configuration: configuration))
    }

    @Test func aVINThatFailsTheChecksIsNeverSent() async throws {
        let model = try makeModel("invalid")
        let outcome = await model.decodeVINOutcome("1HG")
        guard case .invalidInput(let check) = outcome else {
            Issue.record("Expected .invalidInput, got \(outcome)")
            return
        }
        #expect(check == .tooShort(count: 3))
    }

    @Test func aLostConnectionIsOffline() async throws {
        let model = try makeModel("offline", stub: VINOutcomeOfflineStub.self)
        let outcome = await model.decodeVINOutcome("1HGCM82633A004352")
        guard case .offline = outcome else {
            Issue.record("Expected .offline, got \(outcome)")
            return
        }
    }

    @Test func aServerErrorIsServiceUnavailable() async throws {
        let model = try makeModel("server", stub: VINOutcomeServerErrorStub.self)
        let outcome = await model.decodeVINOutcome("1HGCM82633A004352")
        guard case .serviceUnavailable = outcome else {
            Issue.record("Expected .serviceUnavailable, got \(outcome)")
            return
        }
    }

    @Test func aVINNHTSACannotMatchIsNotRecognised() async throws {
        let model = try makeModel("nomatch", stub: VINOutcomeNoMatchStub.self)
        let outcome = await model.decodeVINOutcome("1HGCM82633A004352")
        guard case .notRecognized = outcome else {
            Issue.record("Expected .notRecognized, got \(outcome)")
            return
        }
    }
}

// MARK: Stubs

/// Fails every request as if the device had no connection.
private final class VINOutcomeOfflineStub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
    }
    override func stopLoading() {}
}

/// Answers every request with an HTTP error.
private final class VINOutcomeServerErrorStub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        respondWith(status: 500, body: Data())
    }
    override func stopLoading() {}
}

/// Answers every request with no vehicle rows, which is what NHTSA returns for a VIN it cannot match.
private final class VINOutcomeNoMatchStub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        respondWith(status: 200, body: Data(#"{"Results":[]}"#.utf8))
    }
    override func stopLoading() {}
}

private extension URLProtocol {
    func respondWith(status: Int, body: Data) {
        let url = request.url ?? URL(fileURLWithPath: "/")
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }
}
