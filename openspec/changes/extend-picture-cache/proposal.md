# Proposal

## Why

M14's trader portraits and quest list need to show catalog pictures without bundling game artwork or adding an image service. This change meets M14's first exit criterion: offline tests prove the host check for each picture kind, the download size limit, shared backoff after a connection failure, and the disk budget.

## What Changes

- Keep the optional trader `imageLink` and quest `taskImageLink` from the catalog datasets Targrid already downloads. In the checked-in source captures, all 16 trader links and all 503 quest links use `https://assets.tarkov.dev`. The current progress catalog drops both fields. No new endpoint or allowed host is needed.
- Extend the item icon cache to offer leases for trader portraits and quest pictures. Only a picture held by a visible consumer can start a download. This change adds no such consumers and makes no portrait or quest picture visible.
- Pause new picture downloads across all three kinds after a connection failure. Keep the existing per-link failure wait and continue to use matching cached files. Preserve existing item icon files and their cache records on upgrade.
- Amend ADR-0022 without changing its original text. Do not change quest views, map selection, catalog refresh requests or game interaction.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `item-icons`: extend the cache to catalog portraits and quest pictures, share the offline backoff and disk budget, and preserve the existing item icon cache.
- `task-catalog`: retain optional portrait and quest picture links in existing mode snapshots without requiring new downloads to build a catalog.

## Decision Making

DECISION_MAKING: important

Source: user. Keep `important`; the owner specified how to ask about internal decisions: “Internal mechanics (module shape, names, ordering): take your recommendation, record it as a decision in design.md, and list the important ones in your build go-ahead question instead of asking one by one.”

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | What ships in M14 change 2 | Cache support only; keep the existing asset host and leave new displays to changes 3 and 5 | Add another image host or show portraits or quest pictures now | Medium | Yes: scope, network boundary and player-visible behavior | User |
| S2 | Existing item icons | Preserve files and behavior; add only shared offline backoff | Clear the item cache or change its download and display rules | High | Yes: existing player data and behavior | User |

## Impact

The item icon reader and cache, bounded HTTP client, SQLite cache metadata and optional progress catalog fields change. There are no new dependencies. Catalog refresh keeps the same hosts, endpoints and stored snapshot versions. Existing item icon consumers keep their current behavior except that picture requests pause briefly when the asset host cannot be reached.

## Release Notes

When Targrid cannot connect to the item picture host, it briefly stops starting new picture downloads. Pictures already on your PC still work.

### Changed

- Item picture downloads pause briefly after a connection failure instead of retrying the host for each uncached item.
