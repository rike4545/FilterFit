import SwiftUI

struct CategoryPickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let vehicle: VehicleSpec

    /// Whether this vehicle is already in the garage, so the save button reads "Saved".
    private var isInGarage: Bool {
        model.garage.vehicles.contains(vehicle)
    }

    var body: some View {
        Form {
            Section("Vehicle") {
                VStack(alignment: .leading, spacing: 6) {
                    Text(vehicle.displayName).font(.dyslexic(.headline))
                    // The type is named for powersports entries only. On a car
                    // it is the unremarkable default and saying so would be
                    // noise on every existing garage entry.
                    Text(vehicle.type.isPowersports
                         ? "\(vehicle.type.shortTitle) • \(vehicle.detailLine)"
                         : vehicle.detailLine)
                        .foregroundStyle(.secondary)
                }

                Button {
                    model.saveToGarage(vehicle)
                    AccessibilityNotification.Announcement(String(localized: "Saved")).post()
                } label: {
                    Label(
                        isInGarage ? "Saved" : "Save to Garage",
                        systemImage: isInGarage ? "checkmark.circle.fill" : "plus.circle.fill"
                    )
                }
                .disabled(isInGarage)
            }

            // The list holds wiper blades and tires as well as filters, so the
            // header says parts rather than filters.
            Section("Tap a Part for Results") {
                // Each category links straight to results — no picker step.
                // Scoped to the machine: a motorcycle has no cabin air filter
                // and no wiper blades, and listing them would offer a lookup
                // whose empty result reads as missing data rather than as a
                // part the bike does not have.
                ForEach(FilterCategory.cases(for: vehicle.type)) { category in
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
        .frame(maxWidth: horizontalSizeClass == .regular ? 760 : .infinity)
        .frame(maxWidth: .infinity)
        .navigationTitle("Parts")
    }
}
