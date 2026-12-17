# Spec Delta

## MODIFIED Requirements

### Requirement: The map takes the main column
Map SHALL fill its main column and preserve its viewport across inspector changes and resizes. The answer card and scan review notice SHALL float in the measured top band beside the picker and floor deck, with a combined stack at most 600 logical pixels wide. If the stack cannot fit there in two rows, it SHALL go above the picker and floor deck. The Map controls SHALL stay at the bottom right and clear the bottom overlays.

#### Scenario: Wide and narrow windows
- **WHEN** Map is shown at 960 × 720, 1,081 × 720 and 1,920 × 1,080
- **THEN** the map fills the main column, any item card or review notice floats within it, with no "Active map", "Marker preferences", "Manual item search" or "Map saved-file inputs" panel

#### Scenario: Inspector closes over a loaded map
- **WHEN** the inspector is closed, or the window crosses 1080 px, while a map is zoomed in
- **THEN** the same map stays mounted and keeps its zoom and pan position

#### Scenario: Card, notice and map controls share the top band
- **GIVEN** a floor deck, map actions and a current item, with a pending scan review in a separate case
- **WHEN** the measured band fits one card row, then only two rows, then neither
- **THEN** the card uses one row, two rows, or the full-width top fallback respectively. The fallback moves the picker and floor deck below the entire stack; when the available width narrows further, the card uses three rows and the notice wraps its words above its own action row. Only the name and source may truncate, and controls stay reachable in their visible layout

#### Scenario: Card beside selected pin actions
- **WHEN** the Map card and a saved pin's actions are both shown
- **THEN** both stay operable with the floor deck and map actions, and the map attribution stays visible

### Requirement: The map credit names the map's creator
The artwork attribution at the bottom left of the Map SHALL read `Map creator: <author>`, where `<author>` is the shown map's author from its map pack, in muted overlay ink against a readable background. When the pack gives no author for the map, it SHALL show the map's name alone, without the prefix. It SHALL stay one line and shorten with an ellipsis when it does not fit.

#### Scenario: Map with an author
- **WHEN** Map shows a loaded map whose pack names the author `Shebuka`
- **THEN** the attribution reads `Map creator: Shebuka` in muted overlay ink against a readable background

#### Scenario: Map without an author
- **WHEN** Map shows a loaded map whose pack gives no author and whose name is `Customs`
- **THEN** the attribution reads `Customs`, and no text on the Map begins `Map creator:`

#### Scenario: Long credit on a narrow map
- **WHEN** the author's name is longer than the space left beside the map controls
- **THEN** the attribution stays on one line, ends in an ellipsis and does not overlap the controls

### Requirement: Marker notes sit below the answer and lead to filters
The note SHALL share the top band and width limit of the Map card and review notice. It SHALL be 8 px below the last visible answer float or alone when neither shows. The fallback SHALL place the picker and floor deck below the whole stack. The note SHALL NOT coexist with an open marker bubble or change the scope or lifetime of an inspection. Show filters SHALL select the existing Markers tab and open the inspector without changing map, floor, or filters.

#### Scenario: Note and Map controls are reachable
- **WHEN** the note, or a failed-picture notice over a retained picture, is shown alone, below a card, below a review notice, or below both on the Map at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in either Ember room
- **THEN** the visible stack, picker, floor deck, map actions and attribution do not overlap; a selected pin's action bar stays reachable when present; visible actions can be reached by keyboard and pointer

#### Scenario: Note uses the measured fallback
- **WHEN** the band cannot fit the note and its action
- **THEN** the existing top-row fallback puts the picker and floor deck below the entire stack without truncating the note's words or action

#### Scenario: Bubble takes precedence
- **WHEN** the player opens a dimmed marker's bubble during a search with no matches
- **THEN** the bubble is shown without the note, the selection and search are unchanged, and closing the bubble restores the note

#### Scenario: Selected marker without a bubble
- **WHEN** a search matches no marker and the selected dimmed marker is offscreen, or onscreen but even the fallback bubble cannot fit
- **THEN** the note shows with Show filters and the selection and search are unchanged; the Markers tab keeps the existing read-only summary only for the onscreen no-fit case

#### Scenario: Open and return from filters
- **WHEN** the player activates Show filters with the inspector closed or on a different tab, in overlay or docked mode
- **THEN** the existing Markers tab opens with the current filters intact, focus moves to its controls, and a closing overlay restores the action's focus if it is still visible or the Map's normal fallback if it is gone

### Requirement: Read latest screenshot is in the picker
The picker SHALL include a "Read latest screenshot" item that applies the newest saved screenshot to the selected map as assumed evidence. The item SHALL be disabled while no screenshot folder is set and SHALL read "Reading latest…" and be disabled while a read runs. A read that cannot be applied SHALL keep the existing Map evidence.

#### Scenario: Reading the latest screenshot
- **WHEN** a screenshot folder is set and the player chooses "Read latest screenshot"
- **THEN** the latest screenshot is read for the selected map

#### Scenario: No screenshot folder
- **WHEN** no screenshot folder is set
- **THEN** the item is disabled and choosing it starts no read

#### Scenario: A read is running
- **WHEN** a read is in progress and the picker is opened
- **THEN** the item reads "Reading latest…" and is disabled

#### Scenario: Empty folder
- **WHEN** the screenshot folder holds no screenshot and the player chooses the item
- **THEN** a short notice says there is no screenshot to read, asks the player to save one, and the map is unchanged

#### Scenario: Screenshot cannot be read
- **WHEN** the newest screenshot file cannot be read
- **THEN** a short notice says the screenshot could not be read, suggests trying again or saving a new screenshot, and shows no path

#### Scenario: Screenshot folder is unavailable
- **WHEN** the screenshot folder is missing or inaccessible and the player chooses the item
- **THEN** the notice points to Game files in Settings rather than saying the folder is empty

#### Scenario: Superseded read
- **WHEN** the selected map changes while a read runs and the read is discarded
- **THEN** no notice is shown

### Requirement: Map actions stay on the map
Only zoom in, zoom out, fit and center on player SHALL appear as on-map action buttons, at the bottom right. Add pin in Pins, N and the palette SHALL start at the visible map center, falling back to the artwork center before layout. Browse markers SHALL be in Markers and Map help SHALL be last in the picker. Existing shortcuts and action availability SHALL be preserved. Icon buttons SHALL have tooltips and accessible names.

#### Scenario: Actions are reachable
- **WHEN** a map is loaded and a position is known
- **THEN** the four canvas controls are enabled, and Pin, Browse markers and Map help are reachable in their stated locations

#### Scenario: No position or no artwork
- **WHEN** there is no position and no artwork
- **THEN** center on player and fit are disabled, and Map help remains available

#### Scenario: Keyboard on an on-map control
- **WHEN** the player presses Enter on the focused Zoom in button
- **THEN** the map zooms in and Browse markers does not open

#### Scenario: Browse from the overlay
- **WHEN** the inspector overlays Map and the player chooses a marker through Browse markers
- **THEN** the inspector closes, the marker is selected and the canvas takes focus

#### Scenario: Add pin before layout
- **WHEN** artwork is known but the viewport has not been laid out
- **THEN** Add pin uses the artwork center instead of a stale or unavailable viewport center

#### Scenario: Add pin without drawable artwork
- **WHEN** the selected map has no drawable artwork and settings are not being saved
- **THEN** Add pin in Pins opens the editor at the artwork center, while N and the palette action stay unavailable

## ADDED Requirements

### Requirement: The map picker shows quests to work on
Each 32 logical pixel map row SHALL show the global next-raid quest count used by the Quests List for that map. It SHALL show an en dash when the count is unknown, not zero or a progress bar.

#### Scenario: Known count
- **WHEN** the next-raid ranking counts two active quests and one pickup on Woods
- **THEN** the Woods menu row shows 3 regardless of Quest List filters

#### Scenario: Missing counts
- **WHEN** the next-raid inputs are unavailable or the map identity cannot be resolved
- **THEN** the affected map row shows an en dash

#### Scenario: Known map with no eligible work
- **WHEN** the next-raid plan is ready and a prepared map has no eligible work
- **THEN** its row shows 0

### Requirement: Raid rows remain readable
Raid SHALL show its extract heading even when empty. Quest rows SHALL put the portrait beside the quest name and a muted trader and state line. Objective rows SHALL use compact check targets.

#### Scenario: A quest has objectives
- **WHEN** Raid shows a started quest
- **THEN** the quest name and trader and state line sit beside the portrait and its objectives stay actionable

#### Scenario: No matched extracts
- **WHEN** no extracts match
- **THEN** the extract heading stays visible and the empty message aligns with the section content
