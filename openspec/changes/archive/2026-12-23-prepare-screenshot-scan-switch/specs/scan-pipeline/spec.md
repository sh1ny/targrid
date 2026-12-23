# Spec Delta

## MODIFIED Requirements

### Requirement: Each finished scan is logged as one JSON line
Every scan that ends (accepted, rejected, failed or superseded) SHALL be appended as one UTF-8 JSON line to `logs/scan-timings.jsonl` in the app's local data folder, after its publication and decision have been applied. The line SHALL hold schema version 3, UTC time, the trigger source (`mouse` or `hotkey`), `recording` set to false for compatibility, end state, item ID or rejection or failure reason, per-pass marker and candidate scores, OCR text, per-pass stage durations in milliseconds from the trigger including the pass start as `started`, the decision as `ms.decided` when recorded, and dropped and superseded counts. It SHALL hold no pixels or crop bytes.

#### Scenario: Accepted scan line
- **WHEN** a scan started by a mouse release ends accepted from the fallback pass and becomes the current selection
- **THEN** the log gains one line with `"v":3`, `"trigger":"mouse"`, `"recording":false`, end state `accepted`, the item ID, `fallback` as the winning pass, `ms.decided`, and under `ms` a `targeted` and a `fallback` object with a millisecond value for every stage each pass recorded, including `started`

#### Scenario: Hotkey scan line
- **WHEN** a scan started by the hotkey ends accepted from the targeted pass
- **THEN** the log gains one line with `"v":3`, `"trigger":"hotkey"` and `"recording":false`

#### Scenario: Recording on
- **WHEN** the previous version closed with recording on and the upgraded app logs a new scan
- **THEN** the new v3 line has `"recording":false` and the app does not resume the old session

#### Scenario: Recording turned on mid-scan
- **WHEN** an existing log includes a scan for which an earlier version turned recording on mid-scan and a new scan now reaches fallback
- **THEN** the old line keeps `"recording":true` and the new line has `"recording":false`

#### Scenario: Rejected scan line
- **WHEN** a scan ends rejected `ambiguous` after both passes
- **THEN** its line holds no `ms.decided`, and `ms.fallback.started` is present

#### Scenario: Superseded scan line
- **WHEN** a scan is superseded during its vision stage
- **THEN** the log gains one line with end state `superseded`, only the stages reached before supersession, and no `ms.published` or `ms.decided`

## ADDED Requirements

### Requirement: Scans acquire only recognition frames

A live scan SHALL hand each current recognition frame to vision without a recording copy and SHALL NOT request another capture for that scan after publication. An abandoned frame SHALL still be released once.

#### Scenario: Targeted acceptance
- **WHEN** the targeted pass accepts an item and no new trigger arrives
- **THEN** there was one capture, one vision submission and one publication, with no full-client request

#### Scenario: Fallback and abandonment
- **WHEN** the targeted pass misses and a newer trigger supersedes the scan during fallback capture
- **THEN** the old fallback frame is released once without a vision submission and only the newer scan can publish

## REMOVED Requirements

### Requirement: Recording receives each pass's pixels before vision
**Reason**: No recorder consumes these pixels.
**Migration**: Keep the normal vision handoff and fallback rules.

### Requirement: Targeted acceptance gets one extra full-client capture while recording
**Reason**: No recorder consumes these pixels.
**Migration**: Keep the normal vision handoff and fallback rules.
