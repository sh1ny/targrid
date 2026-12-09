# Spec Delta

## MODIFIED Requirements

### Requirement: Marker selection opens one bubble
The map SHALL show one marker information bubble when an eligible built-in marker is selected by pointer, marker browser or accessibility action and its onscreen anchor has room for a compact bubble. Selecting another marker SHALL replace its contents without changing the map view. The selection SHALL remain when the bubble has no room.

#### Scenario: Select a marker
- **WHEN** a player selects an eligible marker by clicking its badge, choosing it in the marker browser, or activating its accessibility target
- **THEN** one bubble shows that marker and the map view does not move

#### Scenario: Overlapping badges
- **WHEN** multiple eligible badges are within the inclusive hit radius at equal distance from a pointer selection
- **THEN** the topmost painted badge is selected; a strictly nearer eligible badge wins regardless of paint order

#### Scenario: Replace selection
- **WHEN** a player selects a different eligible marker while a bubble is open
- **THEN** the bubble shows the new marker and no bubble for the previous marker remains

#### Scenario: Stale browser result
- **WHEN** map content changes while the marker browser is open and the player chooses an old result
- **THEN** the old marker is not selected and no stale bubble appears

#### Scenario: No room for even the compact bubble
- **WHEN** an onscreen selected marker's bubble cannot fit in any permitted region, including the fallback
- **THEN** the marker stays selected, no bubble is drawn, and the same read-only summary the bubble would show appears above the current Markers controls; when space returns the summary goes away and the bubble returns. Escape or a click on empty space clears the selection

### Requirement: Bubble tracks the badge within the viewport
The bubble SHALL stay fixed in screen size across zoom and use the nearest region with room for its compact minimum in both dimensions. It SHALL reserve the left and right controls and, where possible, the top answer and bottom stacks. It SHALL prefer above the anchor, then below, clamp, tether when displaced and scroll long content.

#### Scenario: Pan and zoom
- **WHEN** a selected marker remains onscreen while the player pans or zooms
- **THEN** the bubble follows its projected badge, stays inside the viewport and retains its screen-size text

#### Scenario: Edge or small viewport
- **WHEN** a selected badge is near a viewport edge or its bubble cannot fit above it
- **THEN** the bubble uses space below where possible, is clamped inside the viewport and remains visibly tethered to the badge

#### Scenario: Long content
- **WHEN** the bubble's contents exceed its available height
- **THEN** the bubble stays within the viewport and the remaining contents can be scrolled into view

#### Scenario: Free region beside Map floats
- **WHEN** a marker is selected with a card and floor deck at 960 × 720, 1,081 × 720 and 1,920 × 1,080
- **THEN** the bubble uses a free region with 8 logical pixels of gap, and visible controls for the bubble, card, floor deck and map actions remain reachable by pointer and keyboard

#### Scenario: Bubble uses the top and bottom stack fallback
- **WHEN** there is no free region large enough for the compact bubble, but freeing the top and bottom stacks makes space
- **THEN** the bubble never covers the left or right columns, Close works by pointer or keyboard, and the displaced controls are out of pointer and keyboard order until the bubble closes
