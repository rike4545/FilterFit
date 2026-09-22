import SwiftUI

struct TireResultsView: View {
    @Environment(\.openURL) private var openURL
    let vehicle: VehicleSpec

    var body: some View {
        ZStack {
            AppColors.resultsGreen.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    header
                    ntbCard
                    fitmentCard
                }
                .padding(16)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Tires")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Tires", systemImage: "tire")
                .font(.dyslexic(.title).bold())
                .foregroundStyle(.white)

            Text(vehicle.displayName)
                .font(.dyslexic(.headline))
                .foregroundStyle(.white.opacity(0.94))

            Text(vehicle.detailLine)
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.white.opacity(0.82))

            Text("Use your vehicle details to continue into a tire retailer's fitment flow.")
                .font(.dyslexic(.caption))
                .foregroundStyle(.white.opacity(0.82))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var ntbCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "tire")
                    .font(.dyslexic(.title2))
                    .foregroundStyle(AppColors.mainBlue)
                    .frame(width: 44, height: 44)
                    .background(AppColors.mainBlue.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Shop Brand-Name Tires at NTB")
                        .font(.dyslexic(.title3).bold())
                        .foregroundStyle(.black)

                    Text("Sponsored • Affiliate link")
                        .font(.dyslexic(.caption).weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            Text("NTB advertises brand-name tires at its “Guaranteed Lowest Prices.” Pricing, availability, fitment, and guarantee terms are provided by NTB and should be confirmed on its site.")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.black.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)

            Button {
                openURL(ExternalLinks.ntbTiresAffiliate)
            } label: {
                HStack {
                    Label("Learn More at NTB", systemImage: "arrow.up.right")
                        .font(.dyslexic(.headline))
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.dyslexic(.subheadline).weight(.semibold))
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .tint(AppColors.mainBlue)
            .accessibilityHint("Opens the NTB tire offer in your browser")

            Text("FilterFit may earn a commission from qualifying purchases made through this link.")
                .font(.dyslexic(.caption2))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var fitmentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Confirm Your Tire Size", systemImage: "checkmark.shield")
                .font(.dyslexic(.headline))
                .foregroundStyle(.black)

            Text("A single year/make/model can use more than one tire size. Before ordering, compare the retailer's result with:")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.black.opacity(0.78))

            Label("The tire-size label on the driver's door jamb", systemImage: "car.side")
            Label("The size printed on the current tire sidewall", systemImage: "tire")
            Label("Your exact trim and wheel package", systemImage: "circle.grid.2x2")
        }
        .font(.dyslexic(.subheadline))
        .foregroundStyle(.black.opacity(0.82))
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
