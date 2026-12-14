# Proposal

## Why

The Quests tree explains what unlocks a quest, but does not tell the player what they can take now or which map has the most quests they can work on. M14 change 5 adds that view. Offline fixtures prove that each quest has one home and every locked quest has a reason. Layout tests use the bundled fonts. The owner compares at least two traders with the game and checks the suggestions in play at M14 close, when all three views are available.

## What Changes

- Open Quests on List, with Tree and Progress next in the top bar. Show traders with their recorded loyalty and available count. Browse Available now, Active, Locked and Done, group by map, and filter by trader, map or Kappa.
- Show a next-raid suggestion based on explicit objective maps and known quest eligibility. Separate active quests from ones to pick up first. Offer alternate maps when there are any.
- Use one quest state projection in the List, node menu and inspector. Keep recorded state and source distinct from what Targrid knows about availability. Name the gate that keeps each locked quest out of Available now.
- Use the existing trader badge on quest rows. Show the selected quest's picture and recorded objective progress in the inspector. Use the existing Map navigation and quest state controls.
- Keep the Tree canvas, Progress layout and progress writes as they are. No raid plan actions, time estimates, new objective controls, new reward types or objective-specific glyphs.

## Capabilities

### New Capabilities

- `quest-list`: Browse quests by status, trader and map, with shared state details and a next-raid card.

### Modified Capabilities

- `quest-planning`: Defines how the next-raid card ranks maps without changing per-quest game rules.
- `quest-tree`: Makes List the first view and applies the shared state display in the node menu and inspector. Tree navigation and node glyphs stay intact.
- `trader-badges`: Applies the quest state rings and words in the List, node menu and inspector.

## Impact

Quests, navigation, map identity lookup and offline tests. No new dependency, host, catalog schema or progress register.

## Decision Making

DECISION_MAKING: important

Source: setting. The owner delegated internal choices and asked to see the important ones together at build approval.

| # | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|
| S1 | Add List and the shared state projection; leave the Tree canvas and Progress restyle to their M14 changes. | Combine all three views. | Medium | Yes, milestone scope | User |
| S2 | Include Kappa and map filters, the By map toggle, Map actions and recorded objective progress. Keep trader portraits on rows and the quest picture in the inspector. Retain the existing edit and reward sections. | Ship only the status groups, add a second picture to each row, or bring forward the raid planner. | Medium | Yes, player-visible scope | Agent (Ormy, based on the approved design; owner confirms at build approval) |

## Release Notes

Quests opens on a list that shows what you can take, what you've started and why other quests are locked.

### Added

- Browse quests by status, trader and map, or filter for Kappa. See which map has the most quests you can work on, and which quests you need to pick up first.
- The quest inspector shows the selected quest's picture when available and the objective progress Targrid has on record.
