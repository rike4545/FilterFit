import SwiftUI

extension Font {
    /// Returns OpenDyslexic at the given text style when Dyslexia-Friendly mode is
    /// enabled, otherwise the standard system font for that style. Scales with
    /// Dynamic Type via `relativeTo`. Because the result is a `Font`, callers can
    /// still chain `.weight(_:)` / `.bold()` as before.
    static func dyslexic(_ style: Font.TextStyle) -> Font {
        guard UserDefaults.standard.bool(forKey: AppColorPreference.dyslexiaFriendlyKey) else {
            return .system(style)
        }
        return .custom("OpenDyslexic", size: style.baseSize, relativeTo: style)
    }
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
