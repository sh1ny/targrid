# Proposal

## Why

M15 change 5 part 4 finishes ADR 0073. Scanner already reads saved screenshots, but Setup still ships a DLL that can install a global hook and copy window pixels.

## What Changes

- Delete the disconnected Windows input and capture library, targets, Dart bindings, frame transport and their tests. Keep the warm worker on owned images.
- Retire the targeted recording replay and the targeted/fallback qualification runner. Keep both full-screenshot comparisons, recognition fixtures and mixed timing logs. Count v1 as unsupported, keep v2 proxies, v3 verdicts and v4 screenshot results.
- Check the sources and Release bundle offline. Reject either obsolete file, even without its partner. Explain clean upgrades without changing Setup.
- No new UI, strings in the app, recognition rules, trader standing, workspace changes or changes to what Scanner does.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `scan-triggers`: exclude global input from the product instead of specifying a dormant hook.
- `inspection-capture`: exclude window acquisition and the native capture interface.
- `vision-worker`: accept only owned images and keep independent timestamps.
- `release-bundle-integrity`: reject the old library and its hash file.
- `continuous-integration`: retire capture qualification and replay skips, retaining the hosted-only safety rule.

## Impact

Windows build, package inventory, offline tests, qualification instructions, architecture index and the Purpose of inspection-recognition. No dependency, data migration, updater or installer change. The old developer commands and ABI disappear.

## Decision Making

DECISION_MAKING: important
- **Source:** openspec/specwright.yaml

### S1: Finish removal without changing Scanner

- **Choice:** Delete the remaining native and Dart path together. Keep the screenshot reader and its fixtures.
- **Rejected:** Leaving an unused but callable hook in every download defeats the final audit.
- **Reversal cost:** medium
- **Important:** yes, changes the installed files.
- **Chosen by:** user

## Release Notes

Targrid now ships without the old screen capture library. Scanner still reads the screenshots you save.

### Removed

- A new install no longer includes blackgrid_capture.dll or blackgrid_capture.dll.sha256. Updating over an older version leaves both files unused. To remove them, uninstall Targrid and reinstall it. For the ZIP, extract into a fresh folder and discard the old program folder. Your progress and settings stay in place.
