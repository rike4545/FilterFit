import SwiftUI

struct CategoryPickerView: View {
    @Environment(AppModel.self) private var model
    let vehicle: VehicleSpec
    @State private var selectedCategory: FilterCategory = .oilFilter

    var body: some View {
        Form {
            Section("Vehicle") {
                VStack(alignment: .leading, spacing: 6) {
                    Text(vehicle.displayName)
                        .font(.dyslexic(.headline))
                    Text(vehicle.detailLine)
                        .foregroundStyle(.secondary)
                }

                Button {
                    model.saveToGarage(vehicle)
                } label: {
                    Label("Save to Garage", systemImage: "plus.circle.fill")
                }
            }

            Section("Filters & Wipers") {
                Picker("Category", selection: $selectedCategory) {
                    ForEach(FilterCategory.allCases) { cat in
                        Label(cat.title, systemImage: cat.systemImage)
                            .tag(cat)
                    }
                }
                .pickerStyle(.menu)

                NavigationLink {
                    ResultsView(vehicle: vehicle, category: selectedCategory)
                } label: {
                    Label("Show \(selectedCategory.title) Results", systemImage: "line.3.horizontal.decrease.circle")
                        .font(.dyslexic(.headline))
                }
            }

            Section("Tires") {
                NavigationLink {
                    TireResultsView(vehicle: vehicle)
                } label: {
                    Label("Shop Tires for This Vehicle", systemImage: "tire")
                        .font(.dyslexic(.headline))
                }

                Text("Tire size can vary by trim, wheel package, and installed wheels. FilterFit will send you to NTB's vehicle-fitment flow so you can confirm the exact size before purchase.")
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Choose Parts")
        .navigationBarTitleDisplayMode(.inline)
    }
}
