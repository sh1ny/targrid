# Spec Delta

## MODIFIED Requirements

### Requirement: The map takes the main column
Map SHALL fill its main column and preserve its viewport across inspector changes and resizes. The answer card and scan review notice SHALL float in the measured band between the picker and floor deck on the left and map actions on the right, with a combined stack at most 600 logical pixels wide. If the stack cannot fit there in two rows, it SHALL go above those controls.

#### Scenario: Wide and narrow windows
- **WHEN** Map is shown at 960 × 720, 1,081 × 720 and 1,920 × 1,080
- **THEN** the map fills the main column, any item card or review notice floats within it, with no "Active map", "Marker preferences", "Manual item search" or "Map saved-file inputs" panel

#### Scenario: Inspector closes over a loaded map
- **WHEN** the inspector is closed, or the window crosses 1080 px, while a map is zoomed in
- **THEN** the same map stays mounted and keeps its zoom and pan position

#### Scenario: Card, notice and map controls share the top band
- **GIVEN** a floor deck, map actions and a current item, with a pending scan review in a separate case
- **WHEN** the measured band fits one card row, then only two rows, then neither
- **THEN** the card uses one row, two rows, or the full-width top fallback respectively. The fallback moves the picker, floor deck and map actions below the entire stack; when the available width narrows further, the card uses three rows and the notice wraps its words above its own action row. Only the name and source may truncate, and controls stay reachable in their visible layout

#### Scenario: Card beside selected pin actions
- **WHEN** the Map card and a saved pin's actions are both shown
- **THEN** both stay operable with the floor deck and map actions, and the map attribution stays visible

## ADDED Requirements

### Requirement: The floor rail exposes floors and stays clear of marker bubbles
The rail SHALL scroll without moving the map, fade clipped edges, and count floors hidden or clipped there as "N more above" or "N more below". The compact line SHALL show the current floor, step buttons, Auto when on, and Expand. Collapse SHALL last for the mounted workspace; a new workspace SHALL start expanded. A marker bubble SHALL NOT overlap the floor rail.

#### Scenario: More floors than fit
- **WHEN** a tall floor list is shown in a short map viewport and scrolled into the middle
- **THEN** the rail shows both directional counts and fades, and scrolling the rail keeps the map pan and zoom unchanged

#### Scenario: All floors fit
- **WHEN** the viewport grows enough to fit every floor
- **THEN** neither overflow count nor fade is shown and no floor is clipped

#### Scenario: Collapse and expand
- **WHEN** the player collapses and then expands the rail
- **THEN** the compact line shows the current floor and only shows an Auto tag while Auto is on
- **AND** reopening shows the current floor without changing visibility or Auto

#### Scenario: The rail disappears and returns
- **WHEN** the player collapses the rail, visits a map without a rail or another area, and returns
- **THEN** the rail is still collapsed, but creating a new Map workspace starts expanded

#### Scenario: A marker bubble never overlaps the rail
- **WHEN** a selected marker has a bubble beside the Map card and focus moves from the canvas to the floor rail
- **THEN** the bubble is readable, Close is operable and the floor rail is unobscured. Moving focus does not change the selection or map view
- **AND** the first Escape returns from the floor rail to the canvas without any selection change, and repeats do nothing

## REMOVED Requirements

### Requirement: The rail exposes floors outside its viewport

**Reason:** The old popup overlap scenario no longer applies. The popup must not overlap the floor rail.

**Migration:** The replacement requirement retains the floor rail's scrolling, fades, counts and collapse rules, and tests non-overlap with a marker bubble.
