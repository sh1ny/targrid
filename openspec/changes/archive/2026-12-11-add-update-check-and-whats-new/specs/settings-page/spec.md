# Spec Delta

## MODIFIED Requirements

### Requirement: General, Live scan and Map sections
General SHALL hold the theme choice, the game mode (PvP, PvE, Seasonal), the stamped app version and a separate Check for updates switch beside it. Live scan SHALL hold live scan on or off with its state, the scan key with its state, record scan frames with its status, and any live scan, hotkey, recording or timing log error. Maps SHALL hold Save marker filters and keep its existing effect.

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
