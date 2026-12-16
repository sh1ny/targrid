# Spec Delta

## MODIFIED Requirements

### Requirement: Game files section
Game files SHALL hold the game log folder and the screenshot folder, each saved on Enter or when focus leaves the field, then the screenshot cleanup switch "Delete a raid's screenshots after it ends", saved as soon as it is toggled, with its last-result line under it, and Follow logs. An empty preference SHALL use the existing automatic location. Each row SHALL show the effective path when known and its current folder status, with Change and a way to restore automatic selection. A folder save that fails SHALL keep the typed text and show that it was not saved.

#### Scenario: Save a folder on Enter
- **WHEN** the player types `D:\Shots` in the screenshot folder and presses Enter
- **THEN** `D:\Shots` is saved as the screenshot folder

#### Scenario: Save on leaving
- **WHEN** the player types a game log folder and moves focus to another row
- **THEN** that folder is saved

#### Scenario: Save fails
- **WHEN** saving a typed folder fails
- **THEN** the field keeps the typed text, says it was not saved, and the folder in use is unchanged

#### Scenario: The cleanup switch sits under the screenshot folder
- **WHEN** the player opens Game files
- **THEN** the cleanup switch follows the screenshot folder row and is off until the player switches it on

#### Scenario: Switching cleanup on
- **WHEN** the player switches cleanup on
- **THEN** the setting is saved at once and Follow logs and both folders are unchanged

#### Scenario: Folder and newest file found
- **WHEN** the effective folder is readable and contains a file the app reads
- **THEN** the row shows its path and the age of the newest matching file, and the check does not write or read file contents

#### Scenario: No path discovered
- **WHEN** automatic discovery finds no folder
- **THEN** the row shows Folder not found without a path and keeps Change available

#### Scenario: A saved folder is missing
- **WHEN** the effective folder path is known but does not exist
- **THEN** the row shows the path and “Folder not found”, and Game files has an attention dot

#### Scenario: A folder is unreadable
- **WHEN** a check cannot read the effective folder
- **THEN** the row shows “Could not read folder” and Game files has an attention dot

#### Scenario: Cancel folder selection
- **WHEN** the player chooses Change and cancels the folder chooser
- **THEN** the saved choice and effective folder do not change

#### Scenario: Return to automatic
- **WHEN** the player chooses Use automatic from a custom folder and the save succeeds
- **THEN** the stored choice becomes empty and the row reads the effective automatic path and status

#### Scenario: Folder resolution is pending
- **WHEN** Settings opens before automatic discovery finishes
- **THEN** the row shows “Checking…” and does not add an attention dot

#### Scenario: Replace a stalled log folder
- **WHEN** the first scan of the old log folder has not returned and a new folder is saved
- **THEN** the row shows the new path and its check starts without waiting for the old scan

#### Scenario: Change after typing a draft
- **WHEN** the player types a folder, activates Change without pressing Enter, and picks another folder
- **THEN** the typed folder is saved before the chooser opens, and the picked folder is then saved and shown

#### Scenario: Recheck or changed preference
- **WHEN** the same effective folder is being rechecked
- **THEN** its last result stays visible; an earlier check cannot replace a result for a newly selected folder

### Requirement: Item and map data section
Item and map data SHALL show a table with Data, Age, Source and an action column for data whose age Targrid records, including item and map data, with their separate refresh actions. Each refresh SHALL be disabled while it runs or while no game mode is known, and Refresh map data also while no map data is available. The catalog failure banner's "Refresh" SHALL replace that row's ordinary Refresh item data action while the banner is shown. A failed refresh SHALL appear inline in plain words.

#### Scenario: Refresh map data
- **WHEN** the mode is PvP and the player presses Refresh map data
- **THEN** the button reads "Refreshing map data…" and is disabled until the refresh ends

#### Scenario: Unknown mode
- **WHEN** no game mode is known
- **THEN** both refresh buttons are disabled and the section points the player to the mode control

#### Scenario: No map data available
- **WHEN** a game mode is known but no map data is available
- **THEN** Refresh map data is disabled, Refresh item data is enabled, and the map data notice says what to check instead of offering a request that cannot run

#### Scenario: Map data refresh fails
- **WHEN** the map data refresh fails
- **THEN** a banner says the map data refresh failed, the map keeps the data it had, and the existing Refresh map data control remains its retry when enabled

## ADDED Requirements

### Requirement: Settings navigation distinguishes problems from status
The Settings sidebar SHALL be 220 logical pixels wide with a line icon per section. The Game files entry SHALL show an attention dot for a missing or unreadable folder, and Item and map data SHALL show one for a current data problem, including stale item data. Neither SHALL show a dot merely for loading or a healthy state.

#### Scenario: Missing folder and stale data
- **WHEN** a game folder is missing and item data is out of date
- **THEN** the Game files and Item and map data entries have attention dots

#### Scenario: Empty but readable folder
- **WHEN** a folder exists but has no matching files
- **THEN** its row says it was found and does not add an attention dot
