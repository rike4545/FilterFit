import SwiftUI

struct GarageView: View {
    @Environment(AppModel.self) private var model

    @State private var isAddingVehicle = false
    @State private var vehicleToEdit: VehicleSpec?

    var body: some View {
        NavigationStack {
            Group {
                if model.garage.vehicles.isEmpty {
                    // A list scrolls, so Add Vehicle stays reachable above the
                    // banner at any text size. The empty state is plain stacked
                    // views: ContentUnavailableView's actions slot sizes itself to
                    // fill the row, which squeezed the button into a tall, unlabelled
                    // pill.
                    List {
                        VStack(spacing: 12) {
                            Image(systemName: "car")
                                .font(.system(size: 40))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                            Text("No Saved Vehicles")
                                .font(.dyslexic(.title2).weight(.bold))
                                .multilineTextAlignment(.center)
                            Text("Add a vehicle or save one from Lookup.")
                                .font(.dyslexic(.body))
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button {
                                isAddingVehicle = true
                            } label: {
                                Label("Add Vehicle", systemImage: "plus")
                            }
                            .buttonStyle(.glassProminent)
                            .tint(AppColors.mainBlue)
                            .controlSize(.large)
                            .padding(.top, 8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                } else {
                    List {
                        Section("Saved Vehicles") {
                            ForEach(model.garage.vehicles, id: \.id) { v in
                                NavigationLink {
                                    CategoryPickerView(vehicle: v)
                                } label: {
                                    HStack(spacing: 14) {
                                        IconTile(
                                            systemImage: v.type.systemImage,
                                            tint: model.selectedVehicle?.id == v.id ? AppColors.mainBlue : Color(.systemGray),
                                            size: 40
                                        )
                                        VStack(alignment: .leading, spacing: 3) {
                                            if model.selectedVehicle?.id == v.id {
                                                // The same key Lookup uses, so the label is translated already.
                                                Text("CURRENT VEHICLE")
                                                    .font(.dyslexic(.caption2).weight(.bold))
                                                    .foregroundStyle(AppColors.mainBlue)
                                            }
                                            Text(v.displayName).font(.dyslexic(.headline))
                                            Text(v.detailLine).font(.dyslexic(.subheadline)).foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(.vertical, 2)
                                    // One VoiceOver item per vehicle, including whether it is the current one.
                                    .accessibilityElement(children: .combine)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        model.removeFromGarage(v)
                                    } label: {
                                        Label("Remove", systemImage: "trash")
                                    }

                                    Button {
                                        vehicleToEdit = v
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    .tint(AppColors.mainBlue)
                                }
                                .contextMenu {
                                    Button {
                                        model.selectedVehicle = v
                                    } label: {
                                        Label("Set as Selected", systemImage: "checkmark.circle")
                                    }
                                    Button {
                                        vehicleToEdit = v
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                    }
                                    Button(role: .destructive) {
                                        model.removeFromGarage(v)
                                    } label: {
                                        Label("Remove", systemImage: "trash")
                                    }
                                }
                            }
                            .onDelete { model.removeFromGarage(at: $0) }
                        }
                    }
                }
            }
            .pinnedBanner(screen: model.garage.vehicles.isEmpty ? "Garage (empty)" : "Garage")
            .trackScreen("Garage")
            .navigationTitle("Garage")
            .toolbar {
                if !model.garage.vehicles.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { EditButton() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isAddingVehicle = true
                    } label: {
                        Label("Add Vehicle", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isAddingVehicle) {
                VehicleEditorView { model.saveToGarage($0) }
            }
            .sheet(item: $vehicleToEdit) { vehicle in
                VehicleEditorView(vehicle: vehicle) { updated in
                    model.updateGarageVehicle(vehicle, with: updated)
                }
            }
        }
    }
}
