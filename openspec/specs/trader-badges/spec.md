# trader-badges Specification

## Purpose

Make traders recognizable in Targrid's quest views without requiring a portrait download or relying on color to communicate quest state.

## Requirements

### Requirement: Trader identity has a stable badge

Named List trader controls and quest rows, Tree toolbar chips, the selected quest's trader line in the inspector, the node menu header, Progress loyalty rows, and Map quest trader filters and checklist rows SHALL use the same circular trader badge for a known trader. The badge SHALL retain its size when a portrait replaces the initials. Trader names SHALL remain available as text or accessible labels. Tree nodes SHALL retain their current name space and glyphs.

#### Scenario: Catalog portrait is displayed
- **WHEN** a trader badge is shown on a portrait-enabled surface and its catalog portrait is ready
- **THEN** the portrait occupies the same circle as the initials it replaces

#### Scenario: Portrait cannot be shown
- **WHEN** a trader has no catalog portrait, or it is pending, refused or undecodable
- **THEN** the badge displays the trader's initials without shifting the row

#### Scenario: No specific trader
- **WHEN** a control selects all traders or a quest has no identified trader
- **THEN** it does not display a badge for an invented trader

### Requirement: Portraits follow picture-cache policy

Portrait-enabled badges SHALL use only the displayed trader's catalog portrait through the existing picture cache. Quest results in the command palette SHALL show trader initials where a trader is identified and SHALL NOT request portraits.

#### Scenario: Trader becomes visible
- **WHEN** a portrait-enabled badge for an identified trader with a catalog portrait becomes visible
- **THEN** it can obtain that picture through the existing cache, subject to all cache rules

#### Scenario: Palette lists a trader whose portrait is not cached
- **WHEN** a quest result with a known trader is shown in the command palette
- **THEN** it shows initials and makes no portrait request

#### Scenario: Palette lists a quest without a trader
- **WHEN** a quest result has no identified trader
- **THEN** the result does not turn its fallback label into a badge

#### Scenario: Trader is outside the shown surface
- **WHEN** an eagerly mounted trader row is clipped out of its viewport, or Progress hides the mounted Tree
- **THEN** the hidden badge does not start a portrait download

#### Scenario: Layout moves a badge without scrolling
- **WHEN** content above a portrait-enabled badge grows or shrinks, or the window is resized, so the badge enters or leaves its viewport without a scroll
- **THEN** an entering badge can obtain its portrait without further input, and a leaving badge releases its hold

#### Scenario: The shown trader changes during a download
- **WHEN** a badge is hidden, or its trader or catalog link changes during a portrait download
- **THEN** it releases the old request and a late result cannot replace another trader's initials

### Requirement: A badge ring describes a known quest state

List quest rows, the inspector and the node menu SHALL pair the same ring and status word: Available, Active, Locked, Done or Failed. The Map checklist SHALL retain its recorded-state ring and write "Started". Trader-only badges and quests whose current progress cannot be read SHALL NOT show a state ring. Tree nodes retain their glyphs until the Tree redesign.

#### Scenario: The quest has a recorded state
- **WHEN** a quest with an identified trader is recorded Started or Finished, or is recorded Failed and not known to be restartable
- **THEN** its List row, inspector and menu use the Active, Done or Failed word and matching ring, respectively, and the Map checklist still writes Started for a started quest

#### Scenario: Availability without a recorded state
- **WHEN** a quest has no recorded state in a readable mode's progress and its entry gates all pass or leave an unchecked fact
- **THEN** its List row, inspector and menu have the Available or Locked word and ring, respectively, without claiming a recorded state

#### Scenario: The badge has no known quest state
- **WHEN** a badge identifies a trader without a specific quest or without readable current progress for that quest
- **THEN** the badge has no state ring
