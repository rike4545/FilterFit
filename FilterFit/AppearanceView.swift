import SwiftUI

struct AppearanceView: View {
    @AppStorage(AppColorPreference.primaryKey) private var primaryHex = AppColorPreference.defaultPrimaryHex
    @AppStorage(AppColorPreference.accentKey) private var accentHex = AppColorPreference.defaultAccentHex
    @AppStorage(AppColorPreference.highlightKey) private var highlightHex = AppColorPreference.defaultHighlightHex
    @AppStorage(AppColorPreference.backgroundKey) private var backgroundHex = AppColorPreference.defaultBackgroundHex
    @AppStorage(AppColorPreference.cardKey) private var cardHex = AppColorPreference.defaultCardHex

    /// Text on the preview card has to come from the card colour the user
    /// picked, not from the app's semantic tokens. Those are tuned for the real
    /// card surface, which adapts; this one is whatever hex is in the picker —
    /// `#FFFFFF` by default and in every preset — so in Dark mode `textPrimary`
    /// would put near-white type on a white card.
    ///
    /// Reads the observed `cardHex` rather than `AppColorPreference.card`, so
    /// the preview repaints as the picker moves.
    private var onPreviewCard: Color {
        AppColors.foreground(on: AppColorPreference.color(from: cardHex))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    previewCard
                    presetSection
                    colorSection
                    resetButton
                }
                .padding(16)
            }
            .background(AppColors.pageBackground.ignoresSafeArea())
            .navigationTitle("Appearance")
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "paintpalette.fill")
                    .font(.dyslexic(.title3).weight(.semibold))
                    .foregroundStyle(AppColors.foreground(on: AppColors.teal))
                    .frame(width: 44, height: 44)
                    .background(AppColors.teal)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 5) {
                    Text("FilterFit")
                        .font(.dyslexic(.title2).bold())
                        .foregroundStyle(onPreviewCard)

                    Text("Your interface colors update across tabs, buttons, panels, and highlights.")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(onPreviewCard.opacity(0.75))
                }
            }

            HStack(spacing: 10) {
                previewPill("Primary", color: AppColors.mainBlue)
                previewPill("Accent", color: AppColors.teal)
                previewPill("Highlight", color: AppColors.amber)
            }

            Button {
            } label: {
                Label("Preview Action", systemImage: "sparkles")
                    .font(.dyslexic(.headline))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(AppColors.foreground(on: AppColors.teal))
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.teal)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppColorPreference.card)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(AppColors.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: AppColors.shadow.opacity(0.5), radius: 11, x: 0, y: 5)
    }

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Interface Colors")
                .font(.dyslexic(.headline))
                .foregroundStyle(AppColors.textPrimary)

            VStack(spacing: 0) {
                colorRow("Primary", systemImage: "rectangle.fill", hex: $primaryHex)
                Divider().padding(.leading, 52)
                colorRow("Accent", systemImage: "circle.fill", hex: $accentHex)
                Divider().padding(.leading, 52)
                colorRow("Highlight", systemImage: "star.fill", hex: $highlightHex)
                Divider().padding(.leading, 52)
                colorRow("Background", systemImage: "square.grid.2x2.fill", hex: $backgroundHex)
                Divider().padding(.leading, 52)
                colorRow("Cards", systemImage: "rectangle.stack.fill", hex: $cardHex)
            }
            .background(AppColorPreference.card)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(AppColors.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var presetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Presets")
                .font(.dyslexic(.headline))
                .foregroundStyle(AppColors.textPrimary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 10)], spacing: 10) {
                ForEach(AppThemePreset.allCases) { preset in
                    Button {
                        preset.apply()
                        primaryHex = preset.colors.primary
                        accentHex = preset.colors.accent
                        highlightHex = preset.colors.highlight
                        backgroundHex = preset.colors.background
                        cardHex = preset.colors.card
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(preset.title)
                                .font(.dyslexic(.subheadline).weight(.semibold))
                                .foregroundStyle(AppColors.textPrimary)

                            HStack(spacing: 5) {
                                swatch(preset.colors.primary)
                                swatch(preset.colors.accent)
                                swatch(preset.colors.highlight)
                                swatch(preset.colors.background)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppColors.cardSoft)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppColors.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(preset.title) color preset")
                    .accessibilityHint("Applies this color preset to the app interface.")
                }
            }
        }
    }

    private var resetButton: some View {
        Button(role: .destructive) {
            AppColorPreference.reset()
            primaryHex = AppColorPreference.defaultPrimaryHex
            accentHex = AppColorPreference.defaultAccentHex
            highlightHex = AppColorPreference.defaultHighlightHex
            backgroundHex = AppColorPreference.defaultBackgroundHex
            cardHex = AppColorPreference.defaultCardHex
        } label: {
            Label("Reset Colors", systemImage: "arrow.counterclockwise")
                .font(.dyslexic(.subheadline).weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .buttonStyle(.bordered)
        .tint(AppColors.warningOrange)
        .accessibilityHint("Restores the default FilterFit interface colors.")
    }

    private func colorRow(_ title: String, systemImage: String, hex: Binding<String>) -> some View {
        ColorPicker(
            selection: colorBinding(for: hex),
            supportsOpacity: false
        ) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.dyslexic(.subheadline).weight(.semibold))
                    .foregroundStyle(colorBinding(for: hex).wrappedValue)
                    .frame(width: 34, height: 34)
                    .background(colorBinding(for: hex).wrappedValue.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.dyslexic(.subheadline).weight(.semibold))
                        .foregroundStyle(onPreviewCard)

                    Text(hex.wrappedValue)
                        .font(.dyslexic(.caption).monospacedDigit())
                        .foregroundStyle(onPreviewCard.opacity(0.75))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .accessibilityLabel("\(title) color, \(hex.wrappedValue)")
    }

    private func previewPill(_ title: String, color: Color) -> some View {
        Text(title)
            .font(.dyslexic(.caption).weight(.semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }

    private func swatch(_ hex: String) -> some View {
        Circle()
            .fill(AppColorPreference.color(from: hex))
            .frame(width: 18, height: 18)
            .overlay(Circle().strokeBorder(AppColors.border, lineWidth: 1))
            .accessibilityHidden(true)
    }

    private func colorBinding(for hex: Binding<String>) -> Binding<Color> {
        Binding {
            AppColorPreference.color(from: hex.wrappedValue)
        } set: { newColor in
            hex.wrappedValue = AppColorPreference.hexString(from: newColor)
        }
    }
}

#Preview {
    AppearanceView()
}
