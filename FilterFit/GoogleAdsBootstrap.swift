import AppTrackingTransparency
import GoogleMobileAds
import SwiftUI
import UIKit
import UserMessagingPlatform

/// Central point for Google Mobile Ads: gathers user consent through the
/// User Messaging Platform (GDPR / privacy messages configured in AdMob),
/// asks for App Tracking Transparency permission, then starts the SDK. Ads are
/// only requested once consent allows it, and never for someone who bought
/// the one-time ad removal.
@MainActor
@Observable
final class AdsManager {
    static let shared = AdsManager()

    enum AdUnit {
        /// Anchored adaptive banner, the app's only ad format. Pinned to the
        /// bottom of Lookup, Garage, Service, Recents, Results and Deals,
        /// including their first-run empty states.
        static var banner: String {
            #if DEBUG
            // Google's dedicated test unit — never request live ads in development.
            "ca-app-pub-3940256099942544/2435281174"
            #else
            "ca-app-pub-9917450718827221/3190212333"
            #endif
        }
    }

    /// Longest wait for the SDK and its mediation adapters before the first
    /// banner request. The SDK itself can take up to 30 seconds to report back
    /// when one ad network is slow, which would leave a short session with no ad.
    private static let startWaitLimit: Duration = .seconds(4)

    /// True once the consent flow allows ads and the SDK has started, or has
    /// had `startWaitLimit` to do so.
    private(set) var consentAllowsAds = false

    /// Whether ad views draw: true once the consent flow allows ads.
    var canRequestAds: Bool {
        consentAllowsAds
    }

    /// True when UMP says a privacy-options entry point is required, such as in
    /// the EEA and UK. Settings shows its button only then.
    private(set) var privacyOptionsRequired = false

    private var isConfiguring = false

    private init() {}

    /// Runs the UMP consent flow (presenting the consent form if required),
    /// then the ATT prompt, then starts the Mobile Ads SDK. Safe to call
    /// repeatedly.
    func configureIfNeeded() {
        guard !consentAllowsAds, !isConfiguring else { return }
        isConfiguring = true

        Task {
            do {
                try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
                try await ConsentForm.loadAndPresentIfRequired(from: nil)
            } catch {
                print("Ads consent flow error: \(error.localizedDescription)")
            }
            privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required

            // ATT runs after the UMP form so the two permission prompts never
            // stack, and before the SDK starts so it picks up the IDFA on the
            // first ad request rather than the next launch.
            await requestTrackingAuthorizationIfNeeded()

            if ConsentInformation.shared.canRequestAds {
                await Self.run(upTo: Self.startWaitLimit) {
                    _ = await MobileAds.shared.start()
                }
                consentAllowsAds = true
            }

            isConfiguring = false
        }
    }

    /// Runs `operation` and returns when it finishes or when `limit` passes,
    /// whichever is first. An operation that outlasts the limit is not
    /// cancelled, so a slow ad network can still join later requests.
    static func run(upTo limit: Duration, _ operation: @escaping @MainActor () async -> Void) async {
        let (signal, continuation) = AsyncStream.makeStream(of: Void.self)
        Task {
            await operation()
            continuation.finish()
        }
        let timeout = Task {
            try? await Task.sleep(for: limit)
            continuation.finish()
        }
        // The stream carries no values; the loop ends at the first `finish()`.
        for await _ in signal {}
        timeout.cancel()
    }

    /// Opens UMP's privacy options so the user can change their consent choice.
    /// Only called from the Settings button, which is the entry point UMP expects.
    func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            print("Privacy options error: \(error.localizedDescription)")
        }
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    /// Presents Apple's App Tracking Transparency prompt once. Without it the
    /// IDFA is never available, so every request is non-personalized (and paid
    /// at the lowest rate) no matter what the user agreed to in the UMP form.
    private func requestTrackingAuthorizationIfNeeded() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        // iOS silently drops the prompt unless the app is foreground-active,
        // and the status stays `.notDetermined` — so wait rather than burn it.
        guard await waitUntilAppIsActive() else { return }
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }

    /// Waits briefly for the app to reach `.active`. Returns `false` if it
    /// never does, leaving the prompt for a later launch.
    private func waitUntilAppIsActive() async -> Bool {
        for _ in 0..<25 {
            if UIApplication.shared.applicationState == .active { return true }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return UIApplication.shared.applicationState == .active
    }
}
