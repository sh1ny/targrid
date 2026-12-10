## MODIFIED Requirements

### Requirement: Help lists the map controls
The help SHALL list the map's pointer and keyboard controls: drag or arrow keys to pan, wheel or `+`/`-` to zoom, the saved Fit map and Jump to player keys, Enter to browse markers, N or right-click to add a pin, Delete to remove the selected pin, Escape to clear selection on the canvas, and hovering an extract to show its area. It SHALL list the saved keys to step floors, toggle Auto and focus the floor rail, and Escape to return from the rail. It SHALL use the player-facing wording rules.

#### Scenario: Controls section content
- **WHEN** the help dialog is open
- **THEN** it lists each control above with its action

#### Scenario: Help uses committed bindings
- **WHEN** the Map help and shortcuts sheet are opened after the player changes the key for Fit map and a floor action
- **THEN** each view shows the saved keys instead of their defaults and both views agree

#### Scenario: Help text has no developer wording
- **WHEN** the help dialog's text is checked against the player-facing text rules
- **THEN** it contains no raw enum names, filter keys or internal identifiers such as `PmcExtracts`
