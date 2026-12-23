import SwiftUI

struct ResultsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    let vehicle: VehicleSpec
    let category: FilterCategory
    @State private var recommendations: [FilterRecommendation] = []
    @State private var reportingRecommendation: FilterRecommendation?
    @State private var confirmedRecommendationIDs: Set<String> = []
    @State private var hasLoaded = false
    @State private var isNamingLabel = false
    @State private var customLabelText = ""

    var body: some View {
        ScrollView {
            // An oil lookup now renders a card per brand line — thirteen or
            // more, each with its own horizontal merchant scroller. Lazy
            // stacks build them as they approach the viewport instead of all
            // at once.
            LazyVStack(spacing: 14) {
                header
                disclaimerCard

                if category == .oilFilter {
                    FilterModelPreviewCard()
                }

                // Tires have no part number to look up, so the rotation and
                // replacement rules are the most useful thing on this screen.
                if category == .tires {
                    TireGuidanceCard()
                }

                if !hasLoaded {
                    ProgressView("Finding parts that fit…")
                        .font(.dyslexic(.subheadline))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                } else if recommendations.isEmpty && category != .tires {
                    emptyState
                }

                ForEach(displayedRecommendations) { recommendation in
                    VStack(alignment: .leading, spacing: 12) {
                        if recommendation.id == bestMatchID {
                            Label("Best match", systemImage: "star.fill")
                                .font(.dyslexic(.caption).weight(.bold))
                                .foregroundStyle(AppColors.foreground(on: AppColors.resultsGreen))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(AppColors.resultsGreen, in: Capsule())
                        }

                        if isOnShelf(recommendation) {
                            Label("Saved", systemImage: "bookmark.fill")
                                .font(.dyslexic(.caption).weight(.bold))
                                .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(AppColors.mainBlue, in: Capsule())
                        }

                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                if recommendation.isAdvisory {
                                    Label(recommendation.brand, systemImage: "info.circle.fill")
                                        .font(.dyslexic(.title3).bold())
                                        .foregroundStyle(AppColors.mainBlue)
                                } else {
                                    Text(recommendation.brand)
                                        .font(.dyslexic(.title3).bold())
                                        .foregroundStyle(.primary)
                                }
                                if let maker = FilterBrandInfo.manufacturer(for: recommendation.brand) {
                                    Text("Made by \(maker)")
                                        .font(.dyslexic(.caption2))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if !recommendation.isAdvisory {
                                confidenceBadge(recommendation.confidence)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) { addToShelf(recommendation) }

                        if let oem = recommendation.oemReference {
                            Text("OEM ref: \(oem)")
                                .font(.dyslexic(.caption2).weight(.semibold))
                                .foregroundStyle(.secondary)
                        }

                        if let filterModel = recommendation.filterModel {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(partLabel)
                                    .font(.dyslexic(.caption).weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(filterModel)
                                    .font(.partNumber(.title, weight: .bold))
                                    .foregroundStyle(.primary)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(1)
                                    .textSelection(.enabled)
                            }
                            .accessibilityElement(children: .combine)
                            .contentShape(Rectangle())
                            .onTapGesture(count: 2) { addToShelf(recommendation) }
                            .accessibilityAction(named: "Save part") { addToShelf(recommendation) }
                        } else if !recommendation.isAdvisory {
                            Label("Confirm the exact \(partNoun) using a source below.", systemImage: "arrow.down.circle")
                                .font(.dyslexic(.subheadline).weight(.semibold))
                                .foregroundStyle(AppColors.mainBlue)
                        }

                        Text(recommendation.note)
                            .font(.dyslexic(recommendation.isAdvisory ? .subheadline : .caption))
                            .foregroundStyle(recommendation.isAdvisory ? HierarchicalShapeStyle.primary : HierarchicalShapeStyle.secondary)
                            .textSelection(.enabled)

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
                                            .opacity(0.85)
                                    }
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.dyslexic(.caption).bold())
                                        .accessibilityHidden(true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.glassProminent)
                            .controlSize(.large)
                            .tint(AppColors.mainBlue)
                            .padding(.top, 2)
                        }

                        let otherOffers = secondaryOffers(for: recommendation)
                        if !otherOffers.isEmpty {
                            Text(recommendation.isAdvisory ? "Official finders" : "More retailers & cross-references")
                                .font(.dyslexic(.caption2).weight(.semibold))
                                .foregroundStyle(.secondary)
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
                                            .foregroundStyle(merchant.isAffiliate ? Color(.systemBackground) : AppColors.foreground(on: AppColors.mainBlue))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 10)
                                            .background(merchant.isAffiliate ? Color(.label) : AppColors.mainBlue)
                                            .clipShape(RoundedRectangle(cornerRadius: Layout.Radius.control, style: .continuous))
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
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .ffCard()
                    .overlay {
                        // Guidance cards carry a blue outline so the
                        // question they ask is seen before the brands.
                        if recommendation.isAdvisory {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(AppColors.mainBlue, lineWidth: 1.5)
                        }
                    }
                }

                if shouldCollapseUnresolved {
                    otherBrandsCard
                }
            }
            .padding(16)
            .filterFitReadableWidth(960)
        }
        .background(Color(.systemGroupedBackground))
        .pinnedBanner(screen: "Results")
        .trackScreen("Results")
        .navigationTitle("Results")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                SearchLabelMenu(
                    current: currentSearch?.label,
                    onPick: { setLabel($0) },
                    onCustom: {
                        customLabelText = currentSearch?.label?.customName ?? ""
                        isNamingLabel = true
                    }
                )
                .disabled(currentSearch == nil)
            }
        }
        .task(id: "\(vehicle.id)|\(category.rawValue)") {
            recommendations = model.filterRecommendations(for: vehicle, category: category)
            hasLoaded = true
            model.recordLookup(
                vehicle: vehicle,
                category: category,
                resultCount: recommendations.count
            )
        }
        .sheet(item: $reportingRecommendation) { recommendation in
            ReportIssueSheet(recommendation: recommendation, vehicle: vehicle, category: category)
        }
        .customLabelPrompt(isPresented: $isNamingLabel, name: $customLabelText) { label in
            setLabel(label)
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
    /// the catalog has no number for it. A retailer is never used here; see
    /// `BrandPageOffer`.
    private func finderOffer(for recommendation: FilterRecommendation) -> MerchantOffer? {
        BrandPageOffer.pick(from: recommendation.merchants, brand: recommendation.brand)
    }

    /// Every unresolved brand folded into one compact card. Oil lookups always
    /// offer 11 brands but only a handful ever carry a number, so rendering each
    /// miss as a full-size card buried the real answers under dead ends.
    private var otherBrandsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Other brands")
                .font(.dyslexic(.headline).bold())
                .foregroundStyle(.primary)

            ForEach(Array(otherBrandRows.enumerated()), id: \.offset) { _, row in
                if let finder = row.finder {
                    Button {
                        AppEvents.offerTapped(source: "results_other_brands", merchant: finder.merchant)
                        openURL(finder.url)
                    } label: {
                        otherBrandRow(brand: row.brands, detail: finder.merchant)
                    }
                    .buttonStyle(PressableButtonStyle())
                } else {
                    otherBrandRow(brand: row.brands, detail: nil)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ffCard()
    }

    /// The unresolved brands, one row per finder page. Purolator's four tiers all
    /// open the same Purolator finder, so they share one row rather than repeat it.
    private var otherBrandRows: [(brands: String, finder: MerchantOffer?)] {
        var groups: [(brands: [String], finder: MerchantOffer?)] = []
        for recommendation in unresolvedRecommendations {
            let finder = finderOffer(for: recommendation)
            if let finder, let index = groups.firstIndex(where: { $0.finder?.url == finder.url }) {
                groups[index].brands.append(recommendation.brand)
            } else {
                groups.append((brands: [recommendation.brand], finder: finder))
            }
        }
        return groups.map { (brands: $0.brands.joined(separator: " / "), finder: $0.finder) }
    }

    private func otherBrandRow(brand: String, detail: String?) -> some View {
        HStack(spacing: 8) {
            Text(brand)
                .font(.dyslexic(.subheadline).weight(.semibold))
                .foregroundStyle(.primary)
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

    /// The first card with a confirmed number that isn't a "verify" guess. The
    /// list is already ranked, so this is the one to buy if they buy one.
    /// Only for part-numbered categories: wiper lengths and tire sizes are
    /// the same on every brand's card, so ranking one brand above the rest
    /// would be a pick with nothing behind it.
    private var bestMatchID: String? {
        guard category.isPartNumbered, resolvedRecommendations.count > 1 else { return nil }
        return resolvedRecommendations.first { $0.confidence != .verify }?.id
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No matches yet", systemImage: "magnifyingglass")
        } description: {
            Text("FilterFit has no part numbers for this vehicle and part yet. Try a VIN lookup, or check the brand's own finder.")
        } actions: {
            NavigationLink {
                VINDecodeView()
            } label: {
                Label("Look up by VIN", systemImage: "barcode")
            }
            .buttonStyle(.glassProminent)
            .tint(AppColors.mainBlue)
        }
        .frame(maxWidth: .infinity)
        .ffCard()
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
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .disabled(confirmedRecommendationIDs.contains(recommendation.id))

            // Shown only for a resolved part, the same cards addToShelf can save.
            if recommendation.filterModel != nil {
                Button {
                    addToShelf(recommendation)
                } label: {
                    Label(
                        isOnShelf(recommendation) ? "Saved" : "Save part",
                        systemImage: isOnShelf(recommendation) ? "bookmark.fill" : "bookmark"
                    )
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .disabled(isOnShelf(recommendation))
            }

            Button {
                reportingRecommendation = recommendation
            } label: {
                Label("Report Issue", systemImage: "flag")
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
        .font(.dyslexic(.caption).weight(.semibold))
        .buttonStyle(.plain)
        .foregroundStyle(AppColors.mainBlue)
        .padding(.top, 2)
    }

    /// Double-tapping a resolved result puts it on the Saved Parts Shelf, once.
    /// Guidance cards and results without a confirmed number cannot be saved.
    private func addToShelf(_ recommendation: FilterRecommendation) {
        guard model.saveToShelf(recommendation, category: category, vehicle: vehicle) else { return }
        AccessibilityNotification.Announcement(String(localized: "Saved")).post()
    }

    private func isOnShelf(_ recommendation: FilterRecommendation) -> Bool {
        model.isOnShelf(recommendation, category: category, vehicle: vehicle)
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

    /// Built as plain Swift strings, so each one is looked up in the in-app
    /// language tables by key. Literal `Text` keys would not be translated here.
    private func buyButtonTitle(for recommendation: FilterRecommendation) -> String {
        if let model = recommendation.filterModel {
            if category == .wiperBlades {
                return String(format: String.localized("results.shop_blades_model", defaultValue: "Shop %@ blades"), model)
            }
            return String(format: String.localized("results.buy_model", defaultValue: "Buy %@"), model)
        }
        if category == .wiperBlades {
            return String.localized("results.shop_wiper_blades", defaultValue: "Shop wiper blades")
        }
        return String(format: String.localized("results.shop_brand", defaultValue: "Shop %@"), recommendation.brand)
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

    // MARK: Label

    /// The saved or recent search this screen shows. Opening the screen records
    /// it, so it exists by the time the label menu is used.
    private var currentSearch: LookupRecord? {
        SearchHistory.search(for: vehicle, category: category, in: model.recentLookups)
    }

    private func setLabel(_ label: SearchLabel?) {
        guard let search = currentSearch else { return }
        model.setLabel(label, for: search)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                IconTile(systemImage: category.systemImage, tint: category.tint, size: 52)

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.title)
                        .font(.dyslexic(.title).bold())
                        .foregroundStyle(.primary)

                    Text(vehicle.displayName)
                        .font(.dyslexic(.headline))
                        .foregroundStyle(.secondary)
                }
            }

            Text(vehicle.detailLine)
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.secondary)

            if let label = currentSearch?.label {
                SearchLabelChip(label: label)
            }

            if !coverageSummary.isEmpty {
                Label(coverageSummary, systemImage: resolvedRecommendations.isEmpty ? "magnifyingglass" : "checkmark.circle.fill")
                    .font(.dyslexic(.caption).weight(.semibold))
                    .foregroundStyle(resolvedRecommendations.isEmpty ? AppColors.mainBlue : AppColors.resultsGreen)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var disclaimerCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                // System orange adapts to the card in both themes; yellow was
                // about 1.5:1 on a light card.
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
                .font(.dyslexic(.headline))
            Text("These matches are estimates. Confirm the exact fit with the manufacturer or seller before you buy or install.")
                .font(.dyslexic(.caption))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ffCard(padding: 12, cornerRadius: 16)
    }
}
