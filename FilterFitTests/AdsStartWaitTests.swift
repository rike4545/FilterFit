import Foundation
import Testing
@testable import FilterFit

/// Checks what ends the wait, not how long it took: the suite's main-actor
/// tests queue behind one another, so elapsed time says nothing about it.
@MainActor
struct AdsStartWaitTests {

    /// Sitting out the one-day limit would trip the time limit.
    @Test(.timeLimit(.minutes(5)))
    func returnsOnceTheOperationFinishes() async {
        var finished = false
        await AdsManager.run(upTo: .seconds(86_400)) { finished = true }
        #expect(finished)
    }

    /// The operation can't finish until the wait has already returned.
    @Test(.timeLimit(.minutes(5)))
    func returnsAtTheLimitWhileTheOperationIsStillRunning() async {
        let (gate, opener) = AsyncStream.makeStream(of: Void.self)
        var finished = false
        await AdsManager.run(upTo: .milliseconds(50)) {
            for await _ in gate {}
            finished = true
        }
        #expect(!finished)
        opener.finish()
    }
}
