## ADDED Requirements

### Requirement: Empty views explain what to do
An empty view SHALL use role colors and Geist UI Heading. Its full form SHALL center a 16 px Ink Secondary icon on a 44 px Lifted Card circle, with 24 px padding, 8 px gaps and a 12.5 px Ink Tertiary instruction at most 300 px wide. In an inspector or panel narrower than 400 px the compact form SHALL omit the circle and align left. An empty view SHALL offer at most one action. It SHALL be a default action unless it is the view's sole primary action.

#### Scenario: Roomy empty pane in either room
- **WHEN** Quests has no quest data in a roomy pane in either Ember room
- **THEN** the empty state shows the centered icon, Geist heading and bounded instruction in that room's colors, with one action

#### Scenario: Compact inspector
- **WHEN** an inspector narrower than 400 px has no pins
- **THEN** its message is left aligned, without an icon circle, and does not duplicate the existing Add pin control

### Requirement: Loading rows do not animate
A list awaiting its first usable data SHALL identify what is loading and use static Lifted Card skeleton rows at the final row height. Data that is still usable during a refresh SHALL remain visible instead of turning back into a skeleton.

#### Scenario: Waiting for rows
- **WHEN** a mode's quest data is loading without a usable result
- **THEN** the pane names what is loading, its placeholder rows have the target row height and no shimmer or animated progress bar runs

#### Scenario: Refresh with usable rows
- **WHEN** the current mode's quest data refreshes while its rows are usable
- **THEN** the rows stay visible and no skeleton replaces them

### Requirement: Error and offline banners stay inline
An error SHALL appear inline above what it affects, with at most one action for that error. Warning and error banners SHALL use the matching fill, border and ink roles. A connection failure SHALL use neutral roles and keep usable content visible. A banner SHALL wrap at enlarged text and SHALL NOT open a modal.

#### Scenario: An offline refresh keeps content
- **WHEN** an item data refresh cannot reach tarkov.dev and the mode has saved item data
- **THEN** a neutral banner appears inline with one Refresh action, and the saved item data remains usable

#### Scenario: No usable data after a non-connection failure
- **WHEN** tarkov.dev returns invalid item data and no saved data is available
- **THEN** a banner uses error fill, border and ink, and its words and Refresh action remain reachable without clipping at enlarged text
