I've rechecked all nine round-1 Required Changes against the revised change, and every one is applied. The one place you asked me to check closely is right: the no-bubble scenario only carries forward change 5's rule and adds no summary for offscreen markers. I wrote no files and ran nothing.

# Review

## Metadata

- **Round:** 2 (recheck)
- **Prior round:** Round 1, APPROVE_WITH_CHANGES. Eight Moderate findings (M1–M8), nine Required Changes, five suggestions. CHANGES_APPLIED: no.
- **Reviewer:** fresh-context agent (Claude Opus 5.5, Claude Agent SDK)
- **Reviewed:**
  - **The change:** the round-1 `review.md`, `proposal.md`, `design.md`, and the revised specs `map-controls`, `settings-page`, `catalog-authority`, `scanner-workspace`, `local-stats` and `legacy-import`.
  - **Main specs compared:** `openspec/specs/scanner-workspace/spec.md:105-108`, `openspec/specs/local-stats/spec.md:140-145`, `openspec/specs/catalog-authority/spec.md:69-82`.
  - **Archive checked for the carry-forward:** `openspec/changes/archive/2026-12-09-redesign-app-shell/design.md:79-83` (D6) and its line 201.
  - **Source checked:** `lib/application/catalog_controller.dart:50-249`, `lib/application/map_session_controller.dart:35-37`, `lib/data/screenshot_directory_watcher.dart:42-44`, and a search for the old cache message that found `test/application/app_services_refresh_test.dart:480`.
  - All files read were tracked; no symlinks were followed. Nothing was run and nothing was fetched over the network.
- **Scope:** only the round-1 Required Changes and what those fixes cause. The rest of the change was not reviewed again. 320 px edge widths are excluded as blockers, as the owner decided.

## Findings

### Critical (blocking)

None.

### Moderate

None open. Each round-1 finding, checked against the revised text:

- **M1, catalog failure (fixed).**
  - Context (`design.md:22`) now says the catalog publishes a status and a message, and that `CatalogFailure` is private. The code agrees: `catalog_controller.dart:59`.
  - D5 (`design.md:62`) adds the read-only `failure` getter. It also gives the cache-read failure the heading "No item data yet" in the error style, with "Saved item data could not be opened." written in `setMode` and Refresh as the banner's next step.
  - T4 (`design.md:10`) and the State & ownership rows (`design.md:154-155`) list both new mechanisms.
  - `settings-page` adds "Saved item data cannot be opened" (lines 35-37).
- **M1, effect of that fix (handled correctly).**
  - Today a cache-read failure always overwrites `error` with 'Stored catalog unavailable' (`catalog_controller.dart:153-156`). A download that failed first does not advance `_refreshPublication`, so `_cacheCanPublish` lets the later cache error replace the download's message while `_failure` stays set. The banner's tone and its text could then disagree.
  - D5 now forbids that ("Do not overwrite an existing download failure…").
  - `catalog-authority` modifies "Selecting a known mode starts one catalog refresh". It narrows "Unreadable cache still refreshes" to "no download has failed" and changes the message. The requirement text itself is unchanged from main (`openspec/specs/catalog-authority/spec.md:69-70`). It also adds "A late cache error does not replace a failed download" (lines 34-36).
  - This is consistent and can be tested.
- **M1, Read latest cause (fixed).** The cause travels on `ScreenshotUnavailable` and `ReadLatestUnavailable`, is set by the watcher from the same read, and passes through the session's fence (`design.md:62`, 141-142 and 154). The design forbids sampling the status report afterwards. Both classes have no fields today (`map_session_controller.dart:35-37`, `screenshot_directory_watcher.dart:42-44`), so this is the small additive change the proposal's Impact (line 35) declares.
- **M2, quest filters (fixed).**
  - D3 (`design.md:46`) names Quest name, Quest trader and the progress filter used while Show all quests is off.
  - The diagram (line 117) reads "name, trader and progress filters".
  - The `map-controls` scenario (lines 15-18) has the GIVEN/WHEN change, and its THEN keeps Show all quests reachable.
- **M3, no-bubble case (fixed, and the carry-forward is correct).**
  - "Selected marker without a bubble" (`map-controls:51-53`) keeps the read-only summary only for the onscreen no-fit case.
  - That matches change 5's D6: "do not render a duplicate summary when the bubble fits or an anchor is offscreen" (archived `design.md:83`). It also matches the state table's "clear … when no longer a fit failure of an onscreen selected marker" (archived line 201).
  - D4 (`design.md:54`) agrees: "An offscreen marker also permits the note but keeps the existing behavior of no inspector summary".
  - No summary is introduced for offscreen markers.
- **M4, failed-picture notice (fixed).**
  - D4 puts the notice in the same final top-band slot, where it can yield to a bubble fallback under the existing top-band rules.
  - The WHEN of "Note and Map controls are reachable" now includes it (`map-controls:40`).
  - "A picture fails after one was drawn" names the slot (line 72).
- **M5, recent history (fixed).**
  - D6 (`design.md:70`) and the state row (line 158) give `HistoryController` a readiness flag and separate read feedback from write feedback.
  - `scanner-workspace` adds "History still loading" (lines 37-39) and separates skipped-row warnings from record-write failures (lines 46-48).
- **M6, Stats (fixed).**
  - Three scenarios were added: loading, later read fails and mode changes (`local-stats:14-24`). The mode-change scenario also covers a late read from the previous mode.
  - The requirement keeps "Stats could not be read." with the hint on a separate line (line 4), so the main requirement at `openspec/specs/local-stats/spec.md:140-145` still holds unchanged.
- **M7, Scanner banner (fixed).**
  - New requirement and both scenarios at `scanner-workspace:63-72`.
  - D1 (`design.md:30`) makes the catalog failure banner the one exception to X10's normal answer height.
- **M8, age scenario (fixed).** "Ages move on while shown" (`scanner-workspace:28-31`) matches main `openspec/specs/scanner-workspace/spec.md:105-108` word for word.

### Suggestions

The round-1 suggestions S1–S4 were applied:

- **S1:** the proposal's Impact (line 35) names the X23 correction and the X18 layout test, and records 320 px as a non-blocker.
- **S2:** D3 now says "no scene for the active map and floors is ready". The "Usable picture is redrawn" scenario keeps the note visible while panning.
- **S3:** D4 feeds the note's measured minimum into the top-row fallback. A1 uses a fixture with every group turned off, and D3 joins names as "Extracts, Quests and Loot are off".
- **S4:** `legacy-import` has "Saving a preview" and "Saved import could not be reloaded".

Two new notes, neither blocking:

- **N1.** `test/application/app_services_refresh_test.dart:480` checks for 'Stored catalog unavailable'. `tasks.md` should update that check to "Saved item data could not be opened.", as the design's risk note says, rather than loosening it.
- **N2.** D5's Read latest causes include "unbound" and "not ready", and no scenario covers either. The "unbound" case can't be reached from the picker because the item is disabled with no folder. If `tasks.md` covers "not ready", a unit test at the watcher-to-session boundary is enough.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

These are the round-1 Required Changes, all applied and rechecked in this round:

1. **M1 (`design.md`):** Context line 22, the D5 catalog `failure` getter and cache-read banner, the Read latest cause on `ScreenshotUnavailable` and `ReadLatestUnavailable`, and the T4 and State & ownership entries. Applied.
2. **M1 (`specs/settings-page/spec.md`):** scenario "Saved item data cannot be opened". Applied.
3. **M2 (`design.md` D3, the second diagram, `specs/map-controls/spec.md`):** quest filters include the Show all quests progress filter, with the GIVEN and THEN edits. Applied.
4. **M3 (`specs/map-controls/spec.md`):** scenario "Selected marker without a bubble". Applied, with the summary limited to the onscreen no-fit case as change 5's D6 requires.
5. **M4 (`design.md` D4, `specs/map-controls/spec.md`):** the failed-picture notice uses the final top-band slot and is in the reachability WHEN. Applied.
6. **M5 (`design.md` D6 and the state table, `specs/scanner-workspace/spec.md`):** history read readiness, separate read and write feedback, and "History still loading". Applied.
7. **M6 (`specs/local-stats/spec.md`):** the three state scenarios, and "Stats could not be read." kept with the hint on a separate line. Applied.
8. **M7 (`specs/scanner-workspace/spec.md`, `design.md` D1):** the Scanner item data banner requirement, both scenarios, and the D1 height exception. Applied.
9. **M8 (`specs/scanner-workspace/spec.md`):** "Ages move on while shown" restored word for word. Applied.

CHANGES_APPLIED: yes

## Rebuttals

None.