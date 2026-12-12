# CONTEXT

Short working state for the next session (person or AI). Read this first, then `README.md`.
Keep it under ~40 lines. Update it at the end of every working session. This repo is public: keep this file technical — no credentials, business plans or private notes.

## Current focus
- Vehicle filter / maintenance-part lookup app; verify part data against official manufacturer finders.

## Decisions locked
- Banner ads only, fixed 320x50 (PRs #33, #41); no native or app-open ads.
- Never described as free (PR #38).
- Display name, category, version match the App Store (PR #36).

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

## Open questions / deferred
- No open issues. Open PRs are not listed here; check GitHub.

## Pick up here
No pending work; start from the next feature request.

_Last updated: 2026-12-06_
