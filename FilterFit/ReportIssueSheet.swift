import SwiftUI

/// Lets the user flag a specific recommendation as wrong, non-fitting, or
/// missing, and routes it into `AppModel.reportFilterIssue`.
struct ReportIssueSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let recommendation: FilterRecommendation
    let vehicle: VehicleSpec
    let category: FilterCategory

    @State private var reason: FilterIssueReason
    @State private var note = ""
    @State private var didSubmit = false

    init(recommendation: FilterRecommendation, vehicle: VehicleSpec, category: FilterCategory) {
        self.recommendation = recommendation
        self.vehicle = vehicle
        self.category = category
        _reason = State(initialValue: recommendation.filterModel == nil ? .missingFilter : .wrongPartNumber)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("\(recommendation.brand) — \(recommendation.filterModel ?? String.localized("part.number.pending", defaultValue: "part number pending"))")
                        .font(.dyslexic(.subheadline).weight(.semibold))
                    Text("\(vehicle.displayName) • \(category.title)")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Section("What's wrong?") {
                    Picker("Reason", selection: $reason) {
                        ForEach(FilterIssueReason.allCases) { reason in
                            Text(reason.label).tag(reason)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Details (optional)") {
                    TextField("What did you find instead?", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    Text("Reports help improve FilterFit's catalog for everyone. No account or personal info is attached.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Report an Issue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Submit") {
                        model.reportFilterIssue(
                            reason: reason,
                            brand: recommendation.brand,
                            partNumber: recommendation.filterModel,
                            vehicle: vehicle,
                            category: category,
                            confidence: recommendation.confidence,
                            note: note
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
