# Spec Delta

## MODIFIED Requirements

### Requirement: Progress values are independent typed registers

The store SHALL support task state; objective absolute count and completion; hideout station level; player level, faction, edition and manual Lightkeeper access; trader loyalty; and manual Collector item found marks. Each field SHALL resolve independently under its entity ID, mode and cycle. Catalog entities SHALL use tarkov.dev IDs except for Targrid's provisional quests and their locally authored objectives. An explicit unset value SHALL mean unknown, not zero or an older value. Persistence SHALL NOT decide task availability or infer one field from another. The access and found registers SHALL each accept only a manual Boolean or manual unset.

#### Scenario: Independent objective fields
- **WHEN** objective count 4 and completion true are written separately, then count 2 is written later
- **THEN** the projected count is 2 and completion remains true; no increment or automatic completion rule runs

#### Scenario: Lightkeeper access round trip
- **WHEN** manual Lightkeeper access true is appended to a wipe with existing quest events and the history is reopened
- **THEN** access decodes as true in that wipe, and the previous quest events and winners are unchanged

#### Scenario: Invalid access event
- **WHEN** an access event has a log source or a value other than Boolean or unset
- **THEN** the write is rejected without changing any progress

#### Scenario: Unset and invalid counts
- **WHEN** the latest field value is unset, or a write attempts a negative objective count
- **THEN** the field is unknown without resurrecting an older value, or the invalid write is rejected without mutation, respectively

#### Scenario: Found does not satisfy a Collector requirement
- **GIVEN** Scanner would advise keeping a found-in-raid item because its Collector objective remains incomplete
- **WHEN** a manual mark records that item as found and the wipe is read back
- **THEN** the mark decodes in that wipe but Scanner still advises keeping the item for that objective
- **AND** the mark does not supply an inventory quantity or change any other progress register

#### Scenario: Invalid found event
- **WHEN** a found mark comes from a non-manual source, targets the wrong entity type, or has a value other than Boolean or unset
- **THEN** the write is rejected without changing stored progress

#### Scenario: An older reader opens a wipe with a Collector mark
- **WHEN** a reader that does not recognize the found register opens a wipe after a mark was appended, even if subsequently undone
- **THEN** it refuses the affected wipe without deleting or skipping the event, while a reader that supports the register can reopen it
