import SwiftUI

// MARK: - Design system
//
// A small set of shared pieces so every screen reads as one app: solid
// colored symbol tiles (the Settings-app idiom), one card surface, and one
// color per filter category. Colors carry meaning, not decoration: a category
// keeps its color on Lookup, Results and Recents, so the eye learns it.

extension FilterCategory {
    /// One solid, system-adaptive color per category.
    var tint: Color {
        switch self {
        case .oilFilter: return .orange
        case .engineAirFilter: return .teal
        case .cabinAirFilter: return .green
        case .fuelFilter: return .red
        case .transmissionFilter: return .purple
        case .wiperBlades: return .cyan
        case .tires: return .indigo
        }
    }
}

/// An SF Symbol on a solid rounded tile, with the glyph color picked for
/// contrast against the fill.
struct IconTile: View {
    let systemImage: String
    let tint: Color
    private let baseSize: CGFloat
    @ScaledMetric private var scale: CGFloat = 1

    init(systemImage: String, tint: Color, size: CGFloat = 40) {
        self.systemImage = systemImage
        self.tint = tint
        self.baseSize = size
    }

    /// Grows with Dynamic Type, capped so a tile never crowds its row.
    private var size: CGFloat { baseSize * min(scale, 1.6) }

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(AppColors.foreground(on: tint))
            .frame(width: size, height: size)
            .background(tint, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}

extension View {
    /// The app's one card surface: grouped secondary background, continuous
    /// corners, comfortable padding. Adapts to light and dark mode.
    func ffCard(padding: CGFloat = 16, cornerRadius: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// A small uppercase label above a group of cards.
struct SectionLabel: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.dyslexic(.footnote).weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .accessibilityAddTraits(.isHeader)
    }
}
