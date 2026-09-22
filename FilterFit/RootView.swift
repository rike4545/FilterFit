import SwiftUI

private enum RootTab: String, Hashable {
    case lookup
    case garage
    case recents
    case settings
}

struct RootView: View {
    @AppStorage(AppColorPreference.colorSchemeKey) private var displayModeRawValue = AppDisplayMode.system.rawValue
    @AppStorage(AppLanguagePreference.key) private var languageRawValue = AppLanguage.system.rawValue
    @AppStorage(AppColorPreference.largerControlsKey) private var largerControls = false
    @AppStorage(AppColorPreference.highContrastKey) private var highContrast = false
    @AppStorage(AppColorPreference.dyslexiaFriendlyKey) private var dyslexiaFriendly = false
    @SceneStorage("filterfit.selectedTab") private var selectedTabRawValue = RootTab.lookup.rawValue

    private var displayMode: AppDisplayMode {
        AppDisplayMode(rawValue: displayModeRawValue) ?? .system
    }

    private var language: AppLanguage {
        AppLanguage(rawValue: languageRawValue) ?? .system
    }

    private var selectedTab: Binding<RootTab> {
        Binding(
            get: { RootTab(rawValue: selectedTabRawValue) ?? .lookup },
            set: { selectedTabRawValue = $0.rawValue }
        )
    }

    var body: some View {
        TabView(selection: selectedTab) {
            Tab("Lookup", systemImage: "magnifyingglass", value: RootTab.lookup) {
                LookupTabView()
            }

            Tab("Garage", systemImage: "car.fill", value: RootTab.garage) {
                GarageView()
            }

            Tab("Recents", systemImage: "clock", value: RootTab.recents) {
                RecentsView()
            }

            Tab("Settings", systemImage: "gearshape", value: RootTab.settings) {
                SettingsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .preferredColorScheme(displayMode.colorScheme)
        .environment(\.locale, language.locale)
        .controlSize(largerControls ? .large : .regular)
        .environment(\.legibilityWeight, highContrast ? .bold : nil)
        .font(dyslexiaFriendly ? .custom("OpenDyslexic", size: 17, relativeTo: .body) : nil)
        .tracking(dyslexiaFriendly ? 0.8 : 0)
        .lineSpacing(dyslexiaFriendly ? 6 : 0)
    }
}
