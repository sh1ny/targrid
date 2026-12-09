## MODIFIED Requirements

### Requirement: Scan evidence follows the details
Scan evidence SHALL be the last section of the main column and SHALL apply the scanner-evidence rules for phase, the accepted or latest scan summary and the not-accepted note. It SHALL show no debug detail.

#### Scenario: Accepted scan
- **GIVEN** a scan accepted "Salewa first aid kit"
- **WHEN** Scanner is shown
- **THEN** Scan evidence, below Why and Prices, names "Salewa first aid kit" as the matched item

#### Scenario: No scan yet
- **WHEN** no scan has completed in the session and no scan is running
- **THEN** Scan evidence says "No scans yet" with a next step, and Why and Prices still show the selected item's details

### Requirement: Scanner inspector holds recent items and the live scan note
The Scanner inspector SHALL show a scrolling Recent items section and, pinned below it, a Live scan section. Recent items SHALL be a flat list of DESIGN.md X14 rows, each laid out at its full row height, with no fixed-height box between the rows and the list's scroll view. Each row SHALL show a relative age: "just now" under 10 seconds, then "N s", "N min", "N h" or "N d". The Live scan section SHALL say whether live scan is on and point to the status bar and Settings.

#### Scenario: Recent items without clipping
- **GIVEN** 12 history rows
- **WHEN** the Scanner inspector is shown at 1660 by 870 logical pixels
- **THEN** each row is laid out at its full X14 height, no ancestor between a row and the Recent items scroll view constrains its height, and the Live scan section stays on screen below the list while the list is scrolled to its end

#### Scenario: Relative ages
- **GIVEN** rows recorded 5 seconds, 12 seconds, 3 minutes, 5 hours and 2 days before now
- **WHEN** the list is rendered
- **THEN** their ages read "just now", "12 s", "3 min", "5 h" and "2 d"

#### Scenario: Ages move on while shown
- **GIVEN** a row showing "just now" and nothing else changes
- **WHEN** the clock passes 3 minutes and the periodic age update runs
- **THEN** the row reads "3 min"

#### Scenario: Empty history
- **WHEN** there are no history rows and reading history succeeded
- **THEN** Recent items reads "No items yet." and explains how to add one, and the Live scan section is still shown

#### Scenario: History still loading
- **WHEN** the first history read has not finished
- **THEN** Recent items names the read, shows static rows and does not read "No items yet."

#### Scenario: History read fails
- **GIVEN** history could not be read
- **WHEN** the inspector is shown
- **THEN** an error banner under Recent items names the failure and the next step, any retained rows stay selectable, and no empty result is shown in place of a read error

#### Scenario: An entry is skipped or a new entry cannot be recorded
- **WHEN** a read skips one or more bad rows or a new record write fails
- **THEN** the read warning says which entries are not shown by count and the record failure keeps its own one-line feedback; neither hides usable history

## ADDED Requirements

### Requirement: Scanner detail sections name their missing input
Why and Prices SHALL distinguish no selected item from selected item data that is unavailable. Their missing states SHALL point to the existing search or answer recovery, without adding duplicate controls.

#### Scenario: Nothing selected
- **WHEN** Scanner has no selected item
- **THEN** Why and Prices say to pick or scan an item and show no rows for an item

#### Scenario: Selected history item is not available
- **WHEN** a selected history item has no usable item data
- **THEN** Why and Prices say "Item data unavailable" and point to the answer above; a missing item is not reported as zero needs or a zero price

### Requirement: Scanner shows the item data banner with the live answer
Scanner SHALL show the same current-mode catalog failure banner and Refresh action as Item and map data in Settings inside the first answer block. A failure banner MAY grow that block beyond its normal height. The live catalog's failure SHALL NOT be shown as the cause of an unrelated history inspection for a different mode.

#### Scenario: Item data failure on Scanner
- **WHEN** the current mode's item data refresh failed and Scanner shows the live answer
- **THEN** the same inline banner and Refresh as in Settings appear in the answer block, with any usable verdict retained

#### Scenario: History of another mode
- **WHEN** a saved history row from another mode is being inspected
- **THEN** no item data banner for the live mode is shown, and the saved row's own recovery remains available
