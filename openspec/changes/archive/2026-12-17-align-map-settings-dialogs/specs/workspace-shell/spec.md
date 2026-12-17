# Spec Delta


## ADDED Requirements

### Requirement: The palette keeps input and results visually distinct
The palette query SHALL use plain body text and an amber caret without a focus box. Rows with a kind label SHALL put it 8 px after the name and keep trailing details at the right. Quest rows SHALL lead with the trader initials badge, put the trader's name 8 px after the quest name, and end with the known map at the right. The footer SHALL show its keyboard hints as key caps.

#### Scenario: Search for a quest
- **WHEN** the player focuses the query and finds a quest with a known trader and map
- **THEN** the caret is amber and no focus box surrounds the input
- **AND** the initials badge leads the row, the trader's name follows the quest name after 8 px, and the known map ends the row at the right

#### Scenario: Narrow row or missing map
- **WHEN** a quest name is too long to fit or its map is unknown
- **THEN** long text does not push the row beyond the palette, no map is invented, and the footer stays reachable
