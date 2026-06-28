import SwiftUI

struct ResultsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    let vehicle: VehicleSpec
    let category: FilterCategory
    @State private var recommendations: [FilterRecommendation] = []

    var body: some View {
        ZStack {
            AppColors.resultsGreen.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    header
                    disclaimerCard

                    ForEach(recommendations) { recommendation in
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
                                confidenceBadge(recommendation.confidence)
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
                            } else {
                                Label("Confirm the exact \(partNoun) using a source below.", systemImage: "arrow.down.circle")
                                    .font(.dyslexic(.subheadline).weight(.semibold))
                                    .foregroundStyle(AppColors.mainBlue)
                            }

                            Text(recommendation.note)
                                .font(.dyslexic(.caption))
                                .foregroundStyle(.black.opacity(0.7))

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(recommendation.merchants) { merchant in
                                        Button {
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
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .padding(16)
            }
        }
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
    }

    private var partLabel: String {
        category == .wiperBlades ? "Blade Size" : "Filter Model"
    }

    private var partNoun: String {
        category == .wiperBlades ? "wiper blades" : "filter"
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
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint)
            .clipShape(Capsule())
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text(category.title)
                .font(.dyslexic(.title).bold())
                .foregroundStyle(.white)

            Text(vehicle.displayName)
                .font(.dyslexic(.headline))
                .foregroundStyle(.white.opacity(0.92))

            Text(vehicle.detailLine)
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.white.opacity(0.82))

            Text("Vehicle-specific brands and filter models (when known), then buy links.")
                .font(.dyslexic(.caption))
                .foregroundStyle(.white.opacity(0.8))
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var disclaimerCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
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
