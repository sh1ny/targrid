# Spec Delta

## ADDED Requirements

### Requirement: Markers groups can be switched together
Each group chip in Markers SHALL be a toggle announced with its label, count, pressed and enabled state. It is pressed only when all applicable categories are on. Activating it SHALL turn them all off if pressed, or all on otherwise. One save SHALL update only those keys. Chips SHALL be disabled during a save. Group chips, detail switches, Show all and Hide all SHALL reflect committed settings. No group chip or detail switch SHALL appear on the map canvas.

#### Scenario: All-on group turns off together
- **GIVEN** PMC extracts and Transits are the applicable Extracts categories and both are on
- **WHEN** the player presses Extracts
- **THEN** both switches and the Extracts chip turn off together after one save, without changing any other category, search, or Show all quests

#### Scenario: Mixed group turns on together
- **WHEN** the player turns off one category using its detail switch and then activates that group's chip
- **THEN** assistive technology announces the group's label and count as not pressed before activation and pressed once its categories are on

#### Scenario: Writes leave inapplicable categories alone
- **WHEN** the player activates Extracts on a map with only PMC extracts
- **THEN** an existing Scav extracts preference stays unchanged, and a group with no applicable detail row has no chip

#### Scenario: Write is pending or fails
- **WHEN** the player activates a chip and the settings write is held and then fails
- **THEN** the chips and detail switches are disabled while the save is pending, and after the failure they show the last committed settings and accept input again

#### Scenario: Group and detail states agree after bulk actions
- **WHEN** the player activates Hide all and then Show all
- **THEN** each chip reports the same committed state as the corresponding detail switches after each save

### Requirement: Marker group chips show map-wide counts
Markers SHALL show the help line "One click per group. Detail filters are below." and one chip per applicable detail group, in the same order as the groups. An onscreen no-fit marker summary SHALL stay above the chips. Each chip SHALL show its group label and the sum of its category counts on the map, across all floors, in tabular Geist with thousands separators. Yours SHALL count saved pins on that map.

#### Scenario: Counts use the map inventory
- **WHEN** a selected map has markers across multiple floors and the player hides a category, changes floors or enters a search
- **THEN** each chip keeps its map-wide total, including the saved-pin count in Yours and no markers from another map

#### Scenario: Map with no applicable markers
- **WHEN** the current map has no applicable categories other than Saved pins and no saved pins
- **THEN** the only group chip is Yours and it shows 0

