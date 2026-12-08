# Spec Delta

## MODIFIED Requirements

### Requirement: Why lists the item's needs
Why SHALL open with one summary line of the still-needed totals, found in raid and not found in raid, each written as a whole number with thousands separators or "Unknown". Below it SHALL be the decision's warnings, leaving out one that only repeats the found-in-raid question the strip already asks, then the item's requirement rows as dense rows, following the requirement-rows rules for titles, kinds, states, counts, ordering and the collapsed optional uses.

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
- **THEN** the recording-stopped note is above Why, and Why, Prices and Scan evidence follow in order

#### Scenario: Needs unknown
- **GIVEN** a selected item whose needed totals are not known
- **WHEN** Why is rendered
- **THEN** both totals read "Unknown" and no number is invented

### Requirement: Prices breaks the price down
Prices SHALL show dense rows, with the values right-aligned in tabular figures and thousands separators:
- Flea: "24 h average" and the Flea price;
- Trader: the best trader's name and price;
- Per slot: the Flea and trader prices per inventory slot;
- Updated: "tarkov.dev" and the freshness tag.

Its subtitle SHALL say that prices are per item and per slot, before Flea fees.

#### Scenario: Item with both prices
- **GIVEN** an item with a Flea price of 21800, Therapist at 9400, and 2 slots
- **WHEN** Prices is rendered
- **THEN** it shows Flea "₽21,800", Trader "Therapist" "₽9,400", Per slot "₽10,900" for the Flea and "₽4,700" for the trader, and an Updated row carrying the freshness tag

#### Scenario: Item that cannot be sold on the Flea
- **GIVEN** an item that cannot be sold on the Flea, with a trader price
- **WHEN** Prices is rendered
- **THEN** the Flea row reads "Can't be sold on the Flea", no Flea per-slot value or freshness tag is shown, and the trader rows are shown

#### Scenario: Missing prices
- **GIVEN** an item with no Flea price and no trader cash offer
- **WHEN** Prices is rendered
- **THEN** each missing value reads "Price unavailable", and no row is left blank
