import SwiftUI

struct LookupTabView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// Set by `firstRunAdTimer` 15 seconds after this screen opens; gates the empty-state ad.
    @State private var firstRunAdDue = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 18) {
                    hero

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

                    quickActions
                    dealsCard

                    // Keep the Lookup flow useful-first: the native ad sits
                    // after the vehicle/filter actions and curated deals, never
                    // between vehicle selection and filter categories. On the
                    // first-run empty state it waits 15 seconds before loading.
                    if model.selectedVehicle != nil || !model.garage.vehicles.isEmpty {
                        AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Lookup")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else if firstRunAdDue {
                        AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Lookup (empty)")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
                .filterFitReadableWidth(960)
            }
            .background(Color(.systemGroupedBackground))
            .trackScreen("Lookup")
            .firstRunAdTimer($firstRunAdDue)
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

    private var hero: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .font(.system(size: 34, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(AppColors.mainBlue)
                .frame(width: 54, height: 54)
                .background(AppColors.mainBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Find the right part faster")
                    .font(.dyslexic(.headline))
                    .foregroundStyle(.primary)

                Text("Vehicle fitment, cross-references, scanning, service and deals in one place.")
                    .font(.dyslexic(.subheadline))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func currentVehicleCard(_ vehicle: VehicleSpec) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "car.fill")
                    .font(.dyslexic(.title2))
                    .foregroundStyle(AppColors.mainBlue)
                    .frame(width: 46, height: 46)
                    .background(AppColors.mainBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text("CURRENT VEHICLE")
                        .font(.dyslexic(.caption2).weight(.bold))
                        .foregroundStyle(.secondary)

                    Text(vehicle.displayName)
                        .font(.dyslexic(.title3).weight(.semibold))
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
                } label: {
                    Label("Save", systemImage: "plus.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                NavigationLink {
                    CategoryPickerView(vehicle: vehicle)
                } label: {
                    Label("All Parts", systemImage: "square.grid.2x2")
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.mainBlue)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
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
                    VStack(alignment: .leading, spacing: 9) {
                        Image(systemName: category.systemImage)
                            .font(.dyslexic(.headline))
                            .foregroundStyle(AppColors.mainBlue)

                        Text(category.title)
                            .font(.dyslexic(.subheadline).weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                    .padding(12)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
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
                        Image(systemName: "car.fill")
                            .foregroundStyle(AppColors.mainBlue)
                            .frame(width: 38, height: 38)
                            .background(AppColors.mainBlue.opacity(0.10), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(vehicle.displayName)
                                .font(.dyslexic(.subheadline).weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(vehicle.detailLine)
                                .font(.dyslexic(.caption))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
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
                    .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.mainBlue)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var emptyVehicleCard: some View {
        ContentUnavailableView {
            Label("No Vehicle Selected", systemImage: "car.circle")
        } description: {
            Text("Choose a vehicle once and FilterFit can personalize parts, service and recent lookups.")
        } actions: {
            NavigationLink {
                VehiclePickerView()
            } label: {
                Label("Select Vehicle", systemImage: "car.fill")
                    .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.mainBlue)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.dyslexic(.headline))

            NavigationLink {
                PartScannerView()
            } label: {
                actionRow(
                    title: "Scan a filter or part",
                    subtitle: "Use the camera and on-device intelligence",
                    systemImage: "barcode.viewfinder",
                    tint: AppColors.mainBlue
                )
            }
            .buttonStyle(.plain)

            NavigationLink {
                VINDecodeView()
            } label: {
                actionRow(
                    title: "Decode a VIN",
                    subtitle: "Identify vehicle, trim and engine details",
                    systemImage: "viewfinder.circle",
                    tint: AppColors.resultsGreen
                )
            }
            .buttonStyle(.plain)

            NavigationLink {
                CrossReferenceView()
            } label: {
                actionRow(
                    title: "Cross-reference a part",
                    subtitle: "Compare known equivalents across brands",
                    systemImage: "arrow.left.arrow.right.circle",
                    tint: .orange
                )
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func actionRow(title: String, subtitle: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 13) {
            Image(systemName: systemImage)
                .font(.dyslexic(.title3))
                .foregroundStyle(tint)
                .frame(width: 42, height: 42)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.dyslexic(.subheadline).weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var dealsCard: some View {
        let count = model.featuredDeals().count
        return NavigationLink {
            DealsView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "tag.fill")
                    .font(.dyslexic(.title3))
                    .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
                    .frame(width: 46, height: 46)
                    .background(AppColors.mainBlue, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Deals & Savings")
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.primary)

                    Text("^[\(count) offer](inflect: true) on filters, parts & accessories")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(18)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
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
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.dyslexic(.title3))
                    .foregroundStyle(plan.urgencyColor)
                    .frame(width: 46, height: 46)
                    .background(plan.urgencyColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("Next Oil Change")
                            .font(.dyslexic(.caption).weight(.semibold))
                            .foregroundStyle(.secondary)

                        Text(LocalizedStringKey(plan.urgencyLabel))
                            .font(.dyslexic(.caption2).weight(.bold))
                            .foregroundStyle(plan.urgencyTextColor)
                    }

                    Text(plan.milesRemaining == 0
                         ? "Due now"
                         : "\(plan.milesRemaining.formatted(.number.grouping(.automatic))) mi remaining")
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.primary)

                    Text("Around \(plan.nextDueDate.formatted(date: .abbreviated, time: .omitted)) • \(plan.nextDueMileage.formatted(.number.grouping(.automatic))) mi")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(18)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Next oil change, \(plan.urgencyLabel), \(plan.milesRemaining) miles remaining")
        .accessibilityHint("Opens vehicle maintenance profile")
    }
}
