import SwiftUI

// MARK: - Display mode

/// User-selectable interface display mode, surfaced in Settings.
enum AppDisplayMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return String.localized("display.system", defaultValue: "System")
        case .light: return String.localized("display.light", defaultValue: "Light")
        case .dark: return String.localized("display.dark", defaultValue: "Dark")
        }
    }

    /// Maps to a SwiftUI color scheme, or `nil` to follow the system setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Color preferences

/// Storage keys, defaults, and hex/Color helpers backing the Appearance screen.
enum AppColorPreference {
    // Behavior + scheme keys
    static let compactModeKey = "pref.compactMode"
    static let highContrastKey = "pref.highContrast"
    static let largerControlsKey = "pref.largerControls"
    static let dyslexiaFriendlyKey = "pref.dyslexiaFriendly"
    static let colorSchemeKey = "pref.colorScheme"

    // Interface color keys
    static let primaryKey = "pref.color.primary"
    static let accentKey = "pref.color.accent"
    static let highlightKey = "pref.color.highlight"
    static let backgroundKey = "pref.color.background"
    static let cardKey = "pref.color.card"

    // Default hex values
    static let defaultPrimaryHex = "#1450AB"
    static let defaultAccentHex = "#0FA3A3"
    static let defaultHighlightHex = "#F5A623"
    static let defaultBackgroundHex = "#F2F4F8"
    static let defaultCardHex = "#FFFFFF"

    /// The currently configured card color, used as a surface background.
    static var card: Color {
        color(from: UserDefaults.standard.string(forKey: cardKey) ?? defaultCardHex)
    }

    /// Restores the default interface colors.
    static func reset() {
        let defaults = UserDefaults.standard
        defaults.set(defaultPrimaryHex, forKey: primaryKey)
        defaults.set(defaultAccentHex, forKey: accentKey)
        defaults.set(defaultHighlightHex, forKey: highlightKey)
        defaults.set(defaultBackgroundHex, forKey: backgroundKey)
        defaults.set(defaultCardHex, forKey: cardKey)
    }

    /// Parses a `#RRGGBB` (or `RRGGBB`) hex string into a `Color`.
    static func color(from hex: String) -> Color {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            return .gray
        }
        let r = Double((value & 0xFF0000) >> 16) / 255.0
        let g = Double((value & 0x00FF00) >> 8) / 255.0
        let b = Double(value & 0x0000FF) / 255.0
        return Color(red: r, green: g, blue: b)
    }

    /// Serializes a `Color` back into a `#RRGGBB` hex string.
    static func hexString(from color: Color) -> String {
        #if canImport(UIKit)
        let uiColor = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(
            format: "#%02X%02X%02X",
            Int((r * 255).rounded()),
            Int((g * 255).rounded()),
            Int((b * 255).rounded())
        )
        #else
        return defaultPrimaryHex
        #endif
    }
}

// MARK: - Theme presets

/// A bundle of hex color values applied together by an `AppThemePreset`.
struct ThemePalette {
    let primary: String
    let accent: String
    let highlight: String
    let background: String
    let card: String
}

/// Predefined color themes shown in the Appearance screen.
enum AppThemePreset: String, CaseIterable, Identifiable {
    case classic
    case midnight
    case sunrise
    case forest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return String.localized("theme.classic", defaultValue: "Classic Blue")
        case .midnight: return String.localized("theme.midnight", defaultValue: "Midnight")
        case .sunrise: return String.localized("theme.sunrise", defaultValue: "Sunrise")
        case .forest: return String.localized("theme.forest", defaultValue: "Forest")
        }
    }

    var colors: ThemePalette {
        switch self {
        case .classic:
            return ThemePalette(primary: "#1450AB", accent: "#0FA3A3", highlight: "#F5A623", background: "#F2F4F8", card: "#FFFFFF")
        case .midnight:
            return ThemePalette(primary: "#0B1F3A", accent: "#3D7DCA", highlight: "#FFC857", background: "#0E1726", card: "#16233B")
        case .sunrise:
            return ThemePalette(primary: "#C2410C", accent: "#F97316", highlight: "#FACC15", background: "#FFF7ED", card: "#FFFFFF")
        case .forest:
            return ThemePalette(primary: "#14532D", accent: "#15803D", highlight: "#A3E635", background: "#F0FDF4", card: "#FFFFFF")
        }
    }

    /// Persists this preset's colors through `AppColorPreference`.
    func apply() {
        let defaults = UserDefaults.standard
        defaults.set(colors.primary, forKey: AppColorPreference.primaryKey)
        defaults.set(colors.accent, forKey: AppColorPreference.accentKey)
        defaults.set(colors.highlight, forKey: AppColorPreference.highlightKey)
        defaults.set(colors.background, forKey: AppColorPreference.backgroundKey)
        defaults.set(colors.card, forKey: AppColorPreference.cardKey)
    }
}

// MARK: - Semantic colors

extension AppColors {
    static let teal = adaptive(light: (0.06, 0.64, 0.64), dark: (0.26, 0.80, 0.80))
    static let amber = adaptive(light: (0.96, 0.65, 0.14), dark: (1.00, 0.76, 0.33))
    static let textPrimary = adaptive(light: (0.11, 0.13, 0.18), dark: (0.95, 0.96, 0.98))
    static let textSecondary = adaptive(light: (0.40, 0.44, 0.52), dark: (0.68, 0.72, 0.79))
    static let border = adaptiveOverlay(light: (.black, 0.12), dark: (.white, 0.16))
    static let pageBackground = adaptive(light: (0.95, 0.96, 0.98), dark: (0.07, 0.08, 0.11))
    static let shadow = adaptiveOverlay(light: (.black, 0.25), dark: (.black, 0.55))
    static let successGreen = adaptive(light: (0.12, 0.62, 0.35), dark: (0.30, 0.78, 0.50))
    static let warningOrange = adaptive(light: (0.90, 0.49, 0.13), dark: (1.00, 0.63, 0.29))

    /// Text-safe shades of the accents above. The fills are too light to read as
    /// text on white (teal 3.1:1, orange 2.9:1, green 3.4:1), so text uses these.
    /// In light mode each is at least 4.5:1 on white and on the grouped background.
    /// Dark mode uses the same lifted shades as the fills.
    static let successText = adaptive(light: (0.08, 0.46, 0.26), dark: (0.30, 0.78, 0.50))
    static let warningText = adaptive(light: (0.62, 0.32, 0.00), dark: (1.00, 0.63, 0.29))
    static let tealText = adaptive(light: (0.03, 0.48, 0.48), dark: (0.26, 0.80, 0.80))
    static let amberText = adaptive(light: (0.55, 0.36, 0.00), dark: (1.00, 0.76, 0.33))
    static let blueSurface = adaptive(light: (0.91, 0.94, 0.99), dark: (0.11, 0.15, 0.24))
    /// The card fill. In light mode a near-white panel lifts off the grey page;
    /// in dark mode it has to be *lighter* than the page to read as raised,
    /// which `white.opacity(0.90)` could never do.
    static let cardSoft = adaptive(light: (1.00, 1.00, 1.00), dark: (0.13, 0.14, 0.18))
    /// Deprecated in practice: a fixed white label is only legible on a dark
    /// fill, and most of this app's accents are not dark enough for it — white
    /// measures 3.1:1 on teal and 2.0:1 on amber even in light mode. Use
    /// `AppColors.foreground(on:)`, which derives the label from the fill.
    /// Kept so any remaining caller still compiles.
    static let onAccent = Color.white
    static let warmSurface = adaptive(light: (0.99, 0.96, 0.91), dark: (0.17, 0.14, 0.10))

    /// A muted tint per part category, so a screen of cards reads as a set of
    /// distinct things rather than one flat blue. Each is dialled back far
    /// enough to sit under text at 14% fill, and lifts in dark mode to hold its
    /// hue against a dark card.
    ///
    /// Hues are chosen to match what the part actually is, which makes them
    /// easier to learn than arbitrary assignment: oil amber, air sky, cabin
    /// mint, fuel violet, transmission rust, wipers slate, tires graphite.
    static func categoryTint(_ category: FilterCategory) -> Color {
        switch category {
        case .oilFilter:          return adaptive(light: (0.85, 0.58, 0.11), dark: (0.98, 0.74, 0.33))
        case .engineAirFilter:    return adaptive(light: (0.16, 0.52, 0.78), dark: (0.42, 0.70, 0.96))
        case .cabinAirFilter:     return adaptive(light: (0.10, 0.60, 0.50), dark: (0.28, 0.80, 0.68))
        case .fuelFilter:         return adaptive(light: (0.48, 0.34, 0.74), dark: (0.68, 0.56, 0.92))
        case .transmissionFilter: return adaptive(light: (0.72, 0.38, 0.22), dark: (0.92, 0.58, 0.40))
        case .wiperBlades:        return adaptive(light: (0.33, 0.44, 0.56), dark: (0.56, 0.68, 0.80))
        case .tires:             return adaptive(light: (0.28, 0.31, 0.36), dark: (0.62, 0.66, 0.72))
        }
    }
}
