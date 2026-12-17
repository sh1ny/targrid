# Spec Delta

## ADDED Requirements

### Requirement: List menu entries with details are distinct
In the Other ideas menu and the compact trader picker, each entry SHALL show its name on its own line and its details below in the quieter detail style. The space between the text of two entries SHALL be larger than the space between the lines inside one entry. Each entry SHALL remain one menu item whose accessible name includes its name and all its details.

#### Scenario: Short and long trader lists
- **WHEN** the player opens Other ideas with one map that names several pickup traders and one that names none
- **THEN** each entry shows the map name on its own line and its counts below, followed by its traders when there are any
- **AND** the space between the two entries is larger than the space between the name and the details

#### Scenario: Wrapped details at larger text
- **WHEN** the details wrap onto more lines at 100% or 200% text scale
- **THEN** no text is clipped and the space to the next entry is larger than the space between the wrapped lines

#### Scenario: Choose an entry
- **WHEN** the player chooses an Other ideas entry with the pointer or the keyboard
- **THEN** the Map opens on that entry's map

#### Scenario: Screen reader reads an entry
- **WHEN** a screen reader reaches an Other ideas entry
- **THEN** it finds one menu item that reads the map name, the counts and the traders

#### Scenario: Compact trader picker
- **WHEN** the player opens the trader picker in a window too narrow for the trader list
- **THEN** each trader's name, loyalty and available count form one entry, and the space to the next entry is larger than the space between its lines
