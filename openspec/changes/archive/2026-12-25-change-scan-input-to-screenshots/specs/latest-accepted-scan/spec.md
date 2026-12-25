# Spec Delta

## MODIFIED Requirements

### Requirement: The latest scan advances once per scan and never goes back
Each accepted scan SHALL advance the latest accepted scan at most once. A scan SHALL NOT replace a newer one: a scan whose saved time and arrival ID rank below the newest screenshot (even a refusal) SHALL leave it unchanged. Re-publication or a notification without a new accepted scan SHALL NOT change it or its acceptance time.

#### Scenario: Newer scan replaces older
- **WHEN** a scan is accepted for item B and a newer scan is then accepted for item E
- **THEN** the latest accepted scan is item E

#### Scenario: Repeated notification
- **WHEN** a scan was accepted for item B and the scanner notifies again with the same accepted scan
- **THEN** the latest accepted scan is item B with its first acceptance time

#### Scenario: Same item scanned again
- **WHEN** two scans are accepted in turn for item B
- **THEN** the latest accepted scan is item B with the second acceptance time

### Requirement: The latest scan is session-only and clears on a mode or session change
The latest accepted scan SHALL exist only in memory for the running app. It SHALL be empty at startup and SHALL be cleared when the live mode changes or the game session changes. It SHALL NOT be restored from history or storage.

#### Scenario: Empty at startup
- **WHEN** the app starts with scan activity already in history
- **THEN** there is no latest accepted scan

#### Scenario: Mode change clears it
- **WHEN** a scan was accepted for item B in PvP and the live mode then changes to PvE
- **THEN** there is no latest accepted scan

#### Scenario: Session change clears it
- **WHEN** a scan was accepted for item B and the game session then changes
- **THEN** there is no latest accepted scan

#### Scenario: Clearing cannot revive older files
- **WHEN** a new session starts and a file older than the last published screenshot arrives
- **THEN** the return target stays empty
