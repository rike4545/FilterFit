import SwiftUI

struct DealsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppColorPreference.largerControlsKey) private var largerControls = false
    @State private var selectedCategory: FilterCategory?
    @State private var note = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Category", selection: $selectedCategory) {
                        Text("All").tag(nil as FilterCategory?)
                        ForEach(FilterCategory.allCases) { category in
                            Text(category.title).tag(category as FilterCategory?)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityHint("Filters the deals list by part category.")

                    Text("Amazon affiliate links stay first. Other saved deals follow.")
                        .font(.dyslexic(.caption))
                        .foregroundStyle(AppColors.textSecondary)

                    ForEach(filteredDeals) { deal in
                        dealCard(deal)
                    }
                }
                .padding(16)
            }
            .background(AppColors.pageBackground.ignoresSafeArea())
            .navigationTitle("Deals")
        }
    }

    private var filteredDeals: [DealRecord] {
        model.amazonFirstDeals().filter { deal in
            selectedCategory == nil || deal.category == selectedCategory
        }
    }

    private func dealCard(_ deal: DealRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: deal.category?.systemImage ?? "tag.fill")
                    .font(.dyslexic(.headline))
                    .foregroundStyle(deal.isAmazonFirst ? AppColors.amber : AppColors.teal)
                    .frame(width: 38, height: 38)
                    .background((deal.isAmazonFirst ? AppColors.amber : AppColors.teal).opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityHidden(true)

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

            HStack(spacing: 8) {
                Button {
                    openURL(deal.url)
                } label: {
                    Label(deal.isAmazonFirst ? "Open Amazon" : "Open Deal", systemImage: "arrow.up.right.square.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, largerControls ? 6 : 0)
                }
                .buttonStyle(.borderedProminent)
                .tint(deal.isAmazonFirst ? AppColors.amber : AppColors.teal)
                .accessibilityLabel(deal.isAmazonFirst ? "Open Amazon deal for \(deal.title)" : "Open deal for \(deal.title)")
                .accessibilityHint("Opens this offer in your browser.")

                Button {
                    model.saveDeal(title: deal.title, category: deal.category, merchant: deal.merchant, url: deal.url, note: deal.note)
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
        .background(AppColors.white)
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
    DealsView()
        .environment(AppModel())
}
