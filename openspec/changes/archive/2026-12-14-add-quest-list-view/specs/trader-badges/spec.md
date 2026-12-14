# Trader badges delta

## MODIFIED Requirements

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
