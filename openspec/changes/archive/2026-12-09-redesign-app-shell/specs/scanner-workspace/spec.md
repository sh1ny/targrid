# Spec Delta

## MODIFIED Requirements

### Requirement: Scanner main column sections
The Scanner main column SHALL start with the answer block. Below it are the recording-stopped note when present, Why, Prices and Scan evidence. Those sections SHALL have sentence-case titles and subtitles and sit flat on the column. At a main-column width of 720 logical pixels or more, Why and Prices SHALL sit side by side with Scan evidence below; at narrower widths all three SHALL stack.

#### Scenario: Wide window places Why beside Prices
- **GIVEN** an item is selected and the inspector is open
- **WHEN** Scanner is shown at 1660 by 870 logical pixels
- **THEN** the answer appears above all three sections, Why's left edge is at the main column's content edge, after its padding, Prices starts to the right of Why with the same top, Scan evidence starts below the lower of the two, and all three lie within the main column

#### Scenario: Narrow window stacks the sections
- **WHEN** Scanner is shown at 1100 by 720 logical pixels with the inspector docked open and an item selected, so the main column is under 720 logical pixels wide
- **THEN** the answer precedes Why, Prices and Scan evidence, which are stacked top to bottom in that order, each the full main-column width, and the column scrolls when they do not fit, with no overflow

#### Scenario: No bordered card
- **WHEN** the main column is rendered in either room
- **THEN** none of the three detail sections is wrapped in a container with its own border or a fill different from the column surface

### Requirement: Why lists the item's needs
Why SHALL open with one summary line of the still-needed totals, found in raid and not found in raid, each written as a whole number with thousands separators or "Unknown". Below it SHALL be the decision's warnings, leaving out one that only repeats the found-in-raid question the Scanner answer block already asks, then the item's requirement rows as dense rows, following the requirement-rows rules for titles, kinds, states, counts, ordering and the collapsed optional uses.

#### Scenario: Needs for a selected item
- **GIVEN** an item needed by the hideout station "Medstation" level 1 for 1 found-in-raid item, with found in raid unknown
- **WHEN** Why is rendered
- **THEN** it shows the summary line with found in raid "1", and a row titled "Medstation level 1" with its kind tag "Hideout" and its state label

#### Scenario: A large still-needed total
- **GIVEN** an item whose still-needed total is 1234 found in raid
- **WHEN** Why is rendered
- **THEN** the summary shows found in raid "1,234"

#### Scenario: No item or unavailable item data
- **WHEN** no item is selected, or the selected item's data is unavailable
- **THEN** Why shows "Pick or scan an item to see its needs." or "Item data unavailable" respectively, and no summary line or rows

#### Scenario: Warning that repeats the found-in-raid question
- **GIVEN** a Check / May Need decision with found in raid unknown and one other warning
- **WHEN** Why is rendered
- **THEN** it shows the other warning and not "Found in raid unknown for this item"

#### Scenario: Recording stopped
- **GIVEN** frame recording stopped with a warning
- **WHEN** Scanner is shown
- **THEN** the recording-stopped note is below the answer block and above Why, and Why, Prices and Scan evidence follow in order

#### Scenario: Needs unknown
- **GIVEN** a selected item whose needed totals are not known
- **WHEN** Why is rendered
- **THEN** both totals read "Unknown" and no number is invented
