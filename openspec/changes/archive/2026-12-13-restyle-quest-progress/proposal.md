# Proposal

## Why

Quests Progress still uses the M11 stack of text and dividers. M14 change 8 gives the existing goals and trader loyalty the new frame's progress bars and data table, and covers Progress at 960 px and full width with the bundled fonts.

## What Changes

- Give Kappa and Lightkeeper separate cards with written counts and bars where the counts support them. Keep missing requirements, unchecked flags and the manual Lightkeeper access control.
- Put the existing trader badge, recorded loyalty and next level requirements in an X17 data table. Keep standing unchecked and keep the catalog's trader order.
- Add one shared progress bar in the approved compact and headline sizes. Record the bar and pip styles in `DESIGN.md`.
- Keep the List tab, the Tree, quest availability, catalog facts, settings and the progress ledger out of this change. The in-game quest-list check still belongs to the M14 close; it checks the List tab, not this restyle.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `quest-tree`: Changes how the existing Progress pane presents goals and trader loyalty and extends its real-font layout coverage.

## Impact

Quests Progress, a shared Ember widget, offline widget tests and the design reference. The view uses the same progress reader, save actions and trader picture cache. No new data source or dependency.

## Decision Making

DECISION_MAKING: important

- Source: repository setting. The owner approved the Progress design on 2026-12-01 and approved the build on 2026-12-13 (item 408), excluding the example facts the view cannot show from its current inputs.

### S1: Restyle the existing Progress facts

- Choice: Apply the approved layout and X17 to the existing goals and loyalty. Keep the Lightkeeper save, Undo and Redo actions.
- Rejected: Add quest availability calculations or new player facts to fill gaps in the layout. Those would change what Progress knows and overlap other changes.
- Reversal cost: Low. No data migration or shared data interface changes.
- Important: yes, because the layout changes what the player sees.
- Chosen by: user.

## Release Notes

The Progress tab in Quests now puts Kappa and Lightkeeper in separate cards and shows trader loyalty in a table.

### Changed

- Compare trader levels and their next requirements in one table. Standing stays unchecked, and your Lightkeeper access controls are unchanged.
