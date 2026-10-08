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

    /// Part numbers, promo codes and VINs: monospaced, so digits line up in a
    /// column and `0`/`O` and `1`/`l` stay apart. A part number only does its
    /// job if it is transcribed exactly, which makes it the one kind of text in
    /// this app where character shape matters more than reading comfort.
    ///
    /// Deliberately *not* routed through `dyslexic(_:)`. Only
    /// OpenDyslexic-Regular and OpenDyslexic-Bold are bundled (see `UIAppFonts`
    /// in Info.plist) — there is no monospaced cut — so asking for one would
    /// quietly return a proportional face and lose the alignment that is the
    /// whole reason these are monospaced.
    ///
    /// Exists because this idea had grown four spellings across six call sites:
    /// `.system(.body, design: .monospaced)`, `.body.monospaced()`, and each of
    /// those again with a weight. Same intent, four ways to get it slightly
    /// wrong next time.
    static func partNumber(_ style: Font.TextStyle = .body, weight: Font.Weight? = nil) -> Font {
        let base = Font.system(style, design: .monospaced)
        guard let weight else { return base }
        return base.weight(weight)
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
