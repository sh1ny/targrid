# workspace-shell Specification

## Purpose
Makes the current item and keep/sell answer immediately visible on Map and Scanner while keeping detail and configuration reachable.

## Requirements

### Requirement: Answer precedes the workspace
Scanner SHALL show its answer block first: picture, name, verdict, reason, price block and Found in raid for the current item. Map SHALL show a floating card only for a current item with a decision, and a separate notice only for a pending correction. Neither answer SHALL show raw item IDs below the name. No other area or dialog SHALL show either answer. Map floats SHALL take no space while hidden and SHALL NOT take focus when shown.

#### Scenario: Answer first in both areas
- **WHEN** Scanner and Map are shown with a current item at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in either Ember room
- **THEN** Scanner's answer starts above Why, Prices and Scan evidence; on Map the card sits inside the viewport, with no answer block above the map

#### Scenario: No answer in other areas
- **WHEN** an item with a decision is current and the player uses Quests, Settings, Stats or Import
- **THEN** the area's visible contents or dialog show no item answer

#### Scenario: Missing item and long reason
- **WHEN** no item is selected, or an item's reason is too long for one line
- **THEN** Scanner retains its no-item state without a verdict, or wraps the complete reason without overflow respectively; Map shows no item card without a decision

#### Scenario: Price and stable normal height
- **WHEN** Scanner shows an ordinary single-line item, including a Check decision with available prices, with space for the wide answer layout
- **THEN** price and freshness are visible and the normal answer height matches the empty state and is at most 100 logical pixels; missing prices are explicit and long reasons or enlarged text can grow without truncation

#### Scenario: Found in raid sits beside the verdict
- **WHEN** Scanner shows a selected item at 1,920 × 1,080 with normal text size
- **THEN** its Geist Found in raid segmented control (Unknown, Yes, No) starts within 24 logical pixels of the verdict plate's right edge, their vertical centres are within 4 logical pixels, and the reason starts below both

#### Scenario: Provenance line
- **GIVEN** the current mode is PvP
- **WHEN** either area shows a scan accepted 12 seconds ago, an item corrected by hand 3 minutes ago, a manual selection and a history row saved in PvE 3 minutes ago in turn
- **THEN** its provenance line reads "Accepted scan · 12 s ago", "Corrected from a scan · 3 min ago · chosen by hand", "Chosen by hand" and "Current advice · saved 3 min ago in PvE", respectively

#### Scenario: Provenance age moves on
- **GIVEN** the answer shows a scan accepted just now and nothing else changes
- **WHEN** the clock passes 3 minutes and the periodic age update runs
- **THEN** the provenance line reads "Accepted scan · 3 min ago"

#### Scenario: Price block with both prices
- **GIVEN** an item with a Flea price of 21800, 2 slots, and Therapist at 9400
- **WHEN** Scanner shows the item at 1,920 × 1,080
- **THEN** its price block reads Flea "₽21,800" with "₽10,900 / slot", Trader "₽9,400" with "Therapist", and the freshness tag

#### Scenario: Long reason with Found in raid at 1300px
- **GIVEN** a Check item whose reason is 120 characters long
- **WHEN** Scanner is shown at 1300 × 870
- **THEN** the plate, control and price block are fully visible without overflow, the control follows the plate or wraps directly below it, and the reason wraps without truncation

#### Scenario: Price block without a Flea price
- **GIVEN** an item that cannot be sold on the Flea and has no trader cash offer
- **WHEN** Scanner shows the item
- **THEN** the Flea row reads "Can't be sold on the Flea", the Trader row reads "Price unavailable", and no freshness tag is shown

### Requirement: Selection semantics survive the new layout
The Scanner answer and Map card SHALL reflect one current inspection. Manual selection, correction, history, closing history and return to the latest scan retain their existing authority; Found in raid keeps its per-item reset, history and authority rules. Only Scanner SHALL expose Found in raid or the existing recovery actions. Opening Scanner from Map SHALL switch areas without selecting again, editing Found in raid, recording history or changing provenance.

#### Scenario: Selection changes across areas
- **WHEN** an item is selected by item search and the player switches between Map, Scanner and Quests
- **THEN** Map and Scanner show the same current inspection and verdict, only Scanner shows the Found in raid control, and Quests has no answer

#### Scenario: History and later rejected scan
- **WHEN** history is inspected or a later scan is rejected after an accepted scan
- **THEN** history isolation and accepted-item retention still apply, and no rejected candidate is shown as an accepted answer

#### Scenario: Open in Scanner preserves the inspection
- **GIVEN** an answer visible on Map with a manually overridden Found in raid value
- **WHEN** the player activates Open in Scanner
- **THEN** Scanner opens with the same item, Found in raid override, provenance and history

#### Scenario: Map card dismissal survives a projection change
- **GIVEN** the Map card was dismissed by its close button or Escape
- **WHEN** the same inspection is reprojected after a Found in raid edit, catalog refresh, same-mode import with no open history row, or mode change, or time passes
- **THEN** the dismissal is retained and the same inspection does not reappear

#### Scenario: A new inspection replaces dismissal
- **GIVEN** a dismissed Map card
- **WHEN** the player makes a manual pick, returns to a scan, opens a history row, picks a correction or a scan is accepted, even for the same item
- **THEN** Map shows the new inspection's card when it has a decision

#### Scenario: Closing a history row restores the live item's card
- **GIVEN** a manually picked live item preceded the open history row and the history item's Map card was dismissed
- **WHEN** the player closes the open history row in Scanner and returns to Map
- **THEN** the live item becomes current, its card is visible if it has a decision, and history gains no entry. Closing history when no row is open changes nothing

#### Scenario: Closing history opened after a scan
- **WHEN** a scan is accepted for item B, a history row for item C is opened and the player closes it in Scanner
- **THEN** no item is current, Map shows no item card, and Scanner offers Back to latest scan

### Requirement: Top bar keeps navigation and timers reachable
The top bar SHALL span the frame and show the hex logo over the rail, the wordmark when it fits, the area's view tabs or name, Search, the enabled raid timers chip, mode chip and labelled Inspector toggle in that order, except the toggle is absent on Quests Progress. Search SHALL be a palette opener styled as the X11 field, at most 480 logical pixels, with its compact button at narrow widths. Game mode SHALL open the existing mode menu. Enabled timers SHALL retain their settings and calculations. The bar SHALL compact and wrap in the order specified by X11 and X16.

#### Scenario: Wide navigation
- **WHEN** the wide shell is shown with all timers enabled
- **THEN** the chip has all three timers, mode and the labelled Inspector end the top bar, the toggle's tooltip is "Inspector (I)" and its pressed state matches the open inspector, and Stats, Import and Settings are on the rail

#### Scenario: Narrow navigation and disabled timers
- **WHEN** the window is 960 × 720 and one timer is hidden
- **THEN** the remaining timers and controls are reachable on one line without horizontal page scrolling; no hidden timer appears

#### Scenario: Anchored search results and explicit selection
- **WHEN** the player opens Search in the full or compact top bar and types a query
- **THEN** the same focused modal shows results rather than an anchored list. The top bar remains a button and typing does not record an inspection

#### Scenario: Confirmed item picks lead to a visible answer
- **WHEN** the player confirms a palette item on Map, Scanner or Quests
- **THEN** Map stays on Map and shows the new item's card, Scanner stays on Scanner and shows its answer, and Quests opens Scanner with the new item

#### Scenario: Tools reach the right edge on a very wide window
- **WHEN** the top bar is shown at widths 1,920, 2,560 and 3,440 with all timers enabled and with all hidden
- **THEN** Search is at most 480 logical pixels and starts after the area context, unused space is between Search and the right tools, and the Inspector stays at the same right inset with and without timers

#### Scenario: Wide tools alignment
- **WHEN** the width is 1,081 at 150% text or 640 at normal text and the full controls do not fit
- **THEN** the compact controls still open Search, current area's views, mode and Inspector by pointer or keyboard; no control clips or overlaps

#### Scenario: Terminal top bar fallback
- **WHEN** even compact controls do not fit on a line
- **THEN** the clock and mode move to a separate right-aligned row; if the first row still does not fit its controls wrap without removing the Inspector label or clipping the controls

#### Scenario: Segmented area switch
- **WHEN** the player switches Tree, Progress and Tree while Quests stays selected
- **THEN** the current view is selected in the top bar's Geist tabs, Progress and Tree keep their existing content, and the Tree state is retained

#### Scenario: Three segments at 960 pixels
- **WHEN** the window is 960 × 720 with the compact top bar
- **THEN** the former three area segments are labelled rail items and no top bar area switch duplicates them; the top bar and rail controls are reachable

#### Scenario: Areas stay mounted
- **GIVEN** Woods is shown on Map and Mechanic's Gunsmith Part 13 is selected in Quests
- **WHEN** the player switches Map, Quests, Scanner and Quests
- **THEN** Woods, its viewport, the selected quest and the graph's scroll position are as they were left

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

### Requirement: History rows show item pictures
The inspector SHALL use DESIGN.md X14 history rows with picture, name, recorded-verdict indicator and a relative age, in one line with no source subtitle. A row whose game mode differs from the current mode SHALL also show that mode's name as a Label-type tag, and a row recorded from an imported scan SHALL show an "Imported scan" Label-type tag. Pictures SHALL follow existing icon fallback rules. Dots SHALL use saved verdicts, never current advice. Missing verdicts SHALL show a distinct unknown indicator labelled "Verdict not recorded". Opening a row SHALL preserve existing history-inspection semantics and label its current advice separately from the recorded verdict.

#### Scenario: History selection
- **WHEN** a pictured history row is selected
- **THEN** the history inspection opens for that row with its recorded item identity and mode, and its row dot continues to show the saved verdict even if the current advice differs

#### Scenario: Missing history picture
- **WHEN** a history item's picture cannot load
- **THEN** its fallback frame and name remain visible and the row remains selectable

#### Scenario: Legacy history verdict
- **WHEN** a row has no stored verdict
- **THEN** its indicator says "Verdict not recorded" and does not use any of the six known verdict indicators

#### Scenario: Rows from another game mode
- **GIVEN** the current mode is PvP and history holds the same item from PvP and from PvE
- **WHEN** Recent items is shown
- **THEN** the PvE row shows a "PvE" tag and the PvP row shows no mode tag

#### Scenario: Imported scan row
- **GIVEN** history holds an imported scan of an item in the current mode
- **WHEN** Recent items is shown
- **THEN** that row shows an "Imported scan" tag and no `importedScan` text

### Requirement: The labelled rail opens areas and dialogs
The 64 logical pixel rail SHALL always show labelled items in the order Map, Scanner, Market, Quests, Hideout, Loadout, Stats, Import, New and Settings. Stats, Import and New SHALL open their dialogs without becoming current. The rail SHALL keep one Tab stop, arrow and Home/End navigation, and Enter/Space activation. It SHALL scroll its upper group as needed while keeping New and Settings pinned below.

#### Scenario: Active area and keyboard navigation
- **WHEN** the player tabs into the rail, navigates with arrows or Home/End and activates an available area with Enter or Space
- **THEN** the rail occupies one Tab stop, focus is visible, available items with a shortcut name it in their tooltip, such as "Map (1)", and the selected area alone has the current semantic state

#### Scenario: Future areas do not open
- **WHEN** Market, Hideout or Loadout is focused or activated
- **THEN** its label is visible at 45% opacity, its tooltip says it is coming later, and the current area or dialog state does not change

#### Scenario: New opens What's New without changing areas
- **WHEN** the player clicks New or activates it through rail keyboard traversal
- **THEN** its label is "New" and tooltip is "What's new", the dialog opens over the current workspace or Settings, and New does not become current

#### Scenario: New shows its unread state
- **WHEN** the installed release has unread notes
- **THEN** New shows a 6 logical pixel Ink dot with an accessible indication that the notes are unread; the tooltip and label stay the same

#### Scenario: Window and text focus guard single keys
- **WHEN** Targrid has focus and no text field does, and the player presses 1, 2, 4, comma or I
- **THEN** Map, Scanner, Quests or Settings opens, or the inspector toggles when enabled, respectively; 3, 5 and 6 do nothing, and none of these shortcuts acts while another window or a text field has focus

#### Scenario: Frame keys while Settings is open
- **WHEN** Settings is open and a non-text control has focus
- **THEN** I leaves the inspector state alone, comma leaves Settings open without resetting it, and each of 1, 2 and 4 closes it to the corresponding area

#### Scenario: Dialog and menu own the keys
- **WHEN** Stats, Import, What's New or the mode menu is open and the player presses a frame shortcut
- **THEN** the frame neither changes area nor toggles the inspector, and Escape closes only the open layer

### Requirement: What's New restores focus in the frame

What's New SHALL take focus when it opens and retain keyboard traversal until dismissed. Closing it SHALL restore focus by the shared frame rule, without changing any area, Settings section or inspector state. No new standalone shortcut or palette command SHALL open What's New.

#### Scenario: Close returns to New
- **WHEN** the player opens What's New from the visible rail and dismisses it by Close or Escape
- **THEN** focus returns to New and the previously visible workspace or Settings remains open

#### Scenario: The dialog keeps its keys and skips covered targets
- **WHEN** the overlay inspector is open behind What's New and the player presses Ctrl K, `?`, Tab or Escape
- **THEN** the first two keys do not open a second dialog, Tab remains inside What's New, and a fresh Escape closes only What's New and restores focus to New if eligible or the active inspector tab otherwise

### Requirement: Screenshot status names what happened
The screenshot status SHALL distinguish disabled, missing, empty, watching, reading, not ready and error. The watcher SHALL report polling separately and reset it on a successful watch or a folder change. A watch failure SHALL NOT replace a folder or file error. The status SHALL expose useful next steps without paths or raw errors, which remain in Diagnostics.

#### Scenario: Watching and reading screenshots
- **WHEN** a folder is watched before a read, during a read and 12 seconds after a successful read
- **THEN** its status reads "Watching screenshots", "Reading screenshot" and "Screenshots · last 12 s ago" respectively; an empty folder reads "Watching screenshots · none yet"

#### Scenario: Disabled, missing or not ready
- **WHEN** watching is disabled, the folder is missing or the latest file is still being written
- **THEN** the status reads "Not watching screenshots", "Screenshot folder not found" or "Latest screenshot not ready" respectively, with a warning only for a missing folder

#### Scenario: File and folder failures are distinct
- **WHEN** the folder cannot be opened, the last screenshot cannot be read, it is too large, or checking files fails
- **THEN** the status reads "Can't open the screenshot folder", "Last screenshot couldn't be read", "Last screenshot too large to read" or "Couldn't check the screenshot folder" respectively; the first is an error and the others warn

#### Scenario: Watch failure leaves polling without masking status
- **WHEN** a watch cannot start or its stream fails but polling can read the folder, then the folder disappears or becomes inaccessible
- **THEN** the readable status adds "· polling" with a warning dot, the later status keeps the missing or inaccessible words, and a successful watch or a folder change clears the flag

#### Scenario: Oversized newest file stays an error across polls
- **WHEN** the newest screenshot exceeds the size limit and two more polls list the same file successfully
- **THEN** the status still reads "Last screenshot too large to read" without returning to "Watching screenshots" between polls. Replacing or removing the file clears its error

#### Scenario: A new screenshot folder cannot be resolved
- **WHEN** resolving a newly chosen input fails after the previous folder was watched
- **THEN** the previous folder stops supplying its age and status, and the status reads "Can't open the screenshot folder" with details in Diagnostics

### Requirement: Scanner preserves its recovery actions
Scanner's first block SHALL retain history loading and failure feedback, the empty item-search hint, the pending scan review and correction offers, the earlier-mode or earlier-session notice, and Back to latest scan when it is available. The feedback SHALL NOT create an item verdict, reset a selection, or repeat the correction controls. Ready answers SHALL keep their existing layout.

#### Scenario: History is loading or cannot be opened
- **WHEN** a saved row is being opened and the read later fails
- **THEN** the first block names the read while it runs, then says the saved item data could not be opened and how to leave the history inspection; the row is not deleted

#### Scenario: Correction and earlier-mode scan stay recoverable
- **WHEN** a scan needs review, or when the latest scan is from an earlier mode or session
- **THEN** the first block keeps the appropriate correction offers or asks for a fresh scan, and Back to latest scan remains available according to its existing rules

### Requirement: Screenshot polling keeps the next step
The status bar SHALL keep its approved screenshot status words and Game files action. A polling-only hint SHALL explain that the folder is checked periodically without replacing any next step for the current screenshot state. A folder or file error SHALL retain its own words and next step.

#### Scenario: Reading screenshots by polling
- **WHEN** an empty watched screenshot folder is checked by polling
- **THEN** the status still says none have been read, the polling hint also tells the player to save a screenshot there, and the item still opens Game files

#### Scenario: Polling does not hide a missing folder or read error
- **WHEN** the watcher is polling and the folder is missing or the latest file cannot be read
- **THEN** the status and hint name that problem and what to do, without a path or raw error

### Requirement: The command palette searches current data and available actions
Ctrl K SHALL open the X22 palette in Targrid's focused frame, including from text fields and the overlay inspector. Existing menus and separate dialogs SHALL keep their keys. Search SHALL show Items, Quests, Maps and Commands in that order. It SHALL read the current accepted sources and existing actions without requesting data or icons. An empty query SHALL show only Commands.

#### Scenario: An existing menu or dialog keeps its keyboard
- **GIVEN** the mode menu, Stats, Import or the pin editor is open
- **WHEN** the player presses Ctrl K or `?`
- **THEN** neither X22 float opens, the open layer keeps its own focus and key handling, and nothing behind it changes

#### Scenario: One query matches all four groups
- **WHEN** the same text matches an item, a corrected quest, a prepared map and an available command
- **THEN** each is in its group, in the stated group order, with matches styled in Ink rather than amber. Item rows show a cached or generic icon; quest rows show their trader and known map

#### Scenario: Empty query lists current commands
- **WHEN** the player opens the palette without typing
- **THEN** only available commands are listed. Keyed commands show their keys; Stats and Import show their area name instead. Future areas and the legacy scan action do not appear

#### Scenario: Source loading or failure does not hide other results
- **WHEN** a nonempty search has one unavailable source still loading, then failed, while another source has matches
- **THEN** the loading group has a nonselectable line, the failed group has a selectable row that opens and focuses Item and map data, and the other matches remain selectable

#### Scenario: Retained data is still searchable
- **WHEN** a refresh fails but leaves a usable current-mode snapshot, or the map pictures are not installed but the map inventory is loaded
- **THEN** the palette continues to show matches from the retained data or inventory without requesting a download

#### Scenario: Browsing results makes no request
- **GIVEN** a counting icon client and an item with an icon link but no stored file
- **WHEN** the player types a query, highlights that row and scrolls the results
- **THEN** it shows the generic icon without a request, a lease, a last-shown update or a catalog, quest or map load. Confirming the item lets the answer view acquire its usual icon lease

#### Scenario: No query or row leaks across modes
- **WHEN** the mode changes with the palette open and the prior mode supplied item and quest rows
- **THEN** those rows cannot run against the new mode, the query is unchanged, and newly accepted results use only the new mode's data

### Requirement: The command palette bounds the results and keeps the selected row visible
Each group SHALL start with at most eight results and a Show all N row if there are more. Expansion SHALL show at most 200 results for that group. A query edit SHALL collapse expanded groups. The active row SHALL follow its identity across updates or fall back to the first runnable row. Up and Down SHALL wrap; Tab and Shift Tab SHALL move between groups and All shortcuts. Rows SHALL scroll into view without pushing out the footer.

#### Scenario: Expand and refine a large group
- **WHEN** the player activates Show all on a group with more than 200 matches, then edits the query
- **THEN** its expansion exposes at most 200, shows the refine hint and highlights the ninth result without moving input focus. The next query returns the group to at most eight plus its Show all row if needed

#### Scenario: Move the highlight and cycle focus
- **WHEN** the player uses arrows, Tab and Shift Tab across groups including a nonselectable loading line
- **THEN** arrows wrap, Tab skips the loading line, the highlighted runnable row scrolls into view, and focus cycles only between the query and All shortcuts, including when there are no runnable rows

#### Scenario: Refresh preserves an identity, not a row number
- **WHEN** typing or a source update moves a highlighted row within the displayed list, and a later update removes it
- **THEN** the first update retains that row and the later update selects the first runnable row

### Requirement: Confirming a palette result uses the existing destination
A palette result SHALL run only on confirmation. A current item SHALL go through manual selection once, keep a visible Map and otherwise open Scanner. A quest SHALL open Quests Tree with the matched quest selected. A map SHALL use the hand-pick path and open Map. A command SHALL run its existing action. Where a destination has a named focus target it SHALL take focus, otherwise focus SHALL follow the eligible opener, open overlay inspector tab, then active area's main region.

#### Scenario: Item confirmation with the overlay inspector open
- **GIVEN** Map shows its overlay inspector and the palette was opened with focus on an inspector control
- **WHEN** the player confirms an item
- **THEN** Map stays selected, exactly one manual inspection is recorded, the card is visible under the scrim and focus returns to the eligible inspector control

#### Scenario: Confirm an item away from Map
- **WHEN** the player confirms an item while Scanner or Quests is visible
- **THEN** Scanner shows the current item and exactly one manual inspection is recorded

#### Scenario: Confirm a quest, a map or a command
- **WHEN** the player confirms a quest, then a different map, then the Stats command in successive opens
- **THEN** the quest is selected in its Tree view, the map is hand-picked with log following off, and the Stats dialog opens through its existing action

#### Scenario: A failed or delayed map write preserves newer navigation
- **GIVEN** a palette map pick is waiting for its Settings write
- **WHEN** the write fails, or the player switches area or opens another layer before it commits
- **THEN** a failed write leaves area and map unchanged and reports the Settings failure. A late commit saves the map and turns log following off without changing the new area or layer focus

#### Scenario: Failed-source recovery names a destination over the inspector
- **GIVEN** Map's overlay inspector is open at 960 × 720
- **WHEN** the player confirms a failed-source recovery row in the palette
- **THEN** Settings opens at Item and map data and that section's heading takes focus

#### Scenario: A quest result takes focus over the inspector
- **GIVEN** Map's overlay inspector is open at 960 × 720
- **WHEN** the player confirms a quest result in the palette
- **THEN** Quests Tree opens with that quest selected and focused, and the inspector closes

#### Scenario: Dismiss without performing an action
- **WHEN** the player types a search and presses Escape over an open inspector or Map float
- **THEN** only the palette closes, focus follows the frame rule, and the selection and history are unchanged while Escape is held (key repeat)

### Requirement: The shortcuts sheet is modal and window-local
The `?` shortcut SHALL open the X22 shortcuts sheet in the focused frame when no text field or higher modal owns the key. All shortcuts SHALL replace the palette with the sheet and carry the original opener. The sheet SHALL focus its list, show the currently saved bindings and the X22 help line, and close on Escape without acting on a lower layer. Neither the palette nor the shortcuts sheet SHALL animate.

#### Scenario: Open with a local key, not while typing or unfocused
- **WHEN** `?` is sent to the focused frame, to a text field and while the Targrid view is unfocused
- **THEN** only the first press opens the sheet and its list receives focus

#### Scenario: All shortcuts preserves the original opener
- **WHEN** the player opens Search, activates All shortcuts, and presses Escape
- **THEN** only the sheet closes, the palette does not return and focus returns to Search, or follows the frame fallback if Search is no longer eligible

#### Scenario: The palette and sheet fit the frame
- **WHEN** the two floats are laid out in both Ember rooms at 960 × 720, 1,081 × 720 and 1,920 × 1,080 with the bundled fonts
- **THEN** the approved X22 panel, rows and controls stay legible and hit-testable, the palette footer stays visible while results scroll, and no underlying control can be reached by pointer or keyboard

### Requirement: The timer chip keeps even insets at every density
The raid timer chip SHALL use equal left and right insets in every density. Each label and its bolder value SHALL share a baseline. The top bar SHALL use the rendered chip width when deciding whether to compact or wrap.

#### Scenario: All three timers are visible
- **WHEN** the wide top bar shows all three timers
- **THEN** the last value has the same inset as the clock icon and each label and value share a baseline

#### Scenario: A full timer chip does not fit
- **WHEN** the bar compacts the chip, including to a clock icon alone
- **THEN** the chip preserves equal end insets and fits in the space reserved for it

### Requirement: Popup menus use Ember styling
Popup menus in the top bar and Quests SHALL use a Lifted Card with a 12 px radius, 6 px padding and compact rows with an 8 px radius. The game mode menu SHALL open below the chip and mark the active mode.

#### Scenario: Open the mode menu
- **WHEN** the player opens the mode chip while PvP is active
- **THEN** the popup opens below the chip and marks PvP as current

#### Scenario: Use game log with a report
- **GIVEN** a saved Seasonal pick and a previously read PvP report
- **WHEN** the player chooses Use game log in the top bar menu
- **THEN** the saved choice and time are cleared, PvP is active and the mark is on PvP

#### Scenario: Use game log without a report
- **GIVEN** a saved pick and no recognized report in this run
- **WHEN** the player chooses Use game log in the top bar menu
- **THEN** the saved choice and time are cleared, the chip shows Unknown and the action is disabled

#### Scenario: Dismiss or use a Quests popup
- **WHEN** the player dismisses a Quests popup with Escape or reopens it and chooses an option
- **THEN** dismissal leaves the previous choice intact and choosing an option still applies that choice

### Requirement: Quests and Map use the workspace edges
Quests and Map SHALL meet the work column edges without an outer card or margin. Where panes meet, they SHALL be separated by a hairline. Scanner SHALL retain its existing workspace treatment.

#### Scenario: Wide docked workspace
- **WHEN** the player opens Quests or Map with the inspector docked
- **THEN** the view meets the rail, top bar, status bar and inspector edges without a rounded outer card, and the Tree uses a full-width toolbar with a bottom hairline, 12 px vertical and 16 px side padding above the edge-to-edge graph

#### Scenario: Overlay and adjacent area
- **WHEN** the inspector opens as an overlay at 960 px and the player later switches to Scanner
- **THEN** Quests and Map keep their edge-to-edge bounds when the overlay is dismissed, and Scanner keeps its existing inset

### Requirement: Frame chrome exposes its active state and fits its labels
The frame SHALL use X16 rail item padding and gap without additional vertical wrapping. The wordmark SHALL use 0.16 em tracking. Search SHALL show the full label when it fits, shorten it as needed, and keep the same action and accessible name through compaction. The Inspector toggle SHALL use the Hover fill while enabled and open.

#### Scenario: Wide frame
- **WHEN** the frame has room for the wordmark and full Search label
- **THEN** the rail keeps its 2 px item gaps, the wordmark uses increased tracking, Search reads “Search items, quests, maps and commands”, and the Inspector toggle shows its open state

#### Scenario: Narrow frame or unavailable inspector
- **WHEN** Search compacts or Settings makes the Inspector unavailable
- **THEN** Search still opens the same palette without clipped text, and the disabled Inspector does not show the open fill

#### Scenario: Focused rail item remains outlined
- **WHEN** keyboard focus moves through the rail items, including when the upper group scrolls
- **THEN** all four sides of the focus outline stay visible and item gaps stay 2 px

### Requirement: Quests Progress does not show an inspector
The shell SHALL hide the inspector and its toggle on Quests Progress. Progress SHALL occupy the available work column without an inspector scrim. Returning to List or Tree SHALL restore the prior inspector open state and current-mode selection, subject to the existing selection eligibility rules.

#### Scenario: An open docked inspector returns
- **WHEN** a player with a selected quest and open docked inspector switches from List or Tree to Progress and back
- **THEN** Progress uses the entire work column and the inspector returns with the same eligible quest

#### Scenario: Progress does not activate a hidden overlay
- **WHEN** a player switches from a narrow quest view to Progress and presses the inspector shortcut
- **THEN** no overlay appears and focus remains in the accessible workspace
- **AND** returning to List or Tree restores the inspector's previous open or closed state

#### Scenario: Progress does not change hidden Inspector state
- **WHEN** the player presses Escape or opens the command palette on Progress
- **THEN** Escape does not close the hidden inspector, and the palette does not offer a command to toggle it

#### Scenario: The restored overlay receives focus
- **WHEN** a player returns from Progress to List or Tree with an open inspector at overlay width without a command that needs the covered area
- **THEN** focus enters the restored overlay and the covered area stays out of the keyboard order

### Requirement: The palette keeps input and results visually distinct
The palette query SHALL use plain body text and an amber caret without a focus box. Rows with a kind label SHALL put it 8 px after the name and keep trailing details at the right. Quest rows SHALL lead with the trader initials badge, put the trader's name 8 px after the quest name, and end with the known map at the right. The footer SHALL show its keyboard hints as key caps.

#### Scenario: Search for a quest
- **WHEN** the player focuses the query and finds a quest with a known trader and map
- **THEN** the caret is amber and no focus box surrounds the input
- **AND** the initials badge leads the row, the trader's name follows the quest name after 8 px, and the known map ends the row at the right

#### Scenario: Narrow row or missing map
- **WHEN** a quest name is too long to fit or its map is unknown
- **THEN** long text does not push the row beyond the palette, no map is invented, and the footer stays reachable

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
