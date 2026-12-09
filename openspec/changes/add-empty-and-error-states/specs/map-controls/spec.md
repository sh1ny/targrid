## ADDED Requirements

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
The note SHALL share the top band and width limit of the Map card and review notice. It SHALL be 8 px below the last visible answer float or alone when neither shows. The fallback SHALL place the side controls below the whole stack. The note SHALL NOT coexist with an open marker bubble or change the scope or lifetime of an inspection. Show filters SHALL select the existing Markers tab and open the inspector without changing map, floor, or filters.

#### Scenario: Note and Map controls are reachable
- **WHEN** the note, or a failed-picture notice over a retained picture, is shown alone, below a card, below a review notice, or below both on the Map at 960 × 720, 1,081 × 720 and 1,920 × 1,080 in either Ember room
- **THEN** the visible stack, picker, floor deck, map actions and attribution do not overlap; a selected pin's action bar stays reachable when present; visible actions can be reached by keyboard and pointer

#### Scenario: Note uses the measured fallback
- **WHEN** the band cannot fit the note and its action
- **THEN** the existing top-row fallback puts the picker, floor deck and map actions below the entire stack without truncating the note's words or action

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

## MODIFIED Requirements

### Requirement: Read latest screenshot is in the picker
The picker SHALL end with a "Read latest screenshot" item that applies the newest saved screenshot to the selected map as assumed evidence. The item SHALL be disabled while no screenshot folder is set and SHALL read "Reading latest…" and be disabled while a read runs. A read that cannot be applied SHALL keep the existing Map evidence.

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
