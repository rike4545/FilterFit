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
    @State private var oilChangeMileage = 60000
    @State private var serviceType: ServiceType = .oilChange
    @State private var serviceCost: String = ""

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
                TextField("Current mileage", value: $profile.currentMileage, format: .number)
                    .keyboardType(.numberPad)

                TextField("Last oil change", value: $profile.lastOilChangeMileage, format: .number)
                    .keyboardType(.numberPad)

                TextField("Annual mileage", value: $profile.annualMileage, format: .number)
                    .keyboardType(.numberPad)

                DatePicker("Last oil change date", selection: $profile.lastOilChangeDate, displayedComponents: .date)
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

                Toggle("Maintenance reminders", isOn: $profile.remindersEnabled)
                    .onChange(of: profile.remindersEnabled) { _, _ in
                        model.updateServiceProfile(profile, for: vehicle)
                        updateReminder()
                    }

                if profile.remindersEnabled {
                    let plan = model.servicePlan(for: vehicle)
                    Text("We'll remind you around \(plan.nextDueDate.formatted(date: .abbreviated, time: .omitted)) (~\(formattedMileage(plan.nextDueMileage)) mi).")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }
            }

            Section("Preview") {
                let plan = previewPlan
                LabeledContent("Next service", value: milesText(plan.nextDueMileage))
                LabeledContent("Remaining", value: milesText(plan.milesRemaining))
                LabeledContent("Interval", value: milesText(plan.intervalMiles))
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

                TextField("Mileage", value: $oilChangeMileage, format: .number)
                    .keyboardType(.numberPad)

                TextField("Cost (optional)", text: $serviceCost)
                    .keyboardType(.decimalPad)

                Button {
                    logService()
                } label: {
                    Label("Log \(serviceType.title)", systemImage: "checkmark.circle.fill")
                }
                .disabled(oilChangeMileage <= 0)
            }

            let history = model.serviceHistory(for: vehicle)
            if !history.isEmpty {
                Section("Insights") {
                    LabeledContent("Records logged", value: "\(history.count)")

                    if let avgInterval = averageOilInterval {
                        LabeledContent("Avg oil interval", value: milesText(avgInterval))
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
                                Text("\(formattedMileage(record.mileage)) mi • \(record.timestamp.formatted(date: .abbreviated, time: .omitted))")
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
        .onAppear {
            guard !hasLoadedProfile else { return }
            profile = model.serviceProfile(for: vehicle)
            oilChangeMileage = profile.currentMileage
            hasLoadedProfile = true
        }
    }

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

    private func saveProfile() {
        profile.currentMileage = max(0, profile.currentMileage)
        profile.lastOilChangeMileage = max(0, min(profile.lastOilChangeMileage, profile.currentMileage))
        profile.annualMileage = max(1, profile.annualMileage)
        profile.lastOilChangeDate = min(profile.lastOilChangeDate, Date())
        model.updateServiceProfile(profile, for: vehicle)
        updateReminder()
        dismiss()
    }

    private func logService() {
        let cost = Double(serviceCost.trimmingCharacters(in: .whitespaces))
        model.logService(serviceType, for: vehicle, mileage: oilChangeMileage, cost: cost)

        // Logging an oil change advances the service plan so reminders recalculate.
        if serviceType == .oilChange {
            profile.lastOilChangeMileage = oilChangeMileage
            profile.lastOilChangeDate = Date()
            if oilChangeMileage > profile.currentMileage {
                profile.currentMileage = oilChangeMileage
            }
            model.updateServiceProfile(profile, for: vehicle)
            updateReminder()
        }

        profile = model.serviceProfile(for: vehicle)
        serviceCost = ""
    }

    private func updateReminder() {
        guard profile.remindersEnabled else {
            NotificationManager.cancelReminder(vehicleID: vehicle.id)
            return
        }
        let plan = model.servicePlan(for: vehicle)
        Task {
            guard await NotificationManager.requestAuthorization() else { return }
            AppEvents.reminderScheduled()
            NotificationManager.scheduleServiceReminder(
                vehicleID: vehicle.id,
                title: "Service due soon",
                body: "\(vehicle.displayName): oil change due around \(formattedMileage(plan.nextDueMileage)) mi.",
                date: plan.nextDueDate
            )
        }
    }

    private func formattedMileage(_ mileage: Int) -> String {
        mileage.formatted(.number.grouping(.automatic))
    }

    /// A mileage with its localized unit, such as "12,000 mi".
    private func milesText(_ mileage: Int) -> String {
        String(format: String.localized("profile.miles_value", defaultValue: "%@ mi"), formattedMileage(mileage))
    }

    private var currencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    /// Average mileage gap between logged oil changes, or nil with fewer than
    /// two data points.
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
