# Proposal

## Why

The security check on release candidate `f96573b` returned NO-GO on two medium findings in the shared picture download path. Both are on the default path: the docked Map/Raid view shows trader portraits for active quests with no setting turned on and without opening Quests. Item icons, trader portraits and quest pictures use the same code, so both findings apply to all three.

1. **Decode memory.** The client caps a body at 256 KiB of encoded bytes (`lib/data/picture_client.dart:187-204`), but it does not read the dimensions the image header claims. A file of a few hundred bytes can claim 30000 × 30000 pixels or thousands of animation frames. The badge decodes the cached file (`lib/ui/trader_badge.dart:215-220`), and PNG and WebP decode at full source size before `cacheWidth` scales them down, so one such file can take gigabytes and freeze the app.
2. **304 on a cache miss.** The client returns `IconNotModified` for any 304, including a GET that sent no `If-None-Match` (`lib/data/picture_client.dart:145`, `:178`). When the cache holds no matching file, `_validated` returns without recording anything (`lib/application/picture_cache.dart:545-579`). The item is then still missing and not waiting, so `_drive` starts the same GET again at once. A broken or hostile server that answers 304 to everything keeps the cache sending requests in a tight loop, with no backoff.

This change is the release fix for both blockers. It serves no roadmap milestone and advances no exit criterion. It unblocks the release of `f96573b`.

## What Changes

- The client reads the source width, height and frame count from the image header (PNG, WebP, JPEG) and rejects a body over the decode budget before it is returned for caching: each side at most 2048 pixels, and at most 4,194,304 pixels summed over all frames, with at most 64 frames. A body whose dimensions cannot be read is rejected as not an image. A rejected body is a failure with the normal 24-hour wait, so the badge keeps its initials and the icon its generic picture.
- Before any surface shows a stored file, the cache reads at most 256 KiB of it and checks its header the same way, once per file while it is recorded. A stored file over the budget, for example one cached by an earlier version, is not shown. A held picture treats it like an unreadable file and downloads again under the normal rules, and that download fails with the normal wait. The command palette shows the generic icon and downloads nothing.
- The header reader is strict: a header it cannot read, or whose records disagree (for example a frame outside the canvas), is rejected as not an image.
- The client accepts a 304 only for a request that sent `If-None-Match`. A 304 to an unconditional GET is a failure with the normal wait; a cached file, if there is one, stays shown.
- The cache treats a 304 for a request that sent no validator as a failure with the normal wait, so the loop cannot form even if a client returns one.
- When a conditional GET's 304 arrives after its cached file vanished, the cache keeps today's behavior and sends one plain GET. A 304 to that plain GET is a failure, so the bound holds.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `item-icons`: adds a decode budget for every picture kind, and accepts a 304 only for a conditional request.

## Impact

- `lib/data/picture_client.dart`: header reader, budget check, new failure kind, 304 rule.
- `lib/application/picture_cache.dart`: budget check on stored files before they are shown, 304 rule for unconditional requests.
- Tests: `test/data/item_icon_client_test.dart` (fixtures gain real headers), `test/application/item_icon_cache_test.dart` (fixture helper gains a real header).
- No UI, dependency, schema or settings change. Real catalog pictures are far inside the budget: a sample of trader portraits measured 128 × 128, quest pictures 314 × 177 and item icons 64 × 64.

Branch gate: Orca created this worktree on `bugfix/harden-portrait-downloads` at `origin/main` `f96573b`, so the gate's on-main check refused it. The branch was checked by hand: it has no commits of its own, its tree was clean, it is at the same commit as `origin/main`, and no change or archive of this name existed. On 2026-12-18 the coordinator chose to keep the branch and name the change `harden-portrait-downloads`.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Fix both blockers in the shared picture code

- **Choice:** Fix both findings in `PictureClient` and `PictureCache`, so item icons, trader portraits and quest pictures all get the fix. Anything outside these two findings becomes a `sh1ny/targrid` issue.
- **Rejected:** A portrait-only fix in the badge widget, which would leave icons and quest pictures open.
- **Reversal cost:** low
- **Important:** yes; it is the release fix scope.
- **Chosen by:** user

### S2: A bad picture fails like any other failed download

- **Choice:** A picture over budget, or a 304 to an unconditional GET, records the same 24-hour per-link failure as a 404, and the surface keeps its initials or generic icon.
- **Rejected:** A separate shorter or longer wait for these cases, which would add a new rule players and tests must learn.
- **Reversal cost:** low
- **Important:** yes; the visible effect is that a bad picture shows initials, which the task allows.
- **Chosen by:** user

## Release Notes

Pictures from the catalog can no longer freeze Targrid or make it send requests without pause.

### Fixed

- A trader portrait, quest picture or item icon whose image claims oversized dimensions or too many frames now shows initials or the generic icon instead of using a large amount of memory, and a server that answers every download with "not modified" no longer makes Targrid ask again without a pause.
