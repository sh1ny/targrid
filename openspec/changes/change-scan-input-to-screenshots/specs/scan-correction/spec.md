# Spec Delta

## MODIFIED Requirements

### Requirement: An unaccepted scan with a title offers a correction
The newest screenshot rejected `ambiguous` or `belowSimilarity`, with non-empty OCR text, SHALL offer a correction, provided it arrived in the current mode and session and matched the live mode's catalog. Every other end SHALL NOT offer one: accepted, failed, and rejected for any other reason. Neither SHALL a scan from an earlier mode or session. The offer SHALL NOT change the selection, the decision, the FIR value or the history.

#### Scenario: Ambiguous scan with item A shown
- **WHEN** item A is selected and a scan ends rejected `ambiguous` with OCR text `ANA M1 OD GREEN`
- **THEN** a correction offer for that scan is shown, the Scanner answer block still shows item A and its decision, and no history entry is added

#### Scenario: Below-similarity scan with nothing shown
- **WHEN** nothing is selected and a scan ends rejected `belowSimilarity` with OCR text `FILTRBY`
- **THEN** a correction offer is shown and no recommendation is shown

#### Scenario: Rejections that offer nothing
- **WHEN** a scan ends rejected `noMarker`, `uiChrome`, `titleTooShort`, `emptyCatalog`, `catalogModeMismatch`, `catalogUnavailable` or `matcherFailed`
- **THEN** no correction offer is made for it

#### Scenario: Failed scan
- **WHEN** a scan fails with `visionTimeout`
- **THEN** no correction offer is made for it

#### Scenario: Empty OCR text
- **WHEN** a scan ends rejected `belowSimilarity` with empty OCR text
- **THEN** no correction offer is made for it

#### Scenario: Mode changed before publication
- **WHEN** a screenshot arrives in PvP, the live mode changes to PvE, and the scan is then published rejected `ambiguous`
- **THEN** no correction offer is made for it

### Requirement: The offer lists the scan's best candidates
The offer SHALL list the scan's candidates in the matcher's rank order: up to 5 distinct items, each with its name, that the live catalog holds and that score at least .40. A candidate with no live catalog item SHALL be left out. The offer SHALL show the scan's OCR text and SHALL NOT show the scan's id or any candidate's similarity. It SHALL show no recommendation for any candidate.

#### Scenario: Close-named variants
- **WHEN** a scan ends rejected `ambiguous` with candidates ANA M1 (OD Green) at 1.0 and ANA M1 (Black) at 0.974
- **THEN** the offer lists ANA M1 (OD Green) first and ANA M1 (Black) second, shows neither `1.00` nor `0.97`, and shows no recommendation

#### Scenario: More than five candidates
- **WHEN** the scan's match ranks seven distinct candidates at or above .40
- **THEN** the offer lists only the first five, in rank order

#### Scenario: Weak candidates
- **WHEN** a scan ends rejected `belowSimilarity` and its best candidate scores .31
- **THEN** the offer lists no candidates and still offers the text search

#### Scenario: Candidate gone from the catalog
- **WHEN** a scan's second candidate is not in the live catalog when the offer is shown
- **THEN** the offer lists the other candidates and leaves that one out

#### Scenario: No scan id in the offer
- **WHEN** scan 7 ends rejected `ambiguous` with OCR text `ANA M1` and an offer is shown
- **THEN** the offer reads `Scan not accepted. Pick the item.` and shows `ANA M1`, and no offer text contains `#7`

### Requirement: Only the newest offer is current
Each unaccepted report SHALL be offered at most once. Newer means later saved time, then higher arrival ID, compared with every published screenshot. A newer offer SHALL replace an older one. The offer SHALL be cleared by a newer accepted scan, a manual or history selection, a picked correction, Dismiss, and a mode or session change. A newer scan with nothing to offer SHALL leave the current offer in place. Dismiss SHALL change nothing else.

#### Scenario: Newer offer
- **WHEN** scan 2 offers a correction and scan 3 then ends rejected `ambiguous` with OCR text
- **THEN** only scan 3's offer is shown

#### Scenario: Accepted scan clears the offer
- **WHEN** scan 2 offers a correction and scan 3 is then accepted for item D
- **THEN** no offer is shown and the Scanner answer block shows D

#### Scenario: Failure keeps the offer
- **WHEN** scan 2 offers a correction and scan 3 then fails to decode
- **THEN** scan 2's offer is still shown

#### Scenario: Manual selection clears the offer
- **WHEN** an offer is shown and the user selects item E from the main item search
- **THEN** no offer is shown and the Scanner answer block shows E as a manual inspection

#### Scenario: Closing a history view keeps the offer
- **WHEN** a history row is open, a scan then offers a correction, and the user closes the history view
- **THEN** the offer is still shown and the Scanner answer block shows the live selection

#### Scenario: Dismiss
- **WHEN** item A is shown, an offer is shown, and the user dismisses it
- **THEN** no offer is shown, the Scanner answer block still shows A with the same FIR value, and no history entry is added

#### Scenario: Session change
- **WHEN** an offer is shown and the game session changes
- **THEN** no offer is shown

#### Scenario: Re-notification
- **WHEN** the user dismisses scan 2's offer and the scanner then notifies again with scan 2 still its latest report
- **THEN** no offer is shown

#### Scenario: Late non-current offer
- **WHEN** an offer is dismissed, a newer map screenshot arrives, then an older ambiguous title arrives
- **THEN** the older file cannot reopen an offer or Map notice
