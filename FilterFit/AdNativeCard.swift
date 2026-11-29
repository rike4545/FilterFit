import GoogleMobileAds
import SwiftUI
import UIKit

/// A native advanced ad rendered as a card.
///
/// Named `AdNativeCard` rather than `NativeAdView` because the SDK already owns
/// that name — this wraps one.
///
/// Like `AdBannerView`, it occupies no space until an ad has actually loaded,
/// so an unfilled slot leaves no gap in the list.
struct AdNativeCard: View {
    let adUnitID: String
    /// The screen the card sits on. Only labels the `native_ad_shown` event.
    let screen: String
    /// How long a first-run empty screen (no vehicle, no lookups yet) must stay
    /// open before its card is shown. See `firstRunAdTimer(_:)`.
    static let firstRunDelay: Duration = .seconds(15)

    @State private var loader = NativeAdLoader()

    var body: some View {
        if AdsManager.shared.canRequestAds {
            Group {
                if let ad = loader.nativeAd {
                    NativeAdRepresentable(nativeAd: ad)
                        // The card is one advertisement, not a set of controls.
                        // Without this, VoiceOver walks the headline, body and
                        // button separately and the "Ad" badge — the one part
                        // that says what this is — reads as an unrelated label.
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Advertisement")
                }
            }
            .task {
                await loader.loadIfNeeded(adUnitID: adUnitID, screen: screen)
            }
        }
    }
}

extension View {
    /// Sets `isDue` once this screen has been open for `AdNativeCard.firstRunDelay`.
    /// Put it on the screen itself, not on the card: lists and lazy stacks only
    /// build the card when it scrolls into view, so a timer on the card would
    /// start late. Leaving the screen early cancels the wait; it starts over on
    /// the next visit until it has fired once.
    func firstRunAdTimer(_ isDue: Binding<Bool>) -> some View {
        task {
            guard !isDue.wrappedValue else { return }
            try? await Task.sleep(for: AdNativeCard.firstRunDelay)
            if !Task.isCancelled { isDue.wrappedValue = true }
        }
    }
}

/// Holds one loaded native ad.
///
/// `NativeAd` has to outlive the request — the SDK reports clicks and
/// impressions through it — so it is retained here rather than in the
/// representable, which SwiftUI may recreate on any state change.
@MainActor
@Observable
final class NativeAdLoader: NSObject, NativeAdLoaderDelegate {
    private(set) var nativeAd: NativeAd?
    private var adLoader: AdLoader?
    private var hasRequested = false
    private var screen = ""

    func loadIfNeeded(adUnitID: String, screen: String) async {
        guard !hasRequested else { return }
        hasRequested = true
        self.screen = screen

        // rootViewController is documented as optional for a native ad loader;
        // the SDK uses the ad view's own window when it needs to present.
        let loader = AdLoader(
            adUnitID: adUnitID,
            rootViewController: nil,
            adTypes: [.native],
            options: nil
        )
        loader.delegate = self
        adLoader = loader
        loader.load(Request())
    }

    func adLoader(_ adLoader: AdLoader, didReceive nativeAd: NativeAd) {
        // Google Mobile Ads documents this delegate callback as main-actor
        // isolated. The preconcurrency conformance bridges SDK versions whose
        // imported protocol annotations do not express that isolation.
        self.nativeAd = nativeAd
        AppEvents.nativeAdShown(screen: screen)
    }

    nonisolated func adLoader(_ adLoader: AdLoader, didFailToReceiveAdWithError error: Error) {
        // Leaving `nativeAd` nil collapses the card, which is the behaviour we
        // want: no placeholder, no empty space in the list.
        print("Native ad failed to load: \(error.localizedDescription)")
    }
}

/// Builds the UIKit view hierarchy the SDK requires and hands it the ad.
///
/// Native ads cannot be drawn in SwiftUI directly: the SDK needs each asset in
/// a real `UIView` registered on a `NativeAdView` so it can track viewability
/// and route clicks. Drawing the text in SwiftUI and overlaying it would report
/// no impressions and break click handling.
private struct NativeAdRepresentable: UIViewRepresentable {
    let nativeAd: NativeAd

    func makeUIView(context: Context) -> NativeAdView {
        let adView = NativeAdView()
        adView.translatesAutoresizingMaskIntoConstraints = false

        let icon = UIImageView()
        icon.contentMode = .scaleAspectFit
        icon.setContentHuggingPriority(.required, for: .horizontal)
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 40),
            icon.heightAnchor.constraint(equalToConstant: 40)
        ])

        let headline = UILabel()
        headline.font = .preferredFont(forTextStyle: .headline)
        headline.adjustsFontForContentSizeCategory = true
        headline.numberOfLines = 2

        let advertiser = UILabel()
        advertiser.font = .preferredFont(forTextStyle: .caption1)
        advertiser.adjustsFontForContentSizeCategory = true
        advertiser.textColor = .secondaryLabel
        advertiser.numberOfLines = 1

        // Required by AdMob policy: the card must say it is an advertisement.
        // It sits top-LEFT on purpose — the SDK drops its AdChoices overlay in
        // the top-right corner by default, and two badges in one corner would
        // cover each other.
        let badge = PaddedLabel()
        badge.text = "Ad"
        badge.font = .preferredFont(forTextStyle: .caption2)
        badge.adjustsFontForContentSizeCategory = true
        badge.textColor = .white
        badge.backgroundColor = .systemOrange
        badge.layer.cornerRadius = 4
        badge.layer.masksToBounds = true
        badge.setContentHuggingPriority(.required, for: .horizontal)
        badge.setContentCompressionResistancePriority(.required, for: .horizontal)

        let titleStack = UIStackView(arrangedSubviews: [headline, advertiser])
        titleStack.axis = .vertical
        titleStack.spacing = 2

        let headerStack = UIStackView(arrangedSubviews: [badge, icon, titleStack])
        headerStack.axis = .horizontal
        headerStack.spacing = 10
        headerStack.alignment = .center

        let media = MediaView()
        media.contentMode = .scaleAspectFill
        media.clipsToBounds = true
        media.layer.cornerRadius = 10

        let body = UILabel()
        body.font = .preferredFont(forTextStyle: .subheadline)
        body.adjustsFontForContentSizeCategory = true
        body.textColor = .secondaryLabel
        body.numberOfLines = 3

        // UIButton.Configuration rather than contentEdgeInsets, which Apple
        // deprecated in iOS 15.
        var ctaConfig = UIButton.Configuration.filled()
        ctaConfig.baseBackgroundColor = .systemBlue
        ctaConfig.baseForegroundColor = .white
        ctaConfig.cornerStyle = .medium
        ctaConfig.contentInsets = NSDirectionalEdgeInsets(
            top: 10, leading: 16, bottom: 10, trailing: 16
        )
        ctaConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.preferredFont(forTextStyle: .headline)
            return outgoing
        }
        let callToAction = UIButton(configuration: ctaConfig)
        // The SDK handles the tap on the registered view. A button that also
        // handled it would swallow the click and the advertiser would never be
        // billed for it.
        callToAction.isUserInteractionEnabled = false

        let stack = UIStackView(arrangedSubviews: [headerStack, media, body, callToAction])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        adView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: adView.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: adView.bottomAnchor, constant: -16)
        ])

        // Registering the asset views is what makes this a native ad rather
        // than a picture of one: the SDK measures viewability and attributes
        // clicks through these specific views.
        adView.headlineView = headline
        adView.advertiserView = advertiser
        adView.iconView = icon
        adView.mediaView = media
        adView.bodyView = body
        adView.callToActionView = callToAction

        context.coordinator.mediaAspectConstraint = nil
        context.coordinator.mediaView = media
        return adView
    }

    func updateUIView(_ adView: NativeAdView, context: Context) {
        // Only the headline and media are guaranteed. Everything else may be
        // absent on any given fill, and a visible empty label or a button with
        // no title reads as a broken card.
        (adView.headlineView as? UILabel)?.text = nativeAd.headline

        let advertiser = adView.advertiserView as? UILabel
        advertiser?.text = nativeAd.advertiser
        advertiser?.isHidden = nativeAd.advertiser?.isEmpty ?? true

        let body = adView.bodyView as? UILabel
        body?.text = nativeAd.body
        body?.isHidden = nativeAd.body?.isEmpty ?? true

        let icon = adView.iconView as? UIImageView
        icon?.image = nativeAd.icon?.image
        icon?.isHidden = nativeAd.icon?.image == nil

        let cta = adView.callToActionView as? UIButton
        cta?.configuration?.title = nativeAd.callToAction
        cta?.isHidden = nativeAd.callToAction?.isEmpty ?? true

        adView.mediaView?.mediaContent = nativeAd.mediaContent

        // Match the creative's own aspect ratio so the media is not letterboxed
        // or cropped. aspectRatio is 0 when the SDK does not report one.
        if let media = context.coordinator.mediaView {
            context.coordinator.mediaAspectConstraint?.isActive = false
            let ratio = nativeAd.mediaContent.aspectRatio
            let constraint = media.heightAnchor.constraint(
                equalTo: media.widthAnchor,
                multiplier: ratio > 0 ? 1 / ratio : 9.0 / 16.0
            )
            constraint.isActive = true
            context.coordinator.mediaAspectConstraint = constraint
        }

        // Assigned last, after every asset view is registered: the SDK reads
        // the registrations at this moment to wire up tracking.
        adView.nativeAd = nativeAd
    }

    /// Lets SwiftUI size the card from Auto Layout instead of a hardcoded
    /// height, so it grows correctly with Dynamic Type and the creative's
    /// aspect ratio.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: NativeAdView, context: Context) -> CGSize? {
        guard let width = proposal.width, width > 0 else { return nil }
        let fitted = uiView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return CGSize(width: width, height: fitted.height)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var mediaView: MediaView?
        var mediaAspectConstraint: NSLayoutConstraint?
    }
}

/// A label with interior padding, so the "Ad" badge is not type jammed against
/// its own background.
private final class PaddedLabel: UILabel {
    private let insets = UIEdgeInsets(top: 2, left: 6, bottom: 2, right: 6)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(
            width: size.width + insets.left + insets.right,
            height: size.height + insets.top + insets.bottom
        )
    }
}
