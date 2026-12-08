# Spec Delta

## ADDED Requirements

### Requirement: Controls and numbers use the interface face
In both rooms, input text and hints, picker triggers and options, and list rows SHALL use Geist. Displayed prices, counts, times, durations and percentages SHALL use Geist with tabular figures. Literata SHALL be reserved for standalone titles, including subject headers and dialog or sheet headings.

#### Scenario: An item title beside controls
- **WHEN** a selected item is shown next to the item search and its list of results
- **THEN** the selected item's standalone title uses Literata, while the search hint, typed text and result names use Geist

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
