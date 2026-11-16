import SwiftUI

/// The spacing and corner-radius scale.
///
/// An audit of the 60 view files found no shared scale: **10 distinct corner
/// radii** (8, 10, 11, 12, 14, 16, 18, 20, 22, 24), **6 card paddings** (10,
/// 12, 16, 18, 20, 22) and **16 stack spacings**, including one-offs at 1, 3,
/// 5, 9 and 13pt that read as drift rather than intent.
///
/// These tokens are the scale to standardise on. Existing views are
/// deliberately **not** migrated: choosing 16 over 18pt for a card that is
/// already shipping is a visual judgement, and nothing here can render a screen
/// to check it. New and touched code should use these; a wholesale migration
/// wants someone looking at the result.
enum Layout {

    /// Corner radii, named for what they wrap rather than their value, so a
    /// chip and a card cannot drift apart by one point.
    enum Radius {
        /// Inline chips: a promo code, a tag.
        static let chip: CGFloat = 8
        /// Icon badges inside a row.
        static let badge: CGFloat = 10
        /// Buttons and inline controls.
        static let control: CGFloat = 12
        /// Content cards in a list.
        static let card: CGFloat = 16
        /// Full-width panels and sheets.
        static let panel: CGFloat = 22
    }

    /// Spacing, on a 4pt grid with a 2pt step for tight label stacks.
    enum Space {
        /// Between a label and its own value.
        static let tight: CGFloat = 2
        /// Within a single control.
        static let snug: CGFloat = 4
        /// Between an icon and its text.
        static let inline: CGFloat = 8
        /// Between rows in a card.
        static let row: CGFloat = 12
        /// Between cards.
        static let section: CGFloat = 16
        /// Card interior padding.
        static let cardPadding: CGFloat = 16
    }
}

/// A button style that gives tactile feedback by slightly scaling and dimming
/// while pressed. Used across the home screen action buttons and link rows.
struct PressableButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ServicePlanSnapshot {
    /// Color used for the urgency badge/accent shared by the home service card
    /// and the Service maintenance dashboard, keyed off `urgencyLabel`.
    var urgencyColor: Color {
        switch urgencyLabel {
        case "Due now": return AppColors.warningOrange
        case "Due soon": return AppColors.amber
        default: return AppColors.successGreen
        }
    }

    /// The same status as `urgencyColor`, in shades that read as text on white.
    var urgencyTextColor: Color {
        switch urgencyLabel {
        case "Due now": return AppColors.warningText
        case "Due soon": return AppColors.amberText
        default: return AppColors.successText
        }
    }
}

extension View {
    /// Wraps content in the translucent, rounded "glass" panel used on the
    /// home screen's blue gradient background.
    func glassPanel(cornerRadius: CGFloat = 20, fill: Color = AppColors.cardWhite) -> some View {
        self
            .background(fill)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.16), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 12, x: 0, y: 6)
    }
}

/// An icon in a tinted, rounded badge — the one treatment used wherever a part
/// category identifies a row or card, so a category's colour means the same
/// thing on the category list, in results and in Deals.
///
/// The badge carries the colour and the icon carries the shape, which is what
/// keeps the categories distinguishable without relying on colour alone.
struct CategoryIconBadge: View {
    let systemImage: String
    let tint: Color
    var size: CGFloat = 38

    var body: some View {
        Image(systemName: systemImage)
            .font(.dyslexic(.headline))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.12))
            // A fixed scale value, not a fraction of `size`. Deriving it gave
            // 9.88pt at 38 and 11.44pt at 44 — fractional radii matching
            // nothing else in the app, where the inline code this replaced used
            // a flat 10 and 12.
            .clipShape(RoundedRectangle(cornerRadius: Layout.Radius.badge, style: .continuous))
            .accessibilityHidden(true)
    }
}

extension CategoryIconBadge {
    /// The badge for a part category, taking both its icon and its tint from
    /// the category itself.
    init(_ category: FilterCategory, size: CGFloat = 38) {
        self.init(
            systemImage: category.systemImage,
            tint: AppColors.categoryTint(category),
            size: size
        )
    }
}
