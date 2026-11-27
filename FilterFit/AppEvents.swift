import FirebaseAnalytics
import SwiftUI

/// Firebase Analytics events for the steps that matter: which screens people
/// reach, what they look up, where they tap through, and the remove-ads prompt
/// and purchase. The only details sent are part category, result count, merchant
/// names, source and screen name. No VIN, no vehicle details and no free text.
enum AppEvents {
    static func screen(_ name: String) {
        Analytics.logEvent(AnalyticsEventScreenView, parameters: [
            AnalyticsParameterScreenName: name
        ])
    }

    static func lookup(category: FilterCategory, resultCount: Int) {
        Analytics.logEvent("lookup_results", parameters: [
            "category": category.rawValue,
            "results": resultCount
        ])
    }

    /// `source` says where the tap happened: "results_primary", "results_other" or "deals".
    static func offerTapped(source: String, merchant: String) {
        Analytics.logEvent("offer_tapped", parameters: [
            "source": source,
            "merchant": merchant
        ])
    }

    static func vehicleSaved() {
        Analytics.logEvent("vehicle_saved", parameters: nil)
    }

    static func reminderScheduled() {
        Analytics.logEvent("reminder_scheduled", parameters: nil)
    }

    static func removeAdsPromptShown() {
        Analytics.logEvent("remove_ads_prompt_shown", parameters: nil)
    }

    static func removeAdsPurchased() {
        Analytics.logEvent("remove_ads_purchased", parameters: nil)
    }

    /// A native ad loaded on a screen. Counts ad impressions per screen, so the
    /// placements can be compared. The screen name is the only detail sent.
    static func nativeAdShown(screen: String) {
        Analytics.logEvent("native_ad_shown", parameters: [
            "screen": screen
        ])
    }
}

extension View {
    /// Logs a screen view each time this view appears.
    func trackScreen(_ name: String) -> some View {
        onAppear { AppEvents.screen(name) }
    }
}
