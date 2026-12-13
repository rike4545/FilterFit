import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @AppStorage(AppColorPreference.compactModeKey) private var compactMode = false
    @AppStorage(AppColorPreference.highContrastKey) private var highContrast = false
    @AppStorage(AppColorPreference.largerControlsKey) private var largerControls = false
    @AppStorage(AppColorPreference.dyslexiaFriendlyKey) private var dyslexiaFriendly = false
    @AppStorage(AppColorPreference.colorSchemeKey) private var displayModeRawValue = AppDisplayMode.system.rawValue
    @AppStorage(AppLanguagePreference.key) private var languageRawValue = AppLanguage.system.rawValue
    @State private var showLanguageRestartHint = false
    @State private var versionTapCount = 0
    @State private var showOwnerMode = false
    @State private var confirmingDataClear = false
    @AppStorage(ReminderSettings.checkInDaysKey) private var mileageCheckInDays = ReminderSettings.defaultCheckInDays
    @AppStorage(ReminderSettings.leadDaysKey) private var serviceLeadDays = ReminderSettings.defaultLeadDays
    @AppStorage(ReminderSettings.minuteOfDayKey) private var reminderMinute = ReminderSettings.defaultMinuteOfDay
    @State private var notificationsDenied = false
    @AppStorage(ReminderSettings.vehicleGroupKey) private var reminderGroupRaw = ""
    @State private var showingReminderGroupPrompt = false
    @State private var reminderGroupName = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        AppearanceView()
                    } label: {
                        Label("Appearance", systemImage: "paintpalette.fill")
                    }

                    NavigationLink {
                        PartScannerView()
                    } label: {
                        Label("Part Scanner", systemImage: "barcode.viewfinder")
                    }

                    NavigationLink {
                        CrossReferenceView()
                    } label: {
                        Label("Cross-Reference Lookup", systemImage: "arrow.left.arrow.right")
                    }

                    NavigationLink {
                        DealsView()
                    } label: {
                        Label("Deals & Savings", systemImage: "tag.fill")
                    }

                    NavigationLink {
                        ReferralsAndAccessoriesView()
                    } label: {
                        Label("Referrals & Accessories", systemImage: "giftcard.fill")
                    }

                    Toggle(isOn: $compactMode) {
                        Label("Compact Results", systemImage: "rectangle.compress.vertical")
                    }
                    .accessibilityHint("Shows tighter result cards and hides extra reference panels.")

                    Text(compactMode ? "Results will show a shorter, purchase-focused layout." : "Results show full notes, comparison, sources, and maintenance details.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)

                    Picker("Display", selection: $displayModeRawValue) {
                        ForEach(AppDisplayMode.allCases) { mode in
                            Text(mode.title).tag(mode.rawValue)
                        }
                    }
                }

                Section("Accessibility") {
                    Toggle(isOn: $largerControls) {
                        Label("Larger Tap Targets", systemImage: "hand.tap.fill")
                    }
                    .accessibilityHint("Increases spacing on the main action buttons and deal buttons.")

                    Toggle(isOn: $highContrast) {
                        Label("Higher Contrast", systemImage: "circle.lefthalf.filled")
                    }
                    .accessibilityHint("Uses bolder, heavier text for easier reading.")

                    Toggle(isOn: $dyslexiaFriendly) {
                        Label("Dyslexia-Friendly Text", systemImage: "textformat.size")
                    }
                    .accessibilityHint("Adds extra letter and line spacing to make text easier to read.")

                    Text("FilterFit supports Dynamic Type, VoiceOver labels, system display mode, and reduced motion settings.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("FilterFit supports Dynamic Type, VoiceOver labels, system display mode, and reduced motion settings.")
                }

                Section("Localization") {
                    Picker("Language", selection: $languageRawValue) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.title).tag(language.rawValue)
                        }
                    }
                    .onChange(of: languageRawValue) { _, newValue in
                        let language = AppLanguage(rawValue: newValue) ?? .system
                        AppLanguagePreference.apply(language)
                        showLanguageRestartHint = true
                    }

                    Text("Choose System to follow your iPhone language, or pick a FilterFit language here.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)

                    if showLanguageRestartHint {
                        Text("Relaunch FilterFit to fully apply the new language.")
                            .font(.dyslexic(.caption).weight(.semibold))
                            .foregroundStyle(AppColors.warningText)
                    }
                }

                Section {
                    Picker("Distance", selection: distanceUnitBinding) {
                        Text("Kilometres").tag(DistanceUnit.kilometres)
                        Text("Miles").tag(DistanceUnit.miles)
                    }
                } header: {
                    Text("Units")
                } footer: {
                    Text("Mileage is stored in kilometres and shown in the unit you choose.")
                }

                Section {
                    LabeledContent("Remind for") {
                        VehicleGroupMenu(
                            current: reminderGroup,
                            clearTitle: "All vehicles",
                            onPick: { setReminderGroup($0) },
                            onCustom: {
                                reminderGroupName = reminderGroup?.customName ?? ""
                                showingReminderGroupPrompt = true
                            }
                        )
                    }

                    Text("Only vehicles in this group get reminders. Set a vehicle's group in its profile.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)

                    Picker("Mileage check-in", selection: $mileageCheckInDays) {
                        Text("Off").tag(0)
                        Text("Every 2 weeks").tag(14)
                        Text("Every month").tag(30)
                    }
                    .onChange(of: mileageCheckInDays) { _, _ in
                        reminderSettingsChanged()
                    }

                    Picker("Remind before service", selection: $serviceLeadDays) {
                        Text("On the due day").tag(0)
                        Text("1 day before").tag(1)
                        Text("3 days before").tag(3)
                        Text("1 week before").tag(7)
                    }
                    .onChange(of: serviceLeadDays) { _, _ in
                        reminderSettingsChanged()
                    }

                    DatePicker("Reminder time", selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
                        .onChange(of: reminderMinute) { _, _ in
                            reminderSettingsChanged()
                        }

                    if notificationsDenied {
                        Text("Notifications are off for FilterFit. Turn them on in the iOS Settings app to get reminders.")
                            .font(.dyslexic(.caption))
                            .foregroundStyle(AppColors.warningText)

                        Button("Open Settings") {
                            openURL(ExternalLinks.appSettings)
                        }
                    }
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("Service reminders are turned on for each vehicle in its profile. Reminders are scheduled on this device.")
                }
                .task {
                    notificationsDenied = await NotificationManager.isDenied()
                }

                Section("Brand Preferences") {
                    if model.favoriteBrands.isEmpty && model.hiddenBrands.isEmpty {
                        Text("Favorite or hide brands from a result card to tune future rankings.")
                            .foregroundStyle(.secondary)
                    } else {
                        preferenceRow(title: "Favorites", brands: model.favoriteBrands, icon: "star.fill")
                        preferenceRow(title: "Hidden", brands: model.hiddenBrands, icon: "eye.slash.fill")

                        Button(role: .destructive) {
                            model.resetBrandPreferences()
                        } label: {
                            Label("Reset Brand Preferences", systemImage: "arrow.counterclockwise")
                        }
                    }
                }

                Section("Retailer Preferences") {
                    Text("Amazon affiliate links always stay first. Preferred retailers move up after Amazon.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)

                    ForEach(["Walmart", "AutoZone", "Advance Auto", "O'Reilly", "NAPA", "RockAuto", "eBay"], id: \.self) { merchant in
                        Button {
                            model.togglePreferredRetailer(merchant)
                        } label: {
                            Label(
                                merchant,
                                systemImage: model.isPreferredRetailer(merchant) ? "checkmark.circle.fill" : "circle"
                            )
                        }
                    }

                    if !model.preferredRetailers.isEmpty {
                        Button(role: .destructive) {
                            model.resetRetailerPreferences()
                        } label: {
                            Label("Reset Retailers", systemImage: "arrow.counterclockwise")
                        }
                    }
                }

                Section("Saved Parts Shelf") {
                    if model.savedParts.isEmpty {
                        Text("Save filters, wipers, and confirmed parts from Results to build a reusable shelf.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(model.savedParts) { part in
                            VStack(alignment: .leading, spacing: 4) {
                                Label(part.category.title, systemImage: part.category.systemImage)
                                    .font(.dyslexic(.caption).weight(.semibold))
                                    .foregroundStyle(AppColors.tealText)

                                Text("\(part.brand) \(part.partNumber ?? String.localized("part.number.pending", defaultValue: "part number pending"))")
                                    .font(.dyslexic(.subheadline).weight(.semibold))

                                Text(part.vehicle.displayName)
                                    .font(.dyslexic(.caption))
                                    .foregroundStyle(.secondary)

                                if let buyURL = part.buyURL {
                                    Button {
                                        AppEvents.offerTapped(source: "saved_parts", merchant: part.buyMerchant ?? "")
                                        openURL(buyURL)
                                    } label: {
                                        Label("Buy", systemImage: "cart.fill")
                                            .font(.dyslexic(.subheadline).bold())
                                    }
                                    .buttonStyle(.borderless)
                                    .padding(.top, 4)

                                    Text("Affiliate link")
                                        .font(.dyslexic(.caption2))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { model.removeFromShelf(at: $0) }
                    }
                }

                if AdsManager.shared.privacyOptionsRequired {
                    Section("Ads & Privacy") {
                        Button {
                            Task { await AdsManager.shared.presentPrivacyOptions() }
                        } label: {
                            Label("Ad Privacy Options", systemImage: "hand.raised")
                        }
                    }
                }

                Section("Data") {
                    ShareLink(item: model.exportDataSummary()) {
                        Label("Export Garage Summary", systemImage: "square.and.arrow.up")
                    }

                    Button(role: .destructive) {
                        confirmingDataClear = true
                    } label: {
                        Label("Clear Saved Data", systemImage: "trash")
                    }
                }

                Section("Confirmed Fitment") {
                    if model.fitmentFeedback.isEmpty {
                        Text("Confirmed and rejected parts appear here after you mark them in Results.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(model.fitmentFeedback.prefix(12)) { record in
                            VStack(alignment: .leading, spacing: 4) {
                                Label(record.verdict.label, systemImage: record.verdict.systemImage)
                                    .font(.dyslexic(.subheadline).weight(.semibold))
                                    .foregroundStyle(record.verdict == .confirmed ? AppColors.successText : AppColors.warningText)

                                Text("\(record.brand) \(record.partNumber ?? String.localized("part.number.pending", defaultValue: "part number pending"))")
                                    .font(.dyslexic(.subheadline))

                                Text("\(record.vehicle.displayName) • \(record.category.title)")
                                    .font(.dyslexic(.caption))
                                    .foregroundStyle(.secondary)

                                if let note = record.note, !note.isEmpty {
                                    Text(note)
                                        .font(.dyslexic(.caption))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("Guides & Resources") {
                    Link(destination: ExternalLinks.oilGuyChartsCalculators) {
                        Label("Oil Charts & Calculators", systemImage: "chart.bar.doc.horizontal")
                    }
                    Link(destination: ExternalLinks.oilGuyAirFiltration) {
                        Label("Air Filtration Guides", systemImage: "wind")
                    }
                    Link(destination: ExternalLinks.mobilOilFinder) {
                        Label("Find the Right Motor Oil", systemImage: "drop.fill")
                    }
                    Link(destination: ExternalLinks.pqiaOilTesting) {
                        Label("Motor Oil Quality Testing (PQIA)", systemImage: "checkmark.seal")
                    }
                    Link(destination: ExternalLinks.motorcycleFilterCrossRef) {
                        Label("Motorcycle Filter Cross-Reference", systemImage: "bicycle")
                    }
                    Link(destination: ExternalLinks.charmManuals) {
                        Label("Service Manual Archive (CHARM)", systemImage: "book.closed.fill")
                    }
                    Link(destination: ExternalLinks.lemonManuals) {
                        Label("Service Manual Archive (LEMON)", systemImage: "book.closed.fill")
                    }

                    Text("Independent references for filter charts, air-filtration comparisons, motor-oil selection and quality, motorcycle filters, and service manuals. Always confirm against your owner's manual.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Section("Feedback") {
                    Link(destination: ExternalLinks.feedbackSurvey) {
                        Label("Send Feedback", systemImage: "square.and.pencil")
                    }
                    .accessibilityHint("Opens a short survey to suggest filters, vehicles, or improvements.")

                    Text("Missing a filter type or vehicle? Tell us in a 1-minute survey and we'll prioritize it.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            versionTapCount += 1
                            if versionTapCount >= 7 {
                                versionTapCount = 0
                                showOwnerMode = true
                            }
                        }
                    LabeledContent("App", value: "FilterFit")

                    Button {
                        Task { await UpdateChecker.shared.checkNow() }
                    } label: {
                        HStack {
                            Text("Check for Updates")
                            Spacer()
                            Text(UpdateChecker.shared.statusText)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .disabled(UpdateChecker.shared.status == .checking)

                    if case .available(let release) = UpdateChecker.shared.status {
                        Link("Update on the App Store", destination: release.url)
                    }
                }
            }
            // Shown on the Settings root only; the pushed screens inside it stay ad-free.
            .pinnedBanner(screen: "Settings")
            .trackScreen("Settings")
            .navigationTitle("Settings")
            .sheet(isPresented: $showOwnerMode) {
                RightToRepairEasterEggView()
            }
            .vehicleGroupPrompt(isPresented: $showingReminderGroupPrompt, name: $reminderGroupName) { group in
                setReminderGroup(group)
            }
            .confirmationDialog(
                "Clear saved data?",
                isPresented: $confirmingDataClear,
                titleVisibility: .visible
            ) {
                Button("Clear Saved Data", role: .destructive) {
                    model.clearUserData()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes brand and retailer preferences, saved parts and deals, confirmed and rejected fitment, and your service log. Garage vehicles and recent lookups are kept. This can't be undone.")
            }
        }
    }

    private var distanceUnitBinding: Binding<DistanceUnit> {
        Binding(
            get: { model.distanceUnit },
            set: { model.setDistanceUnit($0) }
        )
    }

    private var reminderGroup: VehicleGroup? {
        VehicleGroup(storageValue: reminderGroupRaw)
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                let minute = reminderMinute
                return Calendar.current.date(
                    bySettingHour: minute / 60,
                    minute: minute % 60,
                    second: 0,
                    of: Date()
                ) ?? Date()
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                reminderMinute = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
            }
        )
    }

    /// Saves the chosen group, then rebuilds the schedule like any other reminder change.
    private func setReminderGroup(_ group: VehicleGroup?) {
        reminderGroupRaw = group?.storageValue ?? ""
        reminderSettingsChanged()
    }

    /// Any reminder change asks for permission while the answer is still open, then rebuilds the schedule.
    private func reminderSettingsChanged() {
        Task {
            await model.reminderSettingChanged()
            notificationsDenied = await NotificationManager.isDenied()
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    @ViewBuilder
    private func preferenceRow(title: String, brands: Set<String>, icon: String) -> some View {
        if !brands.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label(title, systemImage: icon)
                    .font(.dyslexic(.subheadline).weight(.semibold))

                Text(brands.sorted().joined(separator: ", "))
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(AppModel())
}
