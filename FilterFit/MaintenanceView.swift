import SwiftUI

/// Aggregates oil-change service status across every vehicle in the garage so
/// the user sees what needs attention first. Each row reuses the same
/// `servicePlan(for:)` engine as the home screen card and links to the full
/// `VehicleProfileView` for editing mileage, logging service, and reminders.
struct MaintenanceView: View {
    @Environment(AppModel.self) private var model

    @State private var vehicleToLog: VehicleSpec?

    /// Garage vehicles that actually take an oil filter (EVs are excluded),
    /// ordered by soonest due first.
    private var sortedVehicles: [VehicleSpec] {
        model.garage.vehicles
            .filter { model.isOilFilterApplicable(for: $0) }
            .sorted { model.servicePlan(for: $0).milesRemaining < model.servicePlan(for: $1).milesRemaining }
    }

    private var dueCount: Int {
        sortedVehicles.filter { model.servicePlan(for: $0).urgencyLabel != "On track" }.count
    }

    var body: some View {
        NavigationStack {
            List {
                if model.garage.vehicles.isEmpty {
                    emptyState
                } else {
                    Section {
                        GarageWeatherView()
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }

                    if sortedVehicles.isEmpty {
                        ContentUnavailableView {
                            Label("Nothing to Service", systemImage: "bolt.car")
                        } description: {
                            Text("Your saved vehicles are electric, so there's no engine oil to track.")
                        }
                    } else {
                        Section {
                            summaryRow
                        }

                        Section("Vehicles") {
                            ForEach(sortedVehicles, id: \.id) { vehicle in
                                row(for: vehicle)
                                    .swipeActions(edge: .leading) {
                                        Button {
                                            vehicleToLog = vehicle
                                        } label: {
                                            Label("Oil Changed", systemImage: "drop.fill")
                                        }
                                        .tint(AppColors.successGreen)
                                    }
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            model.removeFromGarage(vehicle)
                                        } label: {
                                            Label("Remove", systemImage: "trash")
                                        }
                                    }
                                    .contextMenu {
                                        Button {
                                            vehicleToLog = vehicle
                                        } label: {
                                            Label("Log Oil Change", systemImage: "drop.fill")
                                        }
                                        Button(role: .destructive) {
                                            model.removeFromGarage(vehicle)
                                        } label: {
                                            Label("Remove", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }

                Section {
                    NavigationLink {
                        TireGuideView()
                    } label: {
                        Label("Tire Rotation & Replacement", systemImage: "arrow.triangle.2.circlepath")
                    }
                } footer: {
                    Text("Rotation patterns and replacement rules by drivetrain. Confirm with your owner's manual.")
                }
            }
            .pinnedBanner(screen: model.garage.vehicles.isEmpty ? "Service (empty)" : "Service")
            .trackScreen("Service")
            .navigationTitle("Service")
            .confirmationDialog(
                logDialogTitle,
                isPresented: Binding(
                    get: { vehicleToLog != nil },
                    set: { if !$0 { vehicleToLog = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let vehicle = vehicleToLog {
                    Button("Log Oil Change") {
                        model.logOilChangeNow(for: vehicle)
                        vehicleToLog = nil
                    }
                }
                Button("Cancel", role: .cancel) { vehicleToLog = nil }
            }
        }
    }

    private var logDialogTitle: String {
        guard let vehicle = vehicleToLog else { return "" }
        let current = model.serviceProfile(for: vehicle).currentKilometres
        return String(
            format: String.localized("service.log_oil_title", defaultValue: "Log an oil change for %1$@ at %2$@?"),
            vehicle.displayName,
            model.distanceUnit.label(kilometres: current)
        )
    }

    private var summaryRow: some View {
        HStack(spacing: 14) {
            Image(systemName: dueCount == 0 ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.dyslexic(.title2))
                .foregroundStyle(dueCount == 0 ? AppColors.successGreen : AppColors.warningOrange)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                // Separate branches, not a ternary: Text only translates and
                // inflects a literal, and a ternary of two literals is a plain String.
                if dueCount == 0 {
                    Text("All caught up")
                        .font(.dyslexic(.headline))
                    Text("No oil changes are due across your garage.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                } else {
                    Text("^[\(dueCount) vehicle](inflect: true) need attention")
                        .font(.dyslexic(.headline))
                    Text("Tap a vehicle below to log service or set a reminder.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func row(for vehicle: VehicleSpec) -> some View {
        let plan = model.servicePlan(for: vehicle)
        return NavigationLink {
            VehicleProfileView(vehicle: vehicle)
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(plan.urgencyColor)
                    .frame(width: 12, height: 12)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(vehicle.displayName)
                        .font(.dyslexic(.headline))

                    Group {
                        if plan.milesRemaining == 0 {
                            Text("Oil change due now")
                        } else {
                            Text("\(model.distanceUnit.label(miles: plan.milesRemaining)) until next oil change")
                        }
                    }
                    .font(.dyslexic(.subheadline))
                    .foregroundStyle(.secondary)

                    Text("Due around \(plan.nextDueDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                Text(LocalizedStringKey(plan.urgencyLabel))
                    .font(.dyslexic(.caption2).weight(.bold))
                    .foregroundStyle(AppColors.foreground(on: plan.urgencyColor))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(plan.urgencyColor)
                    .clipShape(Capsule())
            }
            .padding(.vertical, 2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(rowAccessibilityLabel(vehicle: vehicle, plan: plan))
    }

    /// The spoken row summary. Built from strings that already have
    /// translations, so VoiceOver does not read English in other languages.
    private func rowAccessibilityLabel(vehicle: VehicleSpec, plan: ServicePlanSnapshot) -> String {
        let urgency = String.localized(plan.urgencyLabel, defaultValue: plan.urgencyLabel)
        guard plan.milesRemaining > 0 else {
            return "\(vehicle.displayName), \(urgency)"
        }
        let remaining = String(
            format: String.localized("service.remaining_value", defaultValue: "%@ remaining"),
            model.distanceUnit.label(miles: plan.milesRemaining)
        )
        return "\(vehicle.displayName), \(urgency), \(remaining)"
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Vehicles Yet", systemImage: "wrench.and.screwdriver")
        } description: {
            Text("Add a vehicle to your Garage to start tracking oil-change intervals and reminders.")
        }
    }
}

#Preview {
    MaintenanceView()
        .environment(AppModel())
}
