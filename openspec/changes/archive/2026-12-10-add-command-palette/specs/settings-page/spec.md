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

## ADDED Requirements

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
