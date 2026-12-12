import Foundation
import Testing
@testable import FilterFit

struct UpdateCheckerTests {

    @Test func higherVersionsAreNewer() {
        #expect(UpdateVersion.isNewer("1.0.1", than: "1.0.0"))
        #expect(UpdateVersion.isNewer("1.10.0", than: "1.9.9"))
        #expect(UpdateVersion.isNewer("2026.11.30", than: "2026.11.29"))
    }

    @Test func equalOrOlderVersionsAreNotNewer() {
        #expect(!UpdateVersion.isNewer("1.2", than: "1.2.0"))
        #expect(!UpdateVersion.isNewer("1.2.0", than: "1.2.1"))
        #expect(!UpdateVersion.isNewer("1.9", than: "1.10"))
    }

    @Test func readsTheVersionFromALookupResponse() throws {
        let json = #"{"resultCount":1,"results":[{"version":"1.2.0","trackViewUrl":"https://apps.apple.com/us/app/filterfit/id1"}]}"#
        let release = try #require(UpdateVersion.release(from: Data(json.utf8)))
        #expect(release.version == "1.2.0")
    }

    @Test func noListingMeansNoRelease() {
        let json = #"{"resultCount":0,"results":[]}"#
        #expect(UpdateVersion.release(from: Data(json.utf8)) == nil)
    }
}
