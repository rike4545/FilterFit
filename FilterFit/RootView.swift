import SwiftUI

struct RootView: View {
    @AppStorage(AppColorPreference.colorSchemeKey) private var displayModeRawValue = AppDisplayMode.system.rawValue
    @AppStorage(AppLanguagePreference.key) private var languageRawValue = AppLanguage.system.rawValue
    @AppStorage(AppColorPreference.largerControlsKey) private var largerControls = false
    @AppStorage(AppColorPreference.highContrastKey) private var highContrast = false
    @AppStorage(AppColorPreference.dyslexiaFriendlyKey) private var dyslexiaFriendly = false
    @AppStorage("hasCompletedOnboarding_v1") private var hasCompletedOnboarding = false

    private var displayMode: AppDisplayMode {
        AppDisplayMode(rawValue: displayModeRawValue) ?? .system
    }

    private var language: AppLanguage {
        AppLanguage(rawValue: languageRawValue) ?? .system
    }

    var body: some View {
        TabView {
            LookupTabView()
                .tabItem { Label("Lookup", systemImage: "magnifyingglass") }

            GarageView()
                .tabItem { Label("Garage", systemImage: "car.fill") }

            MaintenanceView()
                .tabItem { Label("Service", systemImage: "wrench.and.screwdriver.fill") }

            RecentsView()
                .tabItem { Label("Recents", systemImage: "clock") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .preferredColorScheme(displayMode.colorScheme)
        .environment(\.locale, language.locale)
        .controlSize(largerControls ? .large : .regular)
        .environment(\.legibilityWeight, highContrast ? .bold : nil)
        .font(dyslexiaFriendly ? .custom("OpenDyslexic", size: 17, relativeTo: .body) : nil)
        .tracking(dyslexiaFriendly ? 0.8 : 0)
        .lineSpacing(dyslexiaFriendly ? 6 : 0)
        .fullScreenCover(isPresented: .constant(!hasCompletedOnboarding)) {
            OnboardingView {
                hasCompletedOnboarding = true
            }
        }
    }
}
