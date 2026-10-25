import SwiftUI

/// Keeps content readable on the wide inner display without hard-coding a
/// device model or assuming a particular orientation.
struct FilterFitReadableWidth: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let regularWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: horizontalSizeClass == .regular ? regularWidth : .infinity)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    func filterFitReadableWidth(_ regularWidth: CGFloat) -> some View {
        modifier(FilterFitReadableWidth(regularWidth: regularWidth))
    }
}
