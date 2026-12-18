import SwiftUI

struct GarageView: View {
    @Environment(AppModel.self) private var model

    @State private var isAddingVehicle = false
    @State private var vehicleToEdit: VehicleSpec?

    /// Model Data, which used to be its own tab. It reads the selected vehicle, or the
    /// first saved one, so the row is shown whether or not the garage has vehicles.
    private var modelDataLink: some View {
        Section {
            NavigationLink {
                ModelDataTabView()
            } label: {
                Label("Model Data", systemImage: "chart.bar.doc.horizontal")
            }
        }
    }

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
                        modelDataLink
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
                                            Text(v.displayName).font(.dyslexic(.headline))
                                            Text(v.detailLine).font(.dyslexic(.subheadline)).foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 8)
                                        if model.selectedVehicle?.id == v.id {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(AppColors.mainBlue)
                                                .accessibilityHidden(true)
                                        }
                                    }
                                    .padding(.vertical, 2)
                                    .accessibilityAddTraits(model.selectedVehicle?.id == v.id ? .isSelected : [])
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
                        modelDataLink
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
