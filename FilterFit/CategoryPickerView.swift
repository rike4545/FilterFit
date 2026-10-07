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

            // The list holds wiper blades and tires as well as filters, so the
            // header says parts rather than filters.
            Section("Tap a Part for Results") {
                // Each category links straight to results — no picker step.
                ForEach(FilterCategory.allCases) { category in
                    NavigationLink {
                        ResultsView(vehicle: vehicle, category: category)
                    } label: {
                        HStack(spacing: 12) {
                            CategoryIconBadge(category)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.title)
                                    .font(.dyslexic(.headline))
                                    .foregroundStyle(AppColors.textPrimary)

                                // Says up front whether this category answers
                                // with a part number or a measurement, so the
                                // tires and wipers rows do not look like they
                                // are about to produce one.
                                Text(category.isPartNumbered ? "Part number" : category.measurementLabel)
                                    .font(.dyslexic(.caption))
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .navigationTitle("Parts")
    }
}
