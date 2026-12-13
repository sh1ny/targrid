## MODIFIED Requirements

### Requirement: Clicking a row shows or hides its category
Clicking anywhere on a row SHALL toggle its category's visibility: the same `markerFilters` entry changes, and it is restored on the next launch only when Save marker filters is on. The row SHALL accept another click during a save and switch from the value the row currently shows.

#### Scenario: Hide one category
- **WHEN** every category is shown and the user clicks the "PMC extracts" row
- **THEN** `PmcExtracts` markers are no longer drawn after the save, the other categories still are, and the row shows the hidden state

#### Scenario: Click while saving
- **WHEN** the player turns Hazards off and back on before the first save finishes
- **THEN** the row shows on, both edits save in order, and Hazards ends on

### Requirement: Markers groups can be switched together
Each group chip in Markers SHALL be a toggle announced with its label, count, pressed and enabled state. It is pressed only when all applicable categories are on. Activating it SHALL turn them all off if pressed, or all on otherwise. One save SHALL update only those keys. Group chips and detail switches SHALL use the same displayed values for their categories. No group chip or detail switch SHALL appear on the map canvas.

#### Scenario: All-on group turns off together
- **GIVEN** PMC extracts and Transits are the applicable Extracts categories and both are on
- **WHEN** the player presses Extracts
- **THEN** both switches and the Extracts chip turn off together, and one save changes both categories without changing any other category, search, or Show all quests

#### Scenario: Mixed group turns on together
- **WHEN** the player turns off one category using its detail switch and then activates that group's chip while the switch save is pending
- **THEN** assistive technology announces the group's label and count as not pressed before activation and pressed once its categories are on
- **AND** the group's later save turns both categories on

#### Scenario: Writes leave inapplicable categories alone
- **WHEN** the player activates Extracts on a map with only PMC extracts
- **THEN** an existing Scav extracts preference stays unchanged, and a group with no applicable detail row has no chip

#### Scenario: Write is pending or fails
- **WHEN** a group save is held and then fails with no newer choices for its categories
- **THEN** the chip and its switches show the pending choice while the save is held, stay enabled, and return to the last saved values after the failure

#### Scenario: Group and detail states agree after bulk actions
- **WHEN** the player activates Hide all and then Show all
- **THEN** each chip reports the same state as the corresponding detail switches after each action and after both saves

## ADDED Requirements

### Requirement: Markers controls accept edits while saving
Group chips, switches, Show all and Hide all SHALL accept edits during a save. While Markers stays open, its controls SHALL show the latest pending choices. Reopening Markers SHALL show committed values without canceling edits. The Map canvas SHALL use committed settings. Edits SHALL save in submission order, using the values chosen at activation and writing only the affected fields.

#### Scenario: Markers reopens during a save
- **WHEN** the player turns Hazards off, leaves the Markers tab and returns before the save finishes
- **THEN** the Hazards row shows the committed value, and it shows off once the save succeeds

#### Scenario: Bulk and quest choices queue independently
- **WHEN** the player activates Hide all, Show all and Show all quests before the first save finishes
- **THEN** the category switches show on, Show all quests shows its new choice, and the canvas uses only the settings written so far
- **AND** both choices remain after the writes finish, with preferences outside those actions unchanged

#### Scenario: A failed edit leaves other edits queued
- **WHEN** a save fails while a later edit is pending
- **THEN** the Map shows the existing save error and keeps the last committed settings until a successful save
- **AND** the Markers controls fall back to the last saved value for any setting with no newer pending choice, and still apply the later edit
