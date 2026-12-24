# Spec Delta

## Purpose

Check new screenshots serially, match them against the current catalog and report save-to-answer times.

## MODIFIED Requirements

### Requirement: Matching uses the current catalog index

The pipeline SHALL match off the UI isolate against a title index built off that isolate from the catalog snapshot current when matching starts. Reuse its build until the snapshot changes. With no catalog snapshot or a failed build, a readable title SHALL yield `catalogUnavailable` with its recognition evidence intact.

#### Scenario: Catalog loaded
- **WHEN** a scan matches while the catalog snapshot for PvP revision R is current
- **THEN** the outcome records mode PvP and revision R

#### Scenario: Catalog replaced mid-scan
- **WHEN** the catalog snapshot changes after scan 1's matching started
- **THEN** scan 1's outcome records the old revision, and the next scan matches against an index built from the new snapshot

#### Scenario: No catalog
- **WHEN** a scan reaches matching and no catalog snapshot is loaded
- **THEN** the scan ends `rejected` with `catalogUnavailable`, keeps its OCR evidence, and no fallback capture is requested

#### Scenario: Index build fails
- **WHEN** building the index for a new snapshot throws
- **THEN** scans matched against that snapshot end `rejected` with `catalogUnavailable`, and the next snapshot change retries the build

### Requirement: Timing log is bounded and never blocks scanning
Log writes SHALL run asynchronously, one at a time and in scan order. At most 32 lines SHALL wait to be written. Further lines SHALL be dropped and counted in memory. A v4 line SHALL NOT include this count. Before a write would grow the file past 1 MiB, it SHALL be renamed to `scan-timings.1.jsonl`, replacing any earlier one. A failed write SHALL make the log status `unavailable` with the error, and scanning SHALL go on.

#### Scenario: Rotation
- **WHEN** the log file holds 1 MiB minus 10 bytes and a 200-byte line is written
- **THEN** the old file is now `scan-timings.1.jsonl`, and `scan-timings.jsonl` holds only the new line

#### Scenario: Disk stalled
- **WHEN** a write does not complete while 40 more scans end
- **THEN** 32 lines wait, 8 are dropped, and the count is 8 without adding fields to the next v4 line

#### Scenario: Log folder not writable
- **WHEN** the log file cannot be opened for writing
- **THEN** the log status is `unavailable` with the error, and the scan still publishes its evidence

## ADDED Requirements

### Requirement: Screenshots are the only application input for automatic scans

The application SHALL subscribe once before folder binding and release the subscription on disposal. No application entry point, argument, saved state or action SHALL reach trigger coordination, a global hook, key registration, window inspection or screen capture. No scan SHALL depend on a click, a key, a targeted wait, another pass or a recording copy. Map SHALL continue using saved screenshots for raid panels.

#### Scenario: Upgrade and repeated initialization
- **WHEN** old preferences enable Live scan, F9 and recording, the application initializes twice, and one new screenshot arrives
- **THEN** only that file initiates a scan, once, and no global input or capture facility opens

#### Scenario: Other launch paths
- **WHEN** the default, unknown-argument and self-check routes are examined
- **THEN** none can activate the old coordinator or load capture; the self-check does not start Scanner

### Requirement: Serial delivery and publication

Scanner SHALL process every current arrival in delivery order, using only the owned full image. It SHALL abandon replaced bindings or closed work without publication, release holds once and settle outstanding work before closing resources. A reader loss SHALL yield a specific failed report, not a hang or automatic restart. Each current completion SHALL submit its final v4 timing line without waiting for disk.

#### Scenario: Healthy burst
- **WHEN** three screenshots arrive while the first is being checked
- **THEN** all three finish in order with one report each and no second pass

#### Scenario: Worker lost in a burst
- **WHEN** a worker exits on A and B follows
- **THEN** A reports failure, B gets an unavailable result without another start, and neither blocks cleanup after settlement

#### Scenario: Shutdown during startup
- **WHEN** the app closes during template or worker startup
- **THEN** it publishes no late result, releases the active read and closes any service it acquired

## REMOVED Requirements

### Requirement: Live scan starts only when enabled

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Live scan stops cleanly

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Worker loss makes live scan unavailable

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Targeted pass runs first

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Fallback pass runs when the targeted pass is not accepted

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: One scan in flight, latest trigger wins

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Results publish only while current

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Every scan records stage timings

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Each finished scan is logged as one JSON line

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Targeted capture waits for the inspect window to settle

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Fallback capture waits until 200 ms after the trigger

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: A trigger during a wait supersedes the scan at once

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: The scan hotkey is a persisted setting

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: The pipeline publishes the hotkey state

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Rebinding the hotkey

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.

### Requirement: Scans acquire only recognition frames

**Reason**: Scanner now reads saved screenshots only.
**Migration**: Use the screenshot reader and its saved-time reports. No capture setting is migrated.
