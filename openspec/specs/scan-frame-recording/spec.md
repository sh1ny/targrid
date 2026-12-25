# scan-frame-recording Specification

## Purpose
Ensures Targrid does not record scan frames or case metadata and leaves any previously recorded session folders and files untouched.

## Requirements

### Requirement: No new frame recordings

Targrid SHALL NOT offer frame recording or save scan frames or their case metadata. The app SHALL leave existing recording folders and their contents untouched and show no recording status, notice or recovery action.

#### Scenario: Scan without a session folder
- **WHEN** a player starts Targrid with old recording settings and a screenshot scan succeeds
- **THEN** no recording folder, frame image or case file appears and the answer is shown without a recording note

#### Scenario: Previous session was interrupted
- **WHEN** a previous recording contains a partial case line and an unfinished image and the player restarts, scans and closes Targrid
- **THEN** all previous files keep their names and bytes, no new file appears there and no recording message is shown
