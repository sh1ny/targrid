# settings-page Specification

## Purpose
Defines the Settings page: one place where every Blackgrid setting lives, how it opens and closes beside the Map and Scanner, its sections and their order, and how changes are saved.

## Requirements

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
- **WHEN** Settings is open and live scan accepts an item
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
The page SHALL list, in its sidebar and in its scrolling column, the sections General, Live scan, Item and map data, Local progress, Game files, Raid timers, Alerts, Maps, Shortcuts and Diagnostics, in that order. Choosing a section in the sidebar SHALL scroll it into view and move keyboard focus to it. Choosing Diagnostics SHALL also expand it.

#### Scenario: Sidebar order
- **WHEN** Settings opens
- **THEN** the sidebar lists the ten sections in the order above, followed by nothing else, and no section is named Tracker progress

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

### Requirement: Diagnostics starts collapsed each time
Diagnostics SHALL be the last section, and SHALL be collapsed each time the page opens, whatever state it had when the page last closed.

#### Scenario: Reopen
- **WHEN** the player expands Diagnostics, goes back to the Map and opens Settings again
- **THEN** Diagnostics is collapsed

#### Scenario: Open at a section
- **WHEN** Settings opens at Local progress from the status bar
- **THEN** Diagnostics is collapsed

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

### Requirement: Game files section
Game files SHALL show log and screenshot folders, then "Delete a raid's screenshots after it ends" with its last result below, then Follow logs. The cleanup switch SHALL save on toggle. Folder rows SHALL show the effective path when known, status, Change and a way to restore automatic. Paths SHALL save on Enter or loss of focus; an empty path uses the automatic location. A failed folder save SHALL keep the typed text and report that it was not saved.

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
Each of the following controls SHALL have a row on the page, with the same effect and the same enabled and disabled rules except that saving another preference SHALL NOT disable an otherwise enabled preference edit: theme, game mode, refresh item data, refresh map data, game log folder, screenshot folder, follow logs, save marker filters, every raid timer setting, live scan, scan key, and Diagnostics. No other screen SHALL open the Settings dialog.

#### Scenario: All controls present
- **WHEN** Settings opens
- **THEN** each control in the list above is on the page, and no control mentions a Tracker token, Tracker progress or Refresh progress

#### Scenario: Disabled rule kept
- **WHEN** Live scan is off and no key change is pending
- **THEN** the player can still choose a scan key and no recording switch appears, even disabled

### Requirement: Local progress section
Local progress SHALL hold one row per game mode (PvP, PvE, seasonal) showing its wipe's start date and last log folder read, "No wipe yet", or that the wipe is unavailable. Each row SHALL have "Replay game logs", with a date that defaults to the wipe's start, and "Start a new wipe", with a required start date. The section SHALL show the running read, or the last run's result.

#### Scenario: Wipe shown
- **WHEN** PvE's wipe started 2026-11-01 and its last folder read is `log_2026.11.10_19-12-03_1.3.0.0.48484`
- **THEN** the PvE row shows the start date 2026-11-01 and that folder name, and its replay date defaults to 2026-11-01

#### Scenario: No wipe yet
- **WHEN** seasonal mode has no wipe
- **THEN** its row says "No wipe yet" and its replay date has no default until the player picks one

#### Scenario: Last result shown
- **WHEN** a PvE replay has finished reading 12 folders, recording 9 task events and skipping 1 message for no mode
- **THEN** the section shows that result with the mode and the time it finished

### Requirement: Replay recovery is explicit
The section SHALL warn that closing Targrid stops replay and that the player must replay again from the same date to finish it. An interrupted or failed replay result SHALL show its original selected retry date.

#### Scenario: Replay recovery guidance
- **WHEN** a replay selected from October 20 fails or is interrupted
- **THEN** its result identifies October 20 as the retry date, and the section explains that closing Targrid stops replay and requires replaying again from the same date

### Requirement: Local progress actions are disabled with a reason
Replay game logs and Start a new wipe SHALL be disabled while the player is queued, loading or in a raid, while another catch-up, replay or new wipe is running, and while no game log folder is found, each with its reason beside the actions. Start a new wipe SHALL ask the player to confirm, naming the mode and the new start date.

#### Scenario: In a raid
- **WHEN** the raid lifecycle phase is in raid
- **THEN** both actions are disabled in every row and the section says they are not available during a raid

#### Scenario: Confirm a new wipe
- **WHEN** the player chooses Start a new wipe for PvP with date 2026-11-12
- **THEN** a confirmation names PvP and 2026-11-12, and no cycle is created unless the player confirms

#### Scenario: Confirmation cancelled
- **WHEN** the player cancels the new-wipe confirmation
- **THEN** PvP's active wipe is unchanged and nothing is read

### Requirement: Local progress holds a Your progress part
The Local progress section SHALL hold, after the wipe rows, a Your progress part for the app's effective mode, named in its title, with no mode choice of its own. It SHALL show the player's level, faction and edition, then trader loyalty, hideout stations and task search, each value with its set, clear and undo or redo actions. The section order SHALL NOT change.

#### Scenario: Shows the effective mode
- **WHEN** the app's effective mode is PvE and the player opens Local progress
- **THEN** Your progress is titled for PvE and shows PvE's values

#### Scenario: Effective mode changes while open
- **WHEN** the game's detected session mode changes from PvE to PvP while Your progress is open
- **THEN** it shows PvP's values, and an entry submitted while PvE was shown is recorded in PvE, never in PvP

#### Scenario: Unknown mode
- **WHEN** the effective mode is unknown
- **THEN** Your progress says to choose a game mode and offers no entry

#### Scenario: Mode without a wipe
- **WHEN** the chosen mode has no wipe
- **THEN** every value shows unknown and the part says the first entry starts a wipe, dated today or the current game session's date when that is earlier

### Requirement: Your progress values show their source
Each value SHALL show "From game logs" when its current winner is a log event, "Set by hand" when it is a manual event, and nothing when it is unknown. A failure SHALL show beside the value it concerns.

#### Scenario: Source shown
- **WHEN** task Debut was finished from the logs and level was set by hand
- **THEN** Debut shows "From game logs" and the level shows "Set by hand"

#### Scenario: Failure shown
- **WHEN** setting a station level fails with a storage failure
- **THEN** the station's row shows that failure and its previous value

### Requirement: Settings opens at the section a link names
A link that names a section (the status bar's Item data and Progress items, and any other) SHALL open the page with that section in view and focused. When the page is already open, the link SHALL scroll to that section without reopening the page.

#### Scenario: Status bar Progress
- **WHEN** the player activates the status bar's Progress item from the Scanner
- **THEN** Settings opens with Local progress in view and focused, and Back returns to the Scanner

#### Scenario: Already open
- **WHEN** Settings is open at General and the player activates the status bar's Item data item
- **THEN** Item and map data scrolls into view, and Back still returns to the area Settings was first opened from

### Requirement: Maps shows artwork installation progress

Maps SHALL offer artwork installation separately from Refresh map data and name tarkov.dev and GitHub before a player starts it. It SHALL show each map's installation progress and current availability in words. After failure it SHALL explain what is still usable and offer an explicit retry.

#### Scenario: Installation in progress
- **WHEN** a map has finished and the next map is downloading or preparing
- **THEN** Maps names both maps, shows the first is ready, shows the next map's current action, and does not offer a second install while this one runs

#### Scenario: Installation fails with a usable map
- **WHEN** Labyrinth's replacement fails and its earlier verified local generation is still usable
- **THEN** Maps names Labyrinth and the failure, says the earlier map is available, and allows a retry

#### Scenario: Installation fails without a usable map
- **WHEN** Labyrinth's download fails and no local generation is usable
- **THEN** Maps names Labyrinth and the failure, says the map is unavailable, and allows a retry

### Requirement: Item data failure reports the cause and what stayed available
The item data banner SHALL use the catalog's own failure message as its body. With a saved snapshot its title SHALL read "Item data out of date"; without one it SHALL read "No item data yet". A connection failure SHALL use the offline style. Refresh SHALL use the existing user-initiated refresh; displaying the banner SHALL NOT make a request or promise an automatic retry.

#### Scenario: An offline catalog refresh keeps a snapshot
- **WHEN** tarkov.dev cannot be reached and the current mode has saved item data
- **THEN** an inline neutral banner reads "Item data out of date" with the controller's unchanged failure and retention message, and offers only "Refresh" as the retry

#### Scenario: No cache and bad item data
- **WHEN** a known mode's catalog refresh fails with invalid or incomplete data and there is no snapshot
- **THEN** an inline error banner reads "No item data yet" with the controller's unchanged cause, and Refresh starts one existing manual refresh

#### Scenario: Saved item data cannot be opened
- **WHEN** the current mode's saved item data cannot be read and no download has failed
- **THEN** an inline error banner reads "No item data yet", says the saved item data could not be opened, and offers Refresh

#### Scenario: Stale status without a download failure
- **WHEN** the current mode is using a stale snapshot but no request failed
- **THEN** the section says the item data is out of date without reporting a connection or download failure

### Requirement: Shortcuts saves six map bindings without key conflicts
The Shortcuts section SHALL use six X12 rows with Geist key dropdowns. The Settings writer SHALL save one action per edit and publish only after success. Both rebind controls SHALL refuse conflicts with a key already assigned or reserved, name the action that holds it, and keep the previous binding. Live scan SHALL refuse an app-owned key before native registration. Invalid stored shortcut values SHALL fall back without losing unrelated preferences.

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

#### Scenario: Conflicts name the action in both directions
- **WHEN** a player tries to bind an occupied fixed, reserved, assigned or scan key to a Map action, or assigns an app-owned function key to Live scan
- **THEN** the edit is refused, the previous settings remain in effect, the named conflict is visible in that row and the scan refusal never reaches native registration

#### Scenario: Two queued edits cannot claim a single key
- **WHEN** a map shortcut and another map shortcut or scan rebind try to claim the same available key while a save is in flight
- **THEN** the first claim that commits owns the key, the later conflicting edit is refused, and the dispatcher and native registration cannot both use it

#### Scenario: Corrupt shortcut data does not corrupt other preferences
- **WHEN** stored shortcuts include an unknown value, a duplicate or a collision with the saved scan key
- **THEN** the bad values fall back without introducing a conflict, and unrelated preferences and the saved scan key are preserved

### Requirement: The sidebar shows the current Settings section
Settings SHALL mark one current section with the Segment On fill, an 8 px radius, Ink text and selected accessibility semantics. A click or link SHALL select its destination. On ordinary content scroll, select the last title at or above the top edge, General if none, or the last section at the bottom. Do not move keyboard focus on scroll.

#### Scenario: Scroll to another section
- **WHEN** the player scrolls the Settings content from General to Game files
- **THEN** the highlight and selected semantics move to Game files without moving focus

#### Scenario: Keyboard focus scrolls to another section
- **WHEN** keyboard focus scrolls the content until another section's title reaches the top edge
- **THEN** that section is highlighted and focus stays on the control

#### Scenario: Return to the top
- **WHEN** the player scrolls down and then back to the top of Settings
- **THEN** General holds the highlight and selected semantics

#### Scenario: Choose a section near the bottom
- **WHEN** the player chooses Shortcuts or Diagnostics and it cannot reach the top of the viewport
- **THEN** the chosen section still holds the highlight and selected semantics after scrolling stops

### Requirement: General and the mode chip share the active game mode
General SHALL show the active game mode when no save is pending. A mode chosen in General SHALL follow the same precedence rule as one chosen from the top bar. The help text SHALL explain that a choice stays until the game reports its mode again.

#### Scenario: Make a choice after detection
- **GIVEN** the game log last reported PvP
- **WHEN** the player chooses Seasonal in General and the save succeeds
- **THEN** General and the mode chip show Seasonal

#### Scenario: A later report replaces the choice
- **GIVEN** the current mode is a manual Seasonal choice
- **WHEN** the game writes a new PvP mode record
- **THEN** General and the mode chip show PvP

#### Scenario: General uses an available report
- **GIVEN** a saved Seasonal pick and a previously read PvP report
- **WHEN** the player chooses Use game log in General
- **THEN** PvP is active and the saved choice and time are cleared

#### Scenario: General uses the game log without a report
- **GIVEN** a saved pick and no recognized report in this run
- **WHEN** the player chooses Use game log in General
- **THEN** no mode is selected, the saved choice and time are cleared and the action is disabled

#### Scenario: Mode report arrives while the catalog is still loading
- **GIVEN** General saved a choice and its catalog has not finished loading
- **WHEN** a later valid report supplies another mode
- **THEN** General reflects the reported mode and does not show a save error for the choice that was committed

### Requirement: Settings navigation distinguishes problems from status
The Settings sidebar SHALL be 220 logical pixels wide with a line icon per section. The Game files entry SHALL show an attention dot for a missing or unreadable folder, and Item and map data SHALL show one for a current data problem, including stale item data. Neither SHALL show a dot merely for loading or a healthy state.

#### Scenario: Missing folder and stale data
- **WHEN** a game folder is missing and item data is out of date
- **THEN** the Game files and Item and map data entries have attention dots

#### Scenario: Empty but readable folder
- **WHEN** a folder exists but has no matching files
- **THEN** its row says it was found and does not add an attention dot
