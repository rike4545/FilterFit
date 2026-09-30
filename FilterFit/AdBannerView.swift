import GoogleMobileAds
import SwiftUI

/// Anchored adaptive banner that takes up no space until an ad has actually
/// loaded, so the layout never shows an empty placeholder.
struct AdBannerView: View {
    let adUnitID: String

    /// Buffer held between the ad and the app's own chrome. AdMob asks for
    /// "appropriate borders and/or sufficient separation from the app content,
    /// especially from navigational elements such as menu bars" — every screen
    /// that shows this banner lives in a TabView, so without the clearance the
    /// ad butts straight against the tab bar and invites accidental taps.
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
                    BannerRepresentable(
                        adUnitID: adUnitID,
                        width: max(proxy.size.width, 320),
                        loadedHeight: $loadedHeight
                    )
                }
                .frame(height: loadedHeight ?? 0)
                .clipped()
            }
            .padding(.bottom, loadedHeight == nil ? 0 : Self.chromeClearance)
            .accessibilityLabel("Advertisement")
        }
    }
}

private struct BannerRepresentable: UIViewRepresentable {
    let adUnitID: String
    let width: CGFloat
    @Binding var loadedHeight: CGFloat?

    func makeCoordinator() -> Coordinator {
        Coordinator(loadedHeight: $loadedHeight)
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: currentOrientationAnchoredAdaptiveBanner(width: width))
        banner.adUnitID = adUnitID
        banner.delegate = context.coordinator
        banner.load(Request())
        return banner
    }

    func updateUIView(_ banner: BannerView, context: Context) {
        let size = currentOrientationAnchoredAdaptiveBanner(width: width)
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
        @Binding var loadedHeight: CGFloat?

        init(loadedHeight: Binding<CGFloat?>) {
            _loadedHeight = loadedHeight
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            loadedHeight = bannerView.adSize.size.height
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            loadedHeight = nil
            print("Banner ad failed to load: \(error.localizedDescription)")
        }
    }
}
