## MODIFIED Requirements

### Requirement: Map shortcuts step floors and reach the rail
With Targrid's window focused and primary focus on the Map canvas or focus in the floor rail, the saved floor bindings SHALL step without wrapping, toggle Auto when offered, and focus the rail when present. Their defaults SHALL be Page Up, Page Down, A and F respectively. With no rail these shortcuts SHALL do nothing. A step SHALL show and announce its destination and position in the stack. A successful step SHALL turn Auto off and select only its destination, keeping the base drawn on additive maps. The saved Jump to player and Fit map bindings SHALL act on the canvas only, with C and Home as their defaults. Fixed Map and rail navigation keys SHALL keep their existing scopes and behavior.

#### Scenario: Step with multiple overlays active
- **WHEN** the player presses the saved Floor down key from the highest active overlay on an additive map, and a floor exists below it
- **THEN** the next lower floor is current, every other non-base floor is hidden, and the base remains drawn
- **AND** a short toast names the destination and its position counted from the lowest floor, and is exposed as a live region

#### Scenario: At the end of the floor stack
- **WHEN** the player tries to step past the top or bottom floor
- **THEN** the floor selection and Auto are unchanged and the corresponding step button is disabled

#### Scenario: Shortcuts outside the map
- **WHEN** a text input, a control inside a marker popup, another unrelated control or another window has focus
- **THEN** the shortcut keys do not change the Map or floor rail

#### Scenario: No rail accepts floor shortcuts
- **WHEN** the canvas has focus while the current map has no rail
- **THEN** none of the four saved floor shortcuts changes selection, moves focus or shows a floor toast

#### Scenario: Canvas uses the rebound fit and player keys
- **WHEN** the player changes Jump to player and Fit map, then uses their old and new keys on the focused canvas
- **THEN** only the new keys centre and fit the map; Home still navigates inside the focused floor list
