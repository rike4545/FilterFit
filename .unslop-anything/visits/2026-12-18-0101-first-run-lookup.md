# Dr. Unslopovich's treatment, after

Verdict: Light case, treated. The two Critical and three Noticeable findings in scope are fixed in code. The two Ask first items and the eight Minor items are unchanged. Not compiled, not run on a device, no screenshots, so the fresh-look review was not run.
Stack: SwiftUI on iOS 26 APIs, iPhone and iPad. Xcode synchronized folders.
Reviewed: The first-run path and the returning Lookup screen, the same scope as the before record. Code only. Before: visit 2026-12-18-0038-first-run-lookup.md, at commit 6f0baf4.
Score: ~18/24 Outpatient (estimate, was 16/24)  Task path 3 · Truth 3 · Native fit ~3 · States and input ~3 · Access ~3 · Specificity 3
Performance: Not profiled. No change was made for speed. The retry calls the existing load functions.

Case: light. Task path 3, Truth 3, few tells left. The palette, type scale, layout and visuals are kept. No direction was written, since the case is not heavy.

## Changes, by screen

### Garage (Critical C1)
- GarageView.swift:61-69. The selected vehicle row shows a checkmark (`checkmark.circle.fill`, hidden from VoiceOver) and carries the selected trait. Selection no longer rests on the tile color alone.
- Swipe actions and the context menu are unchanged.

### Vehicle picker (Critical C2)
- VehiclePickerView.swift:96-107. A failed load shows its message as body text, up from caption, and offers "Try again". The button appears only when a retry has something to re-run, and it is disabled while a load is running.
- VehiclePickerView.swift:142-154. `retryLiveLookup()` reruns the makes load when the list is empty, or the models load for the chosen make and year.
- AppModel.swift:1633, :1645, :1681, :1688. The four messages are `String.localized` keys, and each one says what to do next. The logic is unchanged.

### Results (Noticeable N1)
- ResultsView.swift:422-434. "Save part" appears on resolved parts only, the cards that `addToShelf` can save. It reads "Saved" and is disabled once the part is on the shelf. The double-tap on the brand and the part number, and the VoiceOver action at :107, are unchanged.
- ResultsView.swift:416-440. The three feedback buttons get a 44 pt minimum height and a full-height hit area. Target size was not checked before.

### Parts list (Noticeable N2)
- CategoryPickerView.swift:9-11 and :27-37. "Save to Garage" reads "Saved" with a checkmark and is disabled once the vehicle is in the garage. The save is announced.

### Lookup (Noticeable N2)
- LookupTabView.swift:54-56 and :84-95. The current-vehicle "Save" reads "Saved" with a filled bookmark and is disabled once saved. The save is announced.

### Easter egg (Noticeable N3)
- RightToRepairEasterEggView.swift:80. "Latest Reported Profits" is now "Q1 2026 Reported Profits", which matches the Q1 2026 rows it shows (:183-225). No figures were changed. The repo holds no newer verified figures.

## Localization
- Four keys added to all twelve tables: 48 insertions, no other line changed. The keys are "Q1 2026 Reported Profits", "vehicle_picker.error.makes", "vehicle_picker.error.models" and "vehicle_picker.no_models".
- Already in all twelve: "Save", "Saved", "Save part", "Save to Garage" and "Try again".
- Format keys use `%@` then `%lld` in every table.
- hi, ar, fr, pt-BR, de and ko are machine-drafted, so the new entries need native review. The German entries use the formal "Sie" to match the table.
- "Latest Reported Profits" is no longer used. Its entries stay in the tables.

## Verification run
- Twelve tables: each one parses, has 641 entries, contains the four new keys, and keeps the format specifiers in English order. Checked with a Node script in this session; the script is not committed.
- Detector: `node .claude/skills/unslop-anything/scripts/detect.js FilterFit --json --platform mobile` exits 2 with 30 findings, the same as before.
- Diff: 19 files, seven Swift and twelve string tables.

## Detector
- 30 hits before, 30 after, with the same counts by rule and file. No new hits. The triage in the before record still holds.

## Not checked
- Not compiled. This session has no Swift toolchain. Look first at these in Xcode: `.accessibilityAddTraits(cond ? .isSelected : [])` (GarageView.swift:69), the `String(format:)` calls (AppModel.swift), and the `Label` ternaries, which use the same form as the existing "This Fit" label.
- No simulator, device or screenshots. Not run: layout, VoiceOver order, Dynamic Type at the largest size, Dark Mode, Arabic layout.
- Largest text: the three-button feedback row may wrap at accessibility sizes.
- Fresh-look review: not run. There are no screenshots, and no sub-agent was started.
- Not profiled.
- Known, not fixed: changing the year does not clear the last picker error (VehiclePickerView.swift:23-27). With no make chosen, the message can stay on screen with no retry button, so it may read as stale.
- Ask first items A1 (six tabs) and A2 (two scanner routes): unchanged, waiting for the user.
- The eight Minor items: unchanged.
- The easter egg's other strings are English literals, not table keys. This was already true before this change.
