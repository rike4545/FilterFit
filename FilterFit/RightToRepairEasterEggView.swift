import SwiftUI

struct RightToRepairEasterEggView: View {
    @Environment(\.openURL) private var openURL

    private let companies = GasProfitSnapshot.majorCompanies

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    introSection
                    pumpPriceSection
                    profitSection
                    repairSection
                    sourceSection
                }
                .padding(18)
            }
            .background(AppColors.pageBackground.ignoresSafeArea())
            .navigationTitle("Right to Repair")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var introSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Owner mode unlocked", systemImage: "wrench.and.screwdriver.fill")
                .font(.dyslexic(.title3).bold())
                .foregroundStyle(AppColors.textPrimary)

            Text("A quiet reminder that people should be able to maintain the vehicles they already paid for, especially when every gallon is carrying somebody else's margin.")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.cardSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var pumpPriceSection: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "fuelpump.fill")
                .font(.dyslexic(.title2).weight(.semibold))
                .foregroundStyle(AppColors.warningOrange)
                .frame(width: 44, height: 44)
                .background(AppColors.warningOrange.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text("$3.951 / gal")
                    .font(.dyslexic(.title2).bold())
                    .foregroundStyle(AppColors.textPrimary)

                Text("AAA U.S. regular average, June 20, 2026")
                    .font(.dyslexic(.caption))
                    .foregroundStyle(AppColors.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.warmSurface)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppColors.warningOrange.opacity(0.22), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var profitSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Q1 2026 Reported Profits")
                .font(.dyslexic(.headline))
                .foregroundStyle(AppColors.textPrimary)

            ForEach(companies) { company in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(company.name)
                            .font(.dyslexic(.subheadline).weight(.semibold))
                            .foregroundStyle(AppColors.textPrimary)

                        Text(company.period)
                            .font(.dyslexic(.caption))
                            .foregroundStyle(AppColors.textSecondary)
                    }

                    Spacer(minLength: 12)

                    Text(company.profit)
                        .font(.dyslexic(.subheadline).bold())
                        .foregroundStyle(AppColors.resultsGreen)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                if company.id != companies.last?.id {
                    Divider()
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.cardSoft)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var repairSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Keep repair access open", systemImage: "lock.open.fill")
                .font(.dyslexic(.headline))
                .foregroundStyle(AppColors.textPrimary)

            Text("Right to repair is the plain idea that owners and independent shops should have fair access to parts, diagnostics, service information, and tools. FilterFit is built around that same instinct: make maintenance less gated, less mysterious, and easier to do on your terms.")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColors.blueSurface)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(AppColors.mainBlue.opacity(0.16), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var sourceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Sources")
                .font(.dyslexic(.headline))
                .foregroundStyle(AppColors.textPrimary)

            sourceButton("AAA gas average", url: GasProfitSnapshot.aaaURL)

            ForEach(companies) { company in
                sourceButton(company.sourceTitle, url: company.sourceURL)
            }
        }
        .padding(.top, 2)
    }

    private func sourceButton(_ title: String, url: URL) -> some View {
        Button {
            openURL(url)
        } label: {
            HStack {
                Text(title)
                    .font(.dyslexic(.caption).weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 8)

                Image(systemName: "arrow.up.right.square")
            }
            .foregroundStyle(AppColors.tealText)
            .padding(.vertical, 8)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .tint(AppColors.teal)
    }
}

private enum GasProfitSnapshot {
    static let aaaURL = URL(string: "https://gasprices.aaa.com/")!

    static let majorCompanies = [
        GasCompanyProfit(
            name: "Saudi Aramco",
            profit: "$32.0B",
            period: "Q1 2026 net income",
            sourceTitle: "Aramco Q1 2026 report",
            sourceURL: URL(string: "https://www.aramco.com/-/media/publications/corporate-reports/reports-and-presentations/2026/q1/saudi-aramco-q1-2026-interim-report-english.pdf")!
        ),
        GasCompanyProfit(
            name: "Shell",
            profit: "$5.7B",
            period: "Q1 2026 shareholder income",
            sourceTitle: "Shell Q1 2026 results",
            sourceURL: URL(string: "https://www.shell.com/investors/results-and-reporting/quarterly-results.html")!
        ),
        GasCompanyProfit(
            name: "TotalEnergies",
            profit: "$5.9B",
            period: "Q1 2026 IFRS net income",
            sourceTitle: "TotalEnergies Q1 2026 results",
            sourceURL: URL(string: "https://totalenergies.com/system/files/documents/totalenergies_1q26-results-press-release_2026.pdf")!
        ),
        GasCompanyProfit(
            name: "ExxonMobil",
            profit: "$4.2B",
            period: "Q1 2026 earnings",
            sourceTitle: "ExxonMobil Q1 2026 results",
            sourceURL: URL(string: "https://investor.exxonmobil.com/earnings")!
        ),
        GasCompanyProfit(
            name: "BP",
            profit: "$4.2B",
            period: "Q1 2026 net income",
            sourceTitle: "BP Q1 2026 SEC filing",
            sourceURL: URL(string: "https://www.sec.gov/Archives/edgar/data/313807/000031380726000010/a31032026bp6kq1.htm")!
        ),
        GasCompanyProfit(
            name: "Chevron",
            profit: "$2.2B",
            period: "Q1 2026 earnings",
            sourceTitle: "Chevron Q1 2026 results",
            sourceURL: URL(string: "https://www.chevron.com/newsroom/2026/q2/chevron-reports-first-quarter-2026-results")!
        )
    ]
}

private struct GasCompanyProfit: Identifiable {
    let id = UUID()
    let name: String
    let profit: String
    let period: String
    let sourceTitle: String
    let sourceURL: URL
}
