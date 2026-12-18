# Dr. Unslopovich's diagnosis

Verdict: Not ready: the selected vehicle is marked by color alone, and the first-run picker turns a failed vehicle load into a dead end.
Stack: SwiftUI on iOS 26 APIs (`.glass` buttons, `tabBarMinimizeBehavior`), iPhone and iPad. Xcode synchronized folders.
Reviewed: First-run path (Onboarding, empty Lookup, Vehicle picker, Parts, Results) and the returning Lookup screen with a saved vehicle. Code only: nothing compiled, no simulator, no device. Commit 7ec0b2c.
Score: 16/24 Outpatient  Task path 3 · Truth 3 · Native fit ~3 · States and input ~2 · Access ~2 · Specificity 3
Performance: Not profiled. Static leads, suspected only: LookupTabView.swift:285 and :316 call model functions from view bodies (`featuredDeals()`, `servicePlan(for:)`). VehiclePickerView.swift:165-177 recomputes model groupings through computed properties on every body pass. ResultsView.swift:223-225 runs `filterRecommendations` inside `.task` on the main actor.

## Critical

- GarageView.swift:52-56 The selected vehicle is marked only by its tile color (blue against gray). The row has no checkmark, no label, and no selected trait; `isSelected` appears nowhere in the app. VoiceOver users, and anyone who can't tell those colors apart, can't see which vehicle Lookup is using. -> Add a visible "Selected" label or checkmark to the active row, and `.accessibilityAddTraits(.isSelected)`.
- VehiclePickerView.swift:35 and :92-100; AppModel.swift:1630-1634 When the NHTSA make list fails, the Make picker stays empty and disabled. The only message is caption-size gray text under the form, with no next step. There is no offline list to fall back on (AppModel.swift:1625-1634). The retry runs only when the screen reappears or the year changes (AppModel.swift:1585-1590). VIN decoding also calls NHTSA (VINDecodeView.swift:211), so "Use a VIN instead" depends on the same service. -> Show the error as body text with a visible "Try again" button that calls `loadLiveMakes()`. Move the messages at AppModel.swift:1633, :1644, :1679 and :1686 into `String.localized` keys in all twelve tables, and say what to do ("Check your connection, then try again").

## Noticeable

- ResultsView.swift:84, :106 and :107 Saving a part is a double-tap on the brand or the part number. Nothing on screen says so, and the card has no save control: the feedback row (:401-429) holds only "This Fit" and "Report Issue". The VoiceOver route is a custom action on the part number alone. -> Add a visible "Save part" button to the feedback row, and keep the double-tap as a shortcut.
- CategoryPickerView.swift:22-26 and LookupTabView.swift:79-84 "Save to Garage" and "Save" never change after a tap, and nothing is announced. Results does announce its save (ResultsView.swift:435). -> When the vehicle is already in the garage, show "Saved" with a checkmark and disable the button. Announce the save.
- RightToRepairEasterEggView.swift:80, :61 and :183-225 The list is titled "Latest Reported Profits" and lists Q1 2026 figures. The pump price is dated June 20, 2026. Today is 2026-12-18, so Q2 and Q3 2026 results would normally be out. Few users reach the screen: it opens after seven taps on the Settings version row (SettingsView.swift:361-367). -> Update the snapshot and its dates, or retitle the section with the period it covers.

## Ask first

- RootView.swift:40-64 Six top-level tabs. The guide says two to five (ios.md, Structure). On iPhone, iOS keeps four tabs and moves the rest under More (platform behavior, not checked on a device), so Recents and Settings would sit under More. -> Move Model Data under Garage or Service to make five. This changes navigation, so it needs your call.
- LookupTabView.swift:41-49 and :222-231 Two routes to the part scanner on Lookup: the toolbar icon and the "Scan a filter or part" row. -> Keep one. Either choice removes a control people may use.

## Minor

- DesignSystem.swift:27-50, and LookupTabView.swift:57, :115, :144, :187, :263, :290, :322; GarageView.swift:52; ResultsView.swift:520; RecentsView.swift:188 A colored icon tile sits at the start of almost every row: ten call sites of `IconTile`. OnboardingView.swift:64 and RightToRepairEasterEggView.swift:49 build the same tile by hand. Settings uses this idiom too, but here the color means something only on the category tiles. -> Keep tiles where the color names a category (the category grid and the results header). Use plain inline icons on the other rows.
- DesignSystem.swift:75; LookupTabView.swift:23 and :60 Uppercase section headers. `SectionLabel` uppercases its text, and its one use is "Tools". "CURRENT VEHICLE" is typed in capitals. -> Use sentence case.
- LookupTabView.swift:241 and :253 Tool rows borrow category colors: indigo for "Decode a VIN" (tires, DesignSystem.swift:20) and orange for "Cross-reference a part" (oil, DesignSystem.swift:14). -> Give the tool rows one neutral tint.
- ReportIssueSheet.swift:63, ResultsView.swift:413 and LookupTabView.swift:82 Labels that don't say what happens: "Submit", "This Fit", "Save". -> "Send report", "Confirm fit", "Save vehicle", with the keys updated in all twelve tables.
- OnboardingView.swift:20 and :54; LookupTabView.swift:189 "in seconds" appears three times. Nothing in the repo measures a lookup. -> Say what the screen does, for example "Find the filters that fit your vehicle."
- LookupTabView.swift:98 and :114-125 The category tiles sit inside the vehicle card and bring their own background, so a card holds a grid of cards. -> Drop the tile background, or move the grid out of the card.
- PartScannerView.swift:52-57 The decorative glyph has no `accessibilityHidden(true)`, so VoiceOver reads it before "Point. Scan. Verify." -> Add it.
- LookupTabView.swift:208-213 and :234-243 On an empty Lookup, "Use a VIN instead" and "Decode a VIN" both open VINDecodeView. -> Keep one.

## Worth keeping

- Results are honest about confidence. "Exact" comes only from validated fitment (AppModel.swift:338-343), and the coverage line counts what is confirmed ("N of M brands have a confirmed part number", ResultsView.swift:283-301).
- The empty result says what is missing and gives a next step: "Look up by VIN" (ResultsView.swift:382-398).
- Category rows say what the number is: "Part number" or a measurement (CategoryPickerView.swift:49-54). The list is called Parts, not Filters (:29-30).
- Text scales through the dyslexia helper, which returns system text styles when that setting is off (DyslexicFont.swift:47-53). Part numbers use a monospaced system style (:28-32). The icon glyph scales with a capped `@ScaledMetric` (DesignSystem.swift:31-40).
- The Garage empty state was built for large text, and the comment says why (GarageView.swift:13-17).
- Remove uses the destructive role. Removing a vehicle keeps its service profile (AppModel.swift:1786-1792; profiles are keyed by vehicle id, Models.swift:296), so re-adding it restores the profile.
- Banner rules hold. There is no banner on the picker steps (VehiclePickerView, CategoryPickerView), and the empty variants are labelled (LookupTabView.swift:36-37).
- Copy: no "Oops", "Welcome back" or "unlock" lines in the English table or the Swift sources. The English table has no "free" (case-insensitive search). The one Swift hit is a Starlink offer (ReferralsAndAccessoriesView.swift:12).

## Not checked

- Performance: not profiled. The leads are in the Performance line above.
- Nothing was compiled, and there was no simulator or device. Layout, VoiceOver order, Dark Mode and offline behavior were not run.
- Largest text, highest priority:
  - OnboardingView.swift:41-106 has no scroll view. Check that "Get Started" stays on screen on the smallest iPhone at the largest size.
  - ResultsView.swift:382-398 uses the actions slot of `ContentUnavailableView`. GarageView.swift:13-17 says that slot squeezed its button into a tall, unlabelled pill, so the same may happen here.
  - LookupTabView.swift:117-121 allows two lines at 0.85 scale, so "Engine air filter" or "Transmission filter" may truncate.
  - OnboardingView.swift:64-69 puts a text-style glyph in a fixed 44 pt frame, so it may clip.
  - ResultsView.swift:98-101 shrinks the part number to 0.7 and keeps it on one line.
- Pressed states on the `.plain` tiles and rows (LookupTabView.swift:128, :232, :244, :256, :309) are not verified.
- Target size: "This Fit" and "Report Issue" are caption-size plain buttons (ResultsView.swift:402-429). Not checked against 44 pt.
- Colors: `AppColors` values were not checked for contrast, beyond the comments in the code.
- Arabic layout: not checked. CLAUDE.md asks for a device check.
- Localization: the twelve tables were not checked for these strings. The literal errors are English-only (see the Critical item on the picker).
- Not reviewed: DealsView, RecentsView, SettingsView (beyond the easter egg trigger), VehicleProfileView, MaintenanceView (beyond line 150), VINDecodeView, CrossReferenceView, VehicleEditorView, ReferralsAndAccessoriesView, ModelDataTabView, AppearanceView, SearchEditorView.
- Promo copy in `categoryLookupSources` (DealsAndPreferences.swift:360-377) includes "guaranteed lowest price" and a promo code. The function has no call site, so users don't see the copy. Check the merchant's terms before reusing it.

## Detector triage (30 hits)

- `fixed-text-size` x5: all are SF Symbol glyphs, not text. DesignSystem.swift:44 is scaled. GarageView.swift:21, ModelDataTabView.swift:208 and OnboardingView.swift:44 are hidden from VoiceOver. PartScannerView.swift:53 is covered by the Minor item on that file. None are findings. The rule fires on symbol sizes.
- `buzzword-copy` x21: CrossReferenceCatalog.swift:188 is a match-keyword list. The 20 EngineCatalog.swift lines are manufacturer engine names shown in the Engine picker, such as "Supercharged V8" and "EcoDiesel V6". None are findings.
- `status-dot` x1: MaintenanceView.swift:150 is a status dot with a text label beside it (:172-174). Not a finding.
- `icon-tile` x2: OnboardingView.swift:64 and RightToRepairEasterEggView.swift:49. Covered by the Minor icon-tile item.
- `vague-button` x1: ReportIssueSheet.swift:63. Covered by the Minor labels item.
- Missed by the detector: the color-only selection and the dead-end picker (Critical), the uppercase headers and the card inside a card (Minor), and the hidden save gesture (Noticeable).
