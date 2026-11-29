import GoogleMobileAds
import SwiftUI

/// An inline adaptive banner, placed in the content (at the end of a list or
/// under an empty-state message) so it scrolls away with the screen. It is
/// never pinned to the screen edge: a sticky banner stays on screen for the
/// whole visit and inflates ad exposure time.
///
/// It takes up no space until an ad has actually loaded, so an unfilled slot
/// leaves no gap.
struct AdBannerView: View {
    let adUnitID: String
    /// The screen the banner sits on. Only labels the `banner_ad_shown` event.
    let screen: String

    /// Tallest creative the slot accepts. Inline adaptive banners can otherwise
    /// grow to most of the screen height.
    static let maxHeight: CGFloat = 250

    @State private var loadedHeight: CGFloat?

    var body: some View {
        if AdsManager.shared.canRequestAds {
            GeometryReader { proxy in
                // Wait for a real width, so the first request is sized for the
                // row it sits in and a resize doesn't bill a second request.
                if proxy.size.width > 0 {
                    BannerRepresentable(
                        adUnitID: adUnitID,
                        screen: screen,
                        width: proxy.size.width,
                        loadedHeight: $loadedHeight
                    )
                }
            }
            .frame(height: loadedHeight ?? 0)
            .clipped()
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

    private var size: AdSize {
        inlineAdaptiveBanner(width: width, maxHeight: AdBannerView.maxHeight)
    }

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

        init(screen: String, loadedHeight: Binding<CGFloat?>) {
            self.screen = screen
            _loadedHeight = loadedHeight
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            // For an inline adaptive banner the SDK sets the final height here.
            loadedHeight = bannerView.adSize.size.height
            AppEvents.bannerAdShown(screen: screen)
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            loadedHeight = nil
            print("Banner ad failed to load: \(error.localizedDescription)")
        }
    }
}
