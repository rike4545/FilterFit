# iPhone Duo readiness

FilterFit should feel like one continuous app across iPhone Duo's outer and inner displays. Apple's guidance is to build for resizability and the two core width environments, rather than creating a separate design for every pose.

## Changes in this branch

- Uses SwiftUI's sidebar-adaptable tab presentation on iOS 18 and later, retaining the existing tab style on iOS 17.
- Adds a reusable size-class-aware readable-width modifier, applied to lookup and results content so cards do not stretch across the full inner display.
- Expands the lookup category grid from two columns in compact width to three columns in regular width, and constrains the parts form on regular-width layouts.
- Adds this checklist to guide implementation and Device Hub verification.

## Required implementation principles

- **Build with Xcode 27.1 or later and the current iOS SDK.** Apple says Xcode 27.1 adds iPhone Duo development support. Use Device Hub to inspect all supported poses and orientations.
- **Use size classes and available container size.** Design for compact width on the outer display and regular width on the inner display. Let Split View and other resizing naturally reflow the UI; don't use device-model checks, fixed screen widths, or orientation as layout proxies.
- **Respect safe areas and margins independently.** Leading and trailing insets may differ, particularly in landscape and Split View. Keep interactive foreground content in safe areas, while allowing decorative backgrounds to extend edge-to-edge when appropriate.
- **Use standard adaptive navigation.** SwiftUI TabView, NavigationStack, NavigationSplitView, toolbars, sheets, popovers, and alerts can adapt across poses. Keep navigation state and functionality consistent as the app resizes.
- **Follow vertical control placement.** The system can move toolbars, navigation controls, and tab bars to the side to preserve content height. Keep primary navigation and frequent actions easy to find; avoid custom fixed spacing and text-heavy toolbar items where a symbol and accessibility label will work.
- **Keep content clear of reserved regions.** System components handle many camera and folding-region cases. For custom overlays or bars, test partially folded poses and consider the iOS 27.1 reserved-region APIs where appropriate. Avoid moving controls dramatically between poses.
- **Use the inner display well.** Where it improves FilterFit, consider a two-column layout that pairs a vehicle/part list with its detail or results, collapsing back to a single navigation flow on compact width. Do not add a split view just for decoration; preserve a clear information hierarchy.

## FilterFit Device Hub verification

Run on Xcode 27.1 / Device Hub and record results for each:

- [ ] Closed outer display, portrait and landscape orientations.
- [ ] Inner display fully open, portrait and landscape.
- [ ] All available partially folded / tabletop poses and orientations.
- [ ] Split View with FilterFit on both leading and trailing sides.
- [ ] Lookup, vehicle selection, part categories, part results, cross-reference, scanner and VIN flows.
- [ ] Garage, maintenance, recents, deals, settings and onboarding.
- [ ] Sheets, popovers, alerts, keyboard, camera/scanning and ad presentation.
- [ ] Dynamic Type, larger controls, high contrast, dyslexia-friendly font and right-to-left layout.
- [ ] Check for hinge/camera collisions, obscured controls, clipped text, horizontal overflow, and lost state during resizing.
- [ ] Confirm tab selection, navigation stack, selected vehicle, and in-progress work remain consistent when opening/closing or resizing the app.

## App Store submission

Apple currently accepts iPhone Duo-optimized submissions and provides updated screenshot specifications and App Store Connect previews. Starting April 2027, submitted apps and games must include iPhone Duo screenshots. After implementation and Device Hub validation, create and review the required product-page assets.

## Status and limits

The current branch adds adaptive tab navigation, readable-width constraints on key screens, a size-class-responsive category grid, and this implementation checklist. It does **not** certify the app as fully optimized. The Xcode build, App Resizability analysis, Device Hub testing, a full audit of remaining screens and partially folded poses, and App Store asset work still need to be completed in the development environment. The wide-display changes intentionally preserve a single-column results list for readability; a dedicated list/detail split view remains a follow-up only if usability testing supports it.

## Apple references

- [Prepare and submit your apps for iPhone Duo](https://developer.apple.com/news/?id=kkphp5qo)
- [Designing for iPhone Duo — Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo)
- [Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo)
