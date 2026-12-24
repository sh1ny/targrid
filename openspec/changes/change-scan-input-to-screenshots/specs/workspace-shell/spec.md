# Spec Delta

## MODIFIED Requirements

### Requirement: Inspector preserves the workspace
The 352 logical pixel inspector SHALL start open above 1,080 logical pixels and closed otherwise, initialized once per session. Resizing SHALL preserve open state: it docks above the threshold and overlays the main column with a dismissible scrim at or below it, with width at most 86% of that column. Its body SHALL scroll independently. The covered area SHALL stay mounted and leave the keyboard order. The sheet SHALL respect reduced motion. Settings hides it without resetting it. The Map inspector SHALL have Raid, Plan, Markers and Pins tabs, in that order, with Raid selected initially. The selected tab SHALL persist for the shell session. Plan SHALL be selectable and have no body content or count until raid planning ships. Pins SHALL show the selected map's saved-pin count after its name when the count is nonzero, in tabular Geist with thousands separators and Ink Tertiary. A Map overlay SHALL focus the current tab on entry unless the opener names a destination inside it.

#### Scenario: Docked details
- **WHEN** the inspector is open on Scanner in a wide window
- **THEN** it shows Recent items alone beside the main column and no Inspection details, Requirements or Sources panel

#### Scenario: Resize with open details
- **WHEN** an open inspector crosses the threshold to become an overlay and Escape closes it
- **THEN** focus enters the sheet on crossing, then returns to the eligible opener or area region on close, and selection, optional uses and the map viewport are unchanged

#### Scenario: Scanner history leads the inspector
- **WHEN** Scanner's inspector opens with recent items
- **THEN** Recent items is first, its rows size to their content and retain lazy image leases

#### Scenario: Initial inspector state follows window width
- **WHEN** a new shell opens above 1,080 or at or below 1,080 logical pixels
- **THEN** its inspector starts open or closed respectively, and resizing after a toggle preserves that chosen state

#### Scenario: Map inspector holds working lists
- **WHEN** the player opens the Map inspector with an item selected, switches to Markers and visits Scanner and back
- **THEN** the Geist tabs read Raid, Plan, Markers, Pins in order, Markers is still current, and no requirements, sources or item history are in the Map inspector

#### Scenario: Plan stays empty
- **WHEN** the player selects Plan with matched extracts, started quests and saved pins present
- **THEN** the header remains operable, Plan is current and the body has no content or focusable plan action

#### Scenario: Map tab survives changes to the workspace
- **WHEN** the player closes and reopens the Map inspector, visits Settings and back, or switches the selected map while Pins is current
- **THEN** Pins is still current and shows only the selected map's pins

#### Scenario: Saved-pin count follows the selected map
- **WHEN** one map has 1,234 saved pins and the player switches to a map with none
- **THEN** Pins shows 1,234 on the first map and no number on the second, regardless of the Saved pins marker switch or the marker search

#### Scenario: Overlay focuses the current Map tab
- **WHEN** the player opens the Map inspector overlay normally or a docked Map inspector becomes an overlay with Pins current and focus outside the inspector
- **THEN** Pins receives focus and the map is not in the keyboard order; Show filters instead focuses Find markers when it opens Markers

#### Scenario: Focus returns to the current Map tab
- **WHEN** Pins is current in an open Map overlay and the player switches to Scanner and back, or returns from Settings after the opener was removed
- **THEN** Pins, not Raid, has focus when no eligible opener takes it

#### Scenario: Quests without quest data
- **WHEN** the player opens Raid in a mode without a task catalog
- **THEN** the objective section explains why it cannot show quests, with no objective controls, and the extracts remain available

#### Scenario: Quests inspector follows the selection
- **WHEN** the inspector is open on Quests and the player selects a quest and clears the selection
- **THEN** it shows the selected quest's details or reward filter matches as specified by quest-tree, then "No quest selected" when neither applies, and never Scanner history or Map lists

#### Scenario: Focus goes to the top layer
- **WHEN** an open menu or search results cover an overlay inspector and the player presses Escape, then presses it again with focus in the sheet
- **THEN** the first press closes only the higher layer, the second closes only the inspector, and neither acts on Map or Scanner underneath

## ADDED Requirements

### Requirement: Five status actions lead to Settings
The status bar SHALL group Screenshots and Logs on the left and Item data, Map data and Progress on the right. There SHALL be no sixth action, switch error strip or replacement. Each status action's destination SHALL remain on the Settings page. Item data SHALL use the catalog's own status and last successful download, not a quote. Each item SHALL expose full words to assistive technology even if space shortens them.

#### Scenario: Settings targets
- **WHEN** Screenshots, Logs, Item data, Map data or Progress is activated
- **THEN** Settings opens and focuses Game files for Screenshots and Logs, Item and map data for Item data and Map data, and Local progress for Progress

#### Scenario: Log and map data labels follow their authorities
- **WHEN** logs are being watched, become missing, and then cannot be read, and map data refreshes, completes or is unavailable
- **THEN** the labels use the existing log status words ("Logs watching folder", "Logs folder not found" and the applicable read or error words) and the existing map data source words prefixed with "Map data", or "Map data refreshing" while a refresh runs

#### Scenario: Settings target while the page is open
- **WHEN** Settings is open at General and Progress is activated
- **THEN** Local progress scrolls into view and receives focus; no second page opens

#### Scenario: Progress status words
- **WHEN** the effective mode is PvP and PvP's local progress can be read
- **THEN** the status bar says "Progress local" and contains no Tracker text

#### Scenario: Loading after a mode switch
- **WHEN** the player switches to PvE and its local progress has not been read yet
- **THEN** the status bar says "Progress loading", then "Progress local" once read

#### Scenario: Edit keeps the label
- **WHEN** the status bar says "Progress local" and the player ticks an objective
- **THEN** the status bar never says "Progress loading" during that re-read

#### Scenario: Progress unavailable
- **WHEN** the wipe history cannot be read or the effective mode is unknown
- **THEN** the status bar says "Progress unavailable"

#### Scenario: Status actions do not disappear at enlarged text
- **WHEN** the status words do not fit at 1,081 logical pixels at 150% text, or at 640 logical pixels
- **THEN** logs, map data and progress shorten in order, only as needed, then only Screenshots reduces to its dot; the scrolling fallback and dot preserve full accessible labels, pointer access and keyboard traversal

#### Scenario: Item data age is download age
- **WHEN** current catalog data was downloaded 14 minutes ago and the selected item has a newer Flea quote, then data becomes stale
- **THEN** the item reads "Item data 14 min old", then "Item data out of date"; the quote time does not affect it

### Requirement: Screenshots is the readiness display

The binding reference for changed regions is Mastermind `designs/targrid-m15-scan-ui/mockup.html` and `decisions.md` §§1–8 at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f`. Use existing theme roles in both rooms. The bar SHALL preserve existing Screenshots wording, hints, dot roles and Game files action in every state, including polling, reading, oversized and unreadable files. At 1240 and 560 px use a 28 px normal bar (minimum, allow scaling), canvas #0c0c0e, 1 px #ffffff12 top rule, 10 px side insets, 6 px gaps and item side padding, 6 px dots, Geist 11.5 weight 500 quiet #87837c, ink #e8e6e1 and warning #f0b49a in dark mode. Space separates the two groups before Item data.

| State | Visible words | Compact | Dot |
|---|---|---|---|
| No folder in use | `Not watching screenshots` | dot only | quiet |
| Folder missing | `Screenshot folder not found` | dot only | warning |
| Folder can't be opened | `Can't open the screenshot folder` | dot only | error |
| Ready, nothing read yet | `Watching screenshots · none yet` | dot only | ink |
| Ready | `Screenshots · last 12 s ago` | dot only | ink |

#### Scenario: Wide and compact
- **WHEN** a screenshot was read 12 seconds ago and width decreases
- **THEN** start with the ready words, preserve actual Logs wording such as `Logs watching folder`, shorten Logs, Map data, Progress one by one as needed, then reduce only Screenshots to its dot

#### Scenario: Compact folder failure
- **WHEN** a missing folder is represented by a dot
- **THEN** the warning dot still has the full tooltip, button semantics and full accessible words followed by the existing hint; activation opens Game files

## REMOVED Requirements

### Requirement: Status actions lead to their controls

**Reason**: The Live scan toggle and its save error are removed.
**Migration**: Keep Screenshots and Logs on the left and Item data, Map data and Progress on the right.
