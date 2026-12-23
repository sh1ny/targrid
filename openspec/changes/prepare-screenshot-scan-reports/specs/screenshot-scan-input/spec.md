## ADDED Requirements

### Requirement: Receipt precedes queueing

Each delivery SHALL keep its own ID, UTC file modification time, UTC receipt time, monotonic receipt stamp and scan epoch (mode transition and map session) from admission, before it waits or decodes. A change of scan epoch SHALL NOT relabel queued or active work. A folder change or close SHALL still suppress stale results and errors.

#### Scenario: Reader falls behind
- **WHEN** B arrives during A in epoch (2,7) and the session or mode changes before B decodes
- **THEN** B reports epoch (2,7) and its original receipt and save times, even for a failed decode

#### Scenario: Late older file
- **WHEN** an older save arrives after a newer one with identical content
- **THEN** both reports retain their original file times in delivery order with different IDs, so the caller can distinguish newest save from last delivery

#### Scenario: Folder changes mid-read
- **WHEN** a queued and an active screenshot belong to a replaced folder
- **THEN** neither produces a report or timing line, the waiting hold releases without a decode and the active hold releases after its reader returns

### Requirement: One offline report per current screenshot

A current delivery SHALL yield one report to the offline caller, with its receipt, the actual catalog mode and revision when used, and one acceptance, rejection or failure. Keep the winning text, match, bounded crop and found-in-raid reading together. Never retain the full image in the report. The app SHALL keep only the existing mouse and scan key path, controls and v3 logging. No screenshot Scanner subscription, live decision or visible change.

#### Scenario: Correct item and evidence
- **WHEN** the fixture and held input each deliver a single identifiable item
- **THEN** each yields the same item ID, winning evidence and catalog provenance after one full-image request, without a second pass or a live decision

#### Scenario: Reader cannot start or finish
- **WHEN** templates fail to load, worker start fails, the worker becomes unavailable or a request times out
- **THEN** the report preserves the specific failure without naming an item or invoking matching, releases the hold and does not strand later deliveries

#### Scenario: Missing catalog or failed matching
- **WHEN** a readable title has no catalog index, or the matcher fails
- **THEN** the report distinguishes `catalogUnavailable` from `matcherFailed`, neither carries an accepted ID and neither counts as a successful negative in qualification

#### Scenario: Other recognition refusals
- **WHEN** recognition reports `scaleOutOfRange` or `markerPeaksOverflow`
- **THEN** the report retains that exact job reason and marker score if present, with no item or candidate and no matcher call

#### Scenario: Live scanner still works alone
- **WHEN** the app receives a screenshot through its existing folder readers and then a simulated scan trigger
- **THEN** only the trigger drives the live Scanner, with the same passes, decision and v3 line as before

### Requirement: Distinct screenshot explanations

Offline presentation values SHALL expose the exact headline, next step and short label below. No inspect window, several windows, a covered name and image decode failure SHALL supply neither candidate nor correction nor Map review prompt. They SHALL NOT use the `ambiguous` reason, clear an earlier offer or change the current live labels.

#### Scenario: No inspection on a map or trader screenshot
- **WHEN** the matcher reports `noMarker`
- **THEN** return `No item in the latest screenshot`, `Open an item's inspect window, then take a screenshot.` and `no item in the screenshot`

#### Scenario: Several windows
- **WHEN** recognition refuses `multipleWindows`
- **THEN** reject as `multipleWindows` with `More than one inspect window is open`, `Close the others, then take another screenshot.` and `more than one inspect window`

#### Scenario: Broken title strip
- **WHEN** recognition refuses `incompleteName`
- **THEN** reject as `incompleteName` with `The item's name is covered or cut off`, `Show the whole name, then take another screenshot.` and `item name covered or cut off`

#### Scenario: Decoder rejects the file
- **WHEN** the admitted image cannot be decoded
- **THEN** fail as `imageDecodeFailed` with `The latest screenshot couldn't be opened`, `Take another screenshot.` and `screenshot couldn't be opened`, without a vision call

#### Scenario: Genuine catalog tie
- **WHEN** an intact read returns `ambiguous` with text and ranked matches
- **THEN** keep that reason, text and candidates for the ordinary correction rules, not a several-window refusal

### Requirement: Save-to-answer timing

The four elapsed times SHALL start at the file's saved time. Received includes folder delay. Vision includes waiting, decode and the vision response. Matching ends at the match result. Total ends at the applied decision for an acceptance or publication for a rejection or failure. Unreached stages SHALL be absent. Add monotonic elapsed time since receipt to the initial UTC delay. Never time a key press or restart timing at dequeue.

#### Scenario: Queue delay counts
- **WHEN** receipt is 84 ms after save, vision and matching finish 106 and 112 ms after receipt, and the decision applies 117 ms after receipt despite a wall clock change
- **THEN** Received, Vision, Matching and Total are 84, 190, 196 and 201 ms

#### Scenario: Decode fails or acceptance is fenced
- **WHEN** a decode fails after receipt, or an acceptance never reaches an applied decision
- **THEN** a decode failure has only Received and Total, and a fenced acceptance has no Total even if published

#### Scenario: Saved time ahead of receipt
- **WHEN** the file modification time is later than receipt
- **THEN** all four values are absent with an explicit future-save indication, not zero or negative samples
