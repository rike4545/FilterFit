import Foundation
import Testing
@testable import FilterFit

@MainActor
struct AdsStartWaitTests {

    @Test func returnsAsSoonAsTheOperationFinishes() async {
        var finished = false
        let elapsed = await ContinuousClock().measure {
            await AdsManager.run(upTo: .seconds(30)) { finished = true }
        }
        #expect(finished)
        #expect(elapsed < .seconds(15))
    }

    @Test func stopsWaitingAtTheLimit() async {
        let elapsed = await ContinuousClock().measure {
            await AdsManager.run(upTo: .milliseconds(50)) {
                try? await Task.sleep(for: .seconds(30))
            }
        }
        #expect(elapsed >= .milliseconds(50))
        #expect(elapsed < .seconds(15))
    }
}
