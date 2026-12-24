# Spec Delta

## ADDED Requirements

### Requirement: Imports preserve local folders and log preferences
An import SHALL NOT change the game log folder, screenshot folder or follow-game-logs switch, whether or not "Replace" is chosen. When no settings were stored before the import, those fields SHALL take their defaults. Stored and imported `liveScan` and `scanHotkey` SHALL be ignored silently and omitted from writes. Keep the existing import dialog’s historical list including “hotkey”.

#### Scenario: Replace ignores obsolete keys
- **WHEN** the stored settings have live scan on and scan hotkey F8, and the user imports a settings file with "Replace" chosen
- **THEN** neither setting is saved or applied, and the imported mode, map and marker filters are in use

#### Scenario: Replace keeps input folders
- **WHEN** the stored settings name a game log folder and a screenshot folder and follow game logs is off, and the user imports with "Replace" chosen
- **THEN** both folders and the follow switch are unchanged

#### Scenario: Import with no stored settings
- **WHEN** no settings were stored and the user imports a settings file
- **THEN** follow game logs is on

#### Scenario: Imported Tracker switch is ignored
- **WHEN** the imported settings file has `TrackerProgressEnabled` set to true
- **THEN** the import succeeds, its preview does not mention Tracker progress, and no saved setting holds the Tracker switch

#### Scenario: Malformed old fields
- **WHEN** saved switch and scan key have unexpected types and another preference is edited
- **THEN** the save omits both obsolete fields, preserves unrelated values and creates no reservation or warning

## REMOVED Requirements

### Requirement: An import never changes this computer's own inputs

**Reason**: The live scan switch and key are obsolete.
**Migration**: Ignore both values and retain local folders and the follow-logs choice.
