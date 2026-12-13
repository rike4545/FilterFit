import SwiftUI

struct VehicleProfileView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let vehicle: VehicleSpec

    @State private var profile = VehicleServiceProfile(
        currentMileage: 60000,
        lastOilChangeMileage: 55000,
        annualMileage: 12000,
        drivingPattern: .mixed,
        climate: .temperate
    )
    @State private var hasLoadedProfile = false
    @State private var oilChangeReading = 0
    @State private var serviceType: ServiceType = .oilChange
    @State private var serviceCost: String = ""
    @State private var newReading = ""
    @State private var newReadingDate = Date()
    @State private var showingGroupPrompt = false
    @State private var groupName = ""

    private var unit: DistanceUnit { model.distanceUnit }

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(vehicle.displayName)
                        .font(.dyslexic(.headline))
                    Text(vehicle.detailLine)
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                }
            }

            if model.isOilFilterApplicable(for: vehicle) {
                Section {
                    if let oil = OilSpecCatalog.spec(for: vehicle) {
                        LabeledContent("Oil type", value: oil.viscosity)
                        LabeledContent("Capacity", value: oil.capacityText)
                    } else {
                        Text("Oil type and capacity aren't in the app for this engine yet. Your owner's manual lists both.")
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Engine oil")
                } footer: {
                    if let oil = OilSpecCatalog.spec(for: vehicle) {
                        Text(oil.source)
                    }
                }
            }

            Section("Mileage") {
                TextField(unitTitle("Current mileage"), value: distanceBinding(\.currentKilometres), format: .number)
                    .keyboardType(.numberPad)

                TextField(unitTitle("Last oil change"), value: distanceBinding(\.lastOilChangeKilometres), format: .number)
                    .keyboardType(.numberPad)

                TextField(unitTitle("Annual mileage"), value: distanceBinding(\.annualKilometres), format: .number)
                    .keyboardType(.numberPad)

                DatePicker("Last oil change date", selection: $profile.lastOilChangeDate, displayedComponents: .date)
            }

            Section {
                TextField(unitTitle("New reading"), text: $newReading)
                    .keyboardType(.numberPad)

                DatePicker("Reading date", selection: $newReadingDate, in: ...Date(), displayedComponents: .date)

                if let warning = readingWarning {
                    Text(warning)
                        .font(.dyslexic(.caption))
                        .foregroundStyle(AppColors.warningText)
                }

                Button("Save Reading") {
                    addReading()
                }
                .disabled(!canSaveReading)
            } header: {
                Text("Odometer log")
            } footer: {
                Text(averageText ?? String.localized(
                    "profile.reading_help",
                    defaultValue: "Log a reading to track your mileage. Two readings at least 14 days apart show your average."
                ))
                .font(.dyslexic(.caption))
            }

            Section {
                if profile.readings.isEmpty {
                    Text("No readings yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(MileageLog.newestFirst(profile.readings)) { reading in
                        HStack {
                            Text(unit.label(kilometres: reading.kilometres))
                                .font(.dyslexic(.subheadline).weight(.semibold))
                            Spacer()
                            Text(reading.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.dyslexic(.caption))
                                .foregroundStyle(.secondary)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                deleteReading(reading)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text("Reading history")
            }

            Section("Usage") {
                Picker("Driving pattern", selection: $profile.drivingPattern) {
                    ForEach(DrivingPattern.allCases) { pattern in
                        Text(pattern.title).tag(pattern)
                    }
                }

                Picker("Climate", selection: $profile.climate) {
                    ForEach(ClimateProfile.allCases) { climate in
                        Text(climate.title).tag(climate)
                    }
                }

                LabeledContent("Vehicle group") {
                    VehicleGroupMenu(
                        current: profile.reminderGroup,
                        clearTitle: "No Group",
                        onPick: { setReminderGroup($0) },
                        onCustom: {
                            groupName = profile.reminderGroup?.customName ?? ""
                            showingGroupPrompt = true
                        }
                    )
                }

                Toggle("Maintenance reminders", isOn: $profile.remindersEnabled)
                    .onChange(of: profile.remindersEnabled) { _, isOn in
                        model.updateServiceProfile(profile, for: vehicle)
                        if isOn { AppEvents.reminderScheduled() }
                        Task { await model.reminderSettingChanged() }
                    }

                if profile.remindersEnabled {
                    let plan = model.servicePlan(for: vehicle)
                    Text("We'll remind you around \(plan.nextDueDate.formatted(date: .abbreviated, time: .omitted)) (~\(unit.label(miles: plan.nextDueMileage))).")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Text("Reminder times and the lead time are set in Settings.")
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }

            Section("Preview") {
                let plan = previewPlan
                LabeledContent("Next service", value: unit.label(miles: plan.nextDueMileage))
                LabeledContent("Remaining", value: unit.label(miles: plan.milesRemaining))
                LabeledContent("Interval", value: unit.label(miles: plan.intervalMiles))
                LabeledContent("Estimated date", value: plan.nextDueDate.formatted(date: .abbreviated, time: .omitted))
                LabeledContent("Status") {
                    Text(LocalizedStringKey(plan.urgencyLabel))
                }
            }

            Section("Log Service") {
                Picker("Service", selection: $serviceType) {
                    ForEach(ServiceType.allCases) { type in
                        Label(type.title, systemImage: type.systemImage).tag(type)
                    }
                }

                TextField(unitTitle("Mileage"), value: $oilChangeReading, format: .number)
                    .keyboardType(.numberPad)

                TextField("Cost (optional)", text: $serviceCost)
                    .keyboardType(.decimalPad)

                Button {
                    logService()
                } label: {
                    Label("Log \(serviceType.title)", systemImage: "checkmark.circle.fill")
                }
                .disabled(oilChangeReading <= 0)
            }

            let history = model.serviceHistory(for: vehicle)
            if !history.isEmpty {
                Section("Insights") {
                    LabeledContent("Records logged", value: "\(history.count)")

                    if let avgInterval = averageOilInterval {
                        LabeledContent("Avg oil interval", value: unit.label(miles: avgInterval))
                    }

                    let costs = history.compactMap(\.cost)
                    if !costs.isEmpty {
                        let total = costs.reduce(0, +)
                        LabeledContent("Total spent", value: total.formatted(.currency(code: currencyCode)))
                        LabeledContent("Avg per service", value: (total / Double(costs.count)).formatted(.currency(code: currencyCode)))
                    }
                }

                Section("Service History") {
                    ForEach(history) { record in
                        HStack(spacing: 12) {
                            Image(systemName: record.type.systemImage)
                                .frame(width: 24)
                                .foregroundStyle(.tint)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(record.type.title)
                                    .font(.dyslexic(.subheadline).weight(.semibold))
                                Text("\(unit.label(kilometres: record.kilometres)) • \(record.timestamp.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.dyslexic(.caption))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if let cost = record.cost {
                                Text(cost, format: .currency(code: Locale.current.currency?.identifier ?? "USD"))
                                    .font(.dyslexic(.subheadline))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                model.deleteServiceRecord(record, for: vehicle)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Vehicle Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark") {
                    saveProfile()
                }
            }
        }
        .vehicleGroupPrompt(isPresented: $showingGroupPrompt, name: $groupName) { group in
            setReminderGroup(group)
        }
        .onAppear {
            guard !hasLoadedProfile else { return }
            profile = model.serviceProfile(for: vehicle)
            oilChangeReading = unit.fromKilometres(profile.currentKilometres)
            hasLoadedProfile = true
        }
    }

    // MARK: Odometer log

    private var parsedReading: Int? {
        guard let value = Int(newReading.trimmingCharacters(in: .whitespaces)), value > 0 else {
            return nil
        }
        return value
    }

    /// Set when the typed reading is lower than the newest saved one. The odometer does
    /// not run backwards, so saving is blocked until the number is fixed.
    private var readingWarning: String? {
        guard let value = parsedReading,
              let latest = MileageLog.latest(in: profile.readings),
              unit.toKilometres(value) < latest.kilometres else {
            return nil
        }
        return String(
            format: String.localized(
                "profile.reading_lower_warning",
                defaultValue: "This is lower than your last reading (%@). Check the number."
            ),
            unit.label(kilometres: latest.kilometres)
        )
    }

    private var canSaveReading: Bool {
        parsedReading != nil && readingWarning == nil
    }

    private var averageText: String? {
        guard let perMonth = MileageLog.kilometresPerMonth(profile.readings) else { return nil }
        return String(
            format: String.localized("profile.average_per_month", defaultValue: "Average %@ per month."),
            unit.label(kilometres: perMonth)
        )
    }

    private func addReading() {
        guard canSaveReading, let value = parsedReading else { return }
        var stored = model.serviceProfile(for: vehicle)
        stored.readings.append(MileageReading(date: newReadingDate, kilometres: unit.toKilometres(value)))
        stored.readings = MileageLog.newestFirst(stored.readings)
        if let latest = MileageLog.latest(in: stored.readings) {
            stored.currentKilometres = latest.kilometres
        }
        saveReadings(stored)
        newReading = ""
    }

    private func deleteReading(_ reading: MileageReading) {
        var stored = model.serviceProfile(for: vehicle)
        stored.readings.removeAll { $0.id == reading.id }
        if let latest = MileageLog.latest(in: stored.readings) {
            stored.currentKilometres = latest.kilometres
        }
        saveReadings(stored)
    }

    /// Writes the stored profile, then copies only the reading fields into the open form,
    /// so edits that are not saved yet stay as they are.
    private func saveReadings(_ stored: VehicleServiceProfile) {
        model.updateServiceProfile(stored, for: vehicle)
        profile.readings = stored.readings
        profile.currentKilometres = stored.currentKilometres
        model.refreshReminders()
    }

    // MARK: Form helpers

    /// A field that shows a kilometre value in the chosen unit and writes it back in kilometres.
    private func distanceBinding(_ keyPath: WritableKeyPath<VehicleServiceProfile, Int>) -> Binding<Int> {
        Binding(
            get: { unit.fromKilometres(profile[keyPath: keyPath]) },
            set: { profile[keyPath: keyPath] = unit.toKilometres($0) }
        )
    }

    /// A field title with the unit added, such as "Current mileage (km)".
    private func unitTitle(_ title: String) -> String {
        String(
            format: String.localized("distance.title_with_unit", defaultValue: "%@ (%@)"),
            String.localized(title, defaultValue: title),
            unit.shortName
        )
    }

    // MARK: Plan preview

    private var previewPlan: ServicePlanSnapshot {
        let intervalMiles = previewIntervalMiles
        let nextDueMileage = profile.lastOilChangeMileage + intervalMiles
        let milesRemaining = max(0, nextDueMileage - profile.currentMileage)
        let monthsRemaining = max(0, Int((Double(milesRemaining) / Double(max(1, profile.annualMileage))) * 12.0))
        let urgencyLabel: String

        if milesRemaining == 0 {
            urgencyLabel = "Due now"
        } else if milesRemaining <= 500 {
            urgencyLabel = "Due soon"
        } else {
            urgencyLabel = "On track"
        }

        return ServicePlanSnapshot(
            intervalMiles: intervalMiles,
            nextDueMileage: nextDueMileage,
            milesRemaining: milesRemaining,
            estimatedMonthsRemaining: monthsRemaining,
            urgencyLabel: urgencyLabel,
            nextDueDate: Calendar.current.date(byAdding: .month, value: monthsRemaining, to: Date()) ?? Date()
        )
    }

    private var previewIntervalMiles: Int {
        var base = 6000
        switch profile.drivingPattern {
        case .highway:
            base += 1000
        case .mixed:
            break
        case .city:
            base -= 1000
        case .severe:
            base -= 2000
        }

        switch profile.climate {
        case .cold, .hot, .variable:
            base -= 500
        case .temperate:
            break
        }

        return max(3000, base)
    }

    // MARK: Saving and logging

    /// Saves the group at once, like the reminder toggle, and rebuilds the schedule. Only
    /// the group is written to the stored profile, so unsaved edits in the open form stay.
    private func setReminderGroup(_ group: VehicleGroup?) {
        profile.reminderGroup = group
        var stored = model.serviceProfile(for: vehicle)
        stored.reminderGroup = group
        model.updateServiceProfile(stored, for: vehicle)
        model.refreshReminders()
    }

    private func saveProfile() {
        profile.currentKilometres = max(0, profile.currentKilometres)
        profile.lastOilChangeKilometres = max(0, min(profile.lastOilChangeKilometres, profile.currentKilometres))
        profile.annualKilometres = max(1, profile.annualKilometres)
        profile.lastOilChangeDate = min(profile.lastOilChangeDate, Date())
        model.updateServiceProfile(profile, for: vehicle)
        model.refreshReminders()
        dismiss()
    }

    private func logService() {
        let cost = Double(serviceCost.trimmingCharacters(in: .whitespaces))
        let kilometres = unit.toKilometres(oilChangeReading)
        model.logService(serviceType, for: vehicle, kilometres: kilometres, cost: cost)

        // Logging an oil change advances the service plan so reminders recalculate.
        if serviceType == .oilChange {
            profile.lastOilChangeKilometres = kilometres
            profile.lastOilChangeDate = Date()
            if kilometres > profile.currentKilometres {
                profile.currentKilometres = kilometres
            }
            model.updateServiceProfile(profile, for: vehicle)
            model.refreshReminders()
        }

        profile = model.serviceProfile(for: vehicle)
        serviceCost = ""
    }

    private var currencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    /// Average mileage gap between logged oil changes, or nil with fewer than two data
    /// points. Computed in miles, the same unit as the service plan.
    private var averageOilInterval: Int? {
        let mileages = model.serviceHistory(for: vehicle)
            .filter { $0.type == .oilChange }
            .map(\.mileage)
            .sorted()
        guard mileages.count >= 2 else { return nil }
        let gaps = zip(mileages.dropFirst(), mileages).map { $0 - $1 }.filter { $0 > 0 }
        guard !gaps.isEmpty else { return nil }
        return gaps.reduce(0, +) / gaps.count
    }
}
