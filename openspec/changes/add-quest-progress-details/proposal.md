# Proposal

## Why

The Quests Progress tab shows how many Kappa quests are finished. It leaves out the open quests, their lock reasons and the Collector items the player finds.

## What Changes

- Show the player level already recorded in Settings. Summarize unfinished work for Kappa using the same quest states and lock reasons as List and Tree.
- Add an expandable Collector checklist to the Kappa card. Marking an item found does not mark its hand-in complete or tell Scanner to sell it. Use the current mode's catalog for the list and the active wipe for marks. Leave a hand-in unknown when there is no record of it.
- Keep the existing Lightkeeper message and separate manual access checkbox. Move the numbered chain and Tree action to `add-lightkeeper-chain`; no mode currently has the required catalog flags.
- Keep the trader loyalty table unchanged. No season summary, new standing or spending evidence, XP estimate, or Tree controls.
- **BREAKING (downgrade):** The recommended storage uses a dedicated manual progress register. Older versions cannot open a wipe once it contains a Collector mark event. Existing wipes remain readable without migration.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `quest-tree`: Shows recorded level, Kappa work and Collector items on the existing Progress tab.
- `manual-progress`: Accepts and compensates fenced, manual Collector marks.
- `local-progress`: Stores Collector marks apart from objective completion and inventory facts.
- `item-icons`: Lets a visible Collector checklist row request its item's icon.

## Impact

Quests Progress, the local progress codec and manual write path, offline fixtures, the roadmap and the design reference. No new data source, picture cache, database or dependency. Nothing changes in the game's logs or files.

## Decision Making

DECISION_MAKING: important

- **S1:** On 2026-12-14 the owner deferred the Lightkeeper chain until the catalog has the requirements. This change keeps the fallback and manual access and does not change Tree.
- **S2:** On 2026-12-14 the owner approved the inline, manual Collector checklist, separate from hand-ins. The approved Progress design and existing shared components govern the layout.
- **Build approval (2026-12-14):** The owner approved the independent Collector register and its downgrade cost, the Kappa breakdown, and the mockup omissions. The owner also approved serializing the first Progress write across Collector and Lightkeeper, keeping temporarily blocked Collector rows focusable, and treating an empty Collector list as unavailable.

### Branch gate

The owner approved reusing the dispatched worktree. Pinned Specwright 0.39.1 reported interface 3 and a clean `feat/add-quest-progress-details` branch. Code and planning resolve to the same checkout. Local main, refreshed `origin/main` and HEAD matched at `5e18697c8186cf1c20196b8634dc76c24c2fffb9`; neither main ref contained an archive of this name. No bootstrap, branch creation or switch was needed.

## Release Notes

Quests Progress shows your recorded level and what's still open for Kappa. You can tick off Collector items you've found without marking them handed in.

### Added

- See which Kappa quests you can take, which are active and what's blocking the rest.
- Keep a Collector checklist for each game mode and wipe. A tick does not change item advice.

### Changed

- Earlier versions of Targrid cannot open a wipe after you save a Collector mark in it. The history is not deleted; reopen the wipe in this version or newer.
