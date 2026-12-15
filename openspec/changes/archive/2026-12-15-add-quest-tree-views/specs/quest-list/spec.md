# Quest List delta

## ADDED Requirements

### Requirement: Inspector opens a quest in its real List group
Open in List in the quest inspector outside List SHALL select the current-mode quest in its actual List status group, scroll to the row and move keyboard focus to it. The action SHALL clear only filters that would hide the row and preserve grouping. It SHALL NOT change recorded quest state.

#### Scenario: Destination row is offscreen
- **WHEN** the player opens a quest whose actual group is not current and whose row is not mounted
- **THEN** List selects the actual group and the quest, removes conflicting trader, map or Kappa filters, preserves compatible filters and map grouping, and scrolls and focuses the exact row

#### Scenario: Compatible filters and hidden saved map
- **WHEN** the target matches the active trader and affirmative Kappa filters but a saved map filter cannot be resolved
- **THEN** List clears the saved map filter and preserves the trader and Kappa filters

#### Scenario: Stale or superseded navigation
- **WHEN** the target leaves the effective catalog, the mode changes, the player leaves List, or a later navigation supersedes a pending row reveal
- **THEN** the old request does not select or focus a different row or steal focus from the destination

#### Scenario: Target moves groups before the focus handoff
- **WHEN** new progress moves the quest to a different group while its row reveal is pending
- **THEN** the pending reveal is canceled; it does not switch groups again or focus a different quest

#### Scenario: Player interrupts a pending reveal
- **WHEN** the player scrolls, changes a List control, selects another row or moves focus while a reveal is pending
- **THEN** the reveal stops and does not scroll or take focus again

#### Scenario: End of a short or grouped list
- **WHEN** Open in List targets the first or last row
- **THEN** that row is visible and focused with the same scroll bounds as reaching it by scrolling, whether or not map grouping is on
