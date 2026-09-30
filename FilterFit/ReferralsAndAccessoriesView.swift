import SwiftUI

struct ReferralsAndAccessoriesView: View {
    @Environment(\.openURL) private var openURL

    private let referralLinks = [
        ExternalLinkItem(title: "Tessie App Referral", url: ExternalLinks.tessieReferral, icon: "gift.fill")
    ]

    private let accessoryLinks = [
        ExternalLinkItem(title: "EV Base", url: ExternalLinks.evBase, icon: "shippingbox"),
        ExternalLinkItem(title: "One Free Month of Starlink", url: ExternalLinks.starlinkReferral, icon: "shippingbox"),
        ExternalLinkItem(title: "Lectron Charge Adapters", url: ExternalLinks.lectronChargeAdapters, icon: "shippingbox"),
        ExternalLinkItem(title: "Basenor", url: ExternalLinks.basenor, icon: "shippingbox"),
        ExternalLinkItem(title: "T Sportline Accessories", url: ExternalLinks.tSportline, icon: "shippingbox"),
        ExternalLinkItem(title: "DIY Wrap Club (TESBROS)", url: ExternalLinks.diyWrapClub, icon: "shippingbox"),
        ExternalLinkItem(title: "EVDance", url: ExternalLinks.evDance, icon: "shippingbox"),
        ExternalLinkItem(title: "Accessories - Oedro Parts", url: ExternalLinks.oedroParts, icon: "shippingbox"),
        ExternalLinkItem(title: "Save $2000 off a Tesla", url: ExternalLinks.teslaReferral, icon: "car.fill"),
        ExternalLinkItem(title: "Up to $30 OFF Tesla floor liners | 3W Floormats", url: ExternalLinks.threeWLiners, icon: "shippingbox"),
        ExternalLinkItem(title: "Amazon: Up to 27% OFF Portable Generator | Bluetti", url: ExternalLinks.bluettiAmazon, icon: "bolt.fill")
    ]

    private let diyLinks = [
        ExternalLinkItem(title: "TOPDON OBD2 Scanner Bluetooth", url: ExternalLinks.topdonObd2Scanner, icon: "wrench.and.screwdriver"),
        ExternalLinkItem(title: "TOPDON BT200 Battery Tester", url: ExternalLinks.topdonBatteryTester, icon: "wrench.and.screwdriver"),
        ExternalLinkItem(title: "JS3000 3000A Jump Starter", url: ExternalLinks.js3000JumpStarter, icon: "wrench.and.screwdriver")
    ]

    var body: some View {
        List {
            linkSection("Referrals", items: referralLinks)
            linkSection("Accessories", items: accessoryLinks)
            linkSection("DIY", items: diyLinks)
        }
        .navigationTitle("Referrals & Accessories")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func linkSection(_ title: LocalizedStringKey, items: [ExternalLinkItem]) -> some View {
        Section(title) {
            ForEach(items) { item in
                Button {
                    openURL(item.url)
                } label: {
                    Label(item.title, systemImage: item.icon)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens in your browser")
                .accessibilityAddTraits(.isLink)
            }
        }
    }
}

private struct ExternalLinkItem: Identifiable {
    let title: String
    let url: URL
    let icon: String

    var id: URL { url }
}

#Preview {
    NavigationStack {
        ReferralsAndAccessoriesView()
    }
}
