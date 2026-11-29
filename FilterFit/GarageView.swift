import SwiftUI

struct GarageView: View {
    @Environment(AppModel.self) private var model

    @State private var isAddingVehicle = false
    @State private var vehicleToEdit: VehicleSpec?
    /// Set by `firstRunAdTimer` 15 seconds after this screen opens; gates the empty-state ad.
    @State private var firstRunAdDue = false

    var body: some View {
        NavigationStack {
            Group {
                if model.garage.vehicles.isEmpty {
                    VStack(spacing: 0) {
                        ContentUnavailableView {
                            Label("No Saved Vehicles", systemImage: "car")
                        } description: {
                            Text("Add a vehicle or save one from Lookup.")
                        } actions: {
                            Button {
                                isAddingVehicle = true
                            } label: {
                                Label("Add Vehicle", systemImage: "plus")
                            }
                            .buttonStyle(.borderedProminent)
                        }

                        // First-run empty state: inline under the message, once the screen has been open 15 seconds.
                        if firstRunAdDue {
                            AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Garage (empty)")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 16)
                        }
                    }
                } else {
                    List {
                        Section("Saved Vehicles") {
                            ForEach(model.garage.vehicles, id: \.id) { v in
                                NavigationLink {
                                    CategoryPickerView(vehicle: v)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(v.displayName).font(.dyslexic(.headline))
                                        Text(v.detailLine).font(.dyslexic(.subheadline)).foregroundStyle(.secondary)
                                    }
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

                        // Inline, after the vehicles, never a sticky banner: a banner
                        // stays on screen for the whole visit and counts as ad exposure.
                        Section {
                            AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Garage")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                        }
                    }
                }
            }
            .trackScreen("Garage")
            .firstRunAdTimer($firstRunAdDue)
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
