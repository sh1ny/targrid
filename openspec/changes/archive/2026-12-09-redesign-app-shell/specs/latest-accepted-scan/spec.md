# Spec Delta

## MODIFIED Requirements

### Requirement: The Scanner answer block can return to the latest scan
When a latest accepted scan exists but is not the Scanner answer block's current accepted scan, Scanner SHALL offer "Back to latest scan". It SHALL restore that scan with its original acceptance age and detected FIR, discard any manual override, close history, record no activity and leave the latest-scan record unchanged. A stale mode/session or missing catalog item SHALL refuse the return without changing selection, FIR or history.

#### Scenario: Return after a manual selection
- **WHEN** a scan was accepted for item B, the user selects item A by hand and then uses Back to latest scan
- **THEN** the Scanner answer block shows item B as an accepted scan, its provenance line giving the age of the original acceptance time, and history has no new entry

#### Scenario: Return closes history
- **WHEN** a scan was accepted for item B and the user has a history row for item C open
- **THEN** the Scanner answer block offers Back to latest scan, and using it closes the history view and shows item B in the live mode

#### Scenario: Return resets FIR
- **WHEN** B's scan detected No, the player overrides it to Yes, selects A and then uses Back to latest scan
- **THEN** FIR is No from B's original scan, the old override is gone and B's decision is recomputed with No

#### Scenario: Return restores unknown evidence
- **WHEN** the latest scan had unreadable FIR and the player leaves it, sets another selection's FIR to Yes and returns
- **THEN** the restored scan has FIR Unknown with its original unreadable reason, not the other selection's Yes

#### Scenario: No action while the latest scan is shown
- **WHEN** the Scanner answer block shows the latest accepted scan
- **THEN** the Scanner answer block offers no Back to latest scan action

#### Scenario: No action without a latest scan
- **WHEN** no scan has been accepted this session, or the last one was cleared by a mode or session change
- **THEN** the Scanner answer block offers no Back to latest scan action

#### Scenario: Stale return is refused
- **WHEN** the action is used for a latest scan whose mode or session is no longer current, or whose item the current catalog no longer holds
- **THEN** the selection, FIR and history are unchanged

#### Scenario: Map does not offer a return action
- **WHEN** a latest scan exists but Map shows a different inspection
- **THEN** the Map card has Open in Scanner and no Back to latest scan action; Scanner still offers Back to latest scan

### Requirement: Map shows accepted scans in its answer card
Map SHALL show accepted scans only through its answer card, with no separate latest-scan panel. A scan accepted while Map is open SHALL become the current selection and latest accepted scan, just as on Scanner. A dismissed card SHALL NOT change the selection or latest accepted scan.

#### Scenario: No separate panel
- **WHEN** Map is open
- **THEN** the map picker is shown, no "Latest accepted scan" panel is shown and no card takes space when there is no current item

#### Scenario: Scan accepted with Map open
- **WHEN** Map is the open screen and a scan is accepted for item B
- **THEN** the answer card shows item B as an accepted scan, and the latest accepted scan is item B

#### Scenario: Scan fenced with Map open
- **WHEN** Map is the open screen and a scan is published as accepted after the mode changed
- **THEN** the answer card and the latest accepted scan are unchanged

## RENAMED Requirements

- FROM: `### Requirement: The answer strip can return to the latest scan`
- TO: `### Requirement: The Scanner answer block can return to the latest scan`

- FROM: `### Requirement: Map shows scans in its one answer strip`
- TO: `### Requirement: Map shows accepted scans in its answer card`
