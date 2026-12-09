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
- **WHEN** Settings was opened from Map, Scanner or Quests and the player confirms an item in the top bar's item search
- **THEN** Settings closes to Map with the item card when opened from Map, or to Scanner with the answer when opened from Scanner or Quests. The selection is recorded only once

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

### Requirement: General, Live scan and Map sections
General SHALL hold the theme choice, the game mode (PvP, PvE, Seasonal) and the app version. Live scan SHALL hold live scan on or off with its state, the scan key with its state, record scan frames with its status, and any live scan, hotkey, recording or timing log error. Maps SHALL hold Save marker filters and keep its existing effect.

#### Scenario: Game mode
- **WHEN** the player chooses PvE in General
- **THEN** the app's mode becomes PvE and the top bar mode chip shows PvE

#### Scenario: Scan key refused
- **WHEN** the player picks a scan key that cannot be registered
- **THEN** the Live scan section shows the hotkey error and the key still in force

#### Scenario: Live scan unavailable
- **WHEN** live scan is unavailable
- **THEN** the Live scan section says it is unavailable and why
