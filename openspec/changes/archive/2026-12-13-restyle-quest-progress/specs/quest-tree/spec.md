# Quests Progress delta

## ADDED Requirements

### Requirement: Progress cards show known quest counts

Progress SHALL show Kappa and Lightkeeper in separate cards with their written counts and unchecked states. Headline bars SHALL represent known finishes out of a positive count of listed or required quests. The completion color applies only when all of those quests are finished and no flags are unchecked. It does not indicate an unlock. The manual Lightkeeper access controls SHALL keep their existing behavior.

#### Scenario: Known goal counts
- **WHEN** Progress has one recorded finish out of four listed Kappa quests and two recorded finishes out of two required Lightkeeper quests, with no unchecked flags
- **THEN** the cards show the written counts, a quarter-length Kappa fill and a complete Lightkeeper fill

#### Scenario: All listed quests finished with unchecked flags
- **WHEN** all listed Kappa quests are finished but some goal flags are unchecked
- **THEN** the fill shows the ratio of listed quests finished without the completion color, and the card still prints the unchecked count

#### Scenario: A fraction cannot be shown
- **WHEN** a goal has unknown finished progress, unavailable requirements, or zero known required quests
- **THEN** that card shows the existing state or count in words without a progress bar

### Requirement: Progress compares loyalty in a read-only data table

Progress SHALL show existing loyalty facts in catalog order in a read-only X17 table with a sticky header, trader badges and names. It SHALL print recorded loyalty and draw pips for actual ranks when space permits. It SHALL explain unchecked standing and show the next-level requirements. A badge covered by the sticky header SHALL count as hidden for portrait downloads. The table SHALL NOT sort, select or open a trader, or offer new edits.

#### Scenario: Recorded and unknown loyalty
- **WHEN** one trader has listed ranks 0, 2 and 4 and recorded rank 0, and a second has no recorded rank
- **THEN** the first shows rank 0, one filled pip out of three, and rank 2 with its available requirements and unchecked standing
- **AND** the second shows Unknown without pips or a next-level target

#### Scenario: Scroll the trader table
- **WHEN** the player scrolls through enough traders for earlier rows to leave the view
- **THEN** the header is still visible above the current rows, the final row is reachable, and no horizontal scrolling is needed

#### Scenario: Standing is unchecked
- **WHEN** the table shows a next-level standing threshold, including zero or unknown
- **THEN** the row prints that threshold and says standing is unchecked, and the table explains that the game logs do not record standing

#### Scenario: The sticky header covers a badge
- **WHEN** the sticky header fully covers a portrait-enabled trader badge in a scrolled table
- **THEN** the covered badge does not start a portrait download and releases any hold it has
- **AND** it can show its portrait again after it scrolls back into view

## MODIFIED Requirements

### Requirement: Progress fits both Quests widths with the real fonts

Progress SHALL fit the Quests pane with the bundled Geist and Literata fonts at 960 by 720, 1081 by 720 with the inspector docked, 1660 by 870 and 1920 by 1080 logical pixels. Goal cards SHALL stack at 960 px and sit side by side when the pane fits them. The table SHALL keep trader identity, current level and next-level requirements when optional columns hide. Labels SHALL wrap rather than overlap. Requirements below the pane SHALL remain reachable by vertical scrolling.

#### Scenario: Both real-font widths
- **WHEN** the player opens Progress at each specified size
- **THEN** the view control fits, the cards follow the available pane width, and text and requirements do not overlap or overflow horizontally

#### Scenario: Narrowest docked pane
- **WHEN** the player opens Progress at 1081 by 720 with the inspector docked
- **THEN** each row shows the trader, current level and next-level requirements, including the unchecked standing threshold, without horizontal scrolling

#### Scenario: Long names or many traders
- **WHEN** a trader name wraps or the trader rows do not fit in the viewport
- **THEN** names and requirements stay separate, the full trader name is available, and the final row is reachable by scrolling
