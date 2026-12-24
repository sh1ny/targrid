# Proposal

## Why

An inspect window need not be near the pointer. The player can save a picture of it without giving Targrid a global shortcut or a view of the desktop. Map already receives stable files. M15's intake, full-picture reader, matching and offline reports are on main. This is change 5, part 2: switch the application once, before deleting the retired machinery in parts 3 and 4. No release between these parts. The owner judges scans in play and the 300 ms save-to-answer p95 at milestone close.

## What Changes

- **BREAKING** Replace click and scan-key capture with automatic reading of new screenshots in the watched folder. No switch, registration, global listener, capture, targeted wait or fallback. A configured folder now feeds Scanner even if Live scan used to be off.
- Check every arrival in order without holding a burst of encoded images. A late older file cannot replace the answer. Keep Map, found in raid, history and correction authority.
- Use the existing Screenshots status. Explain misses in Scan evidence and show one set of times per screenshot in Diagnostics. Write only strict v4 records for new scans.
- Require both private comparisons before activation and before merge. Leave the old coordinator test-only and the capture DLL packaged but unused.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `screenshot-intake`: Pace stable reads without losing arrivals or changing Map selection.
- `screenshot-scan-input`: Use held reports, a shared clock and epoch in the app.
- `scan-pipeline`: Replace capture activation, passes, trigger replacement and waits with one screenshot reader and bounded logging.
- `scan-decisions`: Apply each eligible answer once, by saved time.
- `latest-accepted-scan`: Exclude late or fenced answers from return history.
- `scan-correction`: Order offers with evidence and identify them without claiming they are latest.
- `scan-latency-report`: Reject extra v4 fields. Keep historical figures separate.
- `scan-frame-recording`: Keep the no-recording guarantee for screenshots.
- `scanner-evidence`: Show one phase and explain the latest screenshot, not a capture attempt.
- `scanner-workspace`: Give Recent items the whole inspector.
- `settings-page`: Remove the section and key reservation, without replacement.
- `settings-diagnostics`: Show saved-time stages, reader evidence and log errors.
- `workspace-shell`: Use five status actions and remove the inspector note.
- `interface-theme`: Keep the remaining sentence-case headings.
- `player-facing-text`: Label screenshot refusals and retire pass labels.
- `legacy-import`: Ignore obsolete values without changing current local inputs or the import dialog.
- `vision-runtime`: Load only on demand, regardless of old settings.
- `vision-worker`: Start one worker on demand, not from a saved switch.
- `inspection-recognition`: Run the existing job on owned screenshot images.

## Impact

Changes the path from the directory watcher through AppServices, vision, selection and Settings to the two workspaces and the local latency tool. Old preferences are ignored and disappear on a normal settings write. No database migration, new dependency, native interface, distribution change or recording deletion. One ADR records the switch. See design.md for the retirement inventory and test-map.md for the gates.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: One input, in one cutover

- **Choice:** Use the player's screenshots only. Retire activation and the controls together. Preserve every arrival and the approved screens.
- **Rejected:** Running both paths risks two decisions. A preference or transitional capture fallback leaves global input active. Removing all native and replay support now exceeds this part's boundary.
- **Reversal cost:** high (restoring global input, player consent and old settings requires a new decision).
- **Important:** yes, changes what the application reads, how players scan and which shortcuts they can assign.
- **Chosen by:** user

## Release Notes

Open one item's inspect window in Tarkov and take a screenshot. Targrid checks new pictures in the screenshot folder you choose under Settings, Game files.

### Changed

- Scanner reads the whole screenshot. If it can't name an item, Scan evidence explains what to try next. Diagnostics counts time from when the file was saved.

### Removed

- Live scan, mouse scanning and the scan key are gone. The old switch no longer controls scanning.
