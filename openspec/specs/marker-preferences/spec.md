# marker-preferences Specification

## Purpose

Defines how the Map rail's Marker preferences panel lets a player show or hide marker categories: the grid of icon tiles, the player-facing category labels and their order, the tile states, and the bulk and search controls that sit with them.

## Requirements

### Requirement: Category keys have fixed player-facing labels
Every saveable marker category key a prepared marker can carry, plus `CustomPins`, SHALL have one fixed player-facing label. Where a category name is shown for a key with no label, the key itself SHALL be shown.

#### Scenario: Labels for known keys
- **WHEN** the labels are read for `PmcExtracts`, `ScavExtracts`, `BossSpawns`, `BtrStops`, `lootContainers`, `lootLoose` and `CustomPins`
- **THEN** they are "PMC extracts", "Scav extracts", "Bosses", "BTR stops", "Containers", "Loose loot" and "Saved pins"

#### Scenario: Every known key is labelled
- **WHEN** the labels are read for each of the 19 marker category keys
- **THEN** each has a non-empty label, no two keys share a label, and the only labels equal to their key are the single words "Hazards", "Transits" and "Switches"

#### Scenario: Every saveable key has a label
- **WHEN** the saveable marker preference keys are compared with the labelled keys
- **THEN** they are the same set, apart from `Labels`, which no marker carries and which has no label

### Requirement: Bulk, search and quest controls keep working
Show all and Hide all SHALL set every row's category, and only those, to shown or hidden. They SHALL NOT write a key that is not a saveable marker preference. The marker search and the quest name filter SHALL behave as before this change, and the active-quest filter and Show all quests SHALL apply beside the quest name and trader filters. The quest trader filter SHALL be one chip per trader on this map plus All. An active trader not on this map SHALL stay shown as a selected chip. Save marker filters SHALL be in Settings. None of them SHALL change a row's shown or hidden state.

#### Scenario: Hide all then Show all
- **WHEN** the user clicks Hide all
- **THEN** every row shows the hidden state and no marker or pin is drawn, and after Show all every row shows the shown state and every marker that the active-quest filter leaves eligible is drawn

#### Scenario: Show all keeps other maps' choices
- **WHEN** `ScavSpawns` was hidden on another map and the current map has no `ScavSpawns` markers, and the user clicks Show all
- **THEN** the saved `ScavSpawns` entry is still hidden

#### Scenario: Bulk action with an unsaveable category
- **WHEN** the current map carries `Ziplines` markers, the user clicks Hide all and the app is started again with the same settings
- **THEN** the settings load, the saved filters hold no `Ziplines` entry, and the `Ziplines` markers were drawn throughout

#### Scenario: Search dims without hiding
- **WHEN** the user types `tunnel` in the marker search
- **THEN** non-matching markers are dimmed, and every row keeps its shown or hidden state

#### Scenario: Quest filter keeps tiles
- **WHEN** the user chooses the `Prapor` chip while "Quest items" is shown
- **THEN** the "Quest items" row still shows the shown state

#### Scenario: Active trader absent from the map
- **WHEN** the `Prapor` chip is active and the player switches to a map with no Prapor quests
- **THEN** a selected `Prapor` chip is still shown, and choosing All clears the filter

### Requirement: Marker lists use the category labels
The "Visible map markers and pins" list SHALL show each marker's category by its player-facing label, and each map marker's semantics label SHALL name its category the same way. A key with no label SHALL show the key.

#### Scenario: List subtitle uses the label
- **WHEN** the user opens the visible-markers list with a `lootLoose` marker named "Jacket"
- **THEN** that row's subtitle is "Loose loot", not `lootLoose`

#### Scenario: Unknown key in the list
- **WHEN** a visible marker carries the key `Ziplines`
- **THEN** its row's subtitle is `Ziplines`

### Requirement: Each applicable category is one marker row
The Markers section SHALL show one 30px row for each marker category the current map can show and Blackgrid can save as a preference, plus Saved pins. Each row SHALL show the category's map badge, its player-facing label, its count on this map and a toggle switch. It SHALL NOT show the raw category key when the key has a label.

#### Scenario: Rows for the current map
- **WHEN** Map shows a map with three `PmcExtracts`, one `Hazards` and two `lootLoose` markers and one saved pin
- **THEN** the section shows exactly four rows, "PMC extracts" 3, "Hazards" 1, "Loose loot" 2 and "Saved pins" 1, and no text `PmcExtracts`, `lootLoose` or `CustomPins`

#### Scenario: Unsaveable category gets no row
- **WHEN** the current map's markers carry `PmcExtracts` and a key `Ziplines` that is not a saveable marker preference
- **THEN** the section shows "PMC extracts" and "Saved pins" rows only, and the `Ziplines` markers are still drawn

#### Scenario: Map with no markers
- **WHEN** the current map has no prepared markers, or its prepared map is unavailable
- **THEN** the section shows only the "Saved pins" row

### Requirement: Rows follow a fixed grouped order
The rows SHALL appear under the group headings Extracts, Quests, Danger, Bosses, Spawns, Loot, Utility and Yours, in that order, omitting a group with no rows. Extracts holds the extract and transit categories, and Yours holds Saved pins. The order SHALL NOT depend on the raw key's spelling or on the order the map lists its markers in.

#### Scenario: Grouped order
- **WHEN** the current map shows `lootLoose`, `PmcExtracts`, `QuestItems`, `BossSpawns` and `locks`
- **THEN** the rows read, in order, "PMC extracts", "Quest items", "Bosses", "Loose loot", "Locks", "Saved pins" under their headings, and no Danger or Spawns heading is shown

#### Scenario: Map order does not matter
- **WHEN** one map lists its markers as `locks`, `PmcExtracts` and another lists them as `PmcExtracts`, `locks`
- **THEN** both show the rows "PMC extracts", "Locks", "Saved pins" in that order

### Requirement: Clicking a row shows or hides its category
Clicking anywhere on a row SHALL toggle its category's visibility: the same `markerFilters` entry changes, and it is restored on the next launch only when Save marker filters is on. The row SHALL accept another click during a save and switch from the value the row currently shows.

#### Scenario: Hide one category
- **WHEN** every category is shown and the user clicks the "PMC extracts" row
- **THEN** `PmcExtracts` markers are no longer drawn after the save, the other categories still are, and the row shows the hidden state

#### Scenario: Click while saving
- **WHEN** the player turns Hazards off and back on before the first save finishes
- **THEN** the row shows on, both edits save in order, and Hazards ends on

### Requirement: Row state does not rely on colour alone
A shown row SHALL draw its badge at full opacity with its switch on. A hidden row SHALL draw its badge at the dimmed-marker opacity with a muted label and its switch off. The switch SHALL use ink, not Ember. Each row SHALL be announced to assistive technology as a toggle with its label and state.

#### Scenario: Shown and hidden rows differ
- **WHEN** "Scav extracts" is shown and "Hazards" is hidden
- **THEN** the "Scav extracts" switch is on with a full-opacity badge, and the "Hazards" switch is off with a badge at 22% opacity

#### Scenario: Semantics reflect the state
- **WHEN** "Hazards" is hidden
- **THEN** its row's semantics are a toggle labelled "Hazards" in the off state, and after a click they report the on state

### Requirement: Rows draw the map's badge and its fallback
A row's badge SHALL look like the category's unselected, undimmed badge on the map. Until the marker icons are loaded, and for a category whose icon failed to load, the row SHALL draw the map's fallback badge for that key. The list SHALL show and accept clicks without waiting for the icons.

#### Scenario: Icon row matches the map
- **WHEN** the icons are loaded and the "PMC extracts" row is shown
- **THEN** its badge has the exit-green ring and the `PmcExtracts` glyph tinted exit green, with no centre dot

#### Scenario: Icons still loading
- **WHEN** the section is shown before the icons finish loading
- **THEN** each row draws a fallback badge with a centre dot, clicking a row still toggles it, and once loading completes the rows redraw with their glyphs

### Requirement: Show all quests switch
The Markers section SHALL show a Show all quests switch in the Quests group, off by default, that turns the active-quest marker filter off. It SHALL be announced as a toggle with its label and state, use ink like the rows, and be restored on the next launch only when Save marker filters is on. Show all, Hide all and the category rows SHALL NOT change it, and it SHALL NOT change a row's shown or hidden state.

#### Scenario: Turn the switch on
- **WHEN** the player turns Show all quests on while task C is not started
- **THEN** C's quest markers are drawn, and every category row keeps its state

#### Scenario: Not saved without Save marker filters
- **WHEN** Save marker filters is off, the player turns Show all quests on and starts the app again
- **THEN** Show all quests is off

#### Scenario: Saved with marker filters
- **WHEN** Save marker filters is on, the player turns Show all quests on and starts the app again
- **THEN** Show all quests is on

#### Scenario: Hide all keeps the switch
- **WHEN** Show all quests is on and the player clicks Hide all, then Show all
- **THEN** Show all quests is still on

#### Scenario: Map without quest markers
- **WHEN** the current map has no quest objective or quest item markers
- **THEN** the switch is not shown, and its saved value is unchanged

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

### Requirement: Marker group chips show map-wide counts
Markers SHALL show the help line "One click per group. Detail filters are below." and one chip per applicable detail group, in the same order as the groups. An onscreen no-fit marker summary SHALL stay above the chips. Each chip SHALL show its group label and the sum of its category counts on the map, across all floors, in tabular Geist with thousands separators. Yours SHALL count saved pins on that map.

#### Scenario: Counts use the map inventory
- **WHEN** a selected map has markers across multiple floors and the player hides a category, changes floors or enters a search
- **THEN** each chip keeps its map-wide total, including the saved-pin count in Yours and no markers from another map

#### Scenario: Map with no applicable markers
- **WHEN** the current map has no applicable categories other than Saved pins and no saved pins
- **THEN** the only group chip is Yours and it shows 0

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
