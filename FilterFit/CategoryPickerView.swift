import SwiftUI

struct CategoryPickerView: View {
    @Environment(AppModel.self) private var model
    let vehicle: VehicleSpec
    @State private var selectedCategory: FilterCategory = .oilFilter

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

            Section("Filter Category") {
                Picker("Category", selection: $selectedCategory) {
                    ForEach(FilterCategory.allCases) { cat in
                        Label(cat.title, systemImage: cat.systemImage).tag(cat)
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
        }
        .navigationTitle("Pick Filter Category")
    }
}
