# Remove the retired scan coordinator

## Why

M15 change 5, part 3 advances the offline check for removal of global input and window capture. The switch to saved screenshots shipped on main in #292, but tests still drive a second scanner that players cannot start. Part 4 completes the source and bundle audit. The owner judges scans and response time in play at milestone close because this deletion changes no player action or answer.

## What Changes

- Delete the disconnected Dart coordinator, both waits, the trigger stream, the scan key, two-pass reports, old timing writer and their private test doubles. Keep the saved-screenshot pipeline as it is.
- Move the few checks that still cover the image reader or native data layout. Keep the latency tool's treatment of every log version.
- Correct the current architecture and latency descriptions. Leave capture transport, native targets, DLL, packaging and targeted replay for part 4.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `scan-pipeline`: retire the v3 overflow write contract. Only screenshot completions write timings.
- `scan-triggers`: restrict the surviving contract to the dormant native interface. No Dart listener delivers triggers to Scanner.

## Impact

Internal Dart types, offline tests and two qualification callers change. No screen, message, shortcut, setting, data migration, recognition rule, dependency or bundle change. No trader standing or workspace work. See design.md for the cut and test-map.md for every removal and its evidence.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Delete only the disconnected Dart path

- **Choice:** Keep one working Scanner and the existing historical report. Remove the Dart path now, the native path in part 4.
- **Rejected:** A combined removal would mix changes to recognition transport and the shipped bundle with a deletion that needs neither.
- **Reversal cost:** Low before part 4. A revert restores test-only code, not the former app input.
- **Important:** yes, binds the boundary between the two changes.
- **Chosen by:** user

## Release Notes

Targrid still scans new screenshots from the folder you choose in Settings.

### Removed

- Removed unused code for starting item scans with the mouse or a global key. The latency report still handles older logs as before.
