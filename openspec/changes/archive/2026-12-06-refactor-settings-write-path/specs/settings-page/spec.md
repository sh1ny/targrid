# Settings page delta

## MODIFIED Requirements

### Requirement: Settings rows
Each setting SHALL be one row: its name, a one-line explanation, and its control on the right. On/off settings SHALL use the toggle switch of DESIGN.md X13, and the whole row SHALL toggle it. The column SHALL be at most 720px wide, with the page title in the Literata Display role and section titles in the Literata Title role.

#### Scenario: Toggle by row
- **WHEN** the player clicks the name of the "Follow logs" row
- **THEN** Follow logs changes and is saved

#### Scenario: Wide window
- **WHEN** the window is 1920px wide
- **THEN** the settings column is no wider than 720px

#### Scenario: Setting disabled while saving
- **GIVEN** live scan is off and a preference save is in progress
- **WHEN** the player tries to toggle Record scan frames
- **THEN** the control remains disabled and recording does not start

#### Scenario: Second switch while saving
- **GIVEN** a save of Follow logs is still in progress
- **WHEN** the player toggles Save marker filters and the first save finishes
- **THEN** both new values are saved without another click

### Requirement: Changes save as they are made
Every setting SHALL save when it is changed, with no Save button. Text fields SHALL save on Enter or when focus leaves them. Valid preference edits SHALL save in the order submitted, each changing only the requested values on top of the last successful save, plus any pending cooldown starts. An edited control that accepts further edits during its own save SHALL show its latest pending choice, while the rest of the app uses the last saved value. When a save fails, the last saved value SHALL remain in use. A switch, selector or slider SHALL return to that value unless it has a newer edit. A text field SHALL keep the typed text. A refused or failed save SHALL show a message under its row, and another queued success SHALL NOT clear that failure. A settings load notice or save error SHALL show at the top of the page.

#### Scenario: Switch saves at once
- **WHEN** the player turns Save marker filters off
- **THEN** it is saved without any further action

#### Scenario: Second mode change during a save
- **GIVEN** a save of PvE as the game mode is still in progress and no mode is detected from the logs
- **WHEN** PvP is submitted and the two saves finish
- **THEN** the modes are saved in that order, and both the saved and effective mode are PvP

#### Scenario: Second tap on the same switch
- **GIVEN** Follow logs is on and the player turns it off
- **WHEN** the player taps it again before the off save finishes
- **THEN** the switch shows on, both saves finish in order, and Follow logs is saved as on

#### Scenario: Reverse the pending game mode
- **GIVEN** PvP is saved, no mode is detected from the logs, and the player chooses PvE
- **WHEN** the player chooses PvP again before the PvE save finishes
- **THEN** the Settings control shows PvP, the rest of the app uses only committed modes, and the final saved and effective mode are PvP

#### Scenario: Retype the saved folder during a save
- **GIVEN** the game log folder A is saved and the player commits folder B
- **WHEN** the player changes the field back to A and leaves it before the B save finishes
- **THEN** both saves finish in order, the field shows A, and A is the saved game log folder

#### Scenario: A failed first save does not discard the next edit
- **GIVEN** a save of the screenshot folder is waiting behind a save of the game log folder
- **WHEN** the game log folder save fails and the screenshot folder save succeeds
- **THEN** the game log folder save reports failure, the old game log folder remains in use, and the new screenshot folder is saved

#### Scenario: Another queued save does not clear a failure
- **GIVEN** a Follow logs save fails while a Save marker filters edit waits for it
- **WHEN** Save marker filters saves successfully
- **THEN** Follow logs shows its previous value, Save marker filters shows its new value, and the Follow logs failure remains visible

#### Scenario: Settings could not be read
- **WHEN** the saved settings could not be read at startup
- **THEN** the top of the page shows the load notice

### Requirement: Every setting stays reachable
Every control the Settings dialog had SHALL have a row on the page, with the same effect and the same enabled and disabled rules except that saving another preference SHALL NOT disable an otherwise enabled preference edit: theme, game mode, refresh item data, refresh map data, game log folder, screenshot folder, follow logs, save marker filters, every raid timer setting, live scan, record scan frames, scan key, and Diagnostics. No other screen SHALL open the Settings dialog.

#### Scenario: All controls present
- **WHEN** Settings opens
- **THEN** each control in the list above is on the page, and no control mentions a Tracker token, Tracker progress or Refresh progress

#### Scenario: Disabled rule kept
- **WHEN** live scan is off
- **THEN** record scan frames is disabled, as it was in the dialog
