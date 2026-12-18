import SwiftUI

struct LookupTabView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    if let vehicle = model.selectedVehicle {
                        currentVehicleCard(vehicle)
                        if model.isOilFilterApplicable(for: vehicle) {
                            serviceCard(for: vehicle)
                        }
                    } else if !model.garage.vehicles.isEmpty {
                        garageChooser
                    } else {
                        emptyVehicleCard
                    }

                    SectionLabel("Tools")
                        .padding(.top, 4)
                    quickActions
                    dealsCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
                .filterFitReadableWidth(960)
            }
            .background(Color(.systemGroupedBackground))
            // Pinned to this screen only, so the pushed vehicle picker shows no
            // ad. The first-run empty state is labelled "(empty)".
            .pinnedBanner(screen: model.selectedVehicle != nil || !model.garage.vehicles.isEmpty
                          ? "Lookup" : "Lookup (empty)")
            .trackScreen("Lookup")
            .navigationTitle("FilterFit")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PartScannerView()
                    } label: {
                        Image(systemName: "barcode.viewfinder")
                    }
                    .accessibilityLabel("Scan a part")
                }
            }
        }
    }

    private func isInGarage(_ vehicle: VehicleSpec) -> Bool {
        model.garage.vehicles.contains(vehicle)
    }

    private func currentVehicleCard(_ vehicle: VehicleSpec) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                IconTile(systemImage: vehicle.type.systemImage, tint: AppColors.mainBlue, size: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text("CURRENT VEHICLE")
                        .font(.dyslexic(.caption2).weight(.bold))
                        .foregroundStyle(.secondary)

                    Text(vehicle.displayName)
                        .font(.dyslexic(.title2).weight(.bold))
                        .foregroundStyle(.primary)

                    Text(vehicle.detailLine)
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            categoryGrid(for: vehicle)

            HStack(spacing: 12) {
                Button {
                    model.saveToGarage(vehicle)
                    AccessibilityNotification.Announcement(String(localized: "Saved")).post()
                } label: {
                    Label(
                        isInGarage(vehicle) ? "Saved" : "Save",
                        systemImage: isInGarage(vehicle) ? "bookmark.fill" : "bookmark"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
                .disabled(isInGarage(vehicle))

                NavigationLink {
                    VehiclePickerView()
                } label: {
                    Label("Change", systemImage: "arrow.left.arrow.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }
        }
        .ffCard(padding: 18, cornerRadius: 24)
        .accessibilityElement(children: .contain)
    }

    private func categoryGrid(for vehicle: VehicleSpec) -> some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), spacing: 10),
                count: horizontalSizeClass == .regular ? 3 : 2
            ),
            spacing: 10
        ) {
            ForEach(FilterCategory.cases(for: vehicle.type)) { category in
                NavigationLink {
                    ResultsView(vehicle: vehicle, category: category)
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        IconTile(systemImage: category.systemImage, tint: category.tint, size: 34)

                        Text(category.title)
                            .font(.dyslexic(.subheadline).weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
                    .padding(12)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Layout.Radius.card, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: Layout.Radius.card, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("\(category.title) results for \(vehicle.displayName)")
            }
        }
    }

    private var garageChooser: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Choose a vehicle", systemImage: "car.2.fill")
                .font(.dyslexic(.headline))

            ForEach(model.garage.vehicles.prefix(4), id: \.id) { vehicle in
                Button {
                    model.selectedVehicle = vehicle
                } label: {
                    HStack(spacing: 12) {
                        IconTile(systemImage: vehicle.type.systemImage, tint: AppColors.mainBlue, size: 38)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(vehicle.displayName)
                                .font(.dyslexic(.subheadline).weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(vehicle.detailLine)
                                .font(.dyslexic(.caption))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.forward")
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .contextMenu {
                    Button(role: .destructive) {
                        model.removeFromGarage(vehicle)
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                }
            }

            NavigationLink {
                VehiclePickerView()
            } label: {
                Label("Add another vehicle", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .tint(AppColors.mainBlue)
        }
        .ffCard(padding: 18, cornerRadius: 24)
    }

    private var emptyVehicleCard: some View {
        VStack(spacing: 14) {
            IconTile(systemImage: "car.fill", tint: AppColors.mainBlue, size: 64)

            Text("Find the right filter in seconds")
                .font(.dyslexic(.title2).weight(.bold))
                .multilineTextAlignment(.center)

            Text("Pick your vehicle once. FilterFit shows the oil, air and cabin filters that fit it, plus service reminders.")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            NavigationLink {
                VehiclePickerView()
            } label: {
                Label("Choose Vehicle", systemImage: "car.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .tint(AppColors.mainBlue)

            NavigationLink {
                VINDecodeView()
            } label: {
                Label("Use a VIN instead", systemImage: "barcode")
                    .font(.dyslexic(.subheadline).weight(.semibold))
            }
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .ffCard(padding: 20, cornerRadius: 24)
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 4) {
            NavigationLink {
                PartScannerView()
            } label: {
                actionRow(
                    title: "Scan a filter or part",
                    subtitle: "Point the camera at the box or label",
                    systemImage: "barcode.viewfinder",
                    tint: AppColors.mainBlue
                )
            }
            .buttonStyle(PressableButtonStyle())

            NavigationLink {
                VINDecodeView()
            } label: {
                actionRow(
                    title: "Decode a VIN",
                    subtitle: "Fill in year, make, model and engine for you",
                    systemImage: "barcode",
                    tint: .indigo
                )
            }
            .buttonStyle(PressableButtonStyle())

            NavigationLink {
                CrossReferenceView()
            } label: {
                actionRow(
                    title: "Cross-reference a part",
                    subtitle: "Find the same filter from other brands",
                    systemImage: "arrow.left.arrow.right",
                    tint: .orange
                )
            }
            .buttonStyle(PressableButtonStyle())
        }
        .ffCard(padding: 14, cornerRadius: 24)
    }

    private func actionRow(title: String, subtitle: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 13) {
            IconTile(systemImage: systemImage, tint: tint, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.dyslexic(.subheadline).weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.forward")
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var dealsCard: some View {
        let count = model.featuredDeals().count
        return NavigationLink {
            DealsView()
        } label: {
            HStack(spacing: 14) {
                IconTile(systemImage: "tag.fill", tint: .pink, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("Deals & Savings")
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.primary)

                    Text("^[\(count) offer](inflect: true) on filters, parts & accessories")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.forward")
                    .foregroundStyle(.tertiary)
            }
            .ffCard(padding: 18, cornerRadius: 24)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Deals and savings, \(count) offers")
        .accessibilityHint("Opens curated parts and accessory deals")
    }

    private func serviceCard(for vehicle: VehicleSpec) -> some View {
        let plan = model.servicePlan(for: vehicle)

        return NavigationLink {
            VehicleProfileView(vehicle: vehicle)
        } label: {
            HStack(spacing: 14) {
                IconTile(systemImage: "wrench.and.screwdriver.fill", tint: plan.urgencyColor, size: 44)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("Next Oil Change")
                            .font(.dyslexic(.caption).weight(.semibold))
                            .foregroundStyle(.secondary)

                        Text(LocalizedStringKey(plan.urgencyLabel))
                            .font(.dyslexic(.caption2).weight(.bold))
                            .foregroundStyle(plan.urgencyTextColor)
                    }

                    // Two branches, not one ternary: a ternary of a literal and a
                    // formatted String would make Text skip the translation table.
                    Group {
                        if plan.milesRemaining == 0 {
                            Text("Due now")
                        } else {
                            Text(String(format: String.localized("service.remaining_value", defaultValue: "%@ remaining"), model.distanceUnit.label(miles: plan.milesRemaining)))
                        }
                    }
                    .font(.dyslexic(.title3).weight(.bold))
                    .foregroundStyle(.primary)

                    Text("Around \(plan.nextDueDate.formatted(date: .abbreviated, time: .omitted)) • \(model.distanceUnit.label(miles: plan.nextDueMileage))")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.forward")
                    .foregroundStyle(.tertiary)
            }
            .ffCard(padding: 18, cornerRadius: 24)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(serviceAccessibilityLabel(plan))
        .accessibilityHint("Opens vehicle maintenance profile")
    }

    /// The spoken summary of the service card. It is assembled from strings
    /// that already have translations. One English string with the values
    /// interpolated into it would be read aloud in English in every language.
    private func serviceAccessibilityLabel(_ plan: ServicePlanSnapshot) -> String {
        let title = String.localized("Next Oil Change", defaultValue: "Next Oil Change")
        let urgency = String.localized(plan.urgencyLabel, defaultValue: plan.urgencyLabel)
        guard plan.milesRemaining > 0 else {
            return "\(title), \(urgency)"
        }
        let remaining = String(
            format: String.localized("service.remaining_value", defaultValue: "%@ remaining"),
            model.distanceUnit.label(miles: plan.milesRemaining)
        )
        return "\(title), \(urgency), \(remaining)"
    }
}
