# settings-diagnostics Specification

## Purpose
Defines what the collapsed Diagnostics section of Settings shows about scans and data sources, so the Map and Scanner can stay clean of detail that only helps diagnose the app.

## Requirements

### Requirement: Main windows keep diagnostic detail out of normal use
The Map, the Scanner and their inspectors SHALL NOT show scan codes, OCR text, title crops, marker or match scores, match margins, item IDs of scans, scan numbers, stage timings, the recent scans list, data source URLs, UTC times or record counts. One exception: a scan correction offer shows the text the scan read, because the player picks the item from it; its same-name rows keep their 6-character ID suffix, which tells catalog variants apart.

#### Scenario: Accepted scan on the Scanner
- **WHEN** a scan of item `5449016a4bdc2d6f028b456f` is accepted with OCR text `CAN OF SPRATS`, and the Scanner is shown with its inspector open
- **THEN** the item's name is shown, and no text on the Scanner contains `5449016a4bdc2d6f028b456f`, `CAN OF SPRATS`, `Marker score`, `Margin`, `Scan #`, ` ms`, `Targeted`, `records` or `Source:`, and none appears on the Map either

#### Scenario: Rejected scan with a correction offer
- **WHEN** scan 7 ends rejected `ambiguous` with OCR text `ANA M1` and candidates scoring 1.0 and 0.974, and the player views the Map notice and Scanner offer in turn
- **THEN** the Scanner offer shows `ANA M1`, the Map notice does not, and neither area shows `#7`, `ambiguous`, `1.00`, `0.97`, `Marker score` or ` ms`

#### Scenario: Corrected scan subtitle
- **WHEN** the Scanner answer block shows an item corrected by hand from scan 7, 3 minutes after the correction
- **THEN** its provenance line reads "Corrected from a scan · 3 min ago · chosen by hand" and contains no `#7`

### Requirement: Diagnostics shows the latest scans' evidence
Expanded, Diagnostics SHALL show the evidence of the scan the Scanner shows: its scan number, end state, marker score, title crop, OCR text, best and runner-up candidates with their scores and margin, the accepted item's ID, and the rejection or failure code. When a later scan was not accepted, it SHALL show that scan's number, code, OCR text and marker score too. Before any scan is published it SHALL say `No screenshot read yet`. Only on a timing log failure, show `Timing log unavailable: {error}` first under Scans.

#### Scenario: Accepted scan
- **WHEN** scan 4 is accepted for item ID `5449016a4bdc2d6f028b456f`, and the user opens Settings and expands Diagnostics
- **THEN** Diagnostics shows `Scan #4`, the item ID, the marker score, the title crop and the OCR text

#### Scenario: Rejection after an accepted item
- **WHEN** scan 1 is accepted for item A, scan 2 then ends rejected `belowSimilarity` with OCR text `FILTERBYITEM`, and Diagnostics is expanded
- **THEN** Diagnostics shows scan 2's code `belowSimilarity` and `FILTERBYITEM`, and still shows scan 1's title crop

#### Scenario: Failed scan
- **WHEN** no scan has been accepted, the latest scan failed with `visionTimeout`, and Diagnostics is expanded
- **THEN** Diagnostics shows the code `visionTimeout` and the failure message, and no title crop

#### Scenario: No scan yet
- **WHEN** no scan has been published and Diagnostics is expanded
- **THEN** its scan part says `No screenshot read yet` and shows no timings

#### Scenario: A scan arrives while open
- **WHEN** Diagnostics is expanded and a new scan is accepted
- **THEN** Diagnostics shows the new scan's evidence without Settings being reopened

#### Scenario: Log unavailable
- **WHEN** timing output fails during a successful scan
- **THEN** the error appears before evidence, only in expanded Diagnostics, and the decision still appears

### Requirement: Collapsed Diagnostics does no scan or source work
While Diagnostics is collapsed, its scan and data source parts SHALL NOT be built: no title crop is decoded and nothing listens for scans for them. Expanding SHALL show the current state. Collapsing SHALL release any decoded crop.

#### Scenario: Collapsed with an accepted scan
- **WHEN** a scan with a title crop is accepted and Settings is open with Diagnostics collapsed
- **THEN** no title crop image and no scan evidence text is in the widget tree

#### Scenario: Expand after scans
- **WHEN** three scans were published while Diagnostics was collapsed, and the user expands it
- **THEN** it shows the latest scan's evidence and all three in the recent list

### Requirement: Diagnostics shows map data detail
Expanded, Diagnostics' Data sources part SHALL describe the map data: the mode selected for it, the mode whose data the map uses, its source, and the time of the last map data check. The visible Settings rows SHALL NOT show these lines.

#### Scenario: Fallback map data
- **WHEN** the selected mode is PvE, the map uses bundled PvP data, and Diagnostics is expanded
- **THEN** Data sources shows the selected mode PvE, the map data mode PvP and the bundled source

#### Scenario: Never checked
- **WHEN** no map data check has completed and Diagnostics is expanded
- **THEN** Data sources says the map data has not been checked, and the Item and map data section shows no source or mode line

### Requirement: Problems the player must act on stay reachable from the main windows
Moving diagnostic detail SHALL NOT hide a problem the player must act on. In plain words, Scanner SHALL show rejection and failure reasons and both areas SHALL keep the Screenshots status. File read and size errors stay there; admitted image and reader problems belong in Scan evidence. Catalog and local progress errors SHALL stay reachable from them: the status bar SHALL show the item data and progress status words, which lead to the Settings sections that show the error text (Item and map data, Local progress).

#### Scenario: Rejected scan still explains itself
- **WHEN** a scan ends rejected `belowSimilarity` with best candidate X
- **THEN** the Scanner says the name did not match any item closely enough and shows X labelled not accepted, and no text on it contains `belowSimilarity`

#### Scenario: Errors the player must act on stay visible
- **WHEN** the catalog has an error and the Scanner is shown
- **THEN** the status bar says item data is out of date, and following that status opens Settings at Item and map data, which shows the catalog error text

#### Scenario: Local progress error stays reachable
- **WHEN** local progress failed to load with an error and the Scanner is shown
- **THEN** the status bar says "Progress unavailable", and following it opens Settings at Local progress, which shows the load error text

### Requirement: Diagnostics shows item data and progress source detail
Expanded, Diagnostics SHALL describe the item data behind the item shown (a history item's saved data, else the live catalog): its source, its download time in UTC, the items source update time, the record count of each dataset, the price time in UTC, whether the effective mode's local progress can be read, and the age limits after which item data and prices count as old. With no complete catalog it SHALL say so.

#### Scenario: Current catalog
- **WHEN** a catalog downloaded at 2026-11-10T08:05:00Z is current and Diagnostics is expanded
- **THEN** Diagnostics shows the source, `2026-11-10T08:05:00.000Z` and each dataset's record count

#### Scenario: No catalog
- **WHEN** no complete catalog is available and Diagnostics is expanded
- **THEN** Diagnostics says there is no complete item data download and shows no record counts

#### Scenario: Local progress unavailable
- **WHEN** the effective mode's local progress cannot be read and Diagnostics is expanded
- **THEN** Diagnostics says local progress is unavailable, and no Diagnostics text mentions Tracker, a progress update time or a refresh cooldown

### Requirement: Diagnostics shows screenshot timings from file save

Expanded Diagnostics SHALL show one set for the newest saved screenshot under `Timings • Scan #{id}`. Use `{stage} absent` for any missing stage including an unapplied acceptance’s Total. Received includes watcher delay, Vision includes waiting and decode. No Capture, pass headings, pass names or wider failure rows.

#### Scenario: Applied answer
- **WHEN** the four values are 84, 190, 196 and 201 ms
- **THEN** the lines in order are `Counted from when the screenshot file was saved`, `Received 84 ms`, `Vision 190 ms`, `Matching 196 ms`, `Total 201 ms`

#### Scenario: Future file
- **WHEN** save is after receipt
- **THEN** show `The file's saved time is later than its arrival, so no times are shown` instead of the introduction, followed by `Received absent`, `Vision absent`, `Matching absent`, `Total absent`

#### Scenario: Newer failed decode
- **WHEN** a failed decode follows an acceptance
- **THEN** show the failed screenshot number and its Received and Total with Vision and Matching absent

### Requirement: Diagnostics lists recent screenshot results
Expanded, Diagnostics SHALL list the 10 most recent published scans, most recently completed first. Each entry SHALL show its scan number, its item's name or a plain-language reason, then `#{id} {end} · {total}` using `no total` if absent. Keep `Recent scans` and `No scans yet`.

#### Scenario: Recent list bound
- **WHEN** an 11th scan is published and Diagnostics is expanded
- **THEN** the list shows the 10 newest scans and the oldest is gone

#### Scenario: Unapplied acceptance
- **WHEN** accepted scan 8 was too old to apply
- **THEN** the row says `#8 Accepted · no total` with no trigger suffix

#### Scenario: Rejected entry
- **WHEN** a rejected `noMarker` scan is in the list
- **THEN** its entry gives a plain-language reason with the end state `Rejected`

#### Scenario: No scans
- **WHEN** no scan has been published and Diagnostics is expanded
- **THEN** the list says there are no scans yet
