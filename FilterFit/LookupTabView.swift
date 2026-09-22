import SwiftUI

struct LookupTabView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    private let referralLinks: [HomeLinkItem] = [
        HomeLinkItem(title: "Tessie App Referral", url: ExternalLinks.tessieReferral, icon: "gift.fill")
    ]

    private let accessoryLinks: [HomeLinkItem] = [
        HomeLinkItem(title: "EV Base", url: ExternalLinks.evBase, icon: "shippingbox"),
        HomeLinkItem(title: "One Free Month of Starlink", url: ExternalLinks.starlinkReferral, icon: "shippingbox"),
        HomeLinkItem(title: "Lectron Charge Adapters", url: ExternalLinks.lectronChargeAdapters, icon: "shippingbox"),
        HomeLinkItem(title: "Basenor", url: ExternalLinks.basenor, icon: "shippingbox"),
        HomeLinkItem(title: "T Sportline Accessories", url: ExternalLinks.tSportline, icon: "shippingbox"),
        HomeLinkItem(title: "DIY Wrap Club (TESBROS)", url: ExternalLinks.diyWrapClub, icon: "shippingbox"),
        HomeLinkItem(title: "EVDance", url: ExternalLinks.evDance, icon: "shippingbox"),
        HomeLinkItem(title: "Accessories - Oedro Parts", url: ExternalLinks.oedroParts, icon: "shippingbox"),
        HomeLinkItem(title: "Save $2000 off a Tesla", url: ExternalLinks.teslaReferral, icon: "shippingbox"),
        HomeLinkItem(title: "Up to $30 OFF Tesla floor liners | 3W Floormats", url: ExternalLinks.threeWLiners, icon: "shippingbox"),
        HomeLinkItem(title: "Amazon: Up to 27% OFF Portable Generator | Bluetti", url: ExternalLinks.bluettiAmazon, icon: "shippingbox")
    ]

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
                        quickActions
                        linkPanel(title: "Referrals", items: referralLinks)
                        linkPanel(title: "Accessories", items: accessoryLinks)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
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

            Text("Find filters, wipers & tires in seconds")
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

                    NavigationLink {
                        CategoryPickerView(vehicle: v)
                    } label: {
                        Label("Choose Part Category", systemImage: "slider.horizontal.3")
                            .font(.dyslexic(.headline))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.white)
                    .foregroundStyle(AppColors.mainBlue)
                }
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

                        Text("Choose your vehicle to start a parts lookup.")
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(AppColors.mutedWhite)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel()
        .accessibilityElement(children: .combine)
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
            .buttonStyle(.glassProminent)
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
            .buttonStyle(.glass)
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
            .buttonStyle(.glass)
            .tint(.white.opacity(0.85))
            .foregroundStyle(.white)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .glassPanel(fill: AppColors.panelBlue.opacity(0.45))
    }

    private func linkPanel(title: String, items: [HomeLinkItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedStringKey(title))
                .font(.dyslexic(.headline))
                .foregroundStyle(.white)
                .padding(.bottom, 2)

            ForEach(items) { item in
                Button {
                    openURL(item.url)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.dyslexic(.subheadline))
                            .frame(width: 28, height: 28)
                            .background(.white.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        Text(item.title)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 8)

                        Image(systemName: "arrow.up.right")
                            .font(.dyslexic(.caption).weight(.bold))
                            .foregroundStyle(AppColors.mutedWhite)
                            .accessibilityHidden(true)
                    }
                    .font(.dyslexic(.subheadline).weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 11)
                    .padding(.horizontal, 12)
                    .background(.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(item.title)
                .accessibilityHint("Opens in your browser")
                .accessibilityAddTraits(.isLink)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel(fill: AppColors.panelBlue.opacity(0.45))
    }
}

private struct HomeLinkItem: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
    let icon: String
}
