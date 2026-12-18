# First-run and Lookup: follow-up to the two Ask first items

Scope: first-run path and Lookup, as in `2026-12-18-0038-first-run-lookup.md`. This follow-up covers the two Ask first items the owner approved ("Make both changes"). The Minor items are not changed.

## Changes

- **Navigation:** Model Data is no longer a sixth tab. Garage has a Model Data row that opens the same screen, shown with or without saved vehicles. The Model Data screen no longer wraps itself in its own navigation stack, because it is now pushed inside Garage's (`RootView.swift`, `GarageView.swift`, `ModelDataTabView.swift`).
- **Lookup:** the "Scan a filter or part" quick action is removed. The toolbar scanner icon is the one route to the scanner (`LookupTabView.swift`).

## Findings addressed

- `RootView.swift:40-64` six top-level tabs (0038): now five, with Model Data under Garage.
- `LookupTabView.swift:41-49` and `:222-231` two routes to the part scanner (0038): now one, the toolbar icon.

## Still open

- Minor items M1 to M8 from 0038.
- Known gap, not fixed: changing the year does not clear the last vehicle-picker error. With no make chosen, the message can stay on screen without a retry button.
- Two strings are now unused in the twelve tables: "Scan a filter or part" and "Point the camera at the box or label". They are left in place.

## Verification

- Not compiled. This session has no Swift toolchain. The CI build-and-test job is the first compile check.
- Each edited file was read in full: brace structure checked, and no reference to the removed tab remains. A stored "modelData" tab value falls back to Lookup.
- Detector: 30 hits before and after, with no change by rule or file.
- Scores were not re-run: no build, no screenshots, no fresh-look review.

## Not checked

- Build, tests, simulator or device, VoiceOver order on the Garage row, Dynamic Type at the largest size, Dark Mode, Arabic layout, and the banner on the pushed Model Data screen.
