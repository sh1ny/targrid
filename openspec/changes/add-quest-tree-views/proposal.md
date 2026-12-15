# Proposal

## Why

The full trader graph makes it hard to follow a particular unlock chain or find the quests the catalog marks for Kappa. M14 change 10 adds those views and lets players move straight from a Tree quest to its List row.

## What Changes

- Keep Whole trader as the default. Add Around selected and Kappa path using the same quest graph, node states and inspector.
- Add Zoom in, Zoom out and Fit to the Tree. Preserve reward search, keyboard navigation, the node menu, state edits and the minimap.
- Add Open in List to the quest inspector outside List. Show and focus the quest in its real status group, clearing only filters that hide it.
- Fix the empty space above some Tree chains. Reproduce the gap in a layout test before changing the layout.

Lightkeeper, trader standing and unrelated List changes are out of scope.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `quest-tree`: Tree scopes, zoom, fit and compact chain layout.
- `quest-list`: Inspector navigation to a quest's visible, focused List row.

## Impact

Quests controller and view, existing graph queries and layout, shared inspector and shell focus routing, List session controls, and DESIGN.md. No changes to saved progress, catalog feeds or Progress totals.

## Release Notes

The quest Tree can show the chain around a selected quest or the catalog's known routes to Kappa. Zoom in to read a node, fit the graph to see the whole view, or open a quest directly in List.

### Added

- Around selected, Kappa path, and zoom and fit controls in the quest Tree.
- Open in List in the quest inspector brings the quest's row into view and focuses it in the correct status group.

### Fixed

- Removed the empty rows above some quest chains.
