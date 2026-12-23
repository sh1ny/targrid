# Proposal

## Why

M15 change 5, step 3a, removes the extra capture used for recording and proves that cleanup cannot recycle screenshots while the offline Scanner reads them. This prepares the final no-capture audit. The owner judges screenshot scans in play at milestone close, after the input changes in 3b. No release until 3c merges.

## What Changes

- **BREAKING** Remove Record scan frames, its notes, pixel copies, extra capture and writer. Leave existing files alone. Keep Live scan, mouse and scan key working.
- Take offline arrivals and folder changes from one ordered stream. Measure pending encoded bytes with a blocked reader. Do not start this reader in the app.
- Let vision time owned images without opening the capture DLL. Preserve live clock units and frame ownership.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `scan-frame-recording`: retire recording and protect existing sessions.
- `scan-pipeline`: eliminate recording work and keep timing log v3 readable.
- `local-data-durability`: remove recordings from active profile storage.
- `settings-page`: remove only the recording row and status.
- `scanner-evidence`: retire the recording control and stop message.
- `scanner-workspace`: remove the note between the answer and Why.
- `workspace-shell`: keep the answer first without the note.
- `settings-diagnostics`: retain other actionable errors without recorder errors.
- `screenshot-scan-input`: retain only current events and measure pending bytes.
- `vision-worker`: time owned images without capture services.

## Impact

The change affects the Dart coordinator, composition root, Settings, Scanner, offline adapter, vision service and their tests. No package, native target, installer, database or saved preference changes. Keep offline readers of old files. See design.md for the removal list and test-map.md for proof.

Estimate including deletions: 9 tasks in 3 groups, 0 new and 10 changed capabilities. Allow 95 KB handwritten code, 140 KB tests, 0 generated and 105 KB planning. Total 340 KB, about 98,000 pre-ship review tokens. Stop and report at 50% growth or a plan-size limit.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Prepare without switching

- **Choice:** Merge preparation, switch and cleanup separately in that order. Remove recording in 3a. Only mouse and key may trigger the live Scanner here.
- **Rejected:** One large cutover exceeds review limits. Running both inputs risks duplicate decisions.
- **Reversal cost:** medium
- **Important:** yes, affects players and binds the later switch.
- **Chosen by:** user

## Release Notes

The Scanner no longer saves copies of the frames it reads.

### Removed

- Record scan frames is gone. Recordings you already made stay in the scan-frames folder inside Targrid's data folder. You can delete that folder.
