# Proposal

## Why

M15 change 5 needs a reliable answer for each saved screenshot before the Scanner can stop using the mouse and scan key. Part 1 proves the result and timing offline. The owner checks accuracy and response time in play in part 2, when the app can actually use this input.

## What Changes

- Record receipt time and the mode and session epoch when an arrival enters the held queue, not when it reaches the front.
- Turn one full-image result into evidence for the Scanner. Distinguish several windows, a covered name, an unreadable image and a genuine name tie. Prepare the approved words without mounting a new view.
- Measure elapsed time from file save through the answer. Read those v4 samples in the existing latency tool alongside historical logs. Use invented images and controlled clocks.
- Leave the running Scanner, settings, log writer and recognition rules alone. No app entry point subscribes the Scanner to screenshots.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `screenshot-scan-input`: admission stamps, offline reports, exact refusal text, reader errors and one save-to-answer timeline.
- `scan-latency-report`: separate v4 screenshot results from v2 proxies and v3 trigger verdicts.

## Impact

The scan input, shared result and vision types, label helpers, fixture driver and latency reader change. No new dependency, native target, storage migration or screenshot listener. Each part needs the owner's merge approval. No release before `remove-obsolete-scan-capture` merges.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Prepare and prove the reports before switching inputs

- **Choice:** First of four PRs after 3a. Keep the current live path and UI intact. Reserve both private comparisons, the ADR, the switch and headless UI comparisons for part 2.
- **Rejected:** A single switch and cleanup would exceed the review limit. A temporary second input would make two decisions possible.
- **Reversal cost:** Low before part 2. Undo dependent changes first afterwards.
- **Important:** yes, binds the rollout and the sole live input.
- **Chosen by:** user, item 208.

### S2: Prepare the approved meanings and measurement, not new recognition

- **Choice:** Preserve exact outcomes and evidence. Use the approved screenshot wording and a separate v4 population in the same report tool. Keep older formats readable.
- **Rejected:** Treating several windows as a catalog tie invites a wrong correction. Trigger latency misses the folder delay.
- **Reversal cost:** Low while the app still writes v3 only.
- **Important:** yes, part 2 uses these meanings, texts and timing origin.
- **Chosen by:** user.

## Release Notes

The scan timing report can now show how long it took to answer a saved screenshot.

### Added

- Screenshot timings appear separately from older mouse and scan key results.
