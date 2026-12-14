# Proposal

## Why

The quest Tree shows unlock order, but its node glyphs cannot tell the player what is available or why a quest is locked. M14 change 7 brings the Tree into line with List and makes long chains easier to follow.

## What Changes

- Show trader badges, written quest states and a short lock reason or recorded objective count. Reserve dashed node borders for locked quests and keep the error treatment for failed quests.
- Keep the selected prerequisite path in Ember and quiet the other links. Add a read-only minimap on wide panes.
- Replace trader chips with a picker that keeps reward match counts. Keep reward search, scrolling, keyboard movement, the node menu and progress edits.
- Keep the shared quest inspector from change 5. Opening a quest in List from Tree is outside this change.
- Fix #174: skip hidden canvas work and bound dash extraction. Keep the prerequisite conditions in the inspector when links fall back to solid strokes.
- Test the Tree at 960, 1,081 (inspector docked) and 1,920 px with the bundled fonts and inspect fixture screenshots. No new graph modes, zoom controls, objective glyphs or Progress work.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `quest-tree`: Node states, trader picker, path and minimap, and visible-only bounded rendering.
- `trader-badges`: Apply the existing badge and state ring to Tree nodes.

## Impact

Quests and its shared inspector. Update DESIGN.md X15 and X24. Use the existing state projection and picture cache. No new dependency, persisted setting or network host.

## Decision Making

DECISION_MAKING: important

- **Source:** setting
- **S1 (owner roadmap and design; scope confirmed by Ormy):** Keep whole-trader scope and scrolling. Include the picker and a second line. Leave Around selected, Kappa path, zoom and fit out. Reversal cost: medium; these change navigation and viewport behavior.
- **S2 (Ormy):** Keep the 2 px Ember prerequisite path, quiet other links and preserve the meaning of dashed links. Dashed node borders mean Locked. The minimap is read-only and uses pane width. Reversal cost: low; these affect what the player sees.
- **S4 (Ormy):** Fix both remaining parts of #174 here rather than adding drawing work to the hidden or unbounded paths. Reversal cost: medium; the limits protect this view's rendering cost.

### Branch gate

The owner authorized reuse of the dispatched worktree. Pinned `sw` 0.39.1 (interface 3) reported `feat/redesign-quest-tree` clean. After fetching `origin/main`, neither side had commits beyond the other at `fc6a8ce5`. The planning and code roots are the same. No branch switch or bootstrap was needed.

## Release Notes

The quest Tree uses the same states as List. It makes the selected unlock path easier to follow and shows where you are in large trees.

### Added

- Tree nodes show trader portraits when available, written states and the first lock reason or recorded objective progress. Wide panes show a minimap.

### Changed

- Choose a trader from one picker. Reward matches still show a count per trader.
