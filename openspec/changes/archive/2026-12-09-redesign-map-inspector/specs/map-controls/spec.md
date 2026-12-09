# Spec Delta

## MODIFIED Requirements

### Requirement: This raid lists the matched extracts
The Map inspector's Raid tab SHALL list each matched extract whose category and floor are visible, whether or not its marker is in view. Each row SHALL show its badge and name, with the screenshot age above the list. Choosing an eligible row SHALL select that marker and bring it into view. If the inspector is an overlay, choosing an eligible row SHALL close the overlay and focus the Map canvas so the revealed marker is visible. The docked inspector SHALL stay open. An extract that is no longer matched, eligible or from the current map content SHALL NOT be revealed. With no matches the extracts section SHALL show its existing empty state. The checklist of this map's quest objectives SHALL follow the extracts section independently of whether a raid panel has been read or has matches.

#### Scenario: Matched extracts
- **WHEN** the last raid-panel reading matched two extracts on the current map
- **THEN** both are listed with their badges, and choosing one selects it on the map

#### Scenario: No reading
- **WHEN** no raid-panel reading has matched an extract on this map
- **THEN** the extracts section shows its existing empty state, and this map's quest objectives can still be shown below it

#### Scenario: Matched extract is hidden
- **WHEN** a matched extract's category is switched off
- **THEN** that extract is not listed and no hidden marker can be selected from the section

#### Scenario: Matched extract outside the view
- **WHEN** the map is zoomed in so that a matched extract is outside the viewport
- **THEN** that extract is still listed

#### Scenario: Choosing an off-view row
- **WHEN** the player chooses a row whose extract is outside the viewport
- **THEN** the view pans at the same zoom until the marker is in view, and its bubble opens when it fits

#### Scenario: Choosing an in-view row
- **WHEN** the player chooses a row whose extract is already in view
- **THEN** the view does not move and its bubble opens when it fits

#### Scenario: Selected pin gives way
- **WHEN** a saved pin is selected and the player chooses a matched extract in Raid
- **THEN** only that marker is selected, and the pin's action bar closes

#### Scenario: Reveal from the overlay
- **WHEN** the player chooses an eligible matched extract in the overlay inspector
- **THEN** the overlay closes, the Map canvas has primary focus instead of the opener, and the marker is selected
- **AND** a fresh Escape on the canvas clears the marker selection

#### Scenario: An outdated extract row does nothing
- **WHEN** a Raid row is activated after its category is hidden, the raid highlights replace its match, or the map content changes
- **THEN** the action leaves selection and view unchanged, keeps an open overlay open, and does not move focus

#### Scenario: Age advances
- **WHEN** the section stays shown for a minute after a match
- **THEN** the age it shows has advanced by a minute

#### Scenario: Later non-panel screenshot
- **WHEN** a later screenshot has no raid panel and the earlier matches are retained
- **THEN** the age shown stays that of the screenshot that matched them
