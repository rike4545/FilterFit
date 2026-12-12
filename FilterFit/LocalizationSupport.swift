import Foundation
import SwiftUI

enum AppStrings {
    static let unspecified = "Unspecified"
    static let baseTrim = "Base"
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english
    case spanishGuatemala
    case italian
    case japanese
    case simplifiedChinese
    case russian
    case hindi
    case arabic
    case french
    case portugueseBrazil
    case german
    case korean

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return String.localized("language.system", defaultValue: "System")
        case .english: return "English"
        case .spanishGuatemala: return "Español"
        case .italian: return "Italiano"
        case .japanese: return "日本語"
        case .simplifiedChinese: return "简体中文"
        case .russian: return "Русский"
        case .hindi: return "हिन्दी"
        case .arabic: return "العربية"
        case .french: return "Français"
        case .portugueseBrazil: return "Português (Brasil)"
        case .german: return "Deutsch"
        case .korean: return "한국어"
        }
    }

    var localeIdentifier: String? {
        switch self {
        case .system: return nil
        case .english: return "en"
        case .spanishGuatemala: return "es-GT"
        case .italian: return "it"
        case .japanese: return "ja"
        case .simplifiedChinese: return "zh-Hans"
        case .russian: return "ru"
        case .hindi: return "hi"
        case .arabic: return "ar"
        case .french: return "fr"
        case .portugueseBrazil: return "pt-BR"
        case .german: return "de"
        case .korean: return "ko"
        }
    }

    var locale: Locale {
        if let localeIdentifier {
            Locale(identifier: localeIdentifier)
        } else {
            .autoupdatingCurrent
        }
    }

    /// Arabic lays out right to left. System follows the device's own language direction,
    /// so the screen mirrors whenever the language does.
    var layoutDirection: LayoutDirection {
        let language = localeIdentifier.map { Locale.Language(identifier: $0) } ?? Locale.autoupdatingCurrent.language
        return language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    var bundle: Bundle {
        guard let localeIdentifier,
              let path = Bundle.main.path(forResource: localeIdentifier, ofType: "lproj"),
              let bundle = Bundle(path: path)
        else {
            return .main
        }

        return bundle
    }
}

enum AppLanguagePreference {
    static let key = "localization.language"

    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: key) ?? AppLanguage.system.rawValue) ?? .system
    }

    static var currentLocale: Locale {
        current.locale
    }

    static var currentBundle: Bundle {
        current.bundle
    }

    /// Applies the chosen language to the system localization (`AppleLanguages`),
    /// which controls how SwiftUI `Text` literals resolve. Takes full effect on
    /// the next launch; `.system` clears the override to follow the device.
    static func apply(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: key)
        if let identifier = language.localeIdentifier {
            UserDefaults.standard.set([identifier], forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        }
    }
}

extension String {
    static func localized(_ key: String, defaultValue: String) -> String {
        AppLanguagePreference.currentBundle.localizedString(forKey: key, value: defaultValue, table: nil)
    }

    var localizedVehicleValue: String {
        switch self {
        case AppStrings.unspecified:
            return String.localized("vehicle.value.unspecified", defaultValue: "Unspecified")
        case AppStrings.baseTrim:
            return String.localized("vehicle.value.base", defaultValue: "Base")
        default:
            return self
        }
    }
}
