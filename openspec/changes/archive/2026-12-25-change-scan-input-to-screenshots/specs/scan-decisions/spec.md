# Spec Delta

## MODIFIED Requirements

### Requirement: An accepted scan becomes the current selection
When the newest screenshot is accepted for item X and passes the mode, session and catalog checks, the app SHALL make X the current selection: the Scanner answer block and Map answer card SHALL show X and its decision, and the Scanner's Why and Prices sections SHALL show X's needs and prices. The newest selection SHALL win: an accepted scan, a manual selection, a history selection and a picked scan correction each replace whatever was shown, in the order they happened.

#### Scenario: Accepted scan replaces a manual selection
- **WHEN** the user has manually selected item A and a scan is then accepted for item B
- **THEN** the Scanner answer block shows item B and its decision

#### Scenario: Manual selection after a scan
- **WHEN** a scan was accepted for item B and the user then manually selects item A
- **THEN** the Scanner answer block shows item A, and a later refresh does not bring back item B

#### Scenario: Accepted scan while a history row is open
- **WHEN** the user has a history row for item A open and a scan is accepted for item B
- **THEN** the history view closes and the Scanner answer block shows item B in the live mode

#### Scenario: Accepted scan after a correction
- **WHEN** the user picked item C from a scan's correction offer and a scan is then accepted for item B
- **THEN** the Scanner answer block shows item B as an accepted scan, no longer labelled as corrected

### Requirement: Unaccepted scans never change the selection
A scan that ends rejected or failed SHALL NOT change the current selection, the decision, the FIR value or the history, even when it has a best candidate.

#### Scenario: Rejected scan with a candidate
- **WHEN** item A is selected and a scan ends rejected with best candidate C
- **THEN** the Scanner answer block still shows item A, and no history entry for C is added

#### Scenario: Failed scan after an accepted one
- **WHEN** a scan was accepted for item B and the next scan fails to decode
- **THEN** the Scanner answer block still shows item B with the FIR value the user set

### Requirement: Each accepted scan is consumed once
Each accepted scan SHALL become the selection at most once and SHALL be recorded in history at most once. Re-publication, a listener notification without a new accepted scan, a catalog or progress refresh, the periodic age update and opening history SHALL NOT be taken as a new accepted scan.

#### Scenario: Refresh after an accepted scan
- **WHEN** a scan is accepted for item B, and the catalog and progress then refresh
- **THEN** history holds one entry for B from that scan, and the scan's acceptance time is unchanged

#### Scenario: Unrelated notification
- **WHEN** a scan was accepted for item B, the user then selects item A by hand, and the scanner then notifies for a phase change with no new accepted scan
- **THEN** the Scanner answer block still shows item A

#### Scenario: Older acceptance after a newer refusal
- **WHEN** a rejected screenshot saved at noon is followed by a successful read saved at 11:59
- **THEN** no item, history, FIR, latest accepted scan, offer or main evidence changes for the older file; its accepted record has no Total

### Requirement: Scans from an older mode or session drive no decision
A scan SHALL drive a decision only when, at publication, the live mode and the game session are the same as at screenshot receipt, and its item exists in the current catalog of that mode. Otherwise the newest scan's evidence SHALL still be shown, the selection SHALL stay as it was, and nothing SHALL be recorded.

#### Scenario: Mode changes mid-scan
- **WHEN** a screenshot arrives in PvP and the live mode changes to PvE before the scan is published as accepted
- **THEN** the selection is unchanged and no history entry is added

#### Scenario: Session changes mid-scan
- **WHEN** a screenshot arrives and the game session changes before the scan is published as accepted
- **THEN** the selection is unchanged and no history entry is added

#### Scenario: Item missing from the current catalog
- **WHEN** a scan is accepted for an item that the current catalog of the live mode does not hold
- **THEN** the selection is unchanged and no history entry is added

## ADDED Requirements

### Requirement: Newest saved screenshot controls publication

The application SHALL compare UTC file modification time first, then arrival ID, across all current reports, including refusals and failures. Only a strictly newer pair may replace main evidence, make a selection, advance the return target, change an offer or record activity. The guard SHALL last for the application run, including folder, mode and session changes. Older completions still enter recent diagnostics and timing. A new accepted selection SHALL retain the existing FIR, history, age and manual override rules.

#### Scenario: Equal save times
- **WHEN** two different arrivals have equal saved times and both qualify
- **THEN** each applies once in order and the higher ID wins

#### Scenario: Late older result
- **WHEN** a later delivery has an older save time, even across a folder rebind
- **THEN** the newer evidence and selection stay put, even if the late result has a higher ID or a different outcome

#### Scenario: Stale during a transition
- **WHEN** the mode changes away and back after receipt or the session changes before selection
- **THEN** no decision, activity or Total is produced for that acceptance, even if the item still exists
