## MODIFIED Requirements

### Requirement: Scanner shows the latest scan's evidence
Scanner SHALL show the result of the most recent accepted scan or, before any scan is accepted, of the latest completed scan, in plain words: the accepted item's name, or a plain-language rejection or failure reason with the best candidate's name labelled not accepted. Scanner SHALL NOT have a Details section; the scan's codes, scores, title crop, OCR text, candidates and item ID SHALL be shown only in Settings under Diagnostics. The result SHALL survive switching to Map and back.

#### Scenario: Accepted scan
- **WHEN** a scan is accepted for item ID `5449016a4bdc2d6f028b456f` from the targeted pass
- **THEN** Scanner shows that item's name, and shows no item ID, pass, marker score, title crop or OCR text

#### Scenario: Rejected scan
- **WHEN** no scan has been accepted and a scan ends rejected `belowSimilarity` with best candidate X at .41
- **THEN** Scanner says the name did not match any item closely enough and shows X labelled not accepted, with no accepted item, no `belowSimilarity` and no `0.41`

#### Scenario: Failed scan
- **WHEN** no scan has been accepted and a scan ends failed with `visionTimeout`
- **THEN** Scanner says reading the item took too long, suggests trying the scan again, and shows no candidate and no `visionTimeout`

#### Scenario: No scan yet
- **WHEN** no scan has completed and none is running
- **THEN** Scanner says "No scans yet" and explains how to start a scan or turn on Live scan, as appropriate

#### Scenario: First scan in progress
- **WHEN** the first scan is running
- **THEN** Scanner describes the reading phase and does not also say "No scans yet"

#### Scenario: Navigation keeps evidence
- **WHEN** the user switches from Scanner to Map and back after a scan was published
- **THEN** Scanner shows the same scan's result

#### Scenario: Newer accepted scan replaces the shown one
- **WHEN** scan 1 is accepted for item A and later scan 2 is accepted for item B
- **THEN** Scanner shows item B's name and no longer shows item A's
