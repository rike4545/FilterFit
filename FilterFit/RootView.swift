import SwiftUI

private enum RootTab: String, Hashable {
    case lookup
    case garage
    case service
    case recents
    case settings
}

struct RootView: View {
    @AppStorage(AppColorPreference.colorSchemeKey) private var displayModeRawValue = AppDisplayMode.system.rawValue
    @AppStorage(AppLanguagePreference.key) private var languageRawValue = AppLanguage.system.rawValue
    @AppStorage(AppColorPreference.largerControlsKey) private var largerControls = false
    @AppStorage(AppColorPreference.highContrastKey) private var highContrast = false
    @AppStorage(AppColorPreference.dyslexiaFriendlyKey) private var dyslexiaFriendly = false
    @AppStorage("hasCompletedOnboarding_v1") private var hasCompletedOnboarding = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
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

            Tab("Service", systemImage: "wrench.and.screwdriver.fill", value: RootTab.service) {
                MaintenanceView()
            }

            Tab("Recents", systemImage: "clock", value: RootTab.recents) {
                RecentsView()
            }

            Tab("Settings", systemImage: "gearshape", value: RootTab.settings) {
                SettingsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .modifier(FilterFitAdaptiveTabStyle())
        .tint(AppColors.mainBlue)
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
        .onChange(of: dyslexiaFriendly) {
            DyslexicFontPreference.refresh()
        }
        .task(id: hasCompletedOnboarding) {
            if hasCompletedOnboarding {
                AdsManager.shared.configureIfNeeded()
                await UpdateChecker.shared.checkIfDue()
            }
        }
        .task(id: AdRemovalStore.shared.isAdFree) {
            AdSupportCenter.shared.update(
                isAdFree: AdRemovalStore.shared.isAdFree,
                productAvailable: AdRemovalStore.shared.product != nil
            )
        }
        .task(id: AdRemovalStore.shared.product?.id) {
            AdSupportCenter.shared.update(
                isAdFree: AdRemovalStore.shared.isAdFree,
                productAvailable: AdRemovalStore.shared.product != nil
            )
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { AdSupportCenter.shared.evaluate() }
        }
        .sheet(item: Binding(
            get: { AdSupportCenter.shared.activePrompt },
            set: { AdSupportCenter.shared.activePrompt = $0 }
        )) { prompt in
            AdRemovalPromptView(prompt: prompt)
        }
        .alert(
            "Update available",
            isPresented: Binding(
                get: { UpdateChecker.shared.prompt != nil },
                set: { if !$0 { UpdateChecker.shared.clearPrompt() } }
            )
        ) {
            Button("Update") {
                if let url = UpdateChecker.shared.prompt?.url {
                    openURL(url)
                }
                UpdateChecker.shared.clearPrompt()
            }
            Button("Later", role: .cancel) {
                UpdateChecker.shared.postponePrompt()
            }
        } message: {
            if let version = UpdateChecker.shared.prompt?.version {
                Text("FilterFit \(version) is on the App Store.")
            }
        }
    }
}
