# Spec Delta

## MODIFIED Requirements

### Requirement: Main windows keep diagnostic detail out of normal use
The Map, the Scanner and their inspectors SHALL NOT show scan codes, OCR text, title crops, marker or match scores, match margins, item IDs of scans, scan numbers, stage timings, the recent scans list, data source URLs, UTC times or record counts. One exception: a scan correction offer shows the text the scan read, because the player picks the item from it; its same-name rows keep their 6-character ID suffix, which tells catalog variants apart.

#### Scenario: Accepted scan on the Scanner
- **WHEN** a scan of item `5449016a4bdc2d6f028b456f` is accepted with OCR text `CAN OF SPRATS` from the targeted pass, and the Scanner is shown with its inspector open
- **THEN** the item's name is shown, and no text on the Scanner contains `5449016a4bdc2d6f028b456f`, `CAN OF SPRATS`, `Marker score`, `Margin`, `Scan #`, ` ms`, `Targeted`, `records` or `Source:`, and none appears on the Map either

#### Scenario: Rejected scan with a correction offer
- **WHEN** scan 7 ends rejected `ambiguous` with OCR text `ANA M1` and candidates scoring 1.0 and 0.974, and the player views the Map notice and Scanner offer in turn
- **THEN** the Scanner offer shows `ANA M1`, the Map notice does not, and neither area shows `#7`, `ambiguous`, `1.00`, `0.97`, `Marker score` or ` ms`

#### Scenario: Corrected scan subtitle
- **WHEN** the Scanner answer block shows an item corrected by hand from scan 7, 3 minutes after the correction
- **THEN** its provenance line reads "Corrected from a scan · 3 min ago · chosen by hand" and contains no `#7`
