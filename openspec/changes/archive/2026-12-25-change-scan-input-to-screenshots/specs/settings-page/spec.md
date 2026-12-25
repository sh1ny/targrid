# Spec Delta

## MODIFIED Requirements

### Requirement: Settings opens as a page
The Settings rail item SHALL open Settings in place of the main column and inspector, with the rail, top bar and status bar still present. Back or Escape, after any higher layer closes, SHALL return to the opening area and restore the inspector. Selecting a working area on the rail SHALL close Settings to that area. The hidden areas SHALL stay mounted and leave the keyboard order.

#### Scenario: Open and go back
- **WHEN** the player opens Settings from the Map with Woods selected and presses "Back to Map"
- **THEN** the Map shows again with Woods selected, and the top bar and status bar stayed visible the whole time

#### Scenario: Inspector hidden while open
- **WHEN** the inspector is open on the Scanner and the player opens Settings, then presses Escape
- **THEN** the inspector is hidden and its toggle disabled with a tooltip saying why while Settings is open. After Escape the Scanner shows with the inspector open again

#### Scenario: Switch area from Settings
- **WHEN** Settings was opened from the Map and the player chooses Scanner on the rail
- **THEN** Settings closes and the Scanner shows

#### Scenario: Choose the area Settings was opened from
- **WHEN** Settings was opened from the Scanner and the player chooses Scanner on the rail
- **THEN** Settings closes and the Scanner shows; while Settings is open, only Settings is current on the rail

#### Scenario: Item search from Settings
- **WHEN** Settings is visible over any area and the player confirms a palette item
- **THEN** Settings closes to Scanner, the item becomes current, and the selection is recorded only once

#### Scenario: Escape with an unsaved invalid edit
- **WHEN** the player types "0:30" into the run-through length and presses Escape
- **THEN** Settings closes and the saved run-through length is unchanged

#### Scenario: Map keys while Settings is open
- **WHEN** a marker is selected on the Map and the player opens Settings from the rail and presses N, Enter, Delete and then Escape
- **THEN** no pin editor, marker list or confirm opens, Settings closes on Escape, and the Map shows with the same marker selected

#### Scenario: Escape with a valid edit
- **WHEN** the player types `D:\Shots` into the screenshot folder and presses Escape without leaving the field
- **THEN** Settings closes and `D:\Shots` is saved as the screenshot folder

#### Scenario: Scan while Settings is open
- **WHEN** Settings is open and a screenshot identifies an item
- **THEN** Settings stays open, and after Back the Scanner answer block or Map card shows that item if the opening area is Scanner or Map

#### Scenario: Settings action while open
- **WHEN** Settings is open and the player activates Settings on the rail again
- **THEN** Settings stays open at the same scroll position and no second Settings opens

#### Scenario: Back to Quests
- **GIVEN** Mechanic is current in Quests with a quest selected
- **WHEN** the player opens Settings, then presses "Back to Quests"
- **THEN** Quests shows Mechanic with the same quest selected

#### Scenario: Settings Back and Escape return focus
- **GIVEN** Map's overlay inspector was open when Settings opened from the rail
- **WHEN** Settings closes by Back or Escape
- **THEN** the inspector is still open, focus returns to the Settings rail item and the scrim-covered map is not in the keyboard order

### Requirement: Settings sections and their order
The page SHALL list, in its sidebar and in its scrolling column, the sections General, Item and map data, Local progress, Game files, Raid timers, Alerts, Maps, Shortcuts and Diagnostics, in that order. Choosing a section in the sidebar SHALL scroll it into view and move keyboard focus to it. Choosing Diagnostics SHALL also expand it.

#### Scenario: Sidebar order
- **WHEN** Settings opens
- **THEN** the sidebar lists the nine sections in the order above, followed by nothing else, and no section is named Tracker progress

#### Scenario: Jump to a section
- **WHEN** the player chooses Raid timers in the sidebar
- **THEN** the Raid timers section title is in view and holds keyboard focus

#### Scenario: Jump to Alerts
- **WHEN** the player chooses Alerts in the sidebar
- **THEN** the Alerts section title is in view and holds keyboard focus

#### Scenario: Jump to Shortcuts
- **WHEN** the player chooses Shortcuts in the sidebar
- **THEN** the Shortcuts section title is in view and holds keyboard focus

#### Scenario: Jump to Diagnostics
- **WHEN** Diagnostics is collapsed and the player chooses it in the sidebar
- **THEN** Diagnostics is expanded and in view

#### Scenario: Old preference present
- **WHEN** the saved switch is on or the saved key is invalid
- **THEN** neither sidebar nor page has a Live scan entry, replacement section, message or link

## ADDED Requirements

### Requirement: Settings row layout and controls
Each setting SHALL be one row: its name, a one-line explanation, and its control on the right. On/off settings SHALL use the toggle switch of DESIGN.md X13, and the whole row SHALL toggle it. The column SHALL be at most 720px wide, with the page title in the Literata Display role and section titles in the Literata Title role.

#### Scenario: Toggle by row
- **WHEN** the player clicks the name of the "Follow logs" row
- **THEN** Follow logs changes and is saved

#### Scenario: Wide window
- **WHEN** the window is 1920px wide
- **THEN** the settings column is no wider than 720px

#### Scenario: Second switch while saving
- **GIVEN** a save of Follow logs is still in progress
- **WHEN** the player toggles Save marker filters and the first save finishes
- **THEN** both new values are saved without another click

### Requirement: Settings keeps all current controls reachable
Each of the following controls SHALL have a row on the page, with the same effect and the same enabled and disabled rules except that saving another preference SHALL NOT disable an otherwise enabled preference edit: theme, game mode, refresh item data, refresh map data, game log folder, screenshot folder, follow logs, save marker filters, every raid timer setting, and Diagnostics. No other screen SHALL open the Settings dialog.

#### Scenario: All controls present
- **WHEN** Settings opens
- **THEN** each control in the list above is on the page, and no control mentions a Tracker token, Tracker progress or Refresh progress

#### Scenario: Unavailable folder
- **WHEN** the screenshot folder is missing or inaccessible
- **THEN** Game files and the Screenshots slot still explain the problem with their existing words; no key, recording or switch row appears

### Requirement: Shortcuts saves six Map bindings without a scan key reservation
The Shortcuts section SHALL use six X12 rows with Geist key dropdowns. The Settings writer SHALL save one action per edit and publish only after success. Map edits SHALL refuse conflicts with a key already assigned or reserved, name the action that holds it, and keep the previous binding. Keep `Single keys work when no text field has focus. Press ? to see the shortcuts.` No mention of a freed key or screenshot key SHALL appear. Invalid stored shortcut values SHALL fall back without losing unrelated preferences.

#### Scenario: Existing preferences retain today's keys
- **WHEN** preferences without shortcut fields are loaded
- **THEN** each action has its existing default and all previously saved settings remain in force

#### Scenario: Future keys are reserved without acting
- **WHEN** the player tries to assign T or 6 to a map action, then presses each key outside Settings
- **THEN** Settings names Raid clock or Loadout as the action holding the key, and neither key runs an action

#### Scenario: A binding takes effect only after a successful save
- **WHEN** the player chooses a free key and the write is held, then committed, then the app reopens with those preferences
- **THEN** only the edited dropdown shows the pending choice, only the old shortcut works before commit, and the new binding is used after commit and reopening

#### Scenario: A failed shortcut write keeps the committed key
- **WHEN** a write fails after the player selects a free key
- **THEN** the dropdown returns to the saved key unless a newer edit is pending, the saved key remains in use, and a message at that row reports the failure

#### Scenario: Conflicts name the action on Map
- **WHEN** a player tries to bind an occupied fixed, reserved or assigned key to a Map action
- **THEN** the edit is refused, the previous settings remain in effect, the named conflict is visible in that row and no registration occurs

#### Scenario: Two queued edits cannot claim a single key
- **WHEN** a map shortcut and another map shortcut try to claim the same available key while a save is in flight
- **THEN** the first claim that commits owns the key, the later conflicting edit is refused, and the dispatcher uses only the committed assignment

#### Scenario: Corrupt shortcut data does not corrupt other preferences
- **WHEN** stored shortcuts include an unknown value or a duplicate
- **THEN** the bad values fall back without introducing a conflict, and unrelated preferences are preserved

#### Scenario: Old reservation released
- **WHEN** the old key was F9 and it is otherwise available
- **THEN** a Map action can keep or acquire F9 without conflict or changes to other saved actions

### Requirement: General and Maps sections
General SHALL hold the theme choice, the game mode (PvP, PvE, Seasonal), the stamped app version and a separate Check for updates switch beside it. Maps SHALL hold Save marker filters and keep its existing effect.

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

## REMOVED Requirements

### Requirement: General, Live scan and Map sections

**Reason**: The middle section has no remaining controls.
**Migration**: Keep General and Maps. Use Game files for folders and Diagnostics for timing log errors.

### Requirement: Settings rows

**Reason**: There is no scan key picker to disable during a save.
**Migration**: Keep the existing row layout and toggle behavior for the remaining settings.

### Requirement: Every setting stays reachable

**Reason**: Live scan and scan key controls are removed.
**Migration**: Use Game files for the screenshot folder and Diagnostics for timing log errors.

### Requirement: Shortcuts saves six map bindings without key conflicts

**Reason**: The application no longer registers a scan key.
**Migration**: Keep Map shortcut conflict checks without reserving the former scan key.
