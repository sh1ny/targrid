# Spec Delta


## ADDED Requirements

### Requirement: The palette keeps input and results visually distinct
The palette query SHALL use plain body text and an amber caret without a focus box. Quest rows SHALL put the trader initials beside the name and the known map at the right. The footer SHALL show its keyboard hints as key caps.

#### Scenario: Search for a quest
- **WHEN** the player focuses the query and finds a quest with a known trader and map
- **THEN** the caret is amber, no focus box surrounds the input, the trader initials follow the name and the map stays right-aligned

#### Scenario: Narrow row or missing map
- **WHEN** a quest name is too long to fit or its map is unknown
- **THEN** long text does not push the row beyond the palette, no map is invented, and the footer stays reachable
