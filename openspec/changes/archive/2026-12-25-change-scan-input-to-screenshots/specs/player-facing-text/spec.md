# Spec Delta

## MODIFIED Requirements

### Requirement: Shown states use plain-language labels
Wherever a screen shows a catalog status, a local progress status, a map input status, a raid panel state, a scan rejection reason, a scan failure code, a found-in-raid state or an activity source, it SHALL show a plain-language label for that value, never the value's internal name. Every application-visible value of each of these SHALL have a label, written as words with spaces, not camelCase.

#### Scenario: Stale catalog in the footer
- **WHEN** the catalog status is stale
- **THEN** the footer says the item data is out of date, and no footer text contains `stale`

#### Scenario: Imported scan in history
- **WHEN** a history row's activity source is an imported scan
- **THEN** the row says "Imported scan", and no row text contains `importedScan`

#### Scenario: Every value has a label
- **WHEN** the label of each value of each listed kind is taken
- **THEN** every label is non-empty, differs from the value's internal name unless that name is one lowercase word, and contains no lowercase letter followed by an uppercase letter

#### Scenario: Unknown found-in-raid state
- **WHEN** the decision card shows an item whose found-in-raid state is unknown
- **THEN** the card says found in raid is unknown in words, and no card text contains `FIR: unknown`

#### Scenario: Reader failures
- **WHEN** reading times out, the reader fails or a marker file fails
- **THEN** use `reading the item took too long`, `item reader error` or `item marker file problem` respectively, never a capture, trigger, supersession, start or stop label

#### Scenario: Specific job refusals
- **WHEN** the screenshot scale or peak limit rejects a frame
- **THEN** the short label is `screenshot size not supported` or `too many possible item windows` respectively, not `no item in the screenshot`
