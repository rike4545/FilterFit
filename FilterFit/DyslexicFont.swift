import SwiftUI

extension Font {
    /// Returns OpenDyslexic at the given text style when Dyslexia-Friendly mode is
    /// enabled, otherwise the standard system font for that style. Scales with
    /// Dynamic Type via `relativeTo`. Because the result is a `Font`, callers can
    /// still chain `.weight(_:)` / `.bold()` as before.
    @MainActor
    static func dyslexic(_ style: Font.TextStyle) -> Font {
        DyslexicFontCache.font(for: style)
    }
}

/// Caches the preference lookup and the constructed `Font` per text style.
///
/// `Font.dyslexic` has ~150 call sites and runs on every SwiftUI body
/// evaluation — ResultsView alone hits it 26 times per result card, so a screen
/// of 14 cards did ~364 `UserDefaults` reads per render pass, on every scroll
/// frame. The preference only changes from Settings, so it is read once and
/// refreshed explicitly via `refresh()`.
@MainActor
private enum DyslexicFontCache {
    private static var isEnabled = UserDefaults.standard.bool(forKey: AppColorPreference.dyslexiaFriendlyKey)
    private static var cache: [Font.TextStyle: Font] = [:]

    static func font(for style: Font.TextStyle) -> Font {
        if let cached = cache[style] { return cached }
        let font: Font = isEnabled
            ? .custom("OpenDyslexic", size: style.baseSize, relativeTo: style)
            : .system(style)
        cache[style] = font
        return font
    }

    /// Re-reads the stored preference and drops the cached fonts if it flipped.
    /// Called from `RootView` when the Dyslexia-Friendly toggle changes.
    static func refresh() {
        let current = UserDefaults.standard.bool(forKey: AppColorPreference.dyslexiaFriendlyKey)
        guard current != isEnabled else { return }
        isEnabled = current
        cache.removeAll()
    }
}

/// Exposed so `RootView` can invalidate the cache without seeing its internals.
@MainActor
enum DyslexicFontPreference {
    static func refresh() { DyslexicFontCache.refresh() }
}

private extension Font.TextStyle {
    /// Default point size for each text style at the standard content size,
    /// used as the base for `Font.custom(_:size:relativeTo:)` scaling.
    var baseSize: CGFloat {
        switch self {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline: return 17
        case .body: return 17
        case .callout: return 16
        case .subheadline: return 15
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        @unknown default: return 17
        }
    }
}
