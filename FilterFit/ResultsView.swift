import SwiftUI

struct ResultsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    let vehicle: VehicleSpec
    let category: FilterCategory
    @State private var recommendations: [FilterRecommendation] = []
    @State private var reportingRecommendation: FilterRecommendation?
    @State private var confirmedRecommendationIDs: Set<String> = []

    var body: some View {
        ZStack {
            AppColors.resultsGreen.ignoresSafeArea()

            ScrollView {
                // An oil lookup now renders a card per brand line — thirteen or
                // more, each with its own horizontal merchant scroller. Lazy
                // stacks build them as they approach the viewport instead of all
                // at once.
                LazyVStack(spacing: 14) {
                    header
                    disclaimerCard

                    // Tires have no part number to look up, so the rotation and
                    // replacement rules are the most useful thing on this screen.
                    if category == .tires {
                        TireGuidanceCard()
                    }

                    ForEach(displayedRecommendations) { recommendation in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(recommendation.brand)
                                        .font(.dyslexic(.title3).bold())
                                        .foregroundStyle(.black)
                                    if let maker = FilterBrandInfo.manufacturer(for: recommendation.brand) {
                                        Text("Made by \(maker)")
                                            .font(.dyslexic(.caption2))
                                            .foregroundStyle(.black.opacity(0.55))
                                    }
                                }
                                Spacer()
                                if !recommendation.isAdvisory {
                                    confidenceBadge(recommendation.confidence)
                                }
                            }

                            if let oem = recommendation.oemReference {
                                Text("OEM ref: \(oem)")
                                    .font(.dyslexic(.caption2).weight(.semibold))
                                    .foregroundStyle(.black.opacity(0.6))
                            }

                            if let filterModel = recommendation.filterModel {
                                HStack(spacing: 8) {
                                    Text("\(partLabel):")
                                        .font(.dyslexic(.subheadline).weight(.semibold))
                                        .foregroundStyle(.black.opacity(0.75))
                                    Text(filterModel)
                                        .font(.dyslexic(.subheadline).bold())
                                        .foregroundStyle(.black)
                                        .textSelection(.enabled)
                                }
                            } else if !recommendation.isAdvisory {
                                Label("Confirm the exact \(partNoun) using a source below.", systemImage: "arrow.down.circle")
                                    .font(.dyslexic(.subheadline).weight(.semibold))
                                    .foregroundStyle(AppColors.mainBlue)
                            }

                            Text(recommendation.note)
                                .font(.dyslexic(.caption))
                                .foregroundStyle(.black.opacity(0.7))

                            // The result comes first (above); the primary buy
                            // path is a single prominent affiliate CTA so the
                            // fastest route to purchase is unmistakable.
                            if let primaryBuy = primaryBuyOffer(for: recommendation) {
                                Button {
                                    AppEvents.offerTapped(source: "results_primary", merchant: primaryBuy.merchant)
                                    openURL(primaryBuy.url)
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "cart.fill")
                                            .accessibilityHidden(true)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(buyButtonTitle(for: recommendation))
                                                .font(.dyslexic(.subheadline).bold())
                                            Text("on \(primaryBuy.merchant)")
                                                .font(.dyslexic(.caption2))
                                                .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue).opacity(0.85))
                                        }
                                        Spacer()
                                        Image(systemName: "arrow.up.right")
                                            .font(.dyslexic(.caption).bold())
                                            .accessibilityHidden(true)
                                    }
                                    .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(AppColors.mainBlue)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 2)
                            }

                            let otherOffers = secondaryOffers(for: recommendation)
                            if !otherOffers.isEmpty {
                                Text("More retailers & cross-references")
                                    .font(.dyslexic(.caption2).weight(.semibold))
                                    .foregroundStyle(.black.opacity(0.55))
                                    .padding(.top, 2)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(otherOffers) { merchant in
                                            Button {
                                                AppEvents.offerTapped(source: "results_other", merchant: merchant.merchant)
                                                openURL(merchant.url)
                                            } label: {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(merchant.merchant)
                                                        .font(.dyslexic(.subheadline).bold())
                                                    Text(merchant.subtitle)
                                                        .font(.dyslexic(.caption))
                                                }
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 10)
                                                .background(merchant.isAffiliate ? Color.black : AppColors.mainBlue)
                                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }

                            if !recommendation.isAdvisory {
                                feedbackRow(for: recommendation)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if shouldCollapseUnresolved {
                        otherBrandsCard
                    }

                    // Last, after every result. Inline, so it scrolls away with the
                    // content instead of staying on screen for the whole visit.
                    if !recommendations.isEmpty {
                        AdNativeCard(adUnitID: AdsManager.AdUnit.native, screen: "Results")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(16)
                .filterFitReadableWidth(960)
            }
        }
        .trackScreen("Results")
        .navigationTitle("Results")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: "\(vehicle.id)|\(category.rawValue)") {
            recommendations = model.filterRecommendations(for: vehicle, category: category)
            model.recordLookup(
                vehicle: vehicle,
                category: category,
                resultCount: recommendations.count
            )
        }
        .sheet(item: $reportingRecommendation) { recommendation in
            ReportIssueSheet(recommendation: recommendation, vehicle: vehicle, category: category)
        }
    }

    // MARK: Resolved vs unresolved

    /// Guidance cards such as "which engine?" — always rendered in full, at the
    /// top, and never counted as a brand for coverage purposes.
    private var advisoryRecommendations: [FilterRecommendation] {
        recommendations.filter(\.isAdvisory)
    }

    /// Brands the catalog produced an actual part number for.
    private var resolvedRecommendations: [FilterRecommendation] {
        recommendations.filter { !$0.isAdvisory && $0.filterModel != nil }
    }

    /// Brands with no number — the app can only hand these off to the brand's
    /// own finder. Several oil brands (AMSOIL, Pennzoil, STP) carry no catalog
    /// data at all, so they land here on every single lookup.
    private var unresolvedRecommendations: [FilterRecommendation] {
        recommendations.filter { !$0.isAdvisory && $0.filterModel == nil }
    }

    /// The "this is an EV, it has no oil filter" result: a single card with no
    /// part number and no merchants. It is an answer, not a miss, so it must
    /// stay a full card and must not be counted as failed coverage.
    private var isNotApplicableResult: Bool {
        recommendations.count == 1
            && !recommendations[0].isAdvisory
            && recommendations[0].filterModel == nil
            && recommendations[0].merchants.isEmpty
    }

    /// Collapse only when folding actually removes clutter — a lone miss reads
    /// better as a normal card than as a one-row section.
    private var shouldCollapseUnresolved: Bool {
        !isNotApplicableResult && unresolvedRecommendations.count > 1
    }

    private var displayedRecommendations: [FilterRecommendation] {
        shouldCollapseUnresolved ? advisoryRecommendations + resolvedRecommendations : recommendations
    }

    /// An honest one-line answer to "did this actually find my filter?", shown
    /// in place of a generic tagline so the user knows what they are scrolling
    /// through before they scroll it.
    private var coverageSummary: String {
        guard !isNotApplicableResult, !recommendations.isEmpty else { return "" }
        let found = resolvedRecommendations.count
        let total = found + unresolvedRecommendations.count
        guard total > 0 else { return "" }
        if found == 0 {
            return String.localized(
                "results.coverage.none",
                defaultValue: "No confirmed part numbers for this vehicle yet — use the official finders below."
            )
        }
        return String(
            format: String.localized(
                "results.coverage",
                defaultValue: "%1$d of %2$d brands have a confirmed part number."
            ),
            found, total
        )
    }

    /// The brand's own lookup page — the only useful thing left to offer when
    /// the catalog has no number for it.
    private func finderOffer(for recommendation: FilterRecommendation) -> MerchantOffer? {
        recommendation.merchants.first { $0.id.contains("finder") }
            ?? recommendation.merchants.first { !$0.isAffiliate }
            ?? recommendation.merchants.first
    }

    /// Every unresolved brand folded into one compact card. Oil lookups always
    /// offer 11 brands but only a handful ever carry a number, so rendering each
    /// miss as a full-size card buried the real answers under dead ends.
    private var otherBrandsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Other brands")
                .font(.dyslexic(.headline).bold())
                .foregroundStyle(.black)

            Text("No confirmed number for this vehicle yet — check the brand's official finder.")
                .font(.dyslexic(.caption))
                .foregroundStyle(.black.opacity(0.7))

            ForEach(unresolvedRecommendations) { recommendation in
                if let finder = finderOffer(for: recommendation) {
                    Button {
                        openURL(finder.url)
                    } label: {
                        otherBrandRow(brand: recommendation.brand, detail: finder.merchant)
                    }
                    .buttonStyle(.plain)
                } else {
                    otherBrandRow(brand: recommendation.brand, detail: nil)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func otherBrandRow(brand: String, detail: String?) -> some View {
        HStack(spacing: 8) {
            Text(brand)
                .font(.dyslexic(.subheadline).weight(.semibold))
                .foregroundStyle(.black)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.dyslexic(.caption2))
                    .foregroundStyle(AppColors.mainBlue)
                Image(systemName: "arrow.up.right")
                    .font(.dyslexic(.caption2).bold())
                    .accessibilityHidden(true)
                    .foregroundStyle(AppColors.mainBlue)
            }
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func feedbackRow(for recommendation: FilterRecommendation) -> some View {
        HStack(spacing: 16) {
            Button {
                model.confirmFitment(
                    brand: recommendation.brand,
                    partNumber: recommendation.filterModel,
                    vehicle: vehicle,
                    category: category
                )
                confirmedRecommendationIDs.insert(recommendation.id)
            } label: {
                Label(
                    confirmedRecommendationIDs.contains(recommendation.id) ? "Thanks!" : "This Fit",
                    systemImage: confirmedRecommendationIDs.contains(recommendation.id) ? "checkmark.seal.fill" : "checkmark.seal"
                )
            }
            .disabled(confirmedRecommendationIDs.contains(recommendation.id))

            Button {
                reportingRecommendation = recommendation
            } label: {
                Label("Report Issue", systemImage: "flag")
            }
        }
        .font(.dyslexic(.caption).weight(.semibold))
        .buttonStyle(.plain)
        .foregroundStyle(AppColors.mainBlue)
        .padding(.top, 2)
    }

    /// The single affiliate offer to surface as the primary buy CTA (Amazon
    /// first), so the result leads straight into a monetized purchase path.
    private func primaryBuyOffer(for recommendation: FilterRecommendation) -> MerchantOffer? {
        recommendation.merchants.first { $0.isAffiliate }
    }

    /// Every other source (remaining retailers and the cross-reference link),
    /// shown as secondary chips after the primary buy button.
    private func secondaryOffers(for recommendation: FilterRecommendation) -> [MerchantOffer] {
        guard let primary = primaryBuyOffer(for: recommendation) else {
            return recommendation.merchants
        }
        return recommendation.merchants.filter { $0.id != primary.id }
    }

    private func buyButtonTitle(for recommendation: FilterRecommendation) -> String {
        if let model = recommendation.filterModel {
            return category == .wiperBlades ? "Shop \(model) blades" : "Buy \(model)"
        }
        return category == .wiperBlades ? "Shop wiper blades" : "Shop \(recommendation.brand)"
    }

    private var partLabel: String {
        category.measurementLabel
    }

    private var partNoun: String {
        switch category {
        case .wiperBlades: return "wiper blades"
        case .tires: return "tire size"
        default: return "filter"
        }
    }

    @ViewBuilder
    private func confidenceBadge(_ confidence: FitConfidence) -> some View {
        let tint: Color = {
            switch confidence {
            case .exact: return AppColors.resultsGreen
            case .likely: return AppColors.mainBlue
            case .verify: return .orange
            }
        }()
        Label(confidence.label, systemImage: confidence.systemImage)
            .font(.dyslexic(.caption2).weight(.bold))
            // Derived from the fill. White measured 2.2:1 on the orange
            // "verify" badge and 3.4:1 on the green "exact" one.
            .foregroundStyle(AppColors.foreground(on: tint))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint)
            .clipShape(Capsule())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(category.title)
                .font(.dyslexic(.title).bold())
                .foregroundStyle(.white)

            Text(vehicle.displayName)
                .font(.dyslexic(.headline))
                .foregroundStyle(.white)

            Text(vehicle.detailLine)
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.white)

            if !coverageSummary.isEmpty {
                Text(coverageSummary)
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.white)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var disclaimerCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                // System yellow is about 1.5:1 on this white card. This dark amber is about 3.8:1.
                .foregroundStyle(Color(red: 0.72, green: 0.45, blue: 0.0))
                .accessibilityHidden(true)
                .font(.dyslexic(.headline))
            Text("Automatic wizard selections are estimates from web lookup signals. Always confirm exact fitment with the official manufacturer/merchant before purchase or installation.")
                .font(.dyslexic(.caption))
                .foregroundStyle(.black.opacity(0.85))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
