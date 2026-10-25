# iPhone Duo readiness

FilterFit uses SwiftUI's adaptive system navigation and should be tested on both the outer and inner displays. This change opts the app into SwiftUI's sidebar-adaptable tab presentation on iOS 18 and later while preserving the existing tab layout on iOS 17.

## Layout requirements

- Build with the latest available iOS SDK (iOS 27.1 SDK for the full edge-to-edge experience described by Apple).
- Use horizontal and vertical size classes and the available scene/view size to choose layouts. Do not infer layout from device model, screen dimensions, or interface orientation.
- Keep important foreground controls inside safe areas. Treat leading, trailing, top, and bottom safe-area insets independently; they can be asymmetric on the inner display and in Split View.
- Let decorative backgrounds extend edge-to-edge where appropriate, but do not place interactive content under system controls.
- Avoid hard-coded screen widths and assumptions that an iPhone is always compact. The inner display has regular width and height size classes; Split View can make the app narrower again.
- Prefer standard SwiftUI navigation, tab bars, sheets, popovers, and toolbars so the system can adapt them across poses.
- Preserve navigation state and selected tab when the device is opened, closed, rotated, or resized.

## Device Hub verification checklist

Test with Xcode 27.1 / Device Hub on iPhone Duo:

- [ ] Closed / outer display, portrait.
- [ ] Open / inner display, portrait and landscape poses.
- [ ] Folded and rotated poses supported by Device Hub.
- [ ] Split View with FilterFit on both the leading and trailing side.
- [ ] Dynamic Type, larger controls, high contrast, and dyslexia-friendly text.
- [ ] Lookup, vehicle selection, part results, scanner, garage, service, recents, and settings.
- [ ] Sheets, full-screen onboarding, camera/scanning flows, ads, and keyboard presentation.
- [ ] Confirm no clipped content, obscured controls, horizontal overflow, or state reset during resizing.

## Scope and limitation

The adaptive tab style is the first navigation-level opt-in. Device Hub visual testing is still required to certify every screen and third-party SDK for every pose. Build using the latest SDK to receive the full system layout behavior; an older SDK cannot enable all iOS 27.1 edge-to-edge improvements.
