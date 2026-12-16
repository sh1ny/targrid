# Interface theme delta

## ADDED Requirements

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

## MODIFIED Requirements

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
