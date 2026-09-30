import SwiftUI

struct CategoryPickerView: View {
    @Environment(AppModel.self) private var model
    let vehicle: VehicleSpec

    var body: some View {
        Form {
            Section("Vehicle") {
                VStack(alignment: .leading, spacing: 6) {
                    Text(vehicle.displayName).font(.dyslexic(.headline))
                    Text(vehicle.detailLine).foregroundStyle(.secondary)
                }

                Button {
                    model.saveToGarage(vehicle)
                } label: {
                    Label("Save to Garage", systemImage: "plus.circle.fill")
                }
            }

            Section("Tap a Filter for Results") {
                // Each category links straight to results — no picker step.
                ForEach(FilterCategory.allCases) { category in
                    NavigationLink {
                        ResultsView(vehicle: vehicle, category: category)
                    } label: {
                        Label(category.title, systemImage: category.systemImage)
                            .font(.dyslexic(.headline))
                    }
                }
            }
        }
        .navigationTitle("Filters")
    }
}
