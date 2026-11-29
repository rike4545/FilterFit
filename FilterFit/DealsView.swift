import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct DealsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppColorPreference.largerControlsKey) private var largerControls = false
    @State private var selectedCategory: FilterCategory?
    @State private var note = ""
    @State private var copiedCode: String?

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                Picker("Category", selection: $selectedCategory) {
                    Text("All").tag(nil as FilterCategory?)
                    ForEach(FilterCategory.allCases) { category in
                        Text(category.title).tag(category as FilterCategory?)
                    }
                }
                // Eight options, several with long titles. Segments truncate them, so the
                // menu style keeps every category readable.
                .pickerStyle(.menu)
                .accessibilityHint("Filters the deals list by part category.")

                Text("Amazon affiliate links stay first. Other saved deals follow.")
                    .font(.dyslexic(.caption))
                    .foregroundStyle(AppColors.textSecondary)

                ForEach(filteredDeals) { deal in
                    dealCard(deal)
                }

                // After the curated offers, never between them. A paid ad
                // interleaved with your own affiliate deals would compete with
                // them for the same tap, and an ad sitting mid-list reads as
                // one of the deals the app is vouching for.
                AdBannerView(adUnitID: AdsManager.AdUnit.banner, screen: "Deals")
                    .background(AppColors.cardSoft)
                    .overlay(
                        RoundedRectangle(cornerRadius: Layout.Radius.card, style: .continuous)
                            .strokeBorder(AppColors.border, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: Layout.Radius.card, style: .continuous))
            }
            .padding(16)
        }
        .background(AppColors.pageBackground.ignoresSafeArea())
        .trackScreen("Deals")
        .navigationTitle("Deals")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var filteredDeals: [DealRecord] {
        model.featuredDeals().filter { deal in
            selectedCategory == nil || deal.category == selectedCategory
        }
    }

    /// A code has to be entered by hand at checkout, so it is shown in full,
    /// selectable, and copyable — a link alone cannot carry it.
    private func promoCodeRow(_ code: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Text(code)
                .font(.partNumber(.subheadline, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .textSelection(.enabled)
                // Labelled on the code itself. Combining the whole row would fold
                // the Copy button into one element, out of VoiceOver's reach.
                .accessibilityLabel("Promo code \(code.map(String.init).joined(separator: " "))")
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(tint.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: Layout.Radius.chip, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Layout.Radius.chip, style: .continuous)
                        .strokeBorder(tint.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                )

            Button {
                copyToClipboard(code)
            } label: {
                Label(
                    copiedCode == code ? "Copied" : "Copy Code",
                    systemImage: copiedCode == code ? "checkmark" : "doc.on.doc"
                )
                .font(.dyslexic(.subheadline))
            }
            .buttonStyle(.bordered)
            .tint(tint)
            .accessibilityLabel(copiedCode == code ? "Code \(code) copied" : "Copy code \(code)")

            Spacer(minLength: 0)
        }
    }

    private func copyToClipboard(_ code: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = code
        #endif
        copiedCode = code
        // Revert the button to its normal state so a second copy still reads as
        // an action rather than a finished one.
        Task {
            try? await Task.sleep(for: .seconds(2))
            if copiedCode == code { copiedCode = nil }
        }
    }

    /// Amazon offers keep the amber accent that marks them as affiliate
    /// placements; everything else takes its part category's tint, so the list
    /// reads as a set of distinct things rather than one repeated colour.
    private func accent(for deal: DealRecord) -> Color {
        if deal.isAmazonFirst { return AppColors.amber }
        guard let category = deal.category else { return AppColors.teal }
        return AppColors.categoryTint(category)
    }

    private func dealCard(_ deal: DealRecord) -> some View {
        let tint = accent(for: deal)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                CategoryIconBadge(
                    systemImage: deal.category?.systemImage ?? "tag.fill",
                    tint: tint
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(deal.title)
                        .font(.dyslexic(.headline))
                        .foregroundStyle(AppColors.textPrimary)
                    Text("\(deal.merchant) • \(deal.note)")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()
            }

            if let code = deal.promoCode {
                promoCodeRow(code, tint: tint)
            }

            HStack(spacing: 8) {
                Button {
                    AppEvents.offerTapped(source: "deals", merchant: deal.merchant)
                    openURL(deal.url)
                } label: {
                    Label(deal.isAmazonFirst ? "Open Amazon" : "Open Deal", systemImage: "arrow.up.right.square.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, largerControls ? 6 : 0)
                        .foregroundStyle(AppColors.foreground(on: tint))
                }
                .buttonStyle(.borderedProminent)
                .tint(tint)
                .accessibilityLabel(deal.isAmazonFirst ? "Open Amazon deal for \(deal.title)" : "Open deal for \(deal.title)")
                .accessibilityHint("Opens this offer in your browser.")

                Button {
                    model.saveDeal(title: deal.title, category: deal.category, merchant: deal.merchant, url: deal.url, note: deal.note, promoCode: deal.promoCode)
                } label: {
                    Label("Save", systemImage: "tray.and.arrow.down")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, largerControls ? 6 : 0)
                }
                .buttonStyle(.bordered)
                .tint(AppColors.mainBlue)
                .accessibilityLabel("Save \(deal.title)")
            }
        }
        .padding(16)
        .background(AppColors.cardSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: reduceMotion ? .clear : AppColors.shadow.opacity(0.35), radius: 8, x: 0, y: 4)
        .accessibilitySortPriority(deal.isAmazonFirst ? 2 : 1)
    }
}

#Preview {
    NavigationStack {
        DealsView()
    }
    .environment(AppModel())
}
