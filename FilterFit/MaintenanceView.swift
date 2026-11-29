import SwiftUI

/// Aggregates oil-change service status across every vehicle in the garage so
/// the user sees what needs attention first. Each row reuses the same
/// `servicePlan(for:)` engine as the home screen card and links to the full
/// `VehicleProfileView` for editing mileage, logging service, and reminders.
struct MaintenanceView: View {
    @Environment(AppModel.self) private var model

    @State private var vehicleToLog: VehicleSpec?
    /// Set by `firstRunAdTimer` 15 seconds after this screen opens; gates the empty-state ad.
    @State private var firstRunAdDue = false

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

                // Inline and last, so it never sits over or beside the service rows.
                // A sticky banner would stay on screen for the whole visit.
                // With no vehicles yet (first run) the ad appears once the screen has been open 15 seconds.
                if !model.garage.vehicles.isEmpty || firstRunAdDue {
                    Section {
                        AdNativeCard(adUnitID: AdsManager.AdUnit.native,
                                     screen: model.garage.vehicles.isEmpty ? "Service (empty)" : "Service")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .trackScreen("Service")
            .firstRunAdTimer($firstRunAdDue)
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
        let current = model.serviceProfile(for: vehicle).currentMileage
        return "Log an oil change for \(vehicle.displayName) at \(current.formatted(.number.grouping(.automatic))) mi?"
    }

    private var summaryRow: some View {
        HStack(spacing: 14) {
            Image(systemName: dueCount == 0 ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.dyslexic(.title2))
                .foregroundStyle(dueCount == 0 ? AppColors.successGreen : AppColors.warningOrange)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(dueCount == 0 ? "All caught up" : "^[\(dueCount) vehicle](inflect: true) need attention")
                    .font(.dyslexic(.headline))
                Text(dueCount == 0
                     ? "No oil changes are due across your garage."
                     : "Tap a vehicle below to log service or set a reminder.")
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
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

                    Text(plan.milesRemaining == 0
                         ? "Oil change due now"
                         : "\(plan.milesRemaining.formatted(.number.grouping(.automatic))) mi until next oil change")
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
        .accessibilityLabel("\(vehicle.displayName), \(plan.urgencyLabel), \(plan.milesRemaining) miles remaining")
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
