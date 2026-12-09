# Spec Delta

## ADDED Requirements

### Requirement: Prices and counts use thousands separators
Prices and counts shown to the player SHALL group the whole part in threes with commas, including in the answer, verdict plate and reason. Keep currency placement, displayed precision and missing-value wording. A count with fewer than four whole digits SHALL not have a separator. Time formats, identifiers, names, and editable values SHALL not acquire grouping from this rule.

#### Scenario: Large prices and counts
- **WHEN** a rouble price of 1234567.5, 1200 items sold, and a quantity of 1250.5 are displayed
- **THEN** the values read `₽1,234,567.50`, `1,200`, and `1,250.5` respectively

#### Scenario: Below the grouping threshold or unavailable
- **WHEN** a total of 999, a zero count, and a missing price are displayed
- **THEN** the counts read `999` and `0`, and the price keeps its unavailable label

#### Scenario: Numbers that are not amounts
- **WHEN** Diagnostics shows scan identifier 1234 or a player enters 1234 in a numeric field
- **THEN** the identifier reads `#1234` and the input retains `1234`, without grouping

#### Scenario: An accessible quest reward quantity
- **WHEN** a quest grants 1234 units of the searched item at the start
- **THEN** its badge reads `×1,234` and its accessible label includes `1,234 on start`

#### Scenario: The answer and verdict agree on formatting
- **WHEN** the current item has an eligible Flea price of 38277 and Therapist pays 7695
- **THEN** the answer and Flea plate show `₽38,277`, and the reason quotes `₽7,695`
