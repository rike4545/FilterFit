import GoogleMobileAds
import SwiftUI

extension View {
    /// Pins one anchored adaptive banner to the bottom of this screen, just
    /// above the tab bar. Apply it to a screen's root content inside its
    /// NavigationStack, so a pushed selection step (such as the vehicle
    /// picker) gets no banner.
    func pinnedBanner(screen: String) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            AdBannerView(adUnitID: AdsManager.AdUnit.banner, screen: screen)
        }
    }
}

/// Anchored adaptive banner that takes up no space until an ad has actually
/// loaded, so the layout never shows an empty placeholder.
struct AdBannerView: View {
    let adUnitID: String
    /// The screen the banner sits on. Only labels the `banner_ad_shown` event.
    let screen: String

    /// Buffer held between the ad and the app's own chrome. AdMob asks for
    /// "appropriate borders and/or sufficient separation from the app content,
    /// especially from navigational elements such as menu bars": the banner
    /// sits right above the tab bar, so without the clearance it invites
    /// accidental taps.
    private static let chromeClearance: CGFloat = 10

    @State private var loadedHeight: CGFloat?

    var body: some View {
        if AdsManager.shared.canRequestAds {
            VStack(spacing: 0) {
                // Border and clearance only once an ad is actually on screen,
                // so an unfilled slot still collapses to nothing.
                if loadedHeight != nil {
                    Divider()
                        .padding(.bottom, Self.chromeClearance)
                }

                GeometryReader { proxy in
                    // Wait for a real width, so the first request is sized for
                    // the screen and a resize doesn't bill a second request.
                    if proxy.size.width > 0 {
                        BannerRepresentable(
                            adUnitID: adUnitID,
                            screen: screen,
                            width: proxy.size.width,
                            loadedHeight: $loadedHeight
                        )
                        // Fixed 320x50 banner, centred in the strip.
                        .frame(width: AdSizeBanner.size.width, height: AdSizeBanner.size.height)
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: loadedHeight ?? 0)
                .clipped()
            }
            .padding(.bottom, loadedHeight == nil ? 0 : Self.chromeClearance)
            // Opaque, so scrolled content doesn't show through behind the ad.
            .background(loadedHeight == nil ? Color.clear : Color(.systemBackground))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Advertisement")
        }
    }
}

private struct BannerRepresentable: UIViewRepresentable {
    let adUnitID: String
    let screen: String
    let width: CGFloat
    @Binding var loadedHeight: CGFloat?

    private var size: AdSize { AdSizeBanner }

    func makeCoordinator() -> Coordinator {
        Coordinator(screen: screen, loadedHeight: $loadedHeight)
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: size)
        banner.adUnitID = adUnitID
        banner.delegate = context.coordinator
        banner.load(Request())
        return banner
    }

    func updateUIView(_ banner: BannerView, context: Context) {
        // Only react when the available width actually changes (e.g. rotation).
        guard banner.adSize.size.width != size.size.width else { return }

        // Assigning adSize re-requests on its own once an ad has been shown, so
        // loading here as well would bill two requests for one rotation. Only
        // request explicitly when nothing is on screen for the setter to refresh
        // (e.g. the previous load failed).
        let hasVisibleAd = loadedHeight != nil
        banner.adSize = size
        if !hasVisibleAd { banner.load(Request()) }
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        let screen: String
        @Binding var loadedHeight: CGFloat?
        /// True once an ad has shown. After that the SDK refreshes the banner
        /// by itself, and a failed refresh keeps the current ad on screen.
        private var hasLoadedAd = false
        private var failedAttempts = 0
        private var retryTask: Task<Void, Never>?

        init(screen: String, loadedHeight: Binding<CGFloat?>) {
            self.screen = screen
            _loadedHeight = loadedHeight
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            hasLoadedAd = true
            failedAttempts = 0
            retryTask?.cancel()
            loadedHeight = bannerView.adSize.size.height
            AppEvents.bannerAdShown(screen: screen)
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            print("Banner ad failed to load: \(error.localizedDescription)")
            guard !hasLoadedAd else { return }
            loadedHeight = nil
            failedAttempts += 1
            let delay = AdBannerRetryPolicy.delay(afterFailures: failedAttempts)
            retryTask?.cancel()
            retryTask = Task { @MainActor [weak bannerView] in
                try? await Task.sleep(for: .seconds(delay))
                // While the banner is off screen, wait another round instead of spending a request.
                while !Task.isCancelled, let view = bannerView, view.window == nil {
                    try? await Task.sleep(for: .seconds(delay))
                }
                guard !Task.isCancelled, let bannerView else { return }
                bannerView.load(Request())
            }
        }
    }
}

/// Seconds to wait before asking for another banner after consecutive failed
/// first loads: 20, 40, 80, 160, then every 5 minutes while it is on screen.
enum AdBannerRetryPolicy {
    static func delay(afterFailures failures: Int) -> Double {
        guard failures <= 4 else { return 300 }
        return 20 * Double(1 << max(0, failures - 1))
    }
}
