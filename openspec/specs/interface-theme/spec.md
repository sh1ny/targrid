# interface-theme Specification

## Purpose
Defines Blackgrid's visual system: the Ember dark and light rooms built from the design tokens, the saved theme choice, the bundled fonts and their notices, and the rule that screens take their colours only from the theme.

## Requirements

### Requirement: Two rooms built from the design tokens
The app SHALL provide a dark room and a light room. Each SHALL take every colour role, type role, corner radius and control size from the Ember token values recorded in DESIGN.md, under the same role names in both rooms. Blackgrid's own roles (the verdict greens and the map ground) SHALL have a dark and a light value too.

#### Scenario: Dark room carries the dark token values
- **WHEN** the app builds its dark room
- **THEN** the canvas, panel, raised, ink, accent and hairline roles equal the dark values in DESIGN.md (canvas `#0c0c0e`, panel `#121215`, raised `#18181c`, ink `#e8e6e1`, accent `#e9a14b`, hairline white at 7% alpha, `0x12FFFFFF`)

#### Scenario: Light room carries the light token values
- **WHEN** the app builds its light room
- **THEN** the same roles equal the light values in DESIGN.md (canvas `#f7f6f3`, panel `#efede9`, raised `#ffffff`, ink `#1d1b18`, accent `#d98a2b`, hairline `#1e1810` at 9% alpha, `0x171E1810`), and the accent-text role is `#8a4c05`

#### Scenario: The map ground does not follow the room
- **WHEN** either room is built
- **THEN** the map ground role is `#0c0c0e` in both rooms

### Requirement: Screens take colours only from the theme
Outside the theme and token sources, code under `lib/ui` SHALL NOT construct colour literals or use Material's named colour constants, except fully transparent. The offline test suite SHALL check this and name the file and line of each hit. The map's own palette lives under `lib/maps` and `lib/domain`, outside this rule; map painting code in `lib/ui` reads it from there.

#### Scenario: A screen reads its colours from the theme
- **WHEN** the offline test suite runs the colour check over `lib/ui` on the finished change
- **THEN** it reports no hits

#### Scenario: A hard-coded colour is reported
- **WHEN** a file under `lib/ui` other than the theme and token sources contains `Color(0xff123456)` or `Colors.amber`
- **THEN** the check fails and names that file and line

### Requirement: Saved theme choice
Settings SHALL hold a theme choice of System, Dark or Light, with System as the default. System SHALL follow the Windows light or dark setting, including a change made while the app runs. The choice SHALL be saved with the other settings and restored at the next launch.

#### Scenario: Default follows Windows
- **GIVEN** no theme choice has been saved
- **WHEN** the app starts while Windows is in light mode
- **THEN** the app shows the light room, and Settings shows System selected

#### Scenario: A chosen room survives a restart
- **WHEN** the player selects Dark and the app is restarted
- **THEN** the app starts in the dark room, and Settings shows Dark selected, whatever the Windows setting is

#### Scenario: Windows changes while System is chosen
- **GIVEN** System is selected and the app shows the dark room
- **WHEN** Windows switches to light mode
- **THEN** the app shows the light room without a restart

#### Scenario: An unreadable theme value
- **GIVEN** saved settings whose theme value is missing, not a string or not one of the three choices
- **WHEN** settings are loaded
- **THEN** the theme choice is System, and every other saved setting keeps its saved value

#### Scenario: Saving the choice fails
- **WHEN** saving a new theme choice fails
- **THEN** the save error is shown as for any other setting ("Your previous settings are kept"), and the app shows the room of the previous choice, with that choice selected in Settings

### Requirement: Theme switch in Settings
Settings SHALL show the theme choice as one control with three options in the order System, Dark, Light, with the current choice selected. Selecting an option SHALL change the room at once, with no transition animation, and save the choice.

#### Scenario: Switching rooms
- **GIVEN** the app shows the dark room
- **WHEN** the player selects Light in Settings
- **THEN** the next frame shows the light room and Light is selected

#### Scenario: Selecting the current option
- **WHEN** the player selects the option that is already selected
- **THEN** the room does not change and no save is attempted

### Requirement: Bundled fonts with notices
The app SHALL bundle Geist and Literata as font assets and use them as the interface and title families, so they do not depend on fonts installed on the player's machine. `THIRD_PARTY_NOTICES.md` SHALL name each bundled font file with its family, version or source revision, source URL and SHA-256, followed by the full SIL Open Font License 1.1 text with the family's copyright line.

#### Scenario: Interface text uses the bundled family
- **WHEN** a widget test renders body text in either room
- **THEN** its font family is Geist, and an item name in a title role uses Literata

#### Scenario: Every font file has a notice entry
- **WHEN** the offline test suite checks the font assets
- **THEN** every font file declared in `pubspec.yaml` exists, its SHA-256 matches the one named in `THIRD_PARTY_NOTICES.md`, and the OFL text for its family is present

#### Scenario: A font file changes without its notice
- **WHEN** a bundled font file's bytes differ from the SHA-256 recorded in `THIRD_PARTY_NOTICES.md`
- **THEN** the check fails and names that file

### Requirement: Ember surfaces and labels
Docked panels SHALL be separated by surface tone and a 1px hairline, with no shadow. Pressable controls SHALL be pill-shaped and containers SHALL have soft corners. Section labels SHALL be sentence case. The brand lockup (the wordmark and its tagline) is exempt and keeps its capitals.

#### Scenario: A docked panel has no shadow
- **WHEN** the Scanner is rendered in either room
- **THEN** each docked panel has the panel surface colour, a 1px hairline border and no elevation or shadow

#### Scenario: Section labels are sentence case
- **WHEN** the Scanner's scan evidence panel, the recent scans part of Diagnostics, and the Map's map picker are rendered
- **THEN** their labels read "Scan evidence", "Recent scans" and the map's display name (for example "Customs"), none of them in uppercase, and the Scanner shows no "Manual inspection" or "Recent scans" label

#### Scenario: The brand lockup keeps its capitals
- **WHEN** the header is rendered
- **THEN** the wordmark reads "TARGRID" and the tagline "TRACK. PLAN. SURVIVE."

#### Scenario: Missing screenshot folder
- **WHEN** Scanner shows the missing-folder instruction
- **THEN** the same heading stays in sentence case and no Live scan label appears

### Requirement: Dialogs, sheets and the startup screen in Ember
Every dialog the app opens SHALL use the Ember raised surface and every bottom sheet the Ember panel surface, a dialog with 12px corners and a sheet with 12px top corners, its title in the Literata Title role, Ember button variants with at most one primary action, and the theme's colours in both rooms. The startup screen SHALL use the Canvas surface of the room Windows asks for. Each dialog SHALL keep its wording, actions and keyboard behaviour.

#### Scenario: Stats dialog
- **WHEN** Stats opens in the light room
- **THEN** its surface is the light raised colour with 12px corners, "Close" is the only primary action and "Clear stats" is a quiet action

#### Scenario: Confirm dialog
- **WHEN** the player asks to remove a pin
- **THEN** the confirm dialog shows "Remove" as its one primary action and "Cancel" as a quiet action, and Escape cancels

#### Scenario: Marker list sheet
- **WHEN** the marker list sheet opens on the Map
- **THEN** its surface is the panel colour with 12px top corners, and its title is in the Literata Title role

#### Scenario: Map help closes
- **WHEN** Map help is open and the player presses Escape
- **THEN** it closes and keyboard focus is back on the map

#### Scenario: Startup error
- **WHEN** local storage cannot be opened
- **THEN** the startup screen shows the storage message word for word and "Retry opening local storage" in Ember styling

### Requirement: Controls and numbers use the interface face
In both rooms, input text and hints, picker triggers and options, and list rows SHALL use Geist. Displayed prices, counts, times, durations and percentages SHALL use Geist with tabular figures. Literata SHALL be reserved for standalone titles, including subject headers and dialog or sheet headings.

#### Scenario: An item title beside controls
- **WHEN** the player views a selected item's title, the palette, the shortcuts sheet and the Shortcuts settings in either room
- **THEN** the item title and Shortcuts headings use Literata, while the palette query and hint, result names, shortcuts list, Settings rows and key dropdowns use Geist

#### Scenario: An open picker is still a control
- **WHEN** the current-map picker opens in either room
- **THEN** its selected map label and the list of map options use Geist, including the selected option

#### Scenario: Different digits occupy the same space
- **WHEN** the app renders prices and counts with the bundled font in either room, and a value's digits change without changing character count or punctuation
- **THEN** the width of the value stays the same

#### Scenario: Times keep their time format
- **WHEN** a current quote time of 11:08 and a raid countdown of 31 minutes and 42 seconds are displayed
- **THEN** the tag shows `Prices 11:08` and the timer shows `31:42`, both in tabular Geist

#### Scenario: Diagnostic durations keep their precision
- **WHEN** scan diagnostics show a stage duration of 1234.5 milliseconds
- **THEN** the duration shows `1234.5 ms` in tabular Geist without a thousands separator

#### Scenario: A volume percentage keeps its unit
- **WHEN** Settings shows the Alerts volume at 75 percent
- **THEN** its value reads `75%` in tabular Geist

### Requirement: Empty views explain what to do
An empty view SHALL use role colors and Geist UI Heading. Its full form SHALL center a 16 px Ink Secondary icon on a 44 px Lifted Card circle, with 24 px padding, 8 px gaps and a 12.5 px Ink Tertiary instruction at most 300 px wide. In an inspector or panel narrower than 400 px the compact form SHALL omit the circle and align left. An empty view SHALL offer at most one action. It SHALL be a default action unless it is the view's sole primary action.

#### Scenario: Roomy empty pane in either room
- **WHEN** Quests has no quest data in a roomy pane in either Ember room
- **THEN** the empty state shows the centered icon, Geist heading and bounded instruction in that room's colors, with one action

#### Scenario: Compact inspector
- **WHEN** an inspector narrower than 400 px has no pins
- **THEN** its message is left aligned, without an icon circle, and does not duplicate the existing Add pin control

### Requirement: Loading rows do not animate
A list awaiting its first usable data SHALL identify what is loading and use static Lifted Card skeleton rows at the final row height. Rows that will show a picture SHALL include a picture block with three text bars. Data that is still usable during a refresh SHALL remain visible instead of turning back into a skeleton. The loading presentation SHALL NOT add retries.

#### Scenario: Waiting for rows
- **WHEN** a mode's quest data is loading without a usable result
- **THEN** the pane names what is loading, its placeholder rows have the target row height and no shimmer or animated progress bar runs

#### Scenario: Refresh with usable rows
- **WHEN** the current mode's quest data refreshes while its rows are usable
- **THEN** the rows stay visible and no skeleton replaces them

### Requirement: Error and offline banners stay inline
An error SHALL appear inline above what it affects, with at most one action for that error. Warning and error banners SHALL use the matching fill, border and ink roles. A connection failure SHALL use neutral roles and keep usable content visible. A banner SHALL use a 16 px leading icon, 12.5 px text and a 24 px tone-outlined action at default scale. A banner SHALL wrap at enlarged text and SHALL NOT open a modal.

#### Scenario: An offline refresh keeps content
- **WHEN** an item data refresh cannot reach tarkov.dev and the mode has saved item data
- **THEN** a neutral banner appears inline with a Wi-Fi off icon and one Refresh action, and the saved item data remains usable

#### Scenario: No usable data after a non-connection failure
- **WHEN** tarkov.dev returns invalid item data and no saved data is available
- **THEN** a banner uses error fill, border and ink with the decorative Error icon, and its words and Refresh action remain reachable without clipping at enlarged text

### Requirement: Compact controls share the Ember treatment
The named view and choice controls SHALL use the same pill segment treatment, with a 30 px track and 24 px options at default text scale. Filter chips SHALL be 24 px, pill pickers and compact icon buttons 28 px. Each control SHALL retain its applicable selection, disabled and focus states and input behavior.

#### Scenario: Consistent controls at default scale
- **WHEN** the player opens Quests, Map Markers or Settings in either room
- **THEN** Quests views, List status, Tree scope, manual quest states, Map inspector tabs and Settings theme and mode use the same segment treatment; List and trader filter chips are 24 px; the Tree trader and Settings pickers are 28 px; trader badges fit inside the controls without increasing their height; Tree zoom buttons are 28 px and have tooltips

#### Scenario: Narrow or unavailable controls
- **WHEN** List filters do not fit on the same line, or a picker option or zoom action is unavailable
- **THEN** the List filters wrap without losing an action, unavailable actions cannot change selection or zoom, and available actions remain focusable and operable by keyboard

### Requirement: Frame and compact controls use Targrid line icons
The frame and the changed controls SHALL use Targrid's monochrome line glyphs at their specified sizes. Icons paired with labels SHALL not duplicate those labels for assistive technology. Map marker glyphs SHALL remain unchanged.

#### Scenario: Icons and labels agree
- **WHEN** the frame is shown in either room
- **THEN** Quests uses the checklist glyph, Import uses the folder glyph, and the rail and toolbar expose their existing action names

#### Scenario: An icon replaces a full search label
- **WHEN** the Search field contracts to the icon-only button
- **THEN** the button still exposes Search and its shortcut without relying on the glyph alone

### Requirement: Interface text does not inherit extra tracking
Body, control, label and UI heading roles SHALL use zero letter spacing. Standalone Literata titles and the wordmark SHALL retain their deliberately specified tracking.

#### Scenario: Control text is not spread out
- **WHEN** a List filter, settings picker and banner render in either room
- **THEN** their Geist body and control roles use zero letter spacing

#### Scenario: Intentional tracking is not cleared
- **WHEN** the frame wordmark and a standalone title render
- **THEN** they use their own specified tracking, not the untracked body role
