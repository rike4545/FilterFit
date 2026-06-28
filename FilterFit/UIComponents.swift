import SwiftUI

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
