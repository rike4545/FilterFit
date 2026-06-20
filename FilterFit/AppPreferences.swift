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
    static let teal = Color(red: 0.06, green: 0.64, blue: 0.64)
    static let amber = Color(red: 0.96, green: 0.65, blue: 0.14)
    static let textPrimary = Color(red: 0.11, green: 0.13, blue: 0.18)
    static let textSecondary = Color(red: 0.40, green: 0.44, blue: 0.52)
    static let border = Color.black.opacity(0.12)
    static let pageBackground = Color(red: 0.95, green: 0.96, blue: 0.98)
    static let shadow = Color.black.opacity(0.25)
    static let successGreen = Color(red: 0.12, green: 0.62, blue: 0.35)
    static let warningOrange = Color(red: 0.90, green: 0.49, blue: 0.13)
    static let blueSurface = Color(red: 0.91, green: 0.94, blue: 0.99)
    static let cardSoft = Color.white.opacity(0.90)
    static let onAccent = Color.white
    static let warmSurface = Color(red: 0.99, green: 0.96, blue: 0.91)
}
