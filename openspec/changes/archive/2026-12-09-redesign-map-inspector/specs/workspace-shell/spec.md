# Spec Delta

## MODIFIED Requirements

### Requirement: Inspector preserves the workspace
The 352 logical pixel inspector SHALL start open above 1,080 logical pixels and closed otherwise, initialized once per session. Resizing SHALL preserve open state: it docks above the threshold and overlays the main column with a dismissible scrim at or below it, with width at most 86% of that column. Its body SHALL scroll independently. The covered area SHALL stay mounted and leave the keyboard order. The sheet SHALL respect reduced motion. Settings hides it without resetting it. The Map inspector SHALL have Raid, Plan, Markers and Pins tabs, in that order, with Raid selected initially. The selected tab SHALL persist for the shell session. Plan SHALL be selectable and have no body content or count until raid planning ships. Pins SHALL show the selected map's saved-pin count after its name when the count is nonzero, in tabular Geist with thousands separators and Ink Tertiary. A Map overlay SHALL focus the current tab on entry unless the opener names a destination inside it.

#### Scenario: Docked details
- **WHEN** the inspector is open on Scanner in a wide window
- **THEN** it shows Recent items and the Live scan note beside the main column and no Inspection details, Requirements or Sources panel

#### Scenario: Resize with open details
- **WHEN** an open inspector crosses the threshold to become an overlay and Escape closes it
- **THEN** focus enters the sheet on crossing, then returns to the eligible opener or area region on close, and selection, optional uses and the map viewport are unchanged

#### Scenario: Scanner history leads the inspector
- **WHEN** Scanner's inspector opens with recent items
- **THEN** Recent items is first, its rows size to their content and retain lazy image leases

#### Scenario: Initial inspector state follows window width
- **WHEN** a new shell opens above 1,080 or at or below 1,080 logical pixels
- **THEN** its inspector starts open or closed respectively, and resizing after a toggle preserves that chosen state

#### Scenario: Map inspector holds working lists
- **WHEN** the player opens the Map inspector with an item selected, switches to Markers and visits Scanner and back
- **THEN** the Geist tabs read Raid, Plan, Markers, Pins in order, Markers is still current, and no requirements, sources or item history are in the Map inspector

#### Scenario: Plan stays empty
- **WHEN** the player selects Plan with matched extracts, started quests and saved pins present
- **THEN** the header remains operable, Plan is current and the body has no content or focusable plan action

#### Scenario: Map tab survives changes to the workspace
- **WHEN** the player closes and reopens the Map inspector, visits Settings and back, or switches the selected map while Pins is current
- **THEN** Pins is still current and shows only the selected map's pins

#### Scenario: Saved-pin count follows the selected map
- **WHEN** one map has 1,234 saved pins and the player switches to a map with none
- **THEN** Pins shows 1,234 on the first map and no number on the second, regardless of the Saved pins marker switch or the marker search

#### Scenario: Overlay focuses the current Map tab
- **WHEN** the player opens the Map inspector overlay normally or a docked Map inspector becomes an overlay with Pins current and focus outside the inspector
- **THEN** Pins receives focus and the map is not in the keyboard order; Show filters instead focuses Find markers when it opens Markers

#### Scenario: Focus returns to the current Map tab
- **WHEN** Pins is current in an open Map overlay and the player switches to Scanner and back, or returns from Settings after the opener was removed
- **THEN** Pins, not Raid, has focus when no eligible opener takes it

#### Scenario: Quests without quest data
- **WHEN** the player opens Raid in a mode without a task catalog
- **THEN** the objective section explains why it cannot show quests, with no objective controls, and the extracts remain available

#### Scenario: Quests inspector follows the selection
- **WHEN** the inspector is open on Quests and the player selects a quest and clears the selection
- **THEN** it shows the selected quest's details or reward filter matches as specified by quest-tree, then "No quest selected" when neither applies, and never Scanner history or Map lists

#### Scenario: Focus goes to the top layer
- **WHEN** an open menu or search results cover an overlay inspector and the player presses Escape, then presses it again with focus in the sheet
- **THEN** the first press closes only the higher layer, the second closes only the inspector, and neither acts on Map or Scanner underneath
