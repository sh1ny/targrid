## MODIFIED Requirements

### Requirement: A selected pin has an action bar on the map
While a saved pin is selected, a bar at the bottom of the map SHALL show the pin's label with Edit, Remove and Close actions. It SHALL NOT take height from the map. While settings are being saved, Edit and Remove SHALL be disabled. Map SHALL select at most one marker or pin at a time. Leaving the selected map, removing the selected pin or hiding Saved pins SHALL clear the pin selection. Marker search SHALL NOT clear a selected pin by dimming it.

#### Scenario: Pin selected
- **WHEN** the player selects a saved pin on the map
- **THEN** the bar shows its label, Edit, Remove and Close, and the map keeps its height

#### Scenario: Pin closed
- **WHEN** the player chooses Close
- **THEN** the bar is gone and the pin is no longer selected

#### Scenario: Actions while saving
- **WHEN** settings are being saved while a pin is selected
- **THEN** Edit and Remove are disabled and Close still works

#### Scenario: Markers and pins replace each other
- **WHEN** the player selects an eligible pin while a marker is selected, or an eligible marker while a pin is selected
- **THEN** only the newly selected target remains selected and its predecessor's bubble or action bar closes

#### Scenario: A pin loses selection and does not regain it
- **WHEN** the player switches maps, removes the selected pin, or hides Saved pins
- **THEN** the action bar closes and the selection does not return on a map revisit, if that record reappears, or when Saved pins is shown again

#### Scenario: A cleared pin does not consume Escape
- **GIVEN** an answer card is open and the selected pin has just cleared
- **WHEN** a fresh Escape reaches the Map canvas with no higher layer open
- **THEN** the answer card dismisses on that press

#### Scenario: A failed hide or removal keeps the pin selected
- **WHEN** the player turns Saved pins off or confirms Remove for the selected pin, and that write is held and then fails
- **THEN** the pin stays selected and its action bar stays open during the write and after the failure

#### Scenario: Search dims a selected pin
- **WHEN** a search no longer matches the selected pin
- **THEN** the pin dims and its action bar stays open
