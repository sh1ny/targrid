## MODIFIED Requirements

### Requirement: Top bar keeps navigation and timers reachable
The top bar SHALL span the frame and show the hex logo over the rail, the wordmark when it fits, the area's view tabs or name, Search, the enabled raid timers chip, mode chip and labelled Inspector toggle in that order. Search SHALL be a palette opener styled as the X11 field, at most 480 logical pixels, with its compact button at narrow widths. Game mode SHALL open the existing mode menu. Enabled timers SHALL retain their settings and calculations. The bar SHALL compact and wrap in the order specified by X11 and X16.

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

## ADDED Requirements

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
