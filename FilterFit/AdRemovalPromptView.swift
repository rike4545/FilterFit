import SwiftUI

/// Offers the one-time Remove Ads purchase. Shown once after someone declines
/// ad consent (tracking turned off, or consent refused in Google's form), then
/// as a support reminder at most every 30 days. "Not Now" is always available,
/// and the app works the same either way.
struct AdRemovalPromptView: View {
    let prompt: AdSupportPolicy.Prompt

    @Environment(\.dismiss) private var dismiss
    @State private var isBuying = false

    private var title: LocalizedStringKey {
        switch prompt {
        case .declinedConsent: "Ads are limited for you"
        case .monthlyReminder: "Enjoying FilterFit?"
        }
    }

    private var symbol: String {
        prompt == .declinedConsent ? "eye.slash" : "heart"
    }

    private var message: LocalizedStringKey {
        switch prompt {
        case .declinedConsent:
            "You chose not to share data for ads, so the ads you see aren't personalised. You can remove ads with a single purchase."
        case .monthlyReminder:
            "FilterFit is built by an independent developer. Supporting development pays for updates and new filter data. A single purchase removes every ad."
        }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Label(title, systemImage: symbol)
                    .font(.dyslexic(.title2).weight(.bold))

                Text(message)
                    .font(.dyslexic(.body))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let product = AdRemovalStore.shared.product {
                    Button {
                        isBuying = true
                        Task {
                            let removed = await AdRemovalStore.shared.purchase()
                            isBuying = false
                            if removed { dismiss() }
                        }
                    } label: {
                        Text("Remove Ads · \(product.displayPrice)")
                            .font(.dyslexic(.headline))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.mainBlue)
                    .disabled(isBuying)
                }

                Button {
                    Task {
                        await AdRemovalStore.shared.restore()
                        if AdRemovalStore.shared.isAdFree { dismiss() }
                    }
                } label: {
                    Text("Restore Purchases")
                        .font(.dyslexic(.subheadline))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Spacer(minLength: 0)
            }
            .padding(24)
            .onAppear { AppEvents.removeAdsPromptShown() }
            .navigationTitle("Ads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Not Now") { dismiss() }
                }
            }
        }
    }
}
