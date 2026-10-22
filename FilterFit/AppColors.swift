import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The app's colour tokens.
///
/// These used to be fixed `Color(red:green:blue:)` literals chosen for a light
/// background — `textPrimary` near-black, `pageBackground` near-white, cards at
/// `white.opacity(0.90)`. Settings offers a Dark display mode, so those
/// surfaces never actually darkened: dark mode got near-white panels with
/// near-black text, which is not dark mode, just a lighter app with a dark tab
/// bar. Every semantic token is now resolved per appearance, so both themes are
/// deliberate rather than one being a side effect of the other.
///
/// The brand colours (`mainBlue`, `resultsGreen`, the category tints) are
/// deliberately *not* appearance-dependent in hue — they lift slightly in dark
/// mode so they keep contrast against a dark surface, but they stay the same
/// colour so the app is recognisably itself in either theme.
enum AppColors {

    // MARK: Brand

    static let mainBlue = adaptive(
        light: (0.08, 0.30, 0.67),
        dark: (0.33, 0.56, 0.95)
    )
    static let mainBlueSoft = adaptive(
        light: (0.16, 0.42, 0.84),
        dark: (0.44, 0.64, 0.98)
    )
    static let panelBlue = adaptive(
        light: (0.09, 0.24, 0.49),
        dark: (0.08, 0.14, 0.26)
    )
    static let resultsGreen = adaptive(
        light: (0.12, 0.62, 0.35),
        dark: (0.10, 0.40, 0.25)
    )

    // MARK: Fixed

    /// Always white: these sit on the saturated brand panels in both themes,
    /// where white is the legible choice either way.
    static let white = Color.white
    static let mutedWhite = Color.white.opacity(0.78)
    static let cardWhite = Color.white.opacity(0.14)

    // MARK: Appearance-dependent surfaces

    /// Resolves a light/dark pair at draw time. Falls back to the light value
    /// where UIKit is unavailable, so previews and non-UIKit targets still
    /// build.
    static func adaptive(
        light: (Double, Double, Double),
        dark: (Double, Double, Double)
    ) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
        #else
        Color(red: light.0, green: light.1, blue: light.2)
        #endif
    }

    /// Resolves a light/dark pair of white/black overlays at draw time, for
    /// hairlines and shadows that have to invert rather than merely darken.
    static func adaptiveOverlay(
        light: (Color, Double),
        dark: (Color, Double)
    ) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            let pair = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(pair.0).withAlphaComponent(pair.1)
        })
        #else
        light.0.opacity(light.1)
        #endif
    }

    /// The label colour to put on a filled surface: black or white, whichever
    /// contrasts better with what the fill actually resolves to.
    ///
    /// A bare "on accent" constant cannot be right, because it does not know
    /// its accent. White on this app's accents measures 7.9:1 on mainBlue but
    /// 3.1:1 on teal and 2.0:1 on amber in light mode, and the dark variants
    /// are lighter still — 3.2:1 and 2.0:1 — all of which fail WCAG AA's 4.5:1
    /// for body text. Deriving the label from the fill fixes every case at once
    /// and cannot drift as accents are added or retuned, which is why the
    /// category tints are safe to use as button fills.
    ///
    /// The fill is resolved per appearance before it is measured, so a dynamic
    /// accent gets the right label in each theme, and a colour the user chose
    /// themselves (the Appearance screen's card and accent) gets one too.
    static func foreground(on fill: Color) -> Color {
        #if canImport(UIKit)
        let base = UIColor(fill)
        return Color(UIColor { traits in
            let resolved = base.resolvedColor(with: traits)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            guard resolved.getRed(&r, green: &g, blue: &b, alpha: &a) else { return .white }

            // WCAG relative luminance. Computed in Double so the `pow`
            // overload is unambiguous on every architecture.
            func channel(_ c: CGFloat) -> Double {
                let v = Double(c)
                return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            let luminance = 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)

            // White scores 1.05 / (L + 0.05) and black (L + 0.05) / 0.05, so
            // they meet at L = 0.1791. Above that black wins, below it white.
            return luminance > 0.1791 ? .black : .white
        })
        #else
        .white
        #endif
    }
}
