import AppTrackingTransparency
import FirebaseAnalytics
import FirebaseCore
import GoogleMobileAds
import SwiftUI
import UIKit
import UserMessagingPlatform

/// Central point for Google Mobile Ads: gathers user consent through the
/// User Messaging Platform (GDPR / US-state privacy messages configured in
/// AdMob), asks for App Tracking Transparency permission, then starts the SDK.
/// Ads are only requested once consent allows it.
@MainActor
@Observable
final class AdsManager {
    static let shared = AdsManager()

    enum AdUnit {
        /// Banner unit. Used as the anchored adaptive banner (Select Vehicle,
        /// Garage, Results and Service screens) and as the medium-rectangle
        /// fallback when a native slot goes unfilled.
        static var banner: String {
            #if DEBUG
            // Google's dedicated test unit — never request live ads in development.
            "ca-app-pub-3940256099942544/2435281174"
            #else
            "ca-app-pub-9917450718827221/3190212333"
            #endif
        }

        /// Native advanced, rendered inline in Lookup, Deals and Recents.
        static var native: String {
            #if DEBUG
            "ca-app-pub-3940256099942544/3986624511"
            #else
            "ca-app-pub-9917450718827221/6577657182"
            #endif
        }
    }

    /// Longest we hold the first ad request waiting for `MobileAds.start` to
    /// report every adapter ready. Some mediation adapters can take far longer
    /// than this on a cold launch; past this point the first request goes out
    /// anyway rather than leaving the slots empty.
    static let initializationTimeout: Duration = .seconds(4)

    /// Minimum age before an on-screen native ad is swapped for a fresh one.
    /// AdMob's floor is 30 seconds; one second of headroom keeps clock jitter
    /// from ever landing under it.
    static let nativeRefreshInterval: TimeInterval = 31

    /// True once consent allows ads and the SDK has been started (or the
    /// start-up timeout has passed).
    private(set) var canRequestAds = false

    /// True when the user is in a region (EEA, UK, Switzerland, US states with
    /// privacy laws) where they must be able to revisit their ad choices.
    /// Drives the "Ad Privacy Choices" row in Settings.
    private(set) var privacyOptionsRequired = false

    private var isConfiguring = false
    private var sdkStartRequested = false
    private var sdkReported = false

    private init() {}

    /// Runs the UMP consent flow (presenting the consent form if required),
    /// then the ATT prompt, then starts the Mobile Ads SDK. Safe to call
    /// repeatedly.
    func configureIfNeeded() {
        guard !canRequestAds, !isConfiguring else { return }
        isConfiguring = true

        Task {
            // Consent gathered on an earlier launch is still valid while the
            // refreshed consent info is fetched, so returning users get ads
            // immediately instead of waiting on a network round-trip.
            if ConsentInformation.shared.canRequestAds {
                await startSDKIfNeeded()
            }

            do {
                try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
                try await ConsentForm.loadAndPresentIfRequired(from: nil)
            } catch {
                print("Ads consent flow error: \(error.localizedDescription)")
            }
            refreshPrivacyOptionsRequirement()

            // ATT runs after the UMP form so the two permission prompts never
            // stack. Without it the IDFA is never available and every request
            // is paid at the non-personalized rate.
            await requestTrackingAuthorizationIfNeeded()

            if ConsentInformation.shared.canRequestAds {
                await startSDKIfNeeded()
            }
            isConfiguring = false
        }
    }

    /// Re-opens the UMP privacy options form so the user can change their ad
    /// consent. Required by Google's EU User Consent Policy wherever
    /// `privacyOptionsRequired` is true.
    func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            print("Privacy options form error: \(error.localizedDescription)")
        }
        refreshPrivacyOptionsRequirement()
        if ConsentInformation.shared.canRequestAds {
            await startSDKIfNeeded()
        }
    }

    private func refreshPrivacyOptionsRequirement() {
        privacyOptionsRequired =
            ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    /// Starts the SDK and unblocks ad requests as soon as it reports ready or
    /// `initializationTimeout` passes, whichever comes first. The start itself
    /// keeps running past the timeout; its real duration is logged to
    /// Analytics so the timeout can be tuned from data.
    private func startSDKIfNeeded() async {
        guard !sdkStartRequested else { return }
        sdkStartRequested = true

        let startedAt = ContinuousClock.now
        Task { @MainActor in
            let status = await MobileAds.shared.start()
            self.sdkReported = true
            Self.logInitialization(status: status, duration: ContinuousClock.now - startedAt)
        }

        // Poll rather than race two tasks: the start keeps running in the
        // background either way, and 100 ms of granularity is immaterial.
        let deadline = startedAt + Self.initializationTimeout
        while !sdkReported, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
        }
        canRequestAds = true
    }

    private static func logInitialization(status: InitializationStatus, duration: Duration) {
        let milliseconds = Int(duration.components.seconds * 1000)
            + Int(duration.components.attoseconds / 1_000_000_000_000_000)
        let adapters = status.adapterStatusesByClassName
        let notReady = adapters.values.filter { $0.state != .ready }.count
        print("Mobile Ads started in \(milliseconds) ms (\(adapters.count) adapters, \(notReady) not ready)")

        guard FirebaseApp.app() != nil else { return }
        Analytics.logEvent("ads_sdk_initialized", parameters: [
            "duration_ms": milliseconds,
            "adapter_count": adapters.count,
            "adapters_not_ready": notReady
        ])
    }

    /// Presents Apple's App Tracking Transparency prompt once.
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
