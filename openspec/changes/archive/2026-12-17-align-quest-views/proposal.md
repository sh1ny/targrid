# Align the quest views

## Why

List rows take more space than the approved design, and the inspector, Tree and Progress give too much visual weight to secondary information. M14 change 13 aligns those views and advances the real-font layout and List grouping exit criteria. The owner checks quest suggestions against the game at milestone close; this change uses offline fixtures only.

## What Changes

- Compact List quest and trader rows, match the loading placeholders, align map and progress columns, and offer one way out of an empty filter. Keep each quest in exactly one status group.
- Put inspector navigation below the objectives and render rewards by phase as tags. Mark each unrecorded objective without implying zero or completion.
- Improve Tree readability, fit more columns without routing through nodes, and show keyboard focus separately from pointer selection.
- Align the Progress goal cards and loyalty table. Hide the quest inspector on Progress without losing its List or Tree state. Standing stays unchecked.
- Keep line-icon SVG sources outside the app bundle, and rebuild and compare the compiled icons in CI.

Out of scope: Map (including its quest section), Settings, What's New, the command palette, Scanner, live checks, new quest rules, the Lightkeeper chain, and the season summary.

## Capabilities

### Modified Capabilities

- `quest-list`: Compact rows, accessible loyalty labels, empty-filter recovery, and objective and navigation presentation in the shared inspector.
- `quest-tree`: Off-path legibility and keyboard focus distinct from pointer selection.
- `quest-planning`: Present next loyalty requirements without inferring standing.
- `workspace-shell`: Hide the quest inspector on Progress without resetting its open state or selection.
- `continuous-integration`: Check shipped UI icons against a fresh offline compile.
- `release-publishing`: Apply the same check to tags with UI icon tooling while retaining admission for eligible historical tags.

## Impact

Quests widgets, the Quests inspector route, design values in X15 and X24, inspector exceptions in X11 and X16, and offline fixtures. The existing per-quest projection and persistence are unchanged. The icon rebuild uses the pinned compiler; no runtime dependency is added.

## Decision Making

DECISION_MAKING: important
- **Source:** setting, with the owner directing that internal mechanics be recorded and included in the build approval request rather than asked separately.

### S1: One change for the Quests area

- **Choice:** Keep List, Tree, Progress and their shared inspector together; commit the icon tooling as the first implementation group.
- **Rejected:** Split the three views into separate changes. They share inspector navigation and state, and the acceptance check spans all three.
- **Reversal cost:** medium.
- **Important:** yes, milestone scope and player-visible behavior.
- **Chosen by:** user.

### S2: Keep established quest semantics

- **Choice:** Keep unrecorded objectives distinct from recorded zero, write loyalty as LL with full accessible wording, omit Opens soon, and leave standing unchecked.
- **Rejected:** Add a second home for Locked quests or infer missing progress or standing.
- **Reversal cost:** medium.
- **Important:** yes, changes what players see.
- **Chosen by:** user.

### S3: Empty-filter recovery

- **Choice:** Offer the first single filter removal that restores rows (Kappa, map, trader); otherwise clear those filters together only if that restores rows. Preserve status and grouping. If the status itself is empty, name it without offering an action.
- **Rejected:** Offer an action that can leave the list empty or switch status automatically.
- **Reversal cost:** low.
- **Important:** yes, changes the action the player sees.
- **Chosen by:** user.

## Release Notes

The Quests views show more quests at once and make it easier to see what is recorded, what is locked, and where to go next.

### Changed

- Quest rows and the trader list are more compact. An empty filter names what is active and offers a way to relax one choice.
- Quest details show unrecorded objectives without treating them as zero, and keep navigation together below the objectives.
- Tree keeps off-path quests easier to read. Progress uses the full work area and shows which player-level requirements are met without ticking standing.
