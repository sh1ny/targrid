## ADDED Requirements

### Requirement: Scanner preserves its recovery actions
Scanner's first block SHALL retain history loading and failure feedback, the empty item-search hint, the pending scan review and correction offers, the earlier-mode or earlier-session notice, and Back to latest scan when it is available. The feedback SHALL NOT create an item verdict, reset a selection, or repeat the correction controls. Ready answers SHALL keep their existing layout.

#### Scenario: History is loading or cannot be opened
- **WHEN** a saved row is being opened and the read later fails
- **THEN** the first block names the read while it runs, then says the saved item data could not be opened and how to leave the history inspection; the row is not deleted

#### Scenario: Correction and earlier-mode scan stay recoverable
- **WHEN** a scan needs review, or when the latest scan is from an earlier mode or session
- **THEN** the first block keeps the appropriate correction offers or asks for a fresh scan, and Back to latest scan remains available according to its existing rules

### Requirement: Screenshot polling keeps the next step
The status bar SHALL keep its approved screenshot status words and Game files action. A polling-only hint SHALL explain that the folder is checked periodically without replacing any next step for the current screenshot state. A folder or file error SHALL retain its own words and next step.

#### Scenario: Reading screenshots by polling
- **WHEN** an empty watched screenshot folder is checked by polling
- **THEN** the status still says none have been read, the polling hint also tells the player to save a screenshot there, and the item still opens Game files

#### Scenario: Polling does not hide a missing folder or read error
- **WHEN** the watcher is polling and the folder is missing or the latest file cannot be read
- **THEN** the status and hint name that problem and what to do, without a path or raw error
