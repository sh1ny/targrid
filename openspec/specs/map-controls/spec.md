# map-controls Specification

## Purpose
Defines how the Map screen gives the main column to the map, and which controls and working lists the player uses to drive it, without settings or debug text on the work screen.

## Requirements

### Requirement: The map takes the main column
Map SHALL fill its main column and preserve its viewport across inspector changes and resizes. The answer card and scan review notice SHALL float in the measured top band beside the picker and floor deck, with a combined stack at most 600 logical pixels wide. If the stack cannot fit there in two rows, it SHALL go above the picker and floor deck. The Map controls SHALL stay at the bottom right and clear the bottom overlays.

#### Scenario: Wide and narrow windows
- **WHEN** Map is shown at 960 × 720, 1,081 × 720 and 1,920 × 1,080
- **THEN** the map fills the main column, any item card or review notice floats within it, with no "Active map", "Marker preferences", "Manual item search" or "Map saved-file inputs" panel

#### Scenario: Inspector closes over a loaded map
- **WHEN** the inspector is closed, or the window crosses 1080 px, while a map is zoomed in
- **THEN** the same map stays mounted and keeps its zoom and pan position

#### Scenario: Card, notice and map controls share the top band
- **GIVEN** a floor deck, map actions and a current item, with a pending scan review in a separate case
- **WHEN** the measured band fits one card row, then only two rows, then neither
- **THEN** the card uses one row, two rows, or the full-width top fallback respectively. The fallback moves the picker and floor deck below the entire stack; when the available width narrows further, the card uses three rows and the notice wraps its words above its own action row. Only the name and source may truncate, and controls stay reachable in their visible layout

#### Scenario: Card beside selected pin actions
- **WHEN** the Map card and a saved pin's actions are both shown
- **THEN** both stay operable with the floor deck and map actions, and the map attribution stays visible

### Requirement: Debug information stays off the Map screen
The Map screen SHALL NOT show log, screenshot or raid-panel status lines, file paths, coordinate frames, frame revisions or sampled positions. A save failure or a load notice the player must act on SHALL stay visible on the Map. The artwork attribution SHALL stay visible.

#### Scenario: Normal use
- **WHEN** Map shows a loaded map, a saved screenshot and a saved pin
- **THEN** no text beginning "Logs:", "Screenshots:" or "Saved evidence" is on the Map screen, no pin's coordinates, frame or revision is shown, and the map's attribution is shown

#### Scenario: Settings cannot be saved
- **WHEN** saving a marker switch fails
- **THEN** the save error is shown on the Map screen

#### Scenario: Selected pin shows no debug text
- **WHEN** a saved pin is selected
- **THEN** its label is shown and its frame and revision are not

### Requirement: Map picker switches the map by hand
The map's name SHALL be a button at the top left of the map that opens a menu listing every supported map, with a check on the current one and a footnote saying that choosing a map turns log following off until it is turned back on in Settings. The button SHALL show the displayed map, including one detected from the logs.

#### Scenario: Choosing a map
- **WHEN** the player opens the picker on Customs while following logs and chooses Woods
- **THEN** Woods is shown, the check moves to Woods, and Follow logs is off

#### Scenario: Picker while saving
- **WHEN** settings are being saved
- **THEN** the map entries cannot be chosen and the selected map does not change

### Requirement: Read latest screenshot is in the picker
The picker SHALL include a "Read latest screenshot" item that applies the newest saved screenshot to the selected map as assumed evidence. The item SHALL be disabled while no screenshot folder is set and SHALL read "Reading latest…" and be disabled while a read runs. A read that cannot be applied SHALL keep the existing Map evidence.

#### Scenario: Reading the latest screenshot
- **WHEN** a screenshot folder is set and the player chooses "Read latest screenshot"
- **THEN** the latest screenshot is read for the selected map

#### Scenario: No screenshot folder
- **WHEN** no screenshot folder is set
- **THEN** the item is disabled and choosing it starts no read

#### Scenario: A read is running
- **WHEN** a read is in progress and the picker is opened
- **THEN** the item reads "Reading latest…" and is disabled

#### Scenario: Empty folder
- **WHEN** the screenshot folder holds no screenshot and the player chooses the item
- **THEN** a short notice says there is no screenshot to read, asks the player to save one, and the map is unchanged

#### Scenario: Screenshot cannot be read
- **WHEN** the newest screenshot file cannot be read
- **THEN** a short notice says the screenshot could not be read, suggests trying again or saving a new screenshot, and shows no path

#### Scenario: Screenshot folder is unavailable
- **WHEN** the screenshot folder is missing or inaccessible and the player chooses the item
- **THEN** the notice points to Game files in Settings rather than saying the folder is empty

#### Scenario: Superseded read
- **WHEN** the selected map changes while a read runs and the read is discarded
- **THEN** no notice is shown

### Requirement: The floor rail sits under the picker
The Map SHALL show a vertical floor rail under the picker, over the left edge of the map. It SHALL show the floor count and list the prepared floors from top to bottom, with the base in its authored position. Auto SHALL be available exactly when the map has floor extents. The rail SHALL be absent when artwork is unavailable or when the map has at most one floor and no Auto. It SHALL NOT resize the viewport or hide the artwork credit or pin bar.

#### Scenario: Choosing a floor
- **WHEN** a map with Ground and Underground floors is shown and the player chooses Underground
- **THEN** Underground changes visibility, its check reflects the change, and Ground stays drawn

#### Scenario: An exclusive deck is chosen
- **WHEN** the player chooses a different Icebreaker deck
- **THEN** only that deck is drawn and checked, and the row has a neutral selected fill, semibold text and a leading edge

#### Scenario: Multiple additive floors
- **WHEN** the player enables two non-base floors on an additive map
- **THEN** both are drawn and checked, and the always-drawn floor is checked and labelled "base"
- **AND** the highest visible non-base floor is current, or the base is current when no overlay is visible
- **AND** a dashed "below ground" divider appears immediately below the base if there are floors below it

#### Scenario: Reset to the base
- **WHEN** the player activates the base row on an additive map with visible overlays
- **THEN** the overlays are hidden, the base stays drawn, and Auto is off for that map

#### Scenario: Manual-only floors
- **WHEN** a map with multiple selectable floors has no floor extents
- **THEN** the rail shows the floors without Auto

#### Scenario: One floor with Auto
- **WHEN** a map has exactly one floor and floor extents
- **THEN** the rail shows Auto and that floor, and both step buttons are disabled

#### Scenario: Map with no floors
- **WHEN** the current map has no floor and no automatic floor support
- **THEN** no rail is shown

#### Scenario: One floor without Auto
- **WHEN** the current map has one floor and no automatic floor support
- **THEN** no rail is shown

#### Scenario: Artwork unavailable
- **WHEN** the selected map's artwork is not available
- **THEN** the picker stays usable and no rail is shown

### Requirement: The rail reports the player floor separately from Auto
On an Auto-capable map the expanded rail SHALL show an Auto switch and the status "Following you", "Waiting for a position" or "Off". In the expanded list, "You" SHALL mark the floor resolved from the current map's latest usable position whether or not Auto is on. The tag and status SHALL NOT claim a position when the height is unresolved or the evidence is cleared. The compact line SHALL use its Auto tag instead of the switch, status and floor-row tags.

#### Scenario: Manual selection away from the sampled floor
- **WHEN** a screenshot resolves a player's floor and the player manually chooses another floor
- **THEN** the status is "Off" and "You" remains on the resolved floor, not on the newly chosen one

#### Scenario: Unresolved position
- **WHEN** Auto is on and the current map has no position with usable height
- **THEN** the rail says "Waiting for a position", shows no "You" tag, and does not change floor selection

#### Scenario: Auto resumes
- **WHEN** the player turns Auto on with a position that resolves to a floor
- **THEN** the rail says "Following you" and selects the resolved floor under the existing visibility rules

#### Scenario: Auto is toggled while collapsed
- **WHEN** the player presses A with an Auto-capable rail collapsed and the canvas or rail focused
- **THEN** Auto toggles and the compact Auto tag reflects the new state without expanding the rail

### Requirement: Map shortcuts step floors and reach the rail
With Targrid's window focused and primary focus on the Map canvas or focus in the floor rail, the saved floor bindings SHALL step without wrapping, toggle Auto when offered, and focus the rail when present. Their defaults SHALL be Page Up, Page Down, A and F respectively. With no rail these shortcuts SHALL do nothing. A step SHALL show and announce its destination and position in the stack. A successful step SHALL turn Auto off and select only its destination, keeping the base drawn on additive maps. The saved Jump to player and Fit map bindings SHALL act on the canvas only, with C and Home as their defaults. Fixed Map and rail navigation keys SHALL keep their existing scopes and behavior.

#### Scenario: Step with multiple overlays active
- **WHEN** the player presses the saved Floor down key from the highest active overlay on an additive map, and a floor exists below it
- **THEN** the next lower floor is current, every other non-base floor is hidden, and the base remains drawn
- **AND** a short toast names the destination and its position counted from the lowest floor, and is exposed as a live region

#### Scenario: At the end of the floor stack
- **WHEN** the player tries to step past the top or bottom floor
- **THEN** the floor selection and Auto are unchanged and the corresponding step button is disabled

#### Scenario: Shortcuts outside the map
- **WHEN** a text input, a control inside a marker popup, another unrelated control or another window has focus
- **THEN** the shortcut keys do not change the Map or floor rail

#### Scenario: No rail accepts floor shortcuts
- **WHEN** the canvas has focus while the current map has no rail
- **THEN** none of the four saved floor shortcuts changes selection, moves focus or shows a floor toast

#### Scenario: Canvas uses the rebound fit and player keys
- **WHEN** the player changes Jump to player and Fit map, then uses their old and new keys on the focused canvas
- **THEN** only the new keys centre and fit the map; Home still navigates inside the focused floor list

### Requirement: The rail supports keyboard and screen reader navigation
The expanded list SHALL have one Tab stop. Up/Down and Home/End SHALL move row focus and select on exclusive maps; additive rows SHALL change visibility only on activation. Fresh Escape SHALL return focus to the canvas without clearing selection, and repeats SHALL NOT clear it. Collapsing with focus SHALL focus Expand; expanding with focus SHALL reveal and focus the current floor. Controls SHALL have accessible names and states, visible focus and targets at least 24 logical pixels across.

#### Scenario: Exclusive keyboard navigation
- **WHEN** the player presses F on the Map with the exclusive rail expanded and then presses End
- **THEN** focus and selection move to the lowest floor, the row scrolls into view, and assistive technology can read its full name and checked state in a mutually exclusive group

#### Scenario: Additive keyboard navigation
- **WHEN** the player moves with Up or Down on an additive map and then activates the focused row with Space or Enter
- **THEN** moving alone changes no visibility, activation changes it, and assistive technology can read each row's visible state and identify the always-drawn base

#### Scenario: Escape with a map marker selected
- **WHEN** the player presses Escape with a rail control focused and keeps holding it after focus returns to the canvas
- **THEN** Escape repeats leave the marker selected
- **AND** after release, a new Escape press on the canvas clears the marker

#### Scenario: Focus on a collapsed rail
- **WHEN** the player presses F on the Map with the rail collapsed
- **THEN** Expand receives focus, and activating it reveals and focuses the current floor without selecting another floor
- **AND** the next row navigation key works without pressing Tab again

#### Scenario: Collapse keeps focus in the rail
- **WHEN** the player keyboard-activates Collapse on the expanded rail
- **THEN** the compact Expand action receives focus and Page Up or Page Down operates immediately without a Tab key

### Requirement: Map actions stay on the map
Only zoom in, zoom out, fit and center on player SHALL appear as on-map action buttons, at the bottom right. Add pin in Pins, N and the palette SHALL start at the visible map center, falling back to the artwork center before layout. Browse markers SHALL be in Markers and Map help SHALL be last in the picker. Existing shortcuts and action availability SHALL be preserved. Icon buttons SHALL have tooltips and accessible names.

#### Scenario: Actions are reachable
- **WHEN** a map is loaded and a position is known
- **THEN** the four canvas controls are enabled, and Pin, Browse markers and Map help are reachable in their stated locations

#### Scenario: No position or no artwork
- **WHEN** there is no position and no artwork
- **THEN** center on player and fit are disabled, and Map help remains available

#### Scenario: Keyboard on an on-map control
- **WHEN** the player presses Enter on the focused Zoom in button
- **THEN** the map zooms in and Browse markers does not open

#### Scenario: Browse from the overlay
- **WHEN** the inspector overlays Map and the player chooses a marker through Browse markers
- **THEN** the inspector closes, the marker is selected and the canvas takes focus

#### Scenario: Add pin before layout
- **WHEN** artwork is known but the viewport has not been laid out
- **THEN** Add pin uses the artwork center instead of a stale or unavailable viewport center

#### Scenario: Add pin without drawable artwork
- **WHEN** the selected map has no drawable artwork and settings are not being saved
- **THEN** Add pin in Pins opens the editor at the artwork center, while N and the palette action stay unavailable

### Requirement: This raid lists the matched extracts
The Map inspector's Raid tab SHALL list each matched extract whose category and floor are visible, whether or not its marker is in view. Each row SHALL show its badge and name, with the screenshot age above the list. Choosing an eligible row SHALL select that marker and bring it into view. If the inspector is an overlay, choosing an eligible row SHALL close the overlay and focus the Map canvas so the revealed marker is visible. The docked inspector SHALL stay open. An extract that is no longer matched, eligible or from the current map content SHALL NOT be revealed. With no matches the extracts section SHALL show its existing empty state. The checklist of this map's quest objectives SHALL follow the extracts section independently of whether a raid panel has been read or has matches.

#### Scenario: Matched extracts
- **WHEN** the last raid-panel reading matched two extracts on the current map
- **THEN** both are listed with their badges, and choosing one selects it on the map

#### Scenario: No reading
- **WHEN** no raid-panel reading has matched an extract on this map
- **THEN** the extracts section shows its existing empty state, and this map's quest objectives can still be shown below it

#### Scenario: Matched extract is hidden
- **WHEN** a matched extract's category is switched off
- **THEN** that extract is not listed and no hidden marker can be selected from the section

#### Scenario: Matched extract outside the view
- **WHEN** the map is zoomed in so that a matched extract is outside the viewport
- **THEN** that extract is still listed

#### Scenario: Choosing an off-view row
- **WHEN** the player chooses a row whose extract is outside the viewport
- **THEN** the view pans at the same zoom until the marker is in view, and its bubble opens when it fits

#### Scenario: Choosing an in-view row
- **WHEN** the player chooses a row whose extract is already in view
- **THEN** the view does not move and its bubble opens when it fits

#### Scenario: Selected pin gives way
- **WHEN** a saved pin is selected and the player chooses a matched extract in Raid
- **THEN** only that marker is selected, and the pin's action bar closes

#### Scenario: Reveal from the overlay
- **WHEN** the player chooses an eligible matched extract in the overlay inspector
- **THEN** the overlay closes, the Map canvas has primary focus instead of the opener, and the marker is selected
- **AND** a fresh Escape on the canvas clears the marker selection

#### Scenario: An outdated extract row does nothing
- **WHEN** a Raid row is activated after its category is hidden, the raid highlights replace its match, or the map content changes
- **THEN** the action leaves selection and view unchanged, keeps an open overlay open, and does not move focus

#### Scenario: Age advances
- **WHEN** the section stays shown for a minute after a match
- **THEN** the age it shows has advanced by a minute

#### Scenario: Later non-panel screenshot
- **WHEN** a later screenshot has no raid panel and the earlier matches are retained
- **THEN** the age shown stays that of the screenshot that matched them

### Requirement: Pins section manages this map's pins
The Map inspector SHALL end with a Pins section holding an Add pin action and one row per saved pin on the map, with its badge and label and no coordinates, frame or revision. Choosing a row SHALL open the pin editor, and each row SHALL offer removal with confirmation. While settings are being saved these actions SHALL be disabled.

#### Scenario: Pins listed
- **WHEN** the current map has two saved pins
- **THEN** both rows are shown with their labels and badges, and choosing one opens its editor

#### Scenario: No pins
- **WHEN** the current map has no saved pins
- **THEN** the section shows Add pin and the text "No saved pins for this map"

#### Scenario: Removal while saving
- **WHEN** settings are being saved
- **THEN** Add pin, row selection and removal do nothing

### Requirement: A selected pin has an action bar on the map
While a saved pin is selected, a bar at the bottom of the map SHALL show the pin's label with Edit, Remove and Close actions. It SHALL NOT take height from the map. While settings are being saved, Edit and Remove SHALL be disabled. Map SHALL select at most one marker or pin at a time. Leaving the selected map, removing the selected pin or hiding Saved pins SHALL clear the pin selection. Marker search SHALL NOT clear a selected pin by dimming it.

#### Scenario: Pin selected
- **WHEN** the player selects a saved pin on the map
- **THEN** the bar shows its label, Edit, Remove and Close, and the map keeps its height

#### Scenario: Pin closed
- **WHEN** the player chooses Close
- **THEN** the bar is gone and the pin is no longer selected

#### Scenario: Actions while saving
- **WHEN** settings are being saved while a pin is selected
- **THEN** Edit and Remove are disabled and Close still works

#### Scenario: Markers and pins replace each other
- **WHEN** the player selects an eligible pin while a marker is selected, or an eligible marker while a pin is selected
- **THEN** only the newly selected target remains selected and its predecessor's bubble or action bar closes

#### Scenario: A pin loses selection and does not regain it
- **WHEN** the player switches maps, removes the selected pin, or hides Saved pins
- **THEN** the action bar closes and the selection does not return on a map revisit, if that record reappears, or when Saved pins is shown again

#### Scenario: A cleared pin does not consume Escape
- **GIVEN** an answer card is open and the selected pin has just cleared
- **WHEN** a fresh Escape reaches the Map canvas with no higher layer open
- **THEN** the answer card dismisses on that press

#### Scenario: A failed hide or removal keeps the pin selected
- **WHEN** the player turns Saved pins off or confirms Remove for the selected pin, and that write is held and then fails
- **THEN** the pin stays selected and its action bar stays open during the write and after the failure

#### Scenario: Search dims a selected pin
- **WHEN** a search no longer matches the selected pin
- **THEN** the pin dims and its action bar stays open

### Requirement: The map credit names the map's creator
The artwork attribution at the bottom left of the Map SHALL read `Map creator: <author>`, where `<author>` is the shown map's author from its map pack, in muted overlay ink against a readable background. When the pack gives no author for the map, it SHALL show the map's name alone, without the prefix. It SHALL stay one line and shorten with an ellipsis when it does not fit.

#### Scenario: Map with an author
- **WHEN** Map shows a loaded map whose pack names the author `Shebuka`
- **THEN** the attribution reads `Map creator: Shebuka` in muted overlay ink against a readable background

#### Scenario: Map without an author
- **WHEN** Map shows a loaded map whose pack gives no author and whose name is `Customs`
- **THEN** the attribution reads `Customs`, and no text on the Map begins `Map creator:`

#### Scenario: Long credit on a narrow map
- **WHEN** the author's name is longer than the space left beside the map controls
- **THEN** the attribution stays on one line, ends in an ellipsis and does not overlap the controls

### Requirement: Auto follows the sampled player position
Auto SHALL initially be on for a map with extents. A known position matches an extent in its lower-inclusive, upper-exclusive height range and inside or on an edge of one rectangle in game-space X/Z, if bounded. The narrowest matching height span SHALL win. Equal spans SHALL use ascending floor ID. A known unmatched position SHALL select base. Unknown height SHALL leave the selection unchanged. When Auto is on, the latest position already received for the selected map SHALL determine the floor when that map binds.

#### Scenario: Position changes at the same height
- **WHEN** Auto is on and a Reserve position at height −9 moves from inside a command-bunker rectangle to outside every matching rectangle
- **THEN** Bunkers is selected at the first position and base at the second

#### Scenario: Height-only extent
- **WHEN** Auto is on and a Streets position at height −9 is followed by one at height 16
- **THEN** Underground is selected first and the 3rd Floor second, regardless of their horizontal coordinates

#### Scenario: Overlapping extents
- **WHEN** a position matches a wide extent and two equally narrow extents on floors `Narrow_A` and `Narrow_B`, with both floor and extent iteration order varied
- **THEN** `Narrow_A` wins in both orders

#### Scenario: Unknown height
- **WHEN** an Auto position update does not have a height
- **THEN** the current floor selection stays unchanged rather than falling back to ground

#### Scenario: Exclusive map
- **WHEN** the known position selects a non-base floor of an exclusive map
- **THEN** only the selected floor's layers are visible; on a later unmatched known position only the base floor's layers are visible

#### Scenario: Position received while the map loads
- **WHEN** positions arrive for the selected map while it loads, the latest position resolves to a non-base floor, and Auto is on
- **THEN** that floor is selected when the map binds, without waiting for another position

#### Scenario: Changing maps before the map binds
- **WHEN** a position arrives while the selected map is loading and the player switches to another map before it binds
- **THEN** the old map's position does not select a floor on the new map

### Requirement: Manual floor selection overrides Auto
A manual floor selection SHALL disable Auto on that map, without affecting Auto on other maps. Re-enabling Auto SHALL apply the latest position if its floor resolves. Existing additive and exclusive visibility rules SHALL stay in force.

#### Scenario: Manual choice overrides Auto only on that map
- **WHEN** the player manually chooses a floor on one Auto-capable map, visits another Auto-capable map, then returns and receives a position on a different floor
- **THEN** Auto still follows samples on the second map, the first retains its manual floor, and re-enabling Auto on the first applies its latest known position

### Requirement: Unassigned markers use the prepared floor extents
A marker's explicit prepared floor ownership SHALL take precedence. An unassigned marker SHALL use the same position-based floor classification as player Auto, independent of whether Auto is currently on. A marker without a resolvable floor SHALL follow the existing unknown-floor visibility policy.

#### Scenario: Spatial inference for an unassigned marker
- **WHEN** an unassigned marker's position matches a hidden floor by both height and rectangle
- **THEN** that floor's visibility controls marker paint and hit eligibility

#### Scenario: Marker outside a rectangle
- **WHEN** an unassigned marker lies within a floor's extent height but outside every rectangle and no other extent matches
- **THEN** the marker is eligible on the base floor

#### Scenario: Explicit marker ownership
- **WHEN** a marker's explicit floor differs from its inferred floor
- **THEN** eligibility follows its explicit floor

#### Scenario: Outdoor Climber’s Trail on bundled Shoreline
- **WHEN** the bundled Shoreline map shows the ground level with no overlay selected and the exit categories are enabled
- **THEN** Climber’s Trail is eligible to appear on the map and in This raid if matched, without selecting the second floor
- **AND** Admin Basement and Transit to Labyrinth remain ineligible until Underground is shown

### Requirement: A chosen floor fades the base floor
While any non-base floor is visible, the base floor and its attached layers SHALL be drawn faded, at one strength on every map, whether that floor is vector artwork or raster tiles. Otherwise the base SHALL be drawn at full strength. Chosen floors SHALL stay at full strength.

#### Scenario: Vector underground floor
- **WHEN** Reserve is shown and the player chooses Bunkers
- **THEN** the ground level is drawn faded under the bunkers

#### Scenario: Vector upper floor
- **WHEN** Streets is shown and the player chooses the second floor
- **THEN** the ground level, with its attached first floor, is drawn faded

#### Scenario: Tile floor over vector artwork
- **WHEN** Reserve is shown and the player chooses the second floor
- **THEN** the ground level is drawn faded at the same strength as under Bunkers

#### Scenario: Raster map
- **WHEN** Labs is shown and the Second Level is visible
- **THEN** the First Level is drawn faded

#### Scenario: Base only
- **WHEN** a map shows only its base floor and the layers attached to it
- **THEN** the base is drawn at full strength

#### Scenario: Exclusive floors
- **WHEN** Icebreaker is shown and the player chooses a floor other than its base
- **THEN** only the chosen floor is drawn, as before

### Requirement: The floor rail exposes floors and stays clear of marker bubbles
The rail SHALL scroll without moving the map, fade clipped edges, and count floors hidden or clipped there as "N more above" or "N more below". The compact line SHALL show the current floor, step buttons, Auto when on, and Expand. Collapse SHALL last for the mounted workspace; a new workspace SHALL start expanded. A marker bubble SHALL NOT overlap the floor rail.

#### Scenario: More floors than fit
- **WHEN** a tall floor list is shown in a short map viewport and scrolled into the middle
- **THEN** the rail shows both directional counts and fades, and scrolling the rail keeps the map pan and zoom unchanged

#### Scenario: All floors fit
- **WHEN** the viewport grows enough to fit every floor
- **THEN** neither overflow count nor fade is shown and no floor is clipped

#### Scenario: Collapse and expand
- **WHEN** the player collapses and then expands the rail
- **THEN** the compact line shows the current floor and only shows an Auto tag while Auto is on
- **AND** reopening shows the current floor without changing visibility or Auto

#### Scenario: The rail disappears and returns
- **WHEN** the player collapses the rail, visits a map without a rail or another area, and returns
- **THEN** the rail is still collapsed, but creating a new Map workspace starts expanded

#### Scenario: A marker bubble never overlaps the rail
- **WHEN** a selected marker has a bubble beside the Map card and focus moves from the canvas to the floor rail
- **THEN** the bubble is readable, Close is operable and the floor rail is unobscured. Moving focus does not change the selection or map view
- **AND** the first Escape returns from the floor rail to the canvas without any selection change, and repeats do nothing

### Requirement: The Map explains why markers are absent
Map SHALL show one compact note for the selected map and its visible floors when the inventory is ready but no marker group, floor or quest filter leaves markers drawable. Marker search SHALL keep nonmatches dimmed and clickable. When no eligible marker matches the search, Map SHALL show a no-match note. Panning alone SHALL NOT show a note. The player position SHALL NOT count as a filterable marker.

#### Scenario: Group switches hide the floor's markers
- **GIVEN** only Quests and Loot markers occur on the visible floor and their switches are off
- **WHEN** the floor is drawn
- **THEN** the note reads "Quests and Loot are off" and points to the marker switches, without naming an off group that has no marker on the floor

#### Scenario: No markers on the current floor
- **WHEN** the active floor selection contains no markers, including any base floor the map still draws
- **THEN** the note reads "No markers on this floor" and, if another floor is available, suggests choosing one

#### Scenario: Quest filters remove every remaining marker
- **GIVEN** at least one marker on the visible floors is in a shown group
- **WHEN** Quest name, Quest trader or the progress filter used while Show all quests is off removes every such marker, even if other groups are also off
- **THEN** the note reads "Filters hide every marker" and Show filters opens the Markers tab, where the quest filters and Show all quests stay reachable

#### Scenario: Marker search has no matches
- **WHEN** a marker search dims every eligible marker and no bubble is open
- **THEN** the note reads "No markers match your search" and has a "Show filters" action; a dimmed marker stays drawable and can be clicked to open its bubble

#### Scenario: An eligible marker remains outside the viewport or a pin matches
- **WHEN** an eligible matching marker remains on the visible floors but the player pans it out of view, or a shown saved pin matches the current search
- **THEN** the Map does not show a false empty or no-match note

#### Scenario: Marker data is not ready
- **WHEN** the selected map's inventory is still loading or its artwork cannot be drawn
- **THEN** the map's loading or artwork notice takes precedence over the no-marker note

#### Scenario: Usable picture is redrawn
- **WHEN** a note is visible and panning asks for a new picture for the same map and floors
- **THEN** the note stays visible while Targrid keeps drawing the usable picture

### Requirement: Marker notes sit below the answer and lead to filters
The note SHALL share the top band and width limit of the Map card and review notice. It SHALL be 8 px below the last visible answer float or alone when neither shows. The fallback SHALL place the picker and floor deck below the whole stack. The note SHALL NOT coexist with an open marker bubble or change the scope or lifetime of an inspection. Show filters SHALL select the existing Markers tab and open the inspector without changing map, floor, or filters.

#### Scenario: Note and Map controls are reachable
- **WHEN** the note, or a failed-picture notice over a retained picture, is shown alone, below a card, below a review notice, or below both on the Map at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in either Ember room
- **THEN** the visible stack, picker, floor deck, map actions and attribution do not overlap; a selected pin's action bar stays reachable when present; visible actions can be reached by keyboard and pointer

#### Scenario: Note uses the measured fallback
- **WHEN** the band cannot fit the note and its action
- **THEN** the existing top-row fallback puts the picker and floor deck below the entire stack without truncating the note's words or action

#### Scenario: Bubble takes precedence
- **WHEN** the player opens a dimmed marker's bubble during a search with no matches
- **THEN** the bubble is shown without the note, the selection and search are unchanged, and closing the bubble restores the note

#### Scenario: Selected marker without a bubble
- **WHEN** a search matches no marker and the selected dimmed marker is offscreen, or onscreen but even the fallback bubble cannot fit
- **THEN** the note shows with Show filters and the selection and search are unchanged; the Markers tab keeps the existing read-only summary only for the onscreen no-fit case

#### Scenario: Open and return from filters
- **WHEN** the player activates Show filters with the inspector closed or on a different tab, in overlay or docked mode
- **THEN** the existing Markers tab opens with the current filters intact, focus moves to its controls, and a closing overlay restores the action's focus if it is still visible or the Map's normal fallback if it is gone

### Requirement: Map artwork states preserve the usable map
Map SHALL use the artwork owner's per-map status to distinguish checking, unavailable artwork, and a failed picture. It SHALL keep usable data and artwork for the current map and floors. An inline artwork failure notice SHALL say whether the picture remains and offer Maps in Settings when available. A failed map list read SHALL instead suggest restarting Targrid. Notices SHALL NOT expose file paths.

#### Scenario: Checking then using saved artwork
- **WHEN** the selected map checks its saved artwork and finds a usable picture
- **THEN** a still loading state gives way to the picture without asking for a download

#### Scenario: No saved artwork
- **WHEN** the selected map has no usable artwork after checking
- **THEN** the Map says the map picture is not available and offers Open Maps in Settings if there is an artwork download action there

#### Scenario: A picture fails after one was drawn
- **WHEN** a new picture request fails and a previous picture for the active map and floors is still usable
- **THEN** the old picture stays visible with inline recovery copy in the top-band slot, without a raw path or decoder error

#### Scenario: Map data could not be opened
- **WHEN** Targrid cannot open its list of maps
- **THEN** Map says "Map data could not be opened" and suggests restarting Targrid without asking the player to choose another map or open artwork settings

### Requirement: The map picker shows quests to work on
Each 32 logical pixel map row SHALL show the global next-raid quest count used by the Quests List for that map. It SHALL show an en dash when the count is unknown, not zero or a progress bar.

#### Scenario: Known count
- **WHEN** the next-raid ranking counts two active quests and one pickup on Woods
- **THEN** the Woods menu row shows 3 regardless of Quest List filters

#### Scenario: Missing counts
- **WHEN** the next-raid inputs are unavailable or the map identity cannot be resolved
- **THEN** the affected map row shows an en dash

#### Scenario: Known map with no eligible work
- **WHEN** the next-raid plan is ready and a prepared map has no eligible work
- **THEN** its row shows 0

### Requirement: Raid rows remain readable
Raid SHALL show its extract heading even when empty. Quest rows SHALL put the portrait beside the quest name and a muted trader and state line. Objective rows SHALL use compact check targets.

#### Scenario: A quest has objectives
- **WHEN** Raid shows a started quest
- **THEN** the quest name and trader and state line sit beside the portrait and its objectives stay actionable

#### Scenario: No matched extracts
- **WHEN** no extracts match
- **THEN** the extract heading stays visible and the empty message aligns with the section content
