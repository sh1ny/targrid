# Spec Delta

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
- **WHEN** a scan key rebind is still saving and the player returns to the Live scan section
- **THEN** the scan key picker stays disabled until the rebind finishes and no recording control appears

#### Scenario: Second switch while saving
- **GIVEN** a save of Follow logs is still in progress
- **WHEN** the player toggles Save marker filters and the first save finishes
- **THEN** both new values are saved without another click

### Requirement: General, Live scan and Map sections
General SHALL hold the theme choice, the game mode (PvP, PvE, Seasonal), the stamped app version and a separate Check for updates switch beside it. Live scan SHALL hold live scan on or off with its state, the scan key with its state, and any live scan, hotkey or timing log error. Maps SHALL hold Save marker filters and keep its existing effect.

#### Scenario: Game mode
- **WHEN** the player chooses PvE in General
- **THEN** the app's mode becomes PvE and the top bar mode chip shows PvE

#### Scenario: General shows version and update consent
- **WHEN** a stamped build opens General with no update preference
- **THEN** the build's full version is visible and Check for updates is off; its explanation names GitHub and states that Targrid does not download or install updates

#### Scenario: Saving update consent fails
- **WHEN** the player changes Check for updates but the save fails
- **THEN** the switch returns to the previous saved choice, the existing Settings failure is shown and no update check starts from the failed change

#### Scenario: Another instance saves an unrelated setting
- **WHEN** Check for updates is saved off in one instance and a second instance, still showing it on, then saves a different setting
- **THEN** the stored preference stays off, the second instance shows it off after that save, and no update request is sent

#### Scenario: Scan key refused
- **WHEN** the player picks a scan key that cannot be registered
- **THEN** the Live scan section shows the hotkey error and the key still in force

#### Scenario: Live scan unavailable
- **WHEN** live scan is unavailable
- **THEN** the Live scan section says it is unavailable and why

#### Scenario: Ready with a saved key
- **WHEN** Live scan is ready with F9 registered and the player opens its Settings section
- **THEN** the section shows "Live scan" above "Scan key", "Live scan is ready" and "F9 scans at the cursor", with no Record scan frames row, counts or folder

### Requirement: Every setting stays reachable
Each of the following controls SHALL have a row on the page, with the same effect and the same enabled and disabled rules except that saving another preference SHALL NOT disable an otherwise enabled preference edit: theme, game mode, refresh item data, refresh map data, game log folder, screenshot folder, follow logs, save marker filters, every raid timer setting, live scan, scan key, and Diagnostics. No other screen SHALL open the Settings dialog.

#### Scenario: All controls present
- **WHEN** Settings opens
- **THEN** each control in the list above is on the page, and no control mentions a Tracker token, Tracker progress or Refresh progress

#### Scenario: Disabled rule kept
- **WHEN** Live scan is off and no key change is pending
- **THEN** the player can still choose a scan key and no recording switch appears, even disabled
