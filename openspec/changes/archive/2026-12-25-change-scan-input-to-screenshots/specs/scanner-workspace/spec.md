# Spec Delta

## ADDED Requirements

### Requirement: Recent items fills the Scanner inspector
The Scanner inspector SHALL show only a scrolling Recent items section filling its height. Recent items SHALL be a flat list of DESIGN.md X14 rows, each laid out at its full row height, with no fixed-height box between the rows and the list's scroll view. Each row SHALL show a relative age: "just now" under 10 seconds, then "N s", "N min", "N h" or "N d". Retain the history icon and `Items you picked or scanned`. Use 12 px insets, a left hairline and the panel surface (#121215 in dark mode). Dock at 352 px above 1080 px; at or below 1080 px keep the initially closed overlay up to 86% of the column, not the sketch’s 210 px dock.

#### Scenario: Recent items without clipping
- **GIVEN** 12 history rows
- **WHEN** the Scanner inspector is shown at 1660 by 870 logical pixels
- **THEN** each row is laid out at its full X14 height, no ancestor between a row and the Recent items scroll view constrains its height, and the list scrolls to the end without a pinned note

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
- **THEN** Recent items reads "No items yet." and `Pick or scan an item to add it here.`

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

## REMOVED Requirements

### Requirement: Scanner inspector holds recent items and the live scan note

**Reason**: The only instruction belongs beside the result.
**Migration**: Keep history, remove the pinned note.
