# Proposal

## Why

M15 change 5, part 2a prepares the screenshot reader without changing how players scan. The owner judges scans in play and the 300 ms save-to-answer p95 at milestone close because this reader is offline until part 2b. No release through part 4.

## What Changes

- Wait for the active read before loading another picture. Protect waiting names against cleanup without buffering pictures.
- Share one run clock and epoch source. Start the existing worker on the first decoded image and resolve the catalog when matching starts.
- Check both private comparisons on the final reader against the unchanged-main results.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `screenshot-intake`: Pace stable reads without losing arrivals or changing Map selection.
- `screenshot-scan-input`: Require one time source and epoch reader, use owned images and distinguish synthetic pending bytes from waiting files.
- `scan-pipeline`: Count dropped lines without adding a field to v4.
- `scan-latency-report`: Reject extra v4 fields. Keep historical figures separate.

## Impact

The offline reader uses the existing watcher, vision worker, matcher and timing log. Live scan, mouse and scan key stay in place with v3 logging. No UI, preference, database, dependency, packaging or recognition rule changes. ADR 0073 distinguishes the offline reader from the later switch.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Prepare the reader offline

- **Choice:** Keep the existing application input until the reader passes both comparisons. Switch the application and its controls together in part 2b.
- **Rejected:** One combined patch exceeds the review budget. Running both inputs risks two decisions.
- **Reversal cost:** medium. The switch depends on this reader.
- **Important:** yes, binds the switch to the reader contract.
- **Chosen by:** user

## Release Notes

The offline timing report checks screenshot records separately from mouse and scan key records.

### Fixed

- The report counts screenshot timing records with extra fields as malformed and leaves them out of the results.
