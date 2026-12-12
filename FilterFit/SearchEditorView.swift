import SwiftUI

/// Creates a search for a vehicle and category, or changes an existing one.
/// Either can carry a label: Work, Project, Personal, or a name typed here.
struct SearchEditorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let record: LookupRecord?

    @State private var vehicle: VehicleSpec?
    @State private var category: FilterCategory
    @State private var labelChoice: LabelChoice
    @State private var customName: String
    @State private var editingVehicle: VehicleSpec?

    /// The choices in the label picker. `custom` takes the typed name.
    enum LabelChoice: String, CaseIterable, Identifiable {
        case noLabel, work, project, personal, custom
        var id: String { rawValue }
    }

    init(record: LookupRecord?) {
        self.record = record
        let split = Self.split(record?.label)
        _vehicle = State(initialValue: record?.vehicle)
        _category = State(initialValue: record?.category ?? .oilFilter)
        _labelChoice = State(initialValue: split.choice)
        _customName = State(initialValue: split.name)
    }

    /// Garage vehicles, plus this search's own vehicle when it is not in the garage.
    private var choices: [VehicleSpec] {
        var list = model.garage.vehicles
        if let vehicle, !list.contains(where: { $0.id == vehicle.id }) {
            list.insert(vehicle, at: 0)
        }
        return list
    }

    private var chosenLabel: SearchLabel? {
        switch labelChoice {
        case .noLabel:
            return nil
        case .work:
            return .work
        case .project:
            return .project
        case .personal:
            return .personal
        case .custom:
            return SearchLabel.fromTyped(customName)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Vehicle") {
                    if choices.isEmpty {
                        Text("Add a vehicle in Garage first.")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Vehicle", selection: $vehicle) {
                            ForEach(choices) { option in
                                Text(option.displayName).tag(VehicleSpec?.some(option))
                            }
                        }
                        Button("Edit Vehicle Details") {
                            editingVehicle = vehicle
                        }
                        .disabled(vehicle == nil)
                    }
                }

                Section("Category") {
                    Picker("Category", selection: $category) {
                        ForEach(FilterCategory.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                }

                Section("Label") {
                    Picker("Label", selection: $labelChoice) {
                        Text("No Label").tag(LabelChoice.noLabel)
                        Text("Work").tag(LabelChoice.work)
                        Text("Project").tag(LabelChoice.project)
                        Text("Personal").tag(LabelChoice.personal)
                        Text("Custom…").tag(LabelChoice.custom)
                    }
                    if labelChoice == .custom {
                        TextField("Label name", text: $customName)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                    }
                }
            }
            .navigationTitle(record == nil ? "New Search" : "Edit Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(vehicle == nil || (labelChoice == .custom && chosenLabel == nil))
                }
            }
            .onAppear {
                if vehicle == nil { vehicle = model.garage.vehicles.first }
            }
            .sheet(item: $editingVehicle) { original in
                VehicleEditorView(vehicle: original) { updated in
                    vehicle = updated
                }
            }
        }
    }

    private func save() {
        guard let vehicle else { return }
        if let record {
            model.updateRecent(record, vehicle: vehicle, category: category, label: chosenLabel)
        } else {
            model.addSearch(vehicle: vehicle, category: category, label: chosenLabel)
        }
        dismiss()
    }

    /// Splits a stored label into the picker choice and any typed name.
    private static func split(_ label: SearchLabel?) -> (choice: LabelChoice, name: String) {
        guard let label else { return (.noLabel, "") }
        switch label {
        case .work:
            return (.work, "")
        case .project:
            return (.project, "")
        case .personal:
            return (.personal, "")
        case .custom(let name):
            return (.custom, name)
        }
    }
}
