# Targrid Roadmap

Strategy: [STRATEGY.md](../STRATEGY.md) · Architecture: [architecture.md](architecture.md) · Historical source: [implementation strategy §11–§12](../docs/IMPLEMENTATION_STRATEGY.md#11-migration-plan)

<!-- Status is derived: a change is done when archived; a milestone is done when its changes are done and its exit criteria pass. Do not add status checkboxes for changes. -->

Milestone IDs keep the implementation strategy's numbering (M0–M6), so they match the CE-era plans and qualification evidence. M2 and M3 were planned as independent after M1; M5 was explicitly authorized before the Scanner milestones ([§11](../docs/IMPLEMENTATION_STRATEGY.md#11-migration-plan)). "(user)" marks a criterion only the user can verify: anything that needs the game running, a real saved game screenshot, or a clean Windows machine. Agents never run those checks ([AGENTS.md](../AGENTS.md)). Until the user reports a result, it is unverified, never passed.

A change that names a GitHub issue resolves it through its PR: the PR description links the issue with a closing keyword (`Closes #41`), so merging the PR closes the issue, and the PR's body says what of the issue it delivers. If the PR delivers only part of the issue, it links it with `Refs #N` instead, and the issue says what is left.

**Rules for M9 and every milestone after it** (owner decisions 2026-11-01 and 2026-12-01):
- Nothing is drawn over the game. "Stay on top" for Targrid's own opaque window is allowed; a transparent, borderless or click-through map is not. No global in-game hotkeys: every key in this plan works only while Targrid's window has focus.
- No squad features (shared positions, item needs or raid planning) and no live position on a phone. Peer-to-peer party tracking was rejected on 2026-12-01 as a security risk; any sharing between players waits for the optional service (M23 to M25).
- The desktop app needs no server and no account. Features use only the game's log files, the screenshot folder, the player's own input and public data from two hosts: tarkov.dev, and GitHub for the pinned map sources (M12) and the opt-in update check (M13).
- No webview. Every screen is Flutter, and the Ember theme stays.

## Now: M15 - scanning from screenshots

The Scanner reads only the screenshots the player takes in game. The mouse hook, the scan hotkey and Targrid's own window captures go away, and every other screen capture moves to the same model. Taking a screenshot to scan is a slower step; the owner accepts that to keep Targrid far from anything that could look like a cheat tool. The same milestone fixes the OCR misses since game patch 1.3.5. Placed after the quests view by the owner on 2026-12-01; it moves up if the example screenshots arrive early and the misses hurt play.

Promoted to Now at the M14 close on 2026-12-18; the owner confirmed the exit criteria on 2026-12-16, adding the trader standing criterion.

On 2026-12-22 the owner split the scan change into four independently mergeable changes, now numbered 3, 4, 5 and 7 below. Fix missed items before switching inputs. The owner supplied examples from 1.3.5 and will report remaining misses after change 3. Treat proposed item labels as unconfirmed until the owner checks them. Keep screenshots local and uncommitted. Only generated pictures go into tests in the repository.

**Exit criteria**:
- The offline audit test proves no global input hook and no window capture remain. (agent)
- Fixture tests on the owner's 1.3.5 examples and the existing corpus show the misses fixed and no new false positives. (agent)
- Fixture tests find the inspect window anywhere on a full screenshot, handle two open windows and a partly covered one, and refuse a screenshot with none. (agent)
- Fixture tests on saved trader screenshots read the right standing, and show Unknown when it can't be read. (agent)
- Cleanup tests prove a screenshot being read is never deleted. (agent)
- CI is green on main, including qualification. (agent)
- The owner scans items in play from screenshots, the answers are right, and the time from screenshot to answer feels acceptable. (user)
- The owner runs first run on a clean profile with the game closed. (user)

**Changes** (in order):
1. `add-market-price-history` (S) - the catalog keeps the 24 h average, the lowest current offer and the 48 h change for each item, with a guard against outlier offers, and stores one daily point per item for a 7-day line (it can start empty). The verdict reads the same average.

   The first task group builds one market quote from the catalog item and carries it on the item decision. The decision engine and the widgets read the same quote: the price used, its time, its freshness, the lowest offer, the 48 h change and the guard result. A guarded 24 h average uses the catalog's fetch time. One tested function applies the existing one-hour freshness rule. From the weekly architecture review, chosen by the owner on 2026-12-19.

2. `refactor-screenshot-intake` (M) - one module owns the screenshots folder. It checks that files are complete, delivers each arrival once and in order, and tracks which files are being read. Map keeps its own newest-only rule. Cleanup asks the module before recycling a file and cannot recycle one being read. Amend ADR-0049's "no identity locking or staging" to allow a read hold inside Targrid, not a file lock. Nothing changes for the player. From the weekly architecture review, chosen by the owner on 2026-12-12.
3. `add-screenshot-scan-input` (M) - find an inspect window anywhere on a full screenshot and scan the item offline. Refuse competing windows, covered titles and non-item screens. Compare the existing corpus and local samples. Keep the hotkey working. Nothing changes for players yet. Build after 2 merges.

   The first task group adds a scan input interface for owned full-frame images with an arrival ID, file write time and read hold. The vision port takes a `VisionImage`. Change 2's intake and a fixture folder feed the same path. The owner chose this boundary on 2026-12-19.

4. `fix-missed-screenshot-items` (S) - reproduce the misses since 1.3.5 on the owner's examples. Compare fonts, layout, scaling, title crops, OCR and catalog matching before changing any stage. Check the observed name ties against confirmed labels. Prove the fixes on real windows and the existing corpus without new false positives. Depends on 3 and must land before 5.

5. Changes 2, 3, 4 and 3a have merged. On 2026-12-24 the owner split the rest of change 5 into five pull requests (item 208). Merge them in the order below, each from the previous merge on main, each with a separate owner OK. Keep exactly one working Scanner input path on main. No switch flag, dual listener or temporary UI. No release from 3a until part 4 merges. A dependency on 5 means all of it.

   **3a. `prepare-screenshot-scan-switch` (M).** Remove frame recording, its extra capture, controls and notes. Leave old recordings on disk and mention them only in the release notes. Keep Live scan, mouse and scan key working. Offline, consume `ScreenshotIntakeArrival` on `intake.events`, not `intake.arrivals`, so a re-entrant folder change cannot publish old work. Test the read holds through completion or abandonment, measure pending encoded bytes in bursts and make vision timing independent of the capture DLL. Do not start a live screenshot queue.

   Recount the remaining parts (2a, 2b, 3 and 4) after each merge, before drafting the next plan. Include deletions, plans, review, archive and synced specs. At `9f527f0` the unsplit switch alone came to 958 KB and about 278,000 review tokens. Ask the owner to split again if a plan exceeds a size limit. During each build stop at 50% growth or a projected limit, whichever comes first.

   **Part 1. `prepare-screenshot-scan-reports` (M).** After 3a, prepare single-image reports offline. Stamp receipt and the scan epoch before queueing. Carry the item, evidence or exact refusal, reader failures and save-to-answer times. Prepare the wording below and a synthetic test driver. Teach the existing latency reader v4 without losing v2 or v3. No live screenshot scanning, new app log format or visible change. The mouse and scan key remain the only live input.

   **Part 2a. `prepare-screenshot-scan-reader` (M).** Prepare the reader offline. Wait before reading the next file, use one run clock and epoch source and enforce strict v4 timing. Keep Live scan, mouse, scan key and v3 logging unchanged in the app. After part 1, check 3a's hold, rebind, pending-byte and clock evidence and part 1's receipt and report tests. Decide waiting memory before enabling. The 118 private sample files measured 4.24 MB at median and 8.16 MB at most. Nine waiting at that maximum cost 70 MiB, 99 cost 771 MiB, excluding the active read. Keep every arrival. Ask the owner before any policy that drops or skips one.

   Use both private comparisons frozen on unchanged main at `9a576e7`. Repeat both on the final reader before merge. Record the staged decision in ADR-0073.

   **Part 2b (3b). `change-scan-input-to-screenshots` (L).** Merge main after part 2a. Repeat both comparisons on the final switch against the same frozen files before merge. Both parts have the same gate. Compare the item ID or exact refusal of each case, not just totals. Of 34 provisional pictures, name 21 of 23 singles and refuse all four pairs and seven negatives. Of 50 labelled captures, name 32 of 35 items and refuse all 15 negatives, with no wrong names. A lost correct result, wrong name, changed refusal without explanation, missing evidence or failed reader blocks the switch.

   Connect the reports to the decision feed. Check every arrival from 2 under a read hold using 3 and 4, anywhere on the full frame. Keep Map's raid panels on saved screenshots and move any remaining capture there. Disconnect mouse, scan key and targeted waits in the same change. Remove their startup, factory defaults, preference reads and writes, Map key reservations, controls and associated tests. Prove no app entry point can reach the old coordinator or start a hook or window capture, even with old settings. Only isolated tests may drive that coordinator. The capture DLL still ships unused.

   Apply sections 1 to 8 of `designs/targrid-m15-scan-ui/decisions.md` and `mockup.html` in Mastermind at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f`. Remove Live scan from the status bar and Settings without replacing it. Keep the existing Screenshots status. Check headless side-by-sides. Report the 300 ms p95 target from file write to answer, not key press. The owner alone checks scans in play. At cutover ADR-0073 replaces ADR-0010, ADR-0014, ADR-0015, ADR-0016 and ADR-0019, amends ADR-0012 and ADR-0013 and reconciles the clock and timing changes with ADR-0011 and ADR-0020.

   Map `multipleWindows` and `incompleteName` to separate `ScanRejectReason` values, never `ambiguous`, and `imageDecodeFailed` to its own `ScanFailureCode`. Offer no candidate for these outcomes. Use the following messages and recovery text.

   - "More than one inspect window is open". "Close the others, then take another screenshot."
   - "The item's name is covered or cut off". "Show the whole name, then take another screenshot."
   - "The latest screenshot couldn't be opened". "Take another screenshot."

   **Part 3. `remove-retired-scan-coordinator` (M).** Once part 2b proves the old path cannot start, delete the disconnected Dart coordinator, waits, trigger source, residual key types, trigger-only report paths, fakes and their tests. Keep the screenshot-only Scanner working. Preserve historical timing reads.

   **Part 4 (3c). `remove-obsolete-scan-capture` (M).** After part 3, delete the remaining capture and frame transport, native hook, hotkey and window capture targets, packaging entries and targeted replay. Prove with the final offline audit that no global input hook or window capture remains in the sources or bundle. Keep the screenshot-only Scanner working.

6. `read-one-title` (S) - recognition takes the picture and returns one title, a refusal or nothing. Matching takes that one title. Remove the two-pass interface and its policy flag. If matching fails, keep the text that recognition read as evidence and log the failure. Depends on 5. From the weekly architecture review, chosen by the owner on 2027-01-02.

   Run the recognition tests and the found-in-raid check on the screenshot path the player uses. Record the expected results again. In the plan, list each result that changes and explain why. Add one test to check that the two title crop values agree.

   Update the inspection-recognition and item-title-matching specs, which still require the two-pass interface. This completes ADR-0073.

7. `add-trader-standing-from-screenshots` (M) - read signed standing for each identified trader from trader screenshots. Show it instead of Unchecked in Progress. Keep loyalty thresholds separate. Reading standing does not change quest eligibility. Depends on 6.

   Keep readings in memory only. Targrid forgets them when it closes. Mark a reading old after one hour and keep showing its age. Each trader's newest screenshot wins. If Targrid cannot read the standing in that screenshot, show Unknown instead of the earlier number. The owner confirmed these rules on 2026-12-22.

   Measure how long it takes to decode a screenshot. Use that time in the design to decide whether the trader reader shares the decoded picture with the item reader or decodes it again. From the weekly architecture review, chosen by the owner on 2027-01-02.

   Estimates for the December split include removed lines. KB columns cover handwritten code, tests, generated files and planning respectively.

   | Change | Tasks / groups | New / changed capabilities | KB | Review tokens |
   | --- | --- | --- | --- | --- |
   | 3 | 11 / 3 | 1 / 1 | 100 / 125 / 0 / 65 | 85,000 |
   | 4 | 4 / 1 | 0 / 2 | 20 / 35 / 0 / 15 | 22,000 |
   | 5, step 3a | 9 / 3 | 0 / 10 | 95 / 140 / 0 / 105 | 98,000 |
   | 5, part 1 | 9 / 3 | 0 / 2 | 89 / 135 / 0 / 137 | 108,000 |
   | 5, part 2a | 7 / 3 | 0 / 4 | 65 / 115 / 0 / 120 | 90,215 |
   | 5, part 2b (3b) | 5 / 2 | 0 / 17 | 115 / 220 / 0 / 365 | 204,500 |
   | 5, part 3 | 6 / 2 | Recount after part 2b | About 322 total | 97,000 |
   | 5, part 4 (3c) | 8 / 3 | Recount after part 3 | About 500 total | 148,000 |
   | 7 | 7 / 2 | 1 / 3 | 70 / 80 / 0 / 40 | 55,000 |

8. `redesign-scanner-workspace` (larger than M, expect to split it during planning) - a three-step strip (open the inspect window, take a screenshot, read the answer); verdict and reason first; four price cells; compact "Needed for" rows; the 7-day price line; a screenshot feed with reading, read, "Is it one of these?" and "No item in this screenshot" states. Depends on 1, 5 and M13.

   The first task group gives catalog pictures one widget that takes a picture kind and a size and owns the lease, visibility, decode size and fallback. Item icons follow the same clip-aware visibility rule as portraits. The cache keeps one interface for all three picture kinds and is never null. Only the client enforces the 304 and size rules. From the weekly architecture review, chosen by the owner on 2026-12-19.

   The second task group gives each screenshot one result before the screenshot feed is built. One module decides which screenshot is newest, whether the Scanner applied or refused its item and why. It keeps the item's name. Scan evidence, the answer strip and "Back to latest scan" read that same result. From the weekly architecture review, chosen by the owner on 2027-01-02.

   - Each finished screenshot has one final reason. One function turns it into the headline and next step. Keep the wording in the scanner-evidence spec and the current v4 codes in the timing log.
   - After a game mode or session change, Scan evidence keeps the last item by name and notes that it came from an earlier mode or session. It never shows an item ID. Add this scenario to the scanner-evidence spec.
   - If "Back to latest scan" cannot show the item, tell the player why. The status bar and Scan evidence must agree on the state of the screenshot folder.

   When the Scanner built the item index for another game mode, say so instead of saying "item is not in the selected game mode". If the build fails, the Scanner can try again without waiting for the catalog to change. From the weekly architecture review, chosen by the owner on 2026-12-26.

9. `add-first-run` (M) - first run checks the game folders live, runs M12's map download, tests the Scanner with one screenshot and reads progress from the logs. It carries old M13's setup and troubleshooting guide, in the app and the README: the screenshot key (Steam players should avoid F12), the logs folder, OneDrive moving screenshots, the launcher's "Clear Cache" deleting old logs, and the Windows "unknown publisher" warning. Depends on 5 and M12.

   The first task group gives the watcher, cleanup and Settings one screenshot folder reader. It returns the folder entries or the reason it could not read them. Each caller applies its own filter. Settings and first run show the folder state that `ScreenshotIntake` already has, without scanning the folder again. The logs folder check stays where it is. From the weekly architecture review, chosen by the owner on 2026-12-26.

   The plan checks whether first run changes how `AppServices` coordinates mode changes and refreshes. If it does, move that coordination into its own module with an injected clock. From the weekly architecture review, chosen by the owner on 2026-12-19.

10. `refactor-quest-state` (M) - runs alongside the other M15 changes. It depends on none of them, and none depends on it. M16's raid plan and hover hints read quest state from this module. From the weekly architecture review, chosen by the owner on 2026-12-19.

   - The first task group moves the per-quest projection and edit rules out of the Tree. One module decides whether an edit is allowed and why, handles Mark, Clear and Undo against the change shown, and tracks "Not saved" marks. Tree keeps camera, focus and layout. List, Progress, Settings, the Map's quest section, Lightkeeper and Collector use the module to read quest state and make edits. As in Quests, Undo in Settings and the Map section does nothing if the record has changed since it was shown. A later save from the game logs or Settings clears that quest's "Not saved" mark.
   - The second task group puts one pure readout beside `QuestStateProjection`. It provides the state word, ring, lock text, recorded summary and objective summary in full, short and compact forms. Progress counts and the Map's quest section use the same projection. Use List's words everywhere: "Locked", "Not started" and "Active", not blank, "Unknown" or "Started". Count a failed Kappa quest that cannot restart as closed and show it as failed on the Kappa card.
   - Restore focus when Stats or Import closes after the player opened it from the rail with Settings open. Route the Map canvas's Enter, N, Delete and C keys through `canRun`. Do not show 0/N for an unrecorded objective in the Map's quest section. Use one rule for whether Collector is finished.

## Next: M16 - in-raid guidance

The map guides the player in a raid: a raid clock, distance and direction to any target, a raid plan with its stops in order, and markers that say what they are before a click. Old M13's marker preferences and temporary markers land here.

Confirm M16's draft exit criteria with the owner at the M15 close.

**Exit criteria** (draft):
- Fake-clock tests prove time left, end time and Tarkov time for both sides, and that the clock follows M7's rule for the same raid across reconnects. (agent)
- Geometry fixtures prove distance, turn and height, including floors and the 180-degree case; a reading older than its limit says so. (agent)
- Plan fixtures prove the stop order with floors counted, the bring list and the hand-in list; a plan survives a restart. (agent)
- Spot fixtures prove one-of-several grouping and counts from the map data. (agent)
- CI is green on main. (agent)
- In play, the owner follows the guide to an extract and runs one raid from a plan. (user)

**Changes** (in order):
1. `add-raid-clock` (M) - a top-bar chip with a popover. In a raid: time left, end time, time in raid, the run-through mark and Tarkov time. Between raids: Tarkov time for both sides, the scav cooldown, the map's bosses and their chances, raid length, the armored train and the last raid. Time left is the map's raid length minus time in raid (ADR-0031). The train row ships later if no schedule source exists. The clock takes the reserved `T` key. List every action and its key in one table that key handling, the palette, the shortcuts sheet, Map help and tooltips read.
2. `add-objective-glyphs-and-spot-styles` (M) - one glyph per objective type (go to, find, hand over, stash, mark, eliminate, use, extract), in Targrid's own icon set; quest spots drawn as exact, area, or one of several, with the count; floor choice uses the bottom of a zone's height band. Amends ADR-0023.
3. `show-map-position-first` (S) - Map shows the position from the newest screenshot's file name at once. It waits for neither the Scanner to read older screenshots nor a raid panel read already in progress. As today, a renamed copy of a screenshot Map has already seen does not move the player marker. Depends on M15 change 5. From the weekly architecture review, chosen by the owner on 2026-12-26.

   One Map screenshot module returns the position and the raid panel read as two results that expire separately. `MapSessionController` keeps the log, mode, map and epoch. The guide and raid plan read the position from this module. The Scanner's reading order and when it waits stay the same.

   This reopens the design note in `2026-12-24-prepare-screenshot-scan-reader` ("don't split the batch to improve apparent latency") and may amend "Map selects newest evidence" in the screenshot-intake spec.

4. `add-guide-to-target` (M) - distance, turn and height to any selected extract, transit, pin or quest marker, from the position, facing and height in the newest screenshot's file name; "turn around" near 180 degrees; the player marker drawn above all others; the card says how old the reading is and which screenshot it used. Extract lists show distances. The first task group makes map overlay placement one pure decision, separate from drawing. The guide reads the shared map selection. Depends on 3 and M14's `refactor-map-selection`.
5. `add-raid-plan` (L) - the player picks quests for this raid; Targrid orders the stops by distance, counting floors and height, lists what to bring, shows the next stop on the Raid tab, and lists quests ready to hand in after the raid. Plans are stored locally with progress; an ADR decides whether a plan is a progress event or its own table. Depends on 2, 3, 4, M13's `redesign-map-inspector` and M11's `add-quest-suggestions`.
6. `add-map-hover-hints` (S) - hovering a marker shows what it is, which quest, the distance and the floor before any click; one-of-several spots say "1 of 3". Depends on 2 and 4.
7. `add-per-map-marker-preferences` (S) - from old M13: each map keeps its own marker filters and sizes, restored when it opens, with a reset; the player and quest markers get their own sizes. Lives in the inspector's Markers tab. Retiring a marker category in an update must not reset the player's settings. Today an unknown category key makes all settings fall back to defaults.
8. `add-temporary-markers` (S) - from old M13: a few one-click markers that clear at raid end.

## Later

The milestones below follow M16. See [Renumbering](#renumbering-on-2026-12-01) for the order the owner approved.

Draft the exit criteria for each milestone below when it becomes Next.

### M17 - hideout

Old M12, drawn in the new frame with Stations, Crafts and Barters tabs. Moved after in-raid guidance by the owner on 2026-12-01, so its screens are built once, in the new frame.

- An overview of all stations with their levels and upgrade requirements, have and need counts and the cost to finish, the bonuses scaled by Hideout Management, and a history of finished crafts.
- Every craft the built stations can run, ranked by profit per craft and per hour, with favourites and an item filter. Inputs are costed by the cheapest cash or barter route, and outputs at the Flea price after fees. The Flea fee is one shared calculation: tarkov.dev's current fee rates and base prices, scaled by the Intelligence Center level and Hideout Management. The M20 sales ledger ([#87](https://github.com/sh1ny/blackgrid/issues/87)) and the M21 build prices reuse it.
- Timers the player starts by hand for crafts, the Bitcoin Farm, the Water Collector filter and the Scav Case, with a "ready to collect" alert. The game logs no craft events: craft actions go out as the generic `items/moving` request with no body in the logs, and there are no hideout notifications (checked in the user's logs on 2026-11-01). Trader restocks are not logged either.

Builds on M9's hideout levels and M13's data table.

The first change that turns on the Hideout area starts with a task group for area state and focus. Each area description supplies its own state holder with the calls the shell needs. One module tracks the open layers and the next focus target, as set out in ADR-0066 rules C1 and C11. From the weekly architecture review, chosen by the owner on 2026-12-19.

### M18 - market and ammo

The Market area for planning between raids: items, ammo and traders, every number with its age.

1. `add-market-browser` (L) - the Items tab: categories, a filter, sorting by per-slot value, price or 48 h change, and an inspector with sell and buy routes and who needs the item. Depends on M15 change 1 and M17's fee.
2. `add-ammo-browser` (M) - the Ammo tab: rounds by caliber with damage, penetration, armor damage, fragmentation, speed, tracer, the cheapest price and where to get it. Depends on 1.
3. `add-trader-browser` (M) - from old M15: stock, prices, resale profit per unit and per restock, favourites, hidden items and restock timers started by hand. Depends on 1.
4. `add-ammo-armor-chance` (M) - the estimated chance to penetrate armor classes 1 to 6 at full durability, labelled an estimate, with the number always printed. Its own change, after the formula is checked against known values (owner decision 2026-12-01). Depends on 2.

### M19 - loot, extracts and keys

Old M14, with a key card first.

1. `add-key-card` (M) - a lock's card shows the key's price and where to buy it; "Highlight its locks" dims every other lock; an item's card lists the maps a key is used on.
2. Owned keys: the player marks the keys they own, stored with their progress, and the Locks list and the map highlight the doors those keys open, reusing the highlight from 1.
3. A loot filter by item, showing only the places a chosen item can spawn and combining with the container filters, plus the items each container type can hold. How much of this is possible depends on tarkov.dev's spawn data.
4. Each extract's requirements: time of day, faction, required items and switches. Extracts the player cannot use now are drawn differently, and a filter shows only PMC, Scav or co-op exits. Builds on M8's popups and faction colours.

### M20 - stats and sales

Old M15, without the trader browser (now in M18).

- A wipe summary: quests over time and per trader, quest XP and roubles earned, craft profit, and the found-in-raid items the hideout still needs. It can be exported as an image. The Progress view shows a short season summary from it.
- Raid history from the logs: raids per map and per week, the most played map and the busiest day. Queues that never became raids can be removed. Extends M7's local stats.
- A Flea sales ledger ([#87](https://github.com/sh1ny/blackgrid/issues/87)), its own change: every sale with time, item, count, buyer, roubles received, the listing fee and net profit. The fee comes from M17's calculation and is shown as an estimate. A posted offer's whole fee counts once, even when only part of the offer sells. Stats from the player's own sales only: their best items and periods per wipe, and their top items in each period (week of wipe, day of week, time of day). Reading the exact fee from the offer screen is a possible later addition. Extends M7's local stats.

### M21 - loadout

A Loadout area for weapon builds, from tarkov.dev data only. It reads nothing from logs or screenshots, so it can later move to the web app too. It comes after Market and Hideout because build prices reuse M17's fee and M18's price routes.

1. `add-weapon-mod-catalog` (M) - the catalog keeps weapon and mod properties, slots with their allowed items and required flag, conflicts and default presets; the frozen fixture grows to match. No UI. First, because the data is the blocker; it includes a check of the payload size per mode.
2. `add-weapon-build-rules` (M) - a plain Dart package: what fits a slot, conflicts, missing required slots, starting from the default preset; summed ergonomics and weight, recoil after the parts' modifiers, accuracy, and the total price. Fixture tests on real weapons with nested slots and conflicts. Depends on 1.
3. `add-weapon-builder` (L) - a weapon picker, a slot tree with cached icons, a part picker that shows only parts that fit and that the player can buy now, the stats panel, and a clear "won't work" marker for an empty required slot. Depends on 2 and M13.
4. `add-saved-builds` (S) - builds saved locally with progress, named, with a short build code to copy. Depends on 3.
5. `add-build-price-sources` (S) - the cheapest way to get each part at the player's trader levels or on the Flea, and the build's total, with M17's fee. Depends on 3.

Only stats Targrid can compute from tarkov.dev data are shown; no values are taken from game files. An optimizer that picks parts within a budget is a possible later L change.

### M22 - portable progress

Old M16. Progress moves between machines without a server. First comes export and import of a progress file, then sync through a folder the player already has (OneDrive, Dropbox). Conflicts are settled by M9's newest-change-wins rule. Saved raid plans (M16) and saved builds (M21) travel with progress.

### M23 - Targrid Service

Old M17. An optional hosted service that holds only the progress event history, for players who want the web and mobile apps. The desktop app keeps working fully without it. It needs before launch:

- sign-in with passkeys or a trusted identity provider so we store no passwords if we can avoid it, two-factor sign-in if passwords are used, and a separate revocable sign-in per device, kept in Windows' protected storage;
- encryption in transit and at rest, with per-account access enforced on the server;
- rate limits and abuse protection, and security logging that stores no more personal data than needed;
- account export and deletion (GDPR);
- dependency and secret scanning in CI, and a security review;
- a plan for hosting, domain, email, backups, monitoring, support and running costs (donations or supporter tiers).

It never holds game logs, screenshots, scan images or anything else from the player's PC. Any sharing between players would go here; peer-to-peer party tracking stays rejected.

Starts only once the desktop features are solid and the cost plan exists.

### M24 - Targrid Web

Old M18. A Flutter web app built on M9's rules package. It covers quests, objectives and counters, hideout levels, needed items and keep/sell lists, Kappa and Lightkeeper progress, the quest tree, owned keys and timers started by hand, and possibly the Loadout area. It has no live position, no scanner and no log reading. Whether it gets a planning map without position is still open. Needs M23.

### M25 - Targrid Mobile

Old M19. A Flutter phone app with the web app's scope and small-screen layouts, built after the web app proves the sync. Needs M23.

### Other

- `add-lightkeeper-chain` - Progress numbers the Lightkeeper quests, marks the current quest and offers "Show the path" to open the existing path in Tree. Start when the catalog marks Lightkeeper requirements in at least one mode. Modes without those flags still show "Requirements unavailable for this mode" and no path action. Do not enter a quest list by hand. Moved from M14 change 9 by the owner on 2026-12-14.
- `add-window-behaviour` - tray, stay on top and start minimized. Moved out of M10 by the owner on 2026-11-26.
- Goons reports to tarkov.dev (a one-click, confirmed report that sends the map, mode, raid time and account ID). Deferred by the user on 2026-10-30.
- After 1.0: the issues the M4.6 sweep defers to after 1.0.
- Needs testers besides the user (moved out of M6 on 2026-10-30):
  - Clean-machine qualification of the release bundle: packaged DLLs, models, artwork and notices on a fresh Windows machine.
  - The full display and mixed-monitor matrix. The M2 corpus covers 3440×1440 only.
  - The user-only checks M3 waived and M5 left pending: real saved panels, extract and transit highlights, and automatic floors.
  - The [§14](../docs/IMPLEMENTATION_STRATEGY.md#14-definition-of-done) definition of done, which depends on the checks above.

### Renumbering on 2026-12-01

The owner approved this order on 2026-12-01. Milestones from M12 on were renumbered to keep the IDs in order; documents written before that date use the old numbers.

| Old | New |
|---|---|
| M12 hideout | M17 |
| M13 map comfort | split: the settings write path and the keys go to M13, the setup guide to M15, marker preferences and temporary markers to M16 |
| M14 loot, extracts and keys | M19 |
| M15 stats and traders | M20 (stats and sales); the trader browser goes to M18 |
| M16 portable progress | M22 |
| M17 Targrid Service | M23 |
| M18 Targrid Web | M24 |
| M19 Targrid Mobile | M25 |

New milestones: M12 (maps on the player's PC), M13 (one frame), M14 (quests in the new frame), M15 (scanning from screenshots), M16 (in-raid guidance), M18 (market and ammo) and M21 (loadout).

## Release versioning (`add-release-versioning`)

Decided with the user on 2026-10-08 and recorded in [ADR-0009](../docs/adr/0009-release-versioning.md): SemVer `v` tags, `-beta.N` prereleases for user-only checks, and a commit-count build number. Its changelog with one entry per merged PR was replaced by release notes taken from each change's proposal ([ADR-0029](../docs/adr/0029-release-notes-come-from-each-proposal.md)). Its one minor version per milestone close was dropped on 2026-11-25: the owner decides when to release, and a release can come in the middle of a milestone ([ADR-0051](../docs/adr/0051-releases-are-timed-by-the-owner.md)).

Release flow (local steps; details in the [README](../README.md)):

- `mise run release:prepare -- <version>` - checks a clean, current `main`, runs the offline gates, then commits `chore(release): v<version>` on `release/v<version>`.
- `mise run release:tag` - after the release PR merges, tags the merge `v<version>` and pushes the tag as the configured GitHub login.
- `mise run build:release` - builds the Windows Release bundle with the version and build number, then runs `bundle:check`.
- `mise run release-notes` - previews the next release's notes, built from the archived proposals' `## Release Notes` sections ([ADR-0029](../docs/adr/0029-release-notes-come-from-each-proposal.md)); `release:prepare` then needs a release summary.

M6 moved the builds to CI: a pushed `v` tag publishes a GitHub Release with a zip and an installer ([ADR-0024](../docs/adr/0024-hosted-ci-runs-every-offline-gate.md), [ADR-0025](../docs/adr/0025-release-packaging.md), [ADR-0026](../docs/adr/0026-releases-published-by-a-tag-workflow.md)). Code signing waits on [#66](https://github.com/sh1ny/blackgrid/issues/66).

## Done

- M0 - reference qualification and provenance - 2026-10-06 ([PR #1](https://github.com/sh1ny/blackgrid/pull/1), [PR #2](https://github.com/sh1ny/blackgrid/pull/2)) - [plan](../docs/plans/2026-10-05-1006-test-m0-reference-qualification-plan.md), [evidence](../docs/qualification/m0/) - Delivered the rights-gated dossier, protocol and validators. The reference baseline, labelled corpus and display matrix remain unverified or blocked; that did not block authoring new code, and the remaining checks now sit in M2, M4 and M6.
- M1 - shared shell and decision foundation - 2026-10-06 ([PR #3](https://github.com/sh1ny/blackgrid/pull/3)) - [plan](../docs/plans/2026-10-06-0242-feat-m1-manual-item-decisions-plan.md), evidence: no `docs/qualification/` record; offline tests and [`integration_test/m1_windows_smoke_test.dart`](../integration_test/m1_windows_smoke_test.dart) - The conservative decision engine, mode-scoped catalog, read-only Tracker and DPAPI credentials landed as pure, testable layers that Scanner can reuse.
- M3 - native map proof - 2026-10-06 ([PR #4](https://github.com/sh1ny/blackgrid/pull/4)) - [plan](../docs/plans/2026-10-06-1026-feat-m3-native-map-proof-plan.md), [evidence](../docs/qualification/m3/STATUS.md) - The native renderer was proven on Interchange, Labs and Icebreaker and chosen over a WebView. Delivered under the user's explicit verification waiver: full qualification is not claimed.
- M5 - complete useful native Map - 2026-10-07 ([PR #7](https://github.com/sh1ny/blackgrid/pull/7)) - [plan](../docs/plans/2026-10-07-0050-feat-m5-independent-useful-map-plan.md), [evidence](../docs/qualification/m5/STATUS.md) - All 13 maps were promoted and the user's live map/position check passed. Functional parity with the user's reference companion replaced stricter blocking gates (publisher-deleted `<use>` ids, Windows.Media.Ocr for raid panels). The real saved-panel check is still pending. (user)
- M2 - capture/recognition proof - 2026-10-17 ([PR #9](https://github.com/sh1ny/blackgrid/pull/9), [PR #18](https://github.com/sh1ny/blackgrid/pull/18), [PR #22](https://github.com/sh1ny/blackgrid/pull/22), [PR #26](https://github.com/sh1ny/blackgrid/pull/26), [PR #27](https://github.com/sh1ny/blackgrid/pull/27), [PR #31](https://github.com/sh1ny/blackgrid/pull/31), [PR #32](https://github.com/sh1ny/blackgrid/pull/32), [PR #35](https://github.com/sh1ny/blackgrid/pull/35)) - [corpus runner](../docs/qualification/m2/CORPUS.md), evidence in the archived [`fix-title-crop`](changes/archive/2026-10-17-fix-title-crop/evidence.md) - Agent checks passed on `0.1.0+301` (bundle check, native barrier and capture-geometry fixtures, notices). The user passed the clean-machine check, the independently labelled 50-case 3440×1440 corpus and the live retest (session `20261017-130909`: 7 live accepts, no false positives, no dropped triggers). Corpus result: 31/35 items, 2 false positives, 15/15 rejects; the user waived the reference comparison because no reference baseline exists. Learned: recording live scans finds failures that hand screenshots missed (it exposed the trigger timing and title crop bugs), and every accept still comes from the full-client fallback, so placing the targeted region is M4's first change.
- M4 - complete raid-time Scanner slice - 2026-10-20 ([PR #37](https://github.com/sh1ny/blackgrid/pull/37), [PR #39](https://github.com/sh1ny/blackgrid/pull/39), [PR #42](https://github.com/sh1ny/blackgrid/pull/42), [PR #44](https://github.com/sh1ny/blackgrid/pull/44), [PR #45](https://github.com/sh1ny/blackgrid/pull/45), [PR #46](https://github.com/sh1ny/blackgrid/pull/46), [PR #47](https://github.com/sh1ny/blackgrid/pull/47)) - [evidence](../docs/qualification/m4/EVIDENCE.md) - Agent checks passed. The user's live session on `0.1.0+323` passed the targeted-share, latency, live hotkey and Map checks: with the mouse, 74.6% of accepts came from the targeted pass, targeted trigger to decision was 139.6 ms p95 and the total was 572.4 ms p95. The hotkey figures were below 20 samples and the user accepted them. The user waived the reference timing baseline and the reference corpus comparison: Blackgrid feels responsive and uses less CPU and memory than the reference companion, which they no longer run. Learned: centring the targeted region on the inspect window made the targeted pass the common path, and shared display names now end `ambiguous` instead of being false positives (ADR-0021). Some targeted passes still read the stash's filter button ([#48](https://github.com/sh1ny/blackgrid/issues/48)).
- M4.5 - player-facing polish, item icons and own map markers - 2026-10-29 ([PR #50](https://github.com/sh1ny/blackgrid/pull/50), [PR #51](https://github.com/sh1ny/blackgrid/pull/51), [PR #53](https://github.com/sh1ny/blackgrid/pull/53), [PR #54](https://github.com/sh1ny/blackgrid/pull/54), [PR #56](https://github.com/sh1ny/blackgrid/pull/56), [PR #57](https://github.com/sh1ny/blackgrid/pull/57), [PR #58](https://github.com/sh1ny/blackgrid/pull/58), [PR #59](https://github.com/sh1ny/blackgrid/pull/59)) - Agent checks passed on `main` `da08fdd` (marker provenance check: 19 icons valid; full offline suite and analyze). The user passed the map rail, item icon, requirements & uses and plain-language reads, and the Marker preferences look on re-check after `fix-marker-tile-centering`. Learned: tests that pinned tile size but not position let an off-centre layout through until the user looked, so layout criteria marked "user for the look" also get a geometry widget test where one can prove the invariant.
- M4.6 - open-issue sweep - 2026-10-30 ([PR #60](https://github.com/sh1ny/blackgrid/pull/60)) - The sweep judged all 18 open issues against `main`: #30 was closed as no longer applying, 16 were deferred to after 1.0 with the `post-1.0` label and a recorded reason, and #17 was fixed by `fix-changelog-spec`, which also stopped local `merge:` commits from showing up in the changelog. Learned: judging issues at sweep time, against current `main`, left one fix-now issue out of 18, so review-filed issues are not accepted in advance.
- M6 - Windows CI and releases - 2026-11-01 ([PR #63](https://github.com/sh1ny/blackgrid/pull/63), [PR #67](https://github.com/sh1ny/blackgrid/pull/67), [PR #68](https://github.com/sh1ny/blackgrid/pull/68), [PR #69](https://github.com/sh1ny/blackgrid/pull/69), [PR #70](https://github.com/sh1ny/blackgrid/pull/70), [PR #72](https://github.com/sh1ny/blackgrid/pull/72), [PR #73](https://github.com/sh1ny/blackgrid/pull/73)) - Agent checks passed on `main` `dc636c9`: the `ci` workflow ran every offline gate green on a hosted Windows runner; ADR-0025 records the Inno Setup installer and unsigned builds until #66; the `v0.6.0-beta.1` tag published a prerelease with the zip, the installer and the changelog notes; the committed `.ico` holds all ten sizes from 16 to 256 px; and offline tests prove that failures keep the last good data and that settings, pins, history and imports survive restart. The user picked the `hex_sweep` icon on 2026-10-31 and installed beta.1 from both the installer and the zip on 2026-11-01. Learned: with every gate on a hosted runner, a release no longer depends on the developer's machine, and the restart tests showed that one unreadable row could block startup, so stored data is now decoded one row at a time.
- M7 - raid lifecycle, timers and local stats - 2026-11-02 ([PR #76](https://github.com/sh1ny/blackgrid/pull/76), [PR #77](https://github.com/sh1ny/blackgrid/pull/77), [PR #79](https://github.com/sh1ny/blackgrid/pull/79)) - Agent checks passed on `main` `c2b28f7`: offline fixture tests prove lines and multi-byte text split across reads, both log orders and reconnects; fake-clock tests prove the timers; restart and clear tests prove settings and stats survive. The user reported the raid state line working on `0.6.0+384` (2026-11-01) and the timers and local stats on `0.6.0+386` (2026-11-02, a short test). Learned: reconnects make "the same raid" a cross-cutting rule (lifecycle, timers and stats each had to agree on it), and a mid-raid clear followed by a reconnect and a restart can still recount one raid, accepted as [#80](https://github.com/sh1ny/blackgrid/issues/80).
- M8 - map labels and popups - 2026-11-08 ([PR #84](https://github.com/sh1ny/blackgrid/pull/84), [PR #86](https://github.com/sh1ny/blackgrid/pull/86), [PR #88](https://github.com/sh1ny/blackgrid/pull/88), [PR #90](https://github.com/sh1ny/blackgrid/pull/90), [PR #91](https://github.com/sh1ny/blackgrid/pull/91), [PR #94](https://github.com/sh1ny/blackgrid/pull/94), [PR #95](https://github.com/sh1ny/blackgrid/pull/95)) - Agent checks passed in CI on the merged tree of `main` `7559767` (offline suite, map pack check and qualification), covering the extract label and outline painter tests, the marker bubble widget tests and the place label pack and painter tests. The user reported extract names, outlines and the map help working on `0.7.0+399` (2026-11-02), and the place labels and marker bubbles reading correctly on real maps (2026-11-08). Learned: the generation-backed rebuild with its per-map change report turned each pack change (toolchain, metadata, labels) into a reviewable regeneration, and the owner checks only the maps it lists; the full-rebuild qualification tests needed their own 10-minute timeout on CI.
- M8.5 - Ember interface - 2026-11-10 ([PR #93](https://github.com/sh1ny/blackgrid/pull/93), [PR #97](https://github.com/sh1ny/blackgrid/pull/97), [PR #98](https://github.com/sh1ny/blackgrid/pull/98), [PR #100](https://github.com/sh1ny/blackgrid/pull/100), [PR #102](https://github.com/sh1ny/blackgrid/pull/102), [PR #103](https://github.com/sh1ny/blackgrid/pull/103), [PR #104](https://github.com/sh1ny/blackgrid/pull/104), [PR #105](https://github.com/sh1ny/blackgrid/pull/105)) - Agent checks passed on `main` `0af350f`: the offline suite (3023 tests) covers the Ember rooms and theme switch, the six verdict plates, the strip geometry at wide and 960 px, the Settings page, the diagnostics moved off Map and Scanner, and the B-view Scanner. ADR-0039 covers the map role colours, and Geist and Literata are bundled with their OFL texts in the third-party notices. The owner signed off the Scanner against the B view and checked both rooms on a second monitor and alt-tabbed (2026-11-10), with follow-up fixes queued as `polish-ember-ui`. Learned: the Scanner shipped with its old inspector until the owner compared it with the mockup, so the milestone grew a seventh change. Widget tests draw text in the Ahem font, which overstates width, so layout checks that depend on width now load the real fonts.
- M9 - local progress tracker - 2026-11-20 ([PR #109](https://github.com/sh1ny/blackgrid/pull/109), [PR #110](https://github.com/sh1ny/blackgrid/pull/110), [PR #111](https://github.com/sh1ny/blackgrid/pull/111), [PR #112](https://github.com/sh1ny/blackgrid/pull/112), [PR #113](https://github.com/sh1ny/blackgrid/pull/113), [PR #114](https://github.com/sh1ny/blackgrid/pull/114), [PR #116](https://github.com/sh1ny/blackgrid/pull/116), [PR #117](https://github.com/sh1ny/blackgrid/pull/117), [PR #118](https://github.com/sh1ny/blackgrid/pull/118)) - Agent checks passed in CI on `main` `38aa0f3` and locally (analyze clean, offline suite of 3310 tests): model tests prove the event store's idempotent replay and newest-change-wins merge; `packages/blackgrid_progress` is plain Dart with fixture and gate tests on frozen tarkov.dev data; offline log fixtures prove task events, wipe replay and its refusal during a raid; found-in-raid fixture tests cover the owner's screenshot set; and no tracker token code remains in `lib`. The owner reported on 2026-11-20 that the log replay matches their in-game quest state, the checklist and manual entry work in play, Found in raid reads correctly on live scans, and the `polish-ember-ui` fixes look right. Learned: building the tracker locally first, with the rules as a plain Dart package, let the token integration go in one last change with nothing left depending on it.
- M10 - alerts - 2026-11-30 ([PR #121](https://github.com/sh1ny/blackgrid/pull/121), [PR #124](https://github.com/sh1ny/blackgrid/pull/124), [PR #126](https://github.com/sh1ny/blackgrid/pull/126), [PR #132](https://github.com/sh1ny/blackgrid/pull/132), [PR #144](https://github.com/sh1ny/blackgrid/pull/144), [PR #146](https://github.com/sh1ny/blackgrid/pull/146), [PR #150](https://github.com/sh1ny/blackgrid/pull/150)) - Agent checks passed in CI on `main` `535acb8` (analyze, offline suite, map pack check, release build and qualification): fake-clock and fixture tests with a fake audio port prove that each alert fires once, has its own switch and test button, and plays the default or a custom sound; offline tests on a temp folder prove that screenshot cleanup is off by default and, when on, deletes only that raid's screenshots after the raid ends; and the map pack check reproduced the pack byte-identically with `vector_graphics_compiler` 1.3.6 and `xml` 7.0.1. The owner reported on 2026-11-30 that the alerts sound right and fire at the right moments in play, and that screenshot cleanup removes a real raid's screenshots. Learned: the alerts reused rules that other features already had (objective done, timer deadline, log freshness), and each copy could drift from the original without a test noticing. Cleanup rejected future log times while the alerts accepted them, so the milestone grew two changes, `refactor-shared-objective-rules` and `fix-future-log-freshness`, that leave one copy of each rule.
- M11 - quest planning - 2026-12-01. Targrid shipped a quest graph ([#155](https://github.com/sh1ny/targrid/pull/155)) and a quest tree with reward search and manual state changes ([#156](https://github.com/sh1ny/targrid/pull/156)). It added suggestion rules with Season 1 locks ([#162](https://github.com/sh1ny/targrid/pull/162)), Kappa, Lightkeeper and trader loyalty progress ([#163](https://github.com/sh1ny/targrid/pull/163)), and quest catalog corrections ([#164](https://github.com/sh1ny/targrid/pull/164)). It also refactored map floor state ([#151](https://github.com/sh1ny/targrid/pull/151)) and fixed the quest reminder when map data loads late ([#161](https://github.com/sh1ny/targrid/pull/161)).

  The owner's in-game check passed on 2026-12-01 after two fixes. Progress showed Lightkeeper as "0 of 0" because the catalog lacks the unlock chain. It now says the requirements are unavailable and lets the player record access by hand ([#165](https://github.com/sh1ny/targrid/pull/165)). Targrid also missed quest messages written only to the backend log. It now reads those messages and records a message only once if it appears in both logs ([#166](https://github.com/sh1ny/targrid/pull/166)).

  **Exit criteria**:
  - [x] Frozen tarkov.dev fixtures prove that the graph includes every prerequisite edge and has no cycles. They cover full unlock paths and every quest that rewards a searched item. (agent)
  - [x] Right-click quest state changes go through the event store, survive a restart and yield to newer changes. (agent)
  - [x] Suggestion fixtures cover every reason and never call a quest finishable now when an input is unknown. (agent)
  - [x] Season 1 fixtures cover trader level and dialogue locks, name the reason and show that taking one quest of a pick-one group locks the others. (agent)
  - [x] Kappa and Lightkeeper counts match catalog flags on fixtures. Unknown flags count as unchecked, and Progress reports missing Lightkeeper requirements instead of showing "0 of 0". (agent)
  - [x] Loyalty fixtures show the next level's requirements without marking standing as met. (agent)
  - [x] Correction fixtures show that a corrected quest replaces the catalog copy, a missing quest is added once, and a correction the catalog has caught up with is reported without applying it again. (agent)
  - [x] Real-font layout tests show no overlap between tree nodes and edges at 960 px or full width. (agent)
  - [x] [CI on `main` at `3536e0d4`](https://github.com/sh1ny/targrid/actions/runs/46719268921/job/142899895204) passed analysis, the offline suite and qualification. (agent)
  - [x] The owner passed the in-game check for at least two traders: tree chains, recorded quest states, unlock paths, reward search, and goal and loyalty progress. The owner checks suggestions in M14, where the player first sees the list. (user, 2026-12-01)
- M12 - maps on the player's PC - 2026-12-05. Targrid caps catalog downloads and revalidates them with ETags ([#184](https://github.com/sh1ny/targrid/pull/184)). It downloads the pinned map sources and prepares the artwork on the player's PC ([#186](https://github.com/sh1ny/targrid/pull/186)), and the repo and releases no longer carry map art ([#187](https://github.com/sh1ny/targrid/pull/187)). The README says the maps download on first run ([#203](https://github.com/sh1ny/targrid/pull/203)). Two fixes came out of the v0.12.0 release: marker data now loads before the artwork is installed ([#205](https://github.com/sh1ny/targrid/pull/205)), and the map compatibility qualification test no longer hits its timeout ([#208](https://github.com/sh1ny/targrid/pull/208)). The history purge was planned in [#188](https://github.com/sh1ny/targrid/pull/188).

  The owner's first-run check passed on 2026-12-05 on v0.12.0: "All 13 maps draw, hosts named". The art was removed from git history the same day, following the [purge plan](../docs/plans/2026-12-04-map-art-history-purge.md). Clones made before the purge need a fresh clone ([#210](https://github.com/sh1ny/targrid/issues/210)).

  **Exit criteria**:
  - [x] Offline tests with a fake HTTP client prove the host allowlist, no redirects, the size caps, the rejection of unpinned bytes or changed visible pixels, and that an interrupted download leaves the last good maps in use. (agent)
  - [x] A release-mode test prepares every map from pinned fixtures. Original source bytes reproduce the committed pack hashes byte for byte, and re-encoded PNG tiles reproduce the pinned canonical output. (agent)
  - [x] The catalog client refuses an oversized body and sends `If-None-Match`; a 304 keeps the stored data. (agent)
  - [x] `bundle:check` fails on a bundle that contains any art file and passes on the release bundle. (agent)
  - [x] [CI on the rewritten `main` at `1eee717c`](https://github.com/sh1ny/targrid/actions/runs/47511146707) passed, and `maps:check` reproduces the pack from the cached pinned sources. (agent)
  - [x] THIRD_PARTY_NOTICES and the README describe the downloaded art. (agent)
  - [x] The owner ran the first-run download on v0.12.0: "All 13 maps draw, hosts named". (user, 2026-12-05)
  - [x] The purge followed the plan. One push rewrote all 51 branches and tags. No art path or blob remains, every commit and tag keeps its old files minus the art, and the release tags were kept. A fresh clone dropped from about 82 MiB to 26 MiB, and CI is green on the rewritten `main`. The note for existing clones is pinned as [#210](https://github.com/sh1ny/targrid/issues/210). The old release zips and installers from v0.6.0-beta.1 to v0.11.0 were removed, and their release notes kept. (user, 2026-12-05)

  Learned: with the artwork downloaded separately, data that waited for it broke. Marker data stayed unavailable until the artwork was installed, and the release candidate caught it ([#205](https://github.com/sh1ny/targrid/pull/205)). A fresh worktree also needs `maps:check` to fill the artwork cache before `release:prepare` passes ([#207](https://github.com/sh1ny/targrid/issues/207)).
- M13 - one frame - 2026-12-11. Targrid queues a Settings edit made during a save instead of refusing it, and gives each Settings section its own inputs ([#213](https://github.com/sh1ny/targrid/pull/213)). One module now decides which artwork files and hashes belong to each map, for the app and the map pack tool alike, and tells Map and Settings which maps are available ([#216](https://github.com/sh1ny/targrid/pull/216)). DESIGN.md and ADR-0066 record the frame the owner approved on 2026-12-01 ([#217](https://github.com/sh1ny/targrid/pull/217)). Prices and counts use thousands separators and even digit widths, and fields, pickers and lists use Geist ([#218](https://github.com/sh1ny/targrid/pull/218)). The app has one frame: a labelled rail, a top bar, a status bar, and an answer card on Map in place of the strip ([#221](https://github.com/sh1ny/targrid/pull/221)). Every empty, loading and error state says what is going on and what to do, and an empty map says why ([#222](https://github.com/sh1ny/targrid/pull/222)). The Map inspector has Raid, Plan, Markers and Pins tabs ([#223](https://github.com/sh1ny/targrid/pull/223)). Ctrl K searches items, quests, maps and commands, `?` opens the shortcuts sheet, and the Map keys can be changed in Settings ([#224](https://github.com/sh1ny/targrid/pull/224)). What's New shows the installed release notes offline, and an off-by-default switch checks daily for a newer release without downloading or installing it ([#226](https://github.com/sh1ny/targrid/pull/226)).

  The owner used every area in the new frame between raids and in a raid, on a second monitor and alt-tabbed, and signed it off against the mockups on 2026-12-11. Four follow-ups were filed for later: [#219](https://github.com/sh1ny/targrid/issues/219), [#220](https://github.com/sh1ny/targrid/issues/220), [#225](https://github.com/sh1ny/targrid/issues/225) and [#227](https://github.com/sh1ny/targrid/issues/227).

  **Exit criteria**:
  - [x] Layout tests with the real fonts show the rail, top bar, inspector and status bar at 960 px and full width, with no overflow, in both Ember rooms. (agent)
  - [x] Widget tests prove the answer card appears on Map only with a current item and stays first on the Scanner. (agent)
  - [x] Every price and count in the player-facing text specs uses thousands separators; no input, picker or list uses the serif. (agent)
  - [x] Settings tests prove that a second edit during a save is queued and applied. (agent)
  - [x] Palette tests find items, quests, maps and commands; key tests prove the keys do nothing while another window has focus. (agent)
  - [x] The update check makes no request when its switch is off, and never downloads or installs. (agent)
  - [x] [CI on `main` at `41f1b67f`](https://github.com/sh1ny/targrid/actions/runs/48866820179) passed analysis, the offline suite, the build and qualification. (agent)
  - [x] The owner used every area in the new frame between raids and in a raid, on a second monitor and alt-tabbed, and signed it off against the mockups. (user, 2026-12-11)
- M14 - quests in the new frame - 2026-12-18. Advice, Manual and Quests read progress for the current mode through one shared reader ([#230](https://github.com/sh1ny/targrid/pull/230)). Trader portraits and quest pictures use the item icon cache and its rules, and every picture download shares one backoff ([#232](https://github.com/sh1ny/targrid/pull/232)). Trader badges show cached portraits, and the quest inspector, node menu and Map checklist show each recorded state as a ring and a word ([#234](https://github.com/sh1ny/targrid/pull/234)). The rail, keys, palette, top bar and inspector read one description of each area and Quests view ([#233](https://github.com/sh1ny/targrid/pull/233)). Quests opens on List: Available now, Active, Locked and Done, why a quest is locked, filters by trader, map and Kappa, and the maps with the most quests to work on next raid ([#238](https://github.com/sh1ny/targrid/pull/238)). Map keeps one selection, so a hidden or removed pin no longer swallows Escape, and the Markers controls accept an edit during a save ([#231](https://github.com/sh1ny/targrid/pull/231)). Tree shows the same states and lock reasons as List, draws the selected path in amber and adds a minimap on wide panes ([#240](https://github.com/sh1ny/targrid/pull/240)). It also has zoom and fit, Around selected and Kappa path views, and Open in List ([#245](https://github.com/sh1ny/targrid/pull/245)). Progress has Kappa and Lightkeeper cards and a trader table ([#237](https://github.com/sh1ny/targrid/pull/237)). It also shows the recorded level, open Kappa quests by status and lock reason, and a Collector checklist for the current mode and wipe ([#243](https://github.com/sh1ny/targrid/pull/243), planned in [#235](https://github.com/sh1ny/targrid/pull/235)). A manual mode choice now holds until the game next reports its mode ([#247](https://github.com/sh1ny/targrid/pull/247)). The frame and shared controls ([#248](https://github.com/sh1ny/targrid/pull/248)), the quest views ([#249](https://github.com/sh1ny/targrid/pull/249)), and Map, Settings, the palette and What's New ([#250](https://github.com/sh1ny/targrid/pull/250)) now use the same compact controls and spacing. Three fixes landed outside the change list. The Other ideas menu shows each entry separately ([#253](https://github.com/sh1ny/targrid/pull/253)). Targrid retries a map move that Windows refuses and shows the latest install failure in Settings > Diagnostics ([#251](https://github.com/sh1ny/targrid/pull/251)). Widget tests no longer hang while they wait on work a widget started, which had failed CI on `main` at `4985f64` ([#256](https://github.com/sh1ny/targrid/pull/256)).

  The owner checked Quests > List against the in-game quest list for at least two traders on 2026-12-18, and the suggestions make sense in play. Six issues filed during M14 stay open for later: [#236](https://github.com/sh1ny/targrid/issues/236), [#246](https://github.com/sh1ny/targrid/issues/246), [#254](https://github.com/sh1ny/targrid/issues/254), [#257](https://github.com/sh1ny/targrid/issues/257), [#258](https://github.com/sh1ny/targrid/issues/258) and [#259](https://github.com/sh1ny/targrid/issues/259).

  **Exit criteria**:
  - [x] Picture cache tests prove the host check per picture kind, the size cap, the shared backoff after a connection failure, and the cache budget. (agent)
  - [x] List fixtures prove every quest lands in exactly one of Available now, Active, Locked and Done, and every locked quest names its reason. (agent)
  - [x] Layout tests with the real fonts cover the list, tree and progress views at 960 px and full width. (agent)
  - [x] [CI on `main` at `e4c22edf`](https://github.com/sh1ny/targrid/actions/runs/50251813935) passed analysis, the offline suite, the build and qualification. (agent)
  - [x] The owner checked the list against the in-game quest list for at least two traders, and the suggestions make sense in play (moved from M11). (user, 2026-12-18)
