import SwiftUI

/// Uses the system's adaptive tab/sidebar presentation where available.
///
/// iPhone Duo's inner display has regular width and height size classes. The
/// sidebar-adaptable tab style gives that larger canvas a richer navigation
/// presentation while allowing the system to collapse navigation on compact
/// displays. The iOS 17 fallback preserves the existing tab bar.
struct FilterFitAdaptiveTabStyle: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.tabViewStyle(.sidebarAdaptable)
        } else {
            content
        }
    }
}
