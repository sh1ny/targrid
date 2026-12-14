# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| quest-list → Every quest has exactly one status group | Catalog partitions once | `test/application/quest_state_projection_test.dart` | Catalog partitions once | green |
| quest-list → Every quest has exactly one status group | Recorded failures keep their state | `test/application/quest_state_projection_test.dart` | Recorded failures keep their state | green |
| quest-list → Every quest has exactly one status group | Missing record differs from unreadable progress | `test/application/quest_state_projection_test.dart`; `test/ui/quests/quest_list_view_test.dart`; `test/ui/shell_quest_list_test.dart` | Missing record differs from unreadable progress; Available and locked rows omit only unrecorded state; The inspector becomes an overlay | green |
| quest-list → Locked quests explain why | Season 1 locks name the requirement | `test/ui/quests/quest_availability_text_test.dart` | Season 1 locks name the requirement | green |
| quest-list → Locked quests explain why | An unchecked gate is not proof of failure | `test/ui/quests/quest_availability_text_test.dart` | An unchecked gate is not proof of failure | green |
| quest-list → Traders show local loyalty and available counts | Trader filter and rank zero | `test/ui/quests/quest_list_view_test.dart` | Trader filter and rank zero | green |
| quest-list → Traders show local loyalty and available counts | Unreadable roster | `test/ui/quests/quest_list_view_test.dart` | Unreadable roster | green |
| quest-list → List filters and map groups keep one row per quest | Group and filter a quest with several maps | `test/application/quest_list_plan_test.dart`; `test/ui/quests/quest_list_view_test.dart` | Group and filter a quest with several maps; List filters keep one row under its selected map | green |
| quest-list → List filters and map groups keep one row per quest | Grouping without a known map | `test/application/quest_list_plan_test.dart`; `test/ui/quests/quest_list_view_test.dart` | Grouping without a known map; List filters keep one row under its selected map | green |
| quest-list → List rows and details stay reachable at both widths | Compact and wide layouts | `test/ui/quests/quest_list_layout_test.dart` | Compact and wide layouts (each size and room); Docked List keeps trader and state words intact at 150% | green |
| quest-list → List rows and details stay reachable at both widths | The inspector becomes an overlay | `test/ui/shell_quest_list_test.dart` | The inspector becomes an overlay; Closing a compact inspector keeps a visible row in place | green |
| quest-list → Quest details show catalog pictures and recorded objectives | Recorded count and completion show next to unknowns | `test/ui/quests/quest_objective_details_test.dart` | Recorded count and completion show next to unknowns | green |
| quest-list → Quest details show catalog pictures and recorded objectives | Picture missing or rebound | `test/ui/quests/quest_objective_details_test.dart` | Picture missing or rebound | green |
| quest-list → Quest details show catalog pictures and recorded objectives | Map action with no marker on the destination | `test/ui/shell_quest_list_test.dart`; `test/ui/quests/quest_list_view_test.dart` | Map action with no marker on the destination; Picking a raid alternate after the popup closes; List filters keep one row under its selected map | green |
| quest-list → List explains unavailable inputs | A graph cannot be drawn | `test/ui/shell_quest_list_test.dart` | A graph cannot be drawn | green |
| quest-list → List explains unavailable inputs | Mode switches while catalog or progress reads are pending | `test/ui/shell_quest_list_test.dart`; `test/ui/quests/quest_list_view_test.dart` | Mode switches while catalog or progress reads are pending; A pending wipe read hides prior quest evidence | green |
| quest-list → List explains unavailable inputs | Quest identities are ambiguous | `test/ui/shell_quest_list_test.dart` | Quest identities are ambiguous | green |
| quest-planning → Next-raid suggestions rank explicit objective maps | Rank stable maps by unique quests | `test/application/quest_list_plan_test.dart` | Rank stable maps by unique quests | green |
| quest-planning → Next-raid suggestions rank explicit objective maps | Missing evidence and empty suggestions | `test/application/quest_list_plan_test.dart`; `test/ui/quests/quest_list_view_test.dart` | Missing evidence and empty suggestions; List filters keep one row under its selected map | green |
| quest-planning → Next-raid suggestions rank explicit objective maps | Catalog lists a map without a pin | `test/application/quest_list_plan_test.dart` | Catalog lists a map without a pin | green |
| quest-planning → Next-raid suggestions rank explicit objective maps | Only required objectives count | `test/application/quest_list_plan_test.dart` | Only required objectives count | green |
| quest-planning → Next-raid suggestions rank explicit objective maps | Card names the unavailable input | `test/ui/quests/quest_list_view_test.dart`; `test/ui/shell_quest_list_test.dart` | Card names the unavailable input; Unreadable roster; Mode switches while catalog or progress reads are pending | green |
| quest-planning → Next-raid suggestions rank explicit objective maps | Refresh keeps an eligible result | `test/ui/quests/quest_list_view_test.dart` | Refresh keeps an eligible result | green |
| quest-tree → Manual states persist and the newest change wins | Survives a restart | `test/application/quest_state_persistence_test.dart`; `test/ui/quests/quest_inspector_test.dart` | quest-tree: Survives a restart; shared state and source labels | green |
| quest-tree → Manual states persist and the newest change wins | Newer log record wins | `test/application/quest_state_persistence_test.dart`; `test/ui/quests/quest_menu_test.dart` | quest-tree: Newer log record wins; shared state and source labels | green |
| quest-tree → Manual states persist and the newest change wins | Older log record loses | `test/application/quest_state_persistence_test.dart`; `test/ui/quests/quest_inspector_test.dart` | quest-tree: Older log record loses; shared state and source labels | green |
| quest-tree → Quests area shows one trader's quests | Default trader on first show | `test/application/quest_tree_controller_test.dart` | quest-tree: Default trader on first show | green |
| quest-tree → Quests area shows one trader's quests | Switching trader keeps the area | `test/ui/quests/quests_screen_test.dart` | quest-tree: Switching trader keeps the area | green |
| quest-tree → The quest menu sets a quest's state by hand | Marking a quest finished | `test/ui/quests/quest_menu_test.dart` | quest-tree: Marking a quest finished | green |
| quest-tree → The quest menu sets a quest's state by hand | Clear and undo | `test/ui/quests/quest_menu_test.dart` | quest-tree: Clear and undo | green |
| quest-tree → The quest menu sets a quest's state by hand | Mark or Clear fails | `test/ui/quests/quest_menu_test.dart` | quest-tree: Mark or Clear fails | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo conflict | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo conflict | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo storage failure | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo storage failure | green |
| quest-tree → The quest menu sets a quest's state by hand | First save creates the wipe, then fails | `test/ui/quests/quest_menu_test.dart` | quest-tree: First save creates the wipe, then fails | green |
| quest-tree → The quest menu sets a quest's state by hand | Scope changes while the menu is open | `test/ui/quests/quest_menu_test.dart` | quest-tree: Scope changes while the menu is open ($change) | green |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a mode change | `test/ui/quests/quest_menu_test.dart` | quest-tree: Stale pick after a mode change | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo acts on the change the player saw | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo acts on the change the player saw | green |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a wipe change | `test/ui/quests/quest_menu_test.dart` | quest-tree: Stale pick after a wipe change | green |
| quest-tree → The quest menu sets a quest's state by hand | Entries disabled | `test/ui/quests/quest_menu_test.dart` | quest-tree: Entries disabled | green |
| quest-tree → The quest menu sets a quest's state by hand | Escape returns focus | `test/ui/quests/quest_menu_test.dart` | quest-tree: Escape returns focus | green |
| quest-tree → Inspector shows the selected quest | Full details | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Full details | green |
| quest-tree → Inspector shows the selected quest | Unknown flags and rewards | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Unknown flags and rewards | green |
| quest-tree → Inspector shows the selected quest | Lightkeeper requirements are unavailable | `test/ui/quests/quest_progress_test.dart` | Seasonal goals explain missing requirements and count only Kappa finishes | green |
| quest-tree → Inspector shows the selected quest | Reward item missing from item data | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Reward item missing from item data | green |
| quest-tree → Inspector shows the selected quest | Prerequisite needing a status other than finished | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Prerequisite needing a status other than finished | green |
| quest-tree → Inspector shows the selected quest | Locked quest has the same reason in both views | `test/ui/shell_quest_list_test.dart` | Locked quest has the same reason in both views | green |
| quest-tree → An invalid graph is an error only in Quests | Cycle in the data | `test/ui/quests/quests_screen_test.dart` | quest-tree: Cycle in the data | green |
| quest-tree → An invalid graph is an error only in Quests | Data fixed by a refresh | `test/ui/quests/quests_screen_test.dart` | quest-tree: Data fixed by a refresh | green |
| quest-tree → Quests has a Progress view | Switch views and return | `test/ui/quests/quest_progress_test.dart` | Progress shows goals and loyalty and preserves the Tree selection and scroll | green |
| quest-tree → Quests has a Progress view | Missing catalog | `test/ui/quests/quest_progress_test.dart` | Progress does not show facts from an earlier mode or wipe | green |
| quest-tree → Quests has a Progress view | Unreadable progress with catalog data | `test/ui/quests/quest_progress_test.dart` | read failure leaves catalog counts and names the failure (false) | green |
| quest-tree → Quests has a Progress view | The graph cannot be drawn | `test/ui/quests/quest_progress_test.dart` | invalid Tree does not hide Progress | green |
| quest-tree → Quests has a Progress view | Graph error and unreadable progress | `test/ui/quests/quest_progress_test.dart` | read failure leaves catalog counts and names the failure (true) | green |
| quest-tree → Quests has a Progress view | Open List and return to the mounted Tree | `test/ui/shell_quest_list_test.dart` | Open List and return to the mounted Tree | green |
| quest-tree → Quest recovery keeps the appropriate view available | No quest selected | `test/ui/shell_quest_list_test.dart`; `test/ui/quests/quest_inspector_test.dart` | Open List and return to the mounted Tree; no selection, then reward-only details grouped by trader | green |
| quest-tree → Quest recovery keeps the appropriate view available | Progress cannot be read with quest data present | `test/ui/quests/quest_progress_test.dart` | read failure leaves catalog counts and names the failure (false) | green |
| quest-tree → Quest recovery keeps the appropriate view available | Graph failure is limited to the Tree | `test/ui/quests/quest_progress_test.dart` | invalid Tree does not hide Progress | green |
| quest-tree → Area states explain missing data | No quest data | `test/ui/quests/quests_screen_test.dart` | no data routes to Item and map data | green |
| quest-tree → Area states explain missing data | Unknown mode | `test/ui/quests/quests_screen_test.dart` | unknown mode points to the top bar with no graph | green |
| quest-tree → Area states explain missing data | Loading | `test/ui/quests/quests_screen_test.dart` | quest loading uses still rows at the target height | green |
| quest-tree → Area states explain missing data | Catalog with no quests | `test/ui/shell_quest_list_test.dart` | Catalog with no quests when changing from List to Tree | green |
| quest-tree → Area states explain missing data | Refresh in the same mode | `test/ui/quests/quests_screen_test.dart` | quest-tree: Refresh in the same mode | green |
| quest-tree → Unreadable progress keeps the graph | Progress file locked | `test/ui/quests/quests_screen_test.dart` | quest-tree: Progress file locked | green |
| quest-tree → Unreadable progress keeps the graph | Read fails after a known state | `test/ui/quests/quests_screen_test.dart` | quest-tree: Read fails after a known state ($surface) | green |
| quest-tree → Quest navigation from Progress returns to Tree | An inspector quest link returns to Tree | `test/ui/quests/quest_progress_test.dart` | inspector quest link returns to Tree and reveals its quest | green |
| quest-tree → Quest navigation from Progress returns to Tree | Ctrl F returns to Tree | `test/ui/quests/quest_progress_test.dart` | Ctrl F on Progress returns to Tree and focuses search | green |
| quest-tree → Quest navigation from Progress returns to Tree | An ordinary switch keeps Tree hidden | `test/ui/quests/quest_progress_test.dart` | Progress shows goals and loyalty and preserves the Tree selection and scroll | green |
| quest-tree → Quest navigation from Progress returns to Tree | Tree destinations work from List | `test/ui/shell_quest_list_test.dart` | Tree destinations work from List | green |
| trader-badges → Trader identity has a stable badge | Catalog portrait is displayed | `test/ui/trader_badge_test.dart` | portrait replaces initials at the same size | green |
| trader-badges → Trader identity has a stable badge | Portrait cannot be shown | `test/ui/trader_badge_test.dart` | missing and undecodable portraits leave initials | green |
| trader-badges → Trader identity has a stable badge | No specific trader | `test/ui/quests/quest_list_view_test.dart` | No specific trader | green |
| trader-badges → A badge ring describes a known quest state | The quest has a recorded state | `test/ui/quests/quests_screen_test.dart`; `test/ui/shell_quest_list_test.dart` | recorded quest rings keep written state labels at $width; The inspector becomes an overlay | green |
| trader-badges → A badge ring describes a known quest state | Availability without a recorded state | `test/ui/quests/quest_list_view_test.dart` | Available and locked rows omit only unrecorded state | green |
| trader-badges → A badge ring describes a known quest state | The badge has no known quest state | `test/ui/quests/quest_list_view_test.dart` | Unreadable roster | green |

## Owner approval

On 2026-12-13 (item 407), the owner chose option A: "Build it" as one change. The owner confirmed trader portraits on List rows and quest pictures only in the inspector, with the roadmap wording corrected here. The next-raid ranking is Ormy's choice; the owner checks it in play at M14 close. This approval does not authorize merging.

## 1. Share quest state and reasons

- [x] 1.1 Write and observe failing projection and reason-format tests. Use the existing frozen three-mode catalogs to check that each unique quest ID has one group and every Locked row has a reason. Add small synthetic fixtures for all four groups, failed quests with true, false and unknown restartability, cleared state, unreadable progress, unchecked gates, loyalty comparisons and zero, joined quest identities and duplicate IDs.
- [x] 1.2 Implement the pure projection and current-publication adapter from D1 and D2. Share M11 readiness and goal membership with the package's existing suggestions, use the existing loyalty query, and move edit feedback admission into the projection path. Carry C1, C6 and C7 to the delta and the projection's doc comment. Run the projection and reason tests, portable suggestion and goal tests, and quest controller and progress-handoff tests.
- [x] 1.3 First pin the inspector and menu's changed state words, rings and reasons. Switch both to the same projection without changing write admission, retry, undo, Tree glyphs or the Map checklist (C5). Re-run menu, inspector, Tree screen and trader badge tests, including stale controls and a failed read after known progress.

## 2. Resolve and rank quest maps

- [x] 2.1 Write and observe failing tests for the exact map ID join, version-keyed load, same-version artwork replacement, oversized or unavailable bundle sources, and map grouping. Use small fixture inputs and an explicit completion signal to test a stale lookup and a same-version repeat.
- [x] 2.2 Implement D4 through the prepared inventory and the shipped map source. Reuse the same source identity join in marker normalization. Carry C8 through the exact-known-ID requirement and a test that deliberately supplies display text without a matching ID. Missing or ambiguous maps get no action or ranking. Run the map lookup and affected map normalizer tests without artwork downloads.
- [x] 2.3 Write and observe failing tests for rank order, duplicate objective maps, recorded completion, missing progress records, optional and unknown-optional objectives, no marker on a known map, and an empty candidate set. Implement D3's pure ranking (C2) and D4's grouping. Run the List plan tests, including a map with only optional objectives.

## 3. Add List and the shared inspector presentation

- [x] 3.1 Write failing List, shell navigation and layout tests for the test-map rows in this group. Cover overlays and hidden focus, keyboard selection, both Ember rooms with bundled fonts at 960 × 720, docked 1,081 × 720 and 1,920 × 1,080, the compact trader picker, long reason text, and scrolling to the last row. Use fixtures and temporary or in-memory storage only.
- [x] 3.2 Render D5 through the existing view descriptors. Wire List as the first Quests view, its session-local controls, the inspector bridge and the existing guarded Map action. Keep the Tree mounted with its own view state and Progress unmodified. Keep distinct notice and recovery states (C4), including stale mode and wipe, ambiguous data and an unusable graph. Re-run List and shell tests, inherited Tree data/focus scenarios, and the existing Progress navigation and layout cases.
- [x] 3.3 Render the suggestion plus alternates and check the missing-input, empty and retained-refresh cases. Tests verify the card's status remains one line and does not repeat a List banner's action. Reuse the state rings and words across the badge consumers; run real-font List tests and the affected badge and inspector tests.
- [x] 3.4 Write failing tests for the objective readout and picture continuity, then implement D6 through the existing visible lease lifecycle (C3). No row may acquire a quest picture. Run the objective and picture tests, including hide, rebinding, unknown progress and explicit zero.
- [x] 3.5 Update DESIGN.md X15 and X24, the M14 roadmap picture placement, the existing README and THIRD_PARTY_NOTICES.md credits, and the architecture picture consumer entry. Run strict OpenSpec validation and the release-note check. No real profile or live-game visual check.

## 4. Finish the row summary and verify

- [x] 4.1 Prove the compact 4 px row summary with recorded, unknown and zero values. Use the shared EmberProgressBar from the Progress change when it is on main. If that change has not merged, ask Ormy before creating a competing bar. Do not edit the existing Progress view or add a shared data table. Re-run the List layout and objective presentation tests.
- [x] 4.2 Run targeted checks for all changed callers after the last edit. Before full analysis, tests or a build, run the gaming check. If it reports the owner is playing, use the matching CI checks instead. No agent runs the in-game quest comparison; the owner checks it at M14 close.

## Workflow follow-up

- Verify task commit coverage and run the pinned Specwright pre-ship review with Claude. Push as KintsugiBot, request reviews with the agreed account fencing, and wait for CI and review fixes.
- Sync and archive on the PR branch after review, wait for the archived head's CI, and report it ready without merging.
