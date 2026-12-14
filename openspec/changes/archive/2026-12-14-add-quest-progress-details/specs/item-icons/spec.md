# Spec Delta

## MODIFIED Requirements

### Requirement: Icons download only for shown items

Blackgrid SHALL request an item's icon only while the visible Scanner answer block or Map card, a visible history row, or a visible row of the open Collector checklist shows that item and the item has an icon link. It SHALL NOT prefetch icons in bulk, for catalog items not shown, or for an item with no icon link.

#### Scenario: Showing an uncached item downloads its icon once

- **WHEN** the visible Scanner answer block or Map card shows an item with an icon link and no cached icon
- **THEN** exactly one GET is sent to that icon link, and the icon is shown after it completes

#### Scenario: A catalog refresh downloads nothing

- **WHEN** a catalog with 5,000 items that have icon links is committed and no item is shown
- **THEN** no icon request is sent

#### Scenario: An item without a picture sends no request

- **WHEN** the visible Scanner answer block or Map card shows an item with no icon link
- **THEN** no icon request is sent, and the generic icon is shown

#### Scenario: A hidden answer does not request an icon
- **WHEN** the current item changes while Quests or Settings is open
- **THEN** the hidden answer requests no icon; only a visible answer, a visible history row or a visible Collector checklist row can request one

#### Scenario: Only visible Collector rows request icons
- **WHEN** the Collector checklist is open with some rows scrolled fully out of view, or is collapsed
- **THEN** only rows that intersect the visible area request icons, and a collapsed list requests none
