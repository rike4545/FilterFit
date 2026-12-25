import Testing
@testable import FilterFit

struct AdBannerRetryPolicyTests {
    @Test func retriesBackOffThenSettleAtFiveMinutes() {
        let delays = (1...6).map { AdBannerRetryPolicy.delay(afterFailures: $0) }
        #expect(delays == [20, 40, 80, 160, 300, 300])
    }
}
