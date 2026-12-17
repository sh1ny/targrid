## ADDED Requirements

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

## MODIFIED Requirements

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
