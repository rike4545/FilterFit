# FilterFit: notes for Claude

## Repo map
- SwiftUI screens live in `FilterFit/*View.swift`, for example `ResultsView.swift`, `RecentsView.swift`, `DealsView.swift`, `SettingsView.swift` and `GarageView.swift`.
- Every outbound link is in `FilterFit/ExternalLinks.swift`. The in-app feedback survey is `ExternalLinks.feedbackSurvey`.
- Search history (Recents): `FilterFit/RecentsView.swift`, with the rules, labels and storage in `FilterFit/SearchHistory.swift` and the editor in `FilterFit/SearchEditorView.swift`. Searches persist on the device. The label chip, label menu and custom-name prompt shared by Recents and Results are in `FilterFit/SearchLabelControls.swift`. A label keeps its search, so a labelled search is saved too.
- Update checker: `FilterFit/UpdateChecker.swift`. It asks the App Store lookup once a day and offers each version once. Settings has a manual check.
- Ads: `FilterFit/GoogleAdsBootstrap.swift` (consent, the tracking prompt and ad setup). There are no in-app purchases.
- VIN decoding: `FilterFit/VINDecodeView.swift` is the screen. `FilterFit/VINChecker.swift` checks a VIN on the device before NHTSA is called (length, I/O/Q, check digit) and reads a VIN out of scanned text. `AppModel.decodeVINOutcome` returns the result. Messages built as Swift `String` values use the dotted `String.localized` keys, because `Text(stringVar)` is not translated.
- Localisation tables: `FilterFit/<language>.lproj/Localizable.strings`.
- Tests: `FilterFitTests/`.
- The app and test folders are Xcode synchronised folders, so a new `.swift` file in them joins the target without editing `project.pbxproj`.

## Localization
- Every user-facing string needs an entry in all twelve `Localizable.strings` files: `en`, `es-GT`, `it`, `ja`, `ru`, `zh-Hans`, `hi`, `ar`, `fr`, `pt-BR`, `de` and `ko`. SwiftUI looks up literal text by the English text itself, so a missing key shows English in every language.
- Format keys must match the key SwiftUI generates: `%@` for a String and `%lld` for an Int, in the same order in every language. Positional keys such as `%1$d` may reorder their arguments.
- Permission text lives in `InfoPlist.strings`, in all twelve languages.
- The `hi`, `ar`, `fr`, `pt-BR`, `de` and `ko` tables are machine-drafted. Each needs native-speaker review before release.
- Arabic (`ar`) is right to left. `RootView` applies `AppLanguage.layoutDirection`, so check Arabic screens on a device. Count strings such as `%d brands` use one form for every count, which Arabic plural rules do not follow. Use a stringsdict table if those reads matter.
- The tables don't cover plain Swift strings (catalog data, and tire and fitment explanations built as String values) or `LabeledContent` values. Those need code changes before they can be localized.

## Finding copy
- Search the Swift files and the `.lproj` tables before saying text does not exist. Search case-insensitively for key words, not only the exact phrase.
- Some copy is not in this repo. The App Store purchase sheet shows the product name and description from App Store Connect, which a session cannot edit. Say so, and list the places you searched.

## Git and PRs
- Work on `claude/stp-filter-results-rc1if6` and open draft PRs into `main`.
- Before opening a PR, merge `origin/main` into the branch, so the PR diff shows only the new change.
- Never force-push. Merge a PR only when the user asks for that merge in the same request.
- After a merge, finish by giving the Mac sync steps: `git switch main`, `git pull --ff-only origin main`, `git log -1 --oneline`.

## Builds
- Cloud sessions have no Swift toolchain, so code is checked by reading it. Say that the code was not compiled.
- The user builds in Xcode (Clean Build Folder, then Build, then the tests) and reports the result.

## Ads
- Banners only: the standard fixed 320x50 banner (`AdBannerView`, `AdSizeBanner`), never adaptive or larger sizes. Pin it to the bottom of each screen above the tab bar with `.pinnedBanner(screen:)`. No native ads. Apply it to a screen's root content inside its NavigationStack, never to the TabView, so pushed selection steps get no banner.
- First-run empty states (no vehicle, no lookups yet) show a banner too, with no delay, labelled with an "(empty)" screen name. No ads inside a selection step such as the vehicle picker.
- No app-open ads. The app-open unit exists in AdMob (`8367140132`), but the code does not use it.
- Each banner passes its screen name, and the `banner_ad_shown` event records it.

## Related repos
- Adopt external repos one at a time. Write a short checklist, finish one step, confirm it, then start the next, so an interruption leaves a known state.

## Working state and handoff

Read `CONTEXT.md` before starting: current focus, locked decisions, verify commands, open questions.

Standing rules:
- Ads: one fixed 320x50 banner only. Do not add native, interstitial, app-open, rewarded or adaptive/large banner ads.
- Never describe the app as free (app copy, README, store text, PR descriptions, code comments).
- Do not request or trigger Codex reviews (e.g. "@codex review") on pull requests.
- Prefer complete, compiling file replacements over fragments; no placeholder or "coming soon" screens.
- Nothing is done until the checks in `CONTEXT.md` pass. Report plainly when UI tests, device-only or network-dependent checks could not run.

## Session handoff
When asked to "wrap up" / "session handoff", or before clearing a long session:
- Update `CONTEXT.md` (focus, decisions, open questions, "Pick up here", date). Keep it short — this repo is public.
- Then reply in chat with a handoff summary: where it started; what shipped (PRs/commits); key files;
  running state (simulators, servers) with how to stop them; verification commands and results;
  deferred items; one-line "pick up here".
