import SwiftUI

/// A reusable form for adding a new vehicle or editing an existing one.
/// Pass an existing `vehicle` to edit it, or `nil` to add a new one.
struct VehicleEditorView: View {
    @Environment(\.dismiss) private var dismiss

    private let isEditing: Bool
    private let onSave: (VehicleSpec) -> Void

    @State private var type: VehicleType
    @State private var year: Int
    @State private var make: String
    @State private var model: String
    @State private var trim: String
    @State private var engine: String

    init(vehicle: VehicleSpec? = nil, onSave: @escaping (VehicleSpec) -> Void) {
        self.isEditing = vehicle != nil
        self.onSave = onSave
        let currentYear = Calendar.current.component(.year, from: Date())
        _type = State(initialValue: vehicle?.type ?? .car)
        _year = State(initialValue: vehicle?.year ?? currentYear)
        _make = State(initialValue: vehicle?.make ?? "")
        _model = State(initialValue: vehicle?.model ?? "")
        _trim = State(initialValue: vehicle?.trim ?? "Base")
        _engine = State(initialValue: vehicle?.engine ?? "Unspecified")
    }

    private var years: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return Array((1981...(current + 1)).reversed())
    }

    private var canSave: Bool {
        !make.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                // First, because it decides which categories the rest of
                // the app will offer for this machine — a motorcycle is not
                // asked about wiper blades.
                Section("Type") {
                    Picker("Type", selection: $type) {
                        ForEach(VehicleType.allCases) { option in
                            Label(option.title, systemImage: option.systemImage)
                                .tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityHint("Chooses which filter categories this vehicle can be looked up for.")
                }

                Section("Vehicle") {
                    Picker("Year", selection: $year) {
                        ForEach(years, id: \.self) { Text(String($0)).tag($0) }
                    }
                    TextField("Make", text: $make)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    TextField("Model", text: $model)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                }

                Section("Details") {
                    TextField(type.isPowersports ? "Trim or variant" : "Trim", text: $trim)
                        .textInputAutocapitalization(.words)
                    // Powersports fitment is keyed on displacement (a "500",
                    // a "1200"), which is what the Hiflofiltro catalogue asks
                    // for, so the field says so rather than "Engine".
                    TextField(type.isPowersports ? "Engine size (e.g. 500)" : "Engine", text: $engine)
                }
            }
            .navigationTitle(isEditing ? "Edit Vehicle" : "Add Vehicle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark") {
                        onSave(VehicleSpec.make(
                            year: year, make: make, model: model, trim: trim,
                            engine: engine, type: type
                        ))
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
