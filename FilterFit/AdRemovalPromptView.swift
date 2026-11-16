import SwiftUI

/// Shown once, after the user turns off tracking. The ads still running are not
/// personalised, so this offers a one-time purchase that removes them. "Not Now"
/// is always available, and the app works the same either way.
struct AdRemovalPromptView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isBuying = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Label("Ads are limited for you", systemImage: "eye.slash")
                    .font(.dyslexic(.title2).weight(.bold))

                Text("You turned off tracking, so the ads you see aren't personalised. You can remove ads with a single purchase.")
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
