import SwiftUI

struct LookupTabView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [AppColors.mainBlue, AppColors.mainBlueSoft],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        header
                        vehicleCard
                        if let v = model.selectedVehicle, model.isOilFilterApplicable(for: v) {
                            serviceCard(for: v)
                        }
                        quickActions
                        dealsCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                .accessibilityHidden(true)

            Text("FilterFit")
                .font(.dyslexic(.largeTitle).bold())
                .foregroundStyle(.white)

            Text("Find exact filter matches in seconds")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(AppColors.mutedWhite)
        }
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var vehicleCard: some View {
        Group {
            if let v = model.selectedVehicle {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Current Vehicle")
                        .font(.dyslexic(.caption).weight(.semibold))
                        .foregroundStyle(AppColors.mutedWhite)

                    Text(v.displayName)
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.white)

                    Text(v.detailLine)
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(AppColors.mutedWhite)

                    Text("Tap a filter for instant results")
                        .font(.dyslexic(.caption).weight(.semibold))
                        .foregroundStyle(AppColors.mutedWhite)
                        .padding(.top, 2)

                    categoryGrid(for: v)

                    HStack(spacing: 16) {
                        Button {
                            model.saveToGarage(v)
                        } label: {
                            Label("Save to Garage", systemImage: "plus.circle")
                                .font(.dyslexic(.caption).weight(.semibold))
                                .foregroundStyle(.white)
                        }

                        Spacer(minLength: 8)

                        NavigationLink {
                            CategoryPickerView(vehicle: v)
                        } label: {
                            Label("More", systemImage: "slider.horizontal.3")
                                .font(.dyslexic(.caption).weight(.semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.top, 4)
                }
            } else if !model.garage.vehicles.isEmpty {
                garageChooser
            } else {
                HStack(spacing: 14) {
                    Image(systemName: "car.fill")
                        .font(.dyslexic(.title2))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(.white.opacity(0.18))
                        .clipShape(Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("No Vehicle Selected")
                            .font(.dyslexic(.headline))
                            .foregroundStyle(.white)

                        Text("Choose your vehicle to start filter lookup.")
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(AppColors.mutedWhite)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel()
    }

    /// Direct, one-tap links from the selected vehicle to each filter's results.
    private func categoryGrid(for vehicle: VehicleSpec) -> some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
            spacing: 10
        ) {
            ForEach(FilterCategory.allCases) { category in
                NavigationLink {
                    ResultsView(vehicle: vehicle, category: category)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: category.systemImage)
                            .font(.dyslexic(.subheadline))
                            .frame(width: 22)
                            .accessibilityHidden(true)
                        Text(category.title)
                            .font(.dyslexic(.subheadline).weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, 11)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("\(category.title) results for \(vehicle.displayName)")
            }
        }
    }

    private var garageChooser: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pick a Vehicle")
                .font(.dyslexic(.caption).weight(.semibold))
                .foregroundStyle(AppColors.mutedWhite)

            ForEach(model.garage.vehicles.prefix(4), id: \.id) { vehicle in
                Button {
                    model.selectedVehicle = vehicle
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "car.fill")
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.16))
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(vehicle.displayName)
                                .font(.dyslexic(.subheadline).weight(.semibold))
                                .foregroundStyle(.white)
                            Text(vehicle.detailLine)
                                .font(.dyslexic(.caption))
                                .foregroundStyle(AppColors.mutedWhite)
                        }

                        Spacer(minLength: 8)

                        Image(systemName: "chevron.right")
                            .font(.dyslexic(.caption).weight(.bold))
                            .foregroundStyle(AppColors.mutedWhite)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 9)
                    .padding(.horizontal, 12)
                    .background(.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Select \(vehicle.displayName)")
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
                Label("Add another vehicle", systemImage: "plus.circle")
                    .font(.dyslexic(.caption).weight(.semibold))
                    .foregroundStyle(.white)
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var quickActions: some View {
        VStack(spacing: 12) {
            NavigationLink {
                VehiclePickerView()
            } label: {
                Label("Select Vehicle", systemImage: "car.fill")
                    .font(.dyslexic(.headline))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.white)
            .foregroundStyle(AppColors.mainBlue)

            NavigationLink {
                VINDecodeView()
            } label: {
                Label("Scan / Enter VIN", systemImage: "viewfinder.circle.fill")
                    .font(.dyslexic(.headline))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .tint(.white)
            .foregroundStyle(.white)

            Button {
                openURL(ExternalLinks.ebayCoupon)
            } label: {
                Label("Deals on eBay", systemImage: "tag.fill")
                    .font(.dyslexic(.subheadline).weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .tint(.white.opacity(0.85))
            .foregroundStyle(.white)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .glassPanel(fill: AppColors.panelBlue.opacity(0.45))
    }

    private var dealsCard: some View {
        let count = model.featuredDeals().count
        return NavigationLink {
            DealsView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "tag.fill")
                    .font(.dyslexic(.title3))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(AppColors.amber)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Deals & Savings")
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.white)

                    Text("^[\(count) offer](inflect: true) on filters, parts & accessories")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(AppColors.mutedWhite)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.dyslexic(.subheadline).weight(.bold))
                    .foregroundStyle(AppColors.mutedWhite)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .glassPanel(fill: AppColors.panelBlue.opacity(0.45))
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
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.dyslexic(.title3))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(plan.urgencyColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("Next Oil Change")
                            .font(.dyslexic(.caption).weight(.semibold))
                            .foregroundStyle(AppColors.mutedWhite)

                        Text(LocalizedStringKey(plan.urgencyLabel))
                            .font(.dyslexic(.caption2).weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(plan.urgencyColor)
                            .clipShape(Capsule())
                    }

                    Text(plan.milesRemaining == 0
                         ? "Due now"
                         : "\(plan.milesRemaining.formatted(.number.grouping(.automatic))) mi remaining")
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.white)

                    Text("Around \(plan.nextDueDate.formatted(date: .abbreviated, time: .omitted)) • \(plan.nextDueMileage.formatted(.number.grouping(.automatic))) mi")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(AppColors.mutedWhite)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.dyslexic(.subheadline).weight(.bold))
                    .foregroundStyle(AppColors.mutedWhite)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .glassPanel(fill: AppColors.panelBlue.opacity(0.45))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Next oil change, \(plan.urgencyLabel), \(plan.milesRemaining) miles remaining")
        .accessibilityHint("Opens vehicle maintenance profile")
    }

}
