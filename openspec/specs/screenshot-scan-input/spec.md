# screenshot-scan-input Specification

## Purpose

Read an inspected item anywhere on a saved screenshot for Scanner and offline comparison.

## Requirements

### Requirement: Ordered held input

The adapter SHALL subscribe before binding and consume every current arrival once in the same event order as binding changes without replay, retaining each read synchronously until completion or abandonment. Each delivery SHALL have a distinct ID and the original file modification time. Closed or replaced bindings SHALL NOT publish late results or errors.

#### Scenario: Equal saves and late completion
- **WHEN** two paths with equal time and content arrive in path order and a later scan supplies an older file while the first consumer is blocked
- **THEN** all three remain protected and complete in that delivery order with distinct IDs and unchanged times, without waiting for scan end or replaying at resubscription

#### Scenario: Failure and rebind
- **WHEN** one consumer fails, the next blocks and the folder changes with a third queued
- **THEN** the first releases its hold, the queued read releases without decoding and the active read remains protected until it finishes without publishing, independent of other readers

#### Scenario: Another listener changes folders during delivery
- **WHEN** an earlier raw arrival listener switches folders before intake can issue the ordered arrival event
- **THEN** the adapter neither retains nor decodes that stale arrival, emits no result or error for it and accepts the first new arrival with no gap in IDs

#### Scenario: Close during a failed read
- **WHEN** the adapter closes with a consumer running and another arrival queued, and the consumer then throws
- **THEN** the queued hold releases without a decode, the active hold releases when the consumer ends, close drains and no late error or result reaches the caller

### Requirement: Shared owned image path

Fixture and intake adapters SHALL supply identical owned full-resolution images to the same vision port for the same encoded input. The offline path SHALL NOT change live controls, publish player decisions or start capture.

#### Scenario: Matching sources
- **WHEN** both adapters consume the same PNG or JPEG with an off-center window
- **THEN** each submits one full-frame request with identical pixels and dimensions and returns the same result, without using a capture ticket or a second recognition pass

#### Scenario: Invalid image
- **WHEN** a corrupt or unsupported image or one beyond the vision dimensions precedes a valid image
- **THEN** the first returns an image decode failure without a vision call and the next proceeds normally

### Requirement: Single inspect window

Screenshot recognition SHALL consider the whole frame and return an item only for one intact inspect header whose title passes the catalog gates, including the screenshot rules for a corroborated model digit or repeated model. It SHALL distinguish multiple windows, an incomplete name and a catalog tie. Refusals and failures SHALL carry no accepted ID. A scan needs an unobstructed item window; a partly covered title that leaves the checked header edges intact may be misread.

#### Scenario: Intact header away from center
- **WHEN** one complete inspect window with an unambiguous title appears near any corner at either supported sample resolution
- **THEN** the result identifies that item and uses only that window's evidence

#### Scenario: Inspection among containers
- **WHEN** one intact inspect window is open with one or more container windows whose title bars also show markers
- **THEN** the result identifies the inspected item and does not refuse multiple windows

#### Scenario: Competing headers
- **WHEN** two inspect windows are separated or overlap with both markers visible, even if one title is partly hidden or both items match
- **THEN** the result refuses multiple windows regardless of peak order or relative scores

#### Scenario: Incomplete title or match tie
- **WHEN** one inspect header has a cut-off title or a title whose header border or strip is visibly broken, or an intact title still ties between catalog items after the screenshot rules
- **THEN** the first case returns incomplete name and the second returns ambiguous, without selecting a previous item

#### Scenario: No inspection
- **WHEN** the frame shows a container grid, ordinary inventory names, a trader or the flea market without an inspect window
- **THEN** the result reports no inspect window even if a magnifier and close button are present

#### Scenario: Insufficient evidence
- **WHEN** text is unreadable, peaks overflow, scale is invalid or the worker fails
- **THEN** no item is selected and worker failure remains distinguishable from a recognition refusal

#### Scenario: Same evidence on different paths
- **WHEN** a single inspection qualifies only under a screenshot rule
- **THEN** only screenshot processing accepts it, preserving the original inspection and its found-in-raid reading; legacy offline recognition still refuses it

### Requirement: Independent offline comparison

Qualification SHALL compare labeled full-frame outcomes by case ID against a frozen baseline and keep provisional observations separate. A failed job or matcher failure SHALL NOT count as a correct rejection. Qualification SHALL check private sample identities individually, not just totals, and SHALL NOT count provisional readings as confirmed coverage. Both checks MUST complete on unchanged main before activation and on the switch before merge. Compare every item ID and exact refusal. Missing evidence, a failed reader, wrong name, lost correct answer or unexplained refusal change blocks the switch.

#### Scenario: Correct gains mask a regression
- **WHEN** an improvement offsets a lost correct result or a newly wrong acceptance
- **THEN** comparison fails and names each affected case ID locally

#### Scenario: Missing evidence
- **WHEN** required baseline rows or declared image dimensions do not match the comparison set
- **THEN** comparison fails before claiming coverage, and a run without local prerequisites reports unverified rather than success

#### Scenario: Provisional identity check
- **WHEN** each private sample returns its independently recorded provisional ID or expected refusal
- **THEN** the run reports agreement separately from confirmed coverage and fails if two accepted IDs are exchanged or a matcher fails on a negative

#### Scenario: Same count conceals a regression
- **WHEN** one case gains a correct name but another loses one
- **THEN** the comparison fails even with equal totals

### Requirement: Pending encoded byte measurement

Offline qualification with already admitted synthetic arrivals SHALL measure the encoded payload waiting behind the active arrival separately from the active input, without copying, discarding or reordering arrivals. It SHALL distinguish pending bytes from total process memory.

#### Scenario: A burst waits for the reader
- **WHEN** an 8-byte head blocks while two more arrivals of 3 and 5 bytes wait
- **THEN** the measurement shows 8 pending bytes in addition to the 8 active bytes, then 5 pending while the second runs and zero after drain

#### Scenario: A folder change discards pending work
- **WHEN** the folder changes while the same two arrivals wait
- **THEN** the old queue contributes zero pending bytes immediately and the active input stays protected until its consumer settles

### Requirement: Receipt precedes queueing

Each delivery SHALL keep its own ID, UTC file modification time, UTC receipt time, monotonic receipt stamp and scan epoch (mode transition and map session) from admission, before it waits or decodes. Receipt, processing and decision SHALL use one required time source for the run, with an explicit epoch source and no implicit zero or fresh per-stage origin. A change of scan epoch SHALL NOT relabel queued or active work. A folder change or close SHALL still suppress stale results and errors.

#### Scenario: Reader falls behind
- **WHEN** B arrives during A in epoch (2,7) and the session or mode changes before B decodes
- **THEN** B reports epoch (2,7) and its original receipt and save times, even for a failed decode

#### Scenario: Late older file
- **WHEN** an older save arrives after a newer one with identical content
- **THEN** both reports retain their original file times in delivery order with different IDs, so the caller can distinguish newest save from last delivery

#### Scenario: Folder changes mid-read
- **WHEN** a queued and an active screenshot belong to a replaced folder
- **THEN** neither produces a report or timing line, the waiting hold releases without a decode and the active hold releases after its reader returns

### Requirement: Distinct screenshot explanations

Offline and live presentation values SHALL expose the exact headline, next step and short label below. No inspect window, several windows, a covered name and image decode failure SHALL supply neither candidate nor correction nor Map review prompt. They SHALL NOT use the `ambiguous` reason or clear an earlier offer.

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

### Requirement: One report per current screenshot

A current delivery SHALL yield one report to its caller, with its receipt, the actual catalog mode and revision when used, and one acceptance, rejection or failure. Keep the winning text, match, bounded crop and found-in-raid reading together. Never retain the full image in the report. Only the application may apply the result to a selection.

#### Scenario: Correct item and evidence
- **WHEN** the fixture and held input each deliver a single identifiable item
- **THEN** each yields the same item ID, winning evidence and catalog provenance after one full-image request, without a second pass; the offline caller makes no live decision

#### Scenario: Reader cannot start or finish
- **WHEN** templates fail to load, worker start fails, the worker becomes unavailable or a request times out
- **THEN** the report preserves the specific failure without naming an item or invoking matching, releases the hold and does not strand later deliveries

#### Scenario: Missing catalog or failed matching
- **WHEN** a readable title has no catalog index, or the matcher fails
- **THEN** the report distinguishes `catalogUnavailable` from `matcherFailed`, neither carries an accepted ID and neither counts as a successful negative in qualification

#### Scenario: Other recognition refusals
- **WHEN** recognition reports `scaleOutOfRange` or `markerPeaksOverflow`
- **THEN** the report retains that exact job reason and marker score if present, with no item or candidate and no matcher call

#### Scenario: Current delivery in the application
- **WHEN** a new screenshot arrives with the old switch saved off
- **THEN** Scanner publishes exactly one report and submits one v4 timing record
