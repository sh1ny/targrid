# Proposal

## Why

Rail, shortcuts, palette and workspace code each describe the same destinations, and Quests treats its top-bar tabs as a two-way switch. M14 change 4 gives List a place to plug in without rewriting navigation. It prepares M14's three-view layout work; the List layout and owner checks remain with the later changes and milestone close.

## What Changes

- Describe each destination once in the frame module. Quests supplies the frame with its ordered view definitions and owns how each view renders.
- Replace numeric area routing and the Tree/Progress boolean. An unhandled area must fail at compile time or in a test, not open Map.
- Preserve visible text, icons, tooltips, ordering, dimmed entries, accessible states, keys, focus and remembered views. Test existing behavior before moving it.
- Do not add List or change the non-area action table, trader portraits or game-facing behavior.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The existing workspace and quest contracts stay in force; this change has no spec delta.

## Impact

Frame UI, shortcut reservations, the Quests screen and offline tests. No changes to stored settings, profile data or dependencies.

## Decision Making

DECISION_MAKING: important

Source: setting. The owner delegated internal design choices and asked to see the important ones together at build approval.

**S1** — Choice: preserve the shipped behavior and leave List to change 5. Rejected: combine the refactor with new tabs or behavior fixes. Reversal cost: later feature work can build on the same module. Important: yes (visible behavior and scope). Chosen by: user.

**S2** — Choice: share only area keys now. Rejected: move unrelated actions into a common table in this change. Reversal cost: the action table can consume the area definitions in `add-raid-clock`. Important: yes (boundary with a later change). Chosen by: user.

## Release Notes

Internal navigation refactor. The rail, shortcuts and Quests views work as before.

### Changed

- The rail, shortcuts and Quests tabs now share navigation definitions. Their behavior is unchanged.
