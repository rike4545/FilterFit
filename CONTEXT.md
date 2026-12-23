# CONTEXT

Short working state for the next session (person or AI). Read this first, then `README.md`.
Keep it under ~40 lines. Update it at the end of every working session. This repo is public: keep this file technical — no credentials, business plans or private notes.

## Current focus
- Vehicle filter / maintenance-part lookup app; verify part data against official manufacturer finders.
- GUI polish, started with the Lookup screen (draft PR #65): "Due now" is translated, the service card's VoiceOver label is localized, and tappable cards get press feedback. Not compiled in the cloud session. Other screens are not yet reviewed.
- Merged: Saved Parts Shelf (PR #49), Spark trims (PR #50), Impala trims and discount copy (PR #51), Trax wiper blades (PR #52). Trim increments go in draft PRs; merge only when the owner asks.
- Model Data tab merged (PR #56): NHTSA complaints by system, recall flags, complaint totals and VIN assembly plant for the selected model year. CI passed before the merge; a device check in Xcode is still needed.
- Mileage log, km/miles setting and maintenance reminders merged (PR #57). Reminder groups (Work, Personal, custom) merged (PR #59). Other-brand part numbers merged (PR #60).
- PR #64 (draft): first-run and Lookup UI treatment. Vehicle-picker retry, Save part, Saved states and a selected-vehicle checkmark. Not compiled; device check pending.

## Decisions locked
- Banner ads only, fixed 320x50 (PRs #33, #41); no native or app-open ads. Each top-level tab screen shows one, Settings included.
- The first banner request waits at most 4 seconds for the ad SDK and mediation adapters to start. A slower network joins later requests.
- Mediation adapters (Unity, Liftoff, InMobi) are pinned to exact release versions, never a branch. Update them one at a time, on purpose.
- Never described as free (PR #38).
- Display name, category, version match the App Store (PR #36).
- Trim lists are year-scoped. Years before 2015 get a list only from a year-specific entry; otherwise the picker shows Unspecified.
- Every user-facing string is in all 12 `Localizable.strings` tables. Strings built in Swift use dotted `String.localized` keys.
- "Other brands" rows link to the brand's own page only, never a retailer. AutoZone was the default before.
- Wiper cards: a brand with blade numbers on file gets its own card (OEM, ACDelco). Other wiper cards show GM's numbers as the OEM reference.
- Model Data uses public NHTSA records only. Severity weights (death 5, injury 3, crash or fire 2, other 1; each complaint takes its highest tier) and evidence bands (under 25 limited, 25–99 moderate, 100+ broad) are FilterFit's own and labelled so. No per-vehicle reliability score until production counts are sourced.
- Part scanner fallback (`PartNumberExtraction`): a catalogued number beats an unknown one. Viscosity grades, dates, lot codes, units and barcodes are never returned.
- EcoGard's catalogue link is offered only on EcoGard rows, never on another brand's row.
- Odometer values are stored in kilometres. `Distance` and `DistanceUnit` convert to and from miles; the service plan still works in miles. The unit defaults to the device's measurement system.
- Reminders are rebuilt by `AppModel.refreshReminders()` under `reminder.` identifiers. Notification permission is asked only when a reminder is first turned on.
- Settings > Notifications ("Remind for") sends reminders only to one vehicle group: all vehicles by default, or Work, Personal, or a custom label. Each vehicle's group is set in its profile.

## Verify (run before calling anything done)
```bash
# Build (no signing)
xcodebuild -project "FilterFit/FilterFit.xcodeproj" -scheme "FilterFit" \
  -sdk iphonesimulator -destination "generic/platform=iOS Simulator" \
  CODE_SIGNING_ALLOWED=NO build
# Unit tests — pick a simulator id from: xcrun simctl list devices available | grep iPhone
xcodebuild -project "FilterFit/FilterFit.xcodeproj" -scheme "FilterFit" \
  -destination "platform=iOS Simulator,id=<UDID>" \
  CODE_SIGNING_ALLOWED=NO -only-testing:"FilterFitTests" test
```
Expected: `** BUILD SUCCEEDED **` and `** TEST SUCCEEDED **`. UI tests are not part of this check — say so rather than implying they passed. Simulator ads are Google test ads; production serving needs a release-like device build checked with Ad Inspector.

## Trim increments
- One make per increment. Two sources per model-year range, a test that pins the ranges, and the sources in the commit body.
- Done: Chevrolet Trax (2015 on), Chevrolet Sonic (2015–2020; no 2021 lineup), Chevrolet Spark (2015–2022; no 2023 lineup), Chevrolet Impala (2015–2020; no 2021 lineup).
- Next, from year-agnostic lists with no generation split, highest-volume makes first: Chevrolet (Trailblazer), Nissan (Sentra, Quest, Kicks), Honda (Passport), Hyundai (Accent, Palisade, Venue), Kia (Telluride, Seltos), Jeep (Renegade, Liberty), Toyota (C-HR, Venza), Subaru (Impreza), Mazda (CX-30, CX-50).
- Not started: lineups before 2015. 2013–2014 Canada/Mexico lineups are not added (no verified list).

## Open questions / deferred
- Trax base "L" (2015–2020): Wikipedia says it existed before 2021, but the 2015 and 2018 retail lists don't show it. Left out.
- Native review needed: hi, ar, fr, pt-BR, de, ko (machine-drafted), including the newest keys. The mileage and reminder keys also need a check in en, es-GT, it, ja, ru and zh-Hans.
- Device checks not run: double-tap on part numbers (may conflict with text selection), Arabic layout, Settings banner.
- Count strings: singular forms still read as plural ("1 brands", "Delete 1 searches?"). Arabic plural forms need a plural helper.
- English-only text: "mi remaining" on Lookup, catalog data, String-built explanations.
- UI tests (`FilterFitUITests`) are not in CI.
- Retailer preferences in Settings are not saved between launches and do not change the order of offers. Brand favorites have no control that sets them, though Settings says they tune rankings.
- Trax wipers (2015–2022, PR #52): GM numbers come from bulletin 19-NA-274 and parts listings. ACDelco's own pages refused the fetch, so its numbers come from listings. Rear is 9 in on ACDelco listings and 9.6 in on GM sellers. 2023 and 2024–2025 are not covered: GM numbers seen, positions and sizes unverified.
- Model Data sources still needed: production counts (NHTSA Early Warning Reporting is the likely source, not yet checked), EPA fuel data (fueleconomy.gov reset the connection from the build sandbox, so its response shape is unverified), price data for valuation, curated failure modes, and cost-model inputs.

## Pick up here
Build PR #64 in Xcode (Clean Build Folder, then Build, then the tests) and check the vehicle-picker retry, Save part and Saved states on a device. Then build and run the Model Data tab and fix anything it shows. Then take the next make from the trim list above: Chevrolet Trailblazer first.

_Last updated: 2026-12-22_
