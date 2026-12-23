# Spec Delta

## ADDED Requirements

### Requirement: No new frame recordings

Targrid SHALL NOT offer frame recording or save scan frames or their case metadata. The app SHALL leave existing recording folders and their contents untouched and show no recording status, notice or recovery action.

#### Scenario: Scan without a session folder
- **WHEN** a player starts Targrid with Live scan on and a scan succeeds
- **THEN** no recording folder, frame image or case file appears and the answer is shown without a recording note

#### Scenario: Previous session was interrupted
- **WHEN** a previous recording contains a partial case line and an unfinished image and the player restarts, scans and closes Targrid
- **THEN** all previous files keep their names and bytes, no new file appears there and no recording message is shown

## REMOVED Requirements

### Requirement: Recording is opt-in and lasts one session
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Each recording session gets its own folder
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Every published scan writes one case line and its frames
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Each case line carries the corpus case fields
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Each case line carries labelling hints
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Recording never changes the recorded scan, and its only effect on later scans is the extra capture
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Recording is bounded and stops cleanly on failure
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.

### Requirement: Recordings stay local and carry no credentials or progress
**Reason**: The app no longer records scans.
**Migration**: No setting to migrate. Leave old session files as they are.
