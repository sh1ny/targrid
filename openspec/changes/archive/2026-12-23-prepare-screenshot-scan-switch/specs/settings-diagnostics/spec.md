# Spec Delta

## MODIFIED Requirements

### Requirement: Problems the player must act on stay reachable from the main windows
Moving diagnostic detail SHALL NOT hide a problem the player must act on. In plain words, the Map and Scanner SHALL keep showing scan rejection and failure reasons and the live scan state. Catalog and local progress errors SHALL stay reachable from them: the status bar SHALL show the item data and progress status words, which lead to the Settings sections that show the error text (Item and map data, Local progress).

#### Scenario: Rejected scan still explains itself
- **WHEN** a scan ends rejected `belowSimilarity` with best candidate X
- **THEN** the Scanner says the name did not match any item closely enough and shows X labelled not accepted, and no text on it contains `belowSimilarity`

#### Scenario: Errors the player must act on stay visible
- **WHEN** the catalog has an error and the Scanner is shown
- **THEN** the status bar says item data is out of date, and following that status opens Settings at Item and map data, which shows the catalog error text

#### Scenario: Local progress error stays reachable
- **WHEN** local progress failed to load with an error and the Scanner is shown
- **THEN** the status bar says "Progress unavailable", and following it opens Settings at Local progress, which shows the load error text
