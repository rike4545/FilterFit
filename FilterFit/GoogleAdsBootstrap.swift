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
        /// Anchored adaptive banner. Not shown on any screen: a sticky banner stays on
        /// screen for the whole visit, so it inflates ad exposure time. Kept so a
        /// future placement can reuse it.
        static var banner: String {
            #if DEBUG
            // Google's dedicated test unit — never request live ads in development.
            "ca-app-pub-3940256099942544/2435281174"
            #else
            "ca-app-pub-9917450718827221/3190212333"
            #endif
        }

        /// Native advanced ("Native123"), rendered inline at the end of a list on
        /// Recents, Lookup, Deals, Garage, Service and Results.
        static var native: String {
            #if DEBUG
            "ca-app-pub-3940256099942544/3986624511"
            #else
            "ca-app-pub-9917450718827221/6577657182"
            #endif
        }
    }

    /// True once the consent flow allows ads and the SDK has started.
    private(set) var consentAllowsAds = false

    /// Whether ad views draw. False for anyone who bought the ad removal, even
    /// when consent allows ads.
    var canRequestAds: Bool {
        consentAllowsAds && !AdRemovalStore.shared.isAdFree
    }

    /// True when UMP says a privacy-options entry point is required, such as in
    /// the EEA and UK. Settings shows its button only then.
    private(set) var privacyOptionsRequired = false

    /// Set when the one-time remove-ads prompt should appear.
    var shouldOfferRemoval = false

    private static let offeredKey = "adRemovalPromptShown_v1"
    private var isConfiguring = false

    private init() {}

    /// Runs the UMP consent flow (presenting the consent form if required),
    /// then the ATT prompt, then starts the Mobile Ads SDK. Safe to call
    /// repeatedly.
    func configureIfNeeded() {
        guard !consentAllowsAds, !isConfiguring else { return }
        isConfiguring = true

        Task {
            // Someone who bought the ad removal never sees the consent form or
            // the tracking prompt.
            await AdRemovalStore.shared.load()
            guard !AdRemovalStore.shared.isAdFree else {
                isConfiguring = false
                return
            }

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
                _ = await MobileAds.shared.start()
                consentAllowsAds = true
            }

            offerRemovalIfNeeded()
            isConfiguring = false
        }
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

    /// Offers the one-time remove-ads prompt when tracking was turned off while
    /// ads are still running, so the ads being shown are not personalised.
    private func offerRemovalIfNeeded() {
        let trackingDenied = [ATTrackingManager.AuthorizationStatus.denied, .restricted]
            .contains(ATTrackingManager.trackingAuthorizationStatus)
        let shouldOffer = AdRemoval.shouldOfferPrompt(
            trackingDenied: trackingDenied,
            adsAreRunning: consentAllowsAds,
            alreadyOffered: UserDefaults.standard.bool(forKey: Self.offeredKey),
            isAdFree: AdRemovalStore.shared.isAdFree,
            productAvailable: AdRemovalStore.shared.product != nil
        )
        if shouldOffer {
            UserDefaults.standard.set(true, forKey: Self.offeredKey)
            AppEvents.removeAdsPromptShown()
            shouldOfferRemoval = true
        }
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
