import SwiftUI

/// A one-time welcome shown on first launch. Highlights what FilterFit does so a
/// new user understands the value before landing on the (initially empty) home
/// screen. Dismissal is driven by the caller via the `onFinish` closure, which
/// flips the persisted "seen" flag.
struct OnboardingView: View {
    var onFinish: () -> Void

    private struct Highlight: Identifiable {
        let id = UUID()
        let icon: String
        let title: LocalizedStringKey
        let detail: LocalizedStringKey
    }

    private let highlights: [Highlight] = [
        Highlight(icon: "magnifyingglass",
                  title: "Exact filter matches",
                  detail: "Oil, engine air, cabin air, and wiper fitments in seconds."),
        Highlight(icon: "car.fill",
                  title: "Your garage, decoded",
                  detail: "Save vehicles or scan a VIN to auto-fill the details."),
        Highlight(icon: "wrench.and.screwdriver.fill",
                  title: "Stay on schedule",
                  detail: "Track oil-change intervals and get reminders before you're due."),
        Highlight(icon: "tag.fill",
                  title: "Deals & savings",
                  detail: "Curated parts deals and accessory offers in one place.")
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppColors.mainBlue, AppColors.mainBlueSoft],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(spacing: 10) {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                        .accessibilityHidden(true)

                    Text("Welcome to FilterFit")
                        .font(.dyslexic(.largeTitle).bold())
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text("Find exact filter matches in seconds")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.white.opacity(0.92))
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                VStack(spacing: 16) {
                    ForEach(highlights) { item in
                        HStack(spacing: 14) {
                            Image(systemName: item.icon)
                                .font(.dyslexic(.title3))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(.white.opacity(0.16))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.dyslexic(.headline))
                                    .foregroundStyle(.white)
                                Text(item.detail)
                                    .font(.dyslexic(.subheadline))
                                    .foregroundStyle(.white.opacity(0.92))
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(20)
                .glassPanel(fill: AppColors.panelBlue.opacity(0.45))

                Spacer(minLength: 0)

                Button {
                    onFinish()
                } label: {
                    Text("Get Started")
                        .font(.dyslexic(.headline))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                // panelBlue, not mainBlue: in Dark mode mainBlue on this white button
                // measures about 3.2:1. panelBlue clears 10:1 in both modes.
                .foregroundStyle(AppColors.panelBlue)
            }
            .padding(.horizontal, 24)
            .padding(.top, 48)
            .padding(.bottom, 28)
        }
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
