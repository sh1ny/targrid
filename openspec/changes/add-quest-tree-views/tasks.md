# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| quest-tree → Tree offers three graph views | Focused graph | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Focused graph | green |
| quest-tree → Tree offers three graph views | No valid selection or no known links | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: No valid selection or no known links | green |
| quest-tree → Tree offers three graph views | Opening a menu in Around selected | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Opening a menu in Around selected | green |
| quest-tree → Tree offers three graph views | Visible unlocks | `test/application/quest_tree_controller_test.dart` | quest-tree: Visible unlocks do not get path emphasis | green |
| quest-tree → Tree offers three graph views | Narrowed graph movement and jumps | `test/ui/quests/quest_tree_views_test.dart` | Explicit jumps from each graph view focus their node | green |
| quest-tree → Tree offers three graph views | Explicit search jump keeps a useful narrowed view | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Explicit jumps select the proper graph scope and node; quest-tree: Explicit jumps from each graph view focus their node | green |
| quest-tree → Tree offers three graph views | Trader pick and return to Around selected | `test/application/quest_tree_controller_test.dart` | quest-tree: Trader pick and return to Around selected | green |
| quest-tree → Narrowed Tree views identify each quest's trader | Trader unknown in a narrowed view | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: No valid selection or no known links | green |
| quest-tree → Narrowed Tree views identify each quest's trader | Owning trader jump from Kappa path | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Owning trader jump from Kappa path | green |
| quest-tree → Kappa path shows catalog evidence without guessing | Known path | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Unknown flags and missing coverage | green |
| quest-tree → Kappa path shows catalog evidence without guessing | Unknown flags and missing coverage | `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Unknown flags and missing coverage | green |
| quest-tree → Kappa path shows catalog evidence without guessing | A prerequisite list is unknown | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Kappa path retains unknown prerequisites; quest-tree: A prerequisite list is unknown | green |
| quest-tree → Tree zoom uses the drawn geometry | Zoomed graph | `test/ui/quests/quest_tree_zoom_test.dart` | quest-tree: Bounds and layout (all width/theme cases) | green |
| quest-tree → Tree zoom uses the drawn geometry | Bounds and layout | `test/ui/quests/quest_tree_zoom_test.dart` | quest-tree: Bounds and layout (all width/theme cases) | green |
| quest-tree → Tree zoom uses bounded manual steps | Graph fits below the manual minimum | `test/ui/quests/quest_tree_zoom_test.dart` | quest-tree: Bounds and layout (all width/theme cases) | green |
| quest-tree → Tree zoom uses bounded manual steps | Manual step reaches a bound | `test/ui/quests/quest_tree_zoom_test.dart` | quest-tree: Bounds and layout (all width/theme cases) | green |
| quest-tree → Tree zoom uses bounded manual steps | Switching views or resizing while fitted | `test/ui/quests/quest_tree_zoom_test.dart` | quest-tree: Bounds and layout (all width/theme cases) | green |
| quest-tree → Chains start without empty rows | Alignment moves every first slot down | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Alignment moves every first slot down | green |
| quest-tree → Chains start without empty rows | Link crosses an empty slot | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Link crosses an empty slot | green |
| quest-tree → Reward search distinguishes drawing from match totals | Hidden and visible matches | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Narrowing preserves reward counts and skips hidden scroll targets; quest-tree: Hidden and visible matches | green |
| quest-tree → Reward search distinguishes drawing from match totals | No drawn match | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quest_tree_views_test.dart` | quest-tree: Narrowing preserves reward counts and skips hidden scroll targets; quest-tree: Hidden and visible matches | green |
| quest-tree → Quests area shows one trader's quests | Singular quest counts | `test/ui/quests/quest_tree_evidence_test.dart` | Tree uses a singular count for a one-quest trader | green |
| quest-tree → Quests area shows one trader's quests | Default trader on first show | `test/application/quest_tree_controller_test.dart` | quest-tree: Default trader on first show | green |
| quest-tree → Quests area shows one trader's quests | Switching trader keeps the area | `test/ui/quests/quests_screen_test.dart` | quest-tree: Switching trader keeps the area | green |
| quest-tree → Quests view state is kept per mode | Current trader missing after a mode change | `test/application/quest_tree_controller_test.dart` | quest-tree: Current trader missing after a mode change | green |
| quest-tree → Quests view state is kept per mode | Mode round trip | `test/application/quest_tree_controller_test.dart` | quest-tree: Mode round trip | green |
| quest-tree → Trader graph separates chains from standalone quests | Prerequisite order in a chain | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Prerequisite order in a chain | green |
| quest-tree → Trader graph separates chains from standalone quests | Standalone quests | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Standalone quests | green |
| quest-tree → Trader graph separates chains from standalone quests | Trader with no chains | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Trader with no chains | green |
| quest-tree → Trader graph separates chains from standalone quests | Only an external prerequisite | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Only an external prerequisite | green |
| quest-tree → Oversized chains fall back to a grid | Sparse long chain | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Sparse long chain | green |
| quest-tree → Oversized chains fall back to a grid | Dense two-column view | `test/ui/quests/quest_tree_layout_test.dart` | quest-tree: Dense two-column view | green |
| quest-tree → Prerequisites from other traders appear in place | Cross-trader prerequisite | `test/ui/quests/quests_screen_test.dart` | quest-tree: Cross-trader prerequisite | green |
| quest-tree → Prerequisites from other traders appear in place | Opening the owning trader | `test/ui/quests/quests_screen_test.dart` | quest-tree: Opening the owning trader | green |
| quest-tree → Prerequisites from other traders appear in place | Owning trader not in the catalog | `test/ui/quests/quests_screen_test.dart` | quest-tree: Owning trader not in the catalog | green |
| quest-tree → Selecting a quest traces its unlock path | Path highlight | `test/ui/quests/quests_screen_test.dart` | quest-tree: Path highlight | green |
| quest-tree → Selecting a quest traces its unlock path | Locked and failed path nodes | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| quest-tree → Selecting a quest traces its unlock path | Path through another trader | `test/application/quest_tree_controller_test.dart` | quest-tree: Path through another trader | green |
| quest-tree → Selecting a quest traces its unlock path | Unknown prerequisites on the path | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Unknown prerequisites on the path | green |
| quest-tree → Selecting a quest traces its unlock path | An unlock path has no recorded state for a quest | `test/ui/quests/quest_tree_evidence_test.dart` | Tree states and selected path | green |
| quest-tree → Selecting a quest traces its unlock path | Clearing the selection | `test/ui/quests/quests_screen_test.dart` | quest-tree: Clearing the selection | green |
| quest-tree → Selecting a quest traces its unlock path | Selected quest leaves the data | `test/application/quest_tree_controller_test.dart` | quest-tree: Selected quest leaves the data | green |
| quest-tree → Search finds quests and reward items | Quest result in another trader | `test/ui/quests/quest_tree_views_test.dart` | Explicit jumps from each graph view focus their node | green |
| quest-tree → Search finds quests and reward items | Item result | `test/application/quest_tree_controller_test.dart` | quest-tree: Item result | green |
| quest-tree → Search finds quests and reward items | No match | `test/application/quest_tree_controller_test.dart` | quest-tree: No match | green |
| quest-tree → Search finds quests and reward items | Item that no quest rewards | `test/application/quest_tree_controller_test.dart` | quest-tree: Item that no quest rewards | green |
| quest-tree → Reward filter marks the quests that reward an item | Filter across traders | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quests_screen_test.dart` | quest-tree: Filter across traders ; quest-tree: Picker keeps all reward match counts | green |
| quest-tree → Reward filter marks the quests that reward an item | Quantity unknown | `test/application/quest_tree_controller_test.dart` | quest-tree: Quantity unknown | green |
| quest-tree → Reward filter marks the quests that reward an item | Selection and filter together | `test/ui/quests/quests_screen_test.dart` | quest-tree: Selection and filter together | green |
| quest-tree → Reward filter marks the quests that reward an item | Trader with no match | `test/ui/quests/quests_screen_test.dart` | quest-tree: Trader with no match | green |
| quest-tree → Reward filter marks the quests that reward an item | Unknown reward phase | `test/application/quest_tree_controller_test.dart` | quest-tree: Unknown reward phase | green |
| quest-tree → Reward filter marks the quests that reward an item | Clearing the filter | `test/application/quest_tree_controller_test.dart`; `test/ui/quests/quests_screen_test.dart` | quest-tree: Clearing the filter ; quest-tree: Picker keeps all reward match counts | green |
| quest-tree → Inspector shows the selected quest | Full details | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Full details | green |
| quest-tree → Inspector shows the selected quest | Unknown flags and rewards | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Unknown flags and rewards | green |
| quest-tree → Inspector shows the selected quest | Lightkeeper requirements are unavailable | `test/ui/quests/quest_progress_test.dart` | Seasonal goals explain missing requirements and count only Kappa finishes | green |
| quest-tree → Inspector shows the selected quest | Reward item missing from item data | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Reward item missing from item data | green |
| quest-tree → Inspector shows the selected quest | Prerequisite needing a status other than finished | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Prerequisite needing a status other than finished | green |
| quest-tree → Inspector shows the selected quest | Locked quest has the same reason in both views | `test/ui/shell_quest_list_test.dart` | Locked quest has the same reason in both views | green |
| quest-tree → The quest menu sets a quest's state by hand | Marking a quest finished | `test/ui/quests/quest_menu_test.dart` | quest-tree: Marking a quest finished | green |
| quest-tree → The quest menu sets a quest's state by hand | Clear and undo | `test/ui/quests/quest_menu_test.dart` | quest-tree: Clear and undo | green |
| quest-tree → The quest menu sets a quest's state by hand | Mark or Clear fails | `test/ui/quests/quest_menu_test.dart` | quest-tree: Mark or Clear fails | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo conflict | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo conflict | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo storage failure | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo storage failure | green |
| quest-tree → The quest menu sets a quest's state by hand | First save creates the wipe, then fails | `test/ui/quests/quest_menu_test.dart` | quest-tree: First save creates the wipe, then fails | green |
| quest-tree → The quest menu sets a quest's state by hand | Scope changes while the menu is open | `test/ui/quests/quest_menu_test.dart` | quest-tree: Scope changes while the menu is open | green |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a mode change | `test/ui/quests/quest_menu_test.dart` | quest-tree: Stale pick after a mode change | green |
| quest-tree → The quest menu sets a quest's state by hand | Undo acts on the change the player saw | `test/ui/quests/quest_menu_test.dart` | quest-tree: Undo acts on the change the player saw | green |
| quest-tree → The quest menu sets a quest's state by hand | Stale pick after a wipe change | `test/ui/quests/quest_menu_test.dart` | quest-tree: Stale pick after a wipe change | green |
| quest-tree → The quest menu sets a quest's state by hand | Entries disabled | `test/ui/quests/quest_menu_test.dart` | quest-tree: Entries disabled | green |
| quest-tree → The quest menu sets a quest's state by hand | Escape returns focus | `test/ui/quests/quest_menu_test.dart` | quest-tree: Escape returns focus | green |
| quest-list → Inspector opens a quest in its real List group | Destination row is offscreen | `test/ui/shell_quest_list_test.dart` | quest-list: Destination row is offscreen | green |
| quest-list → Inspector opens a quest in its real List group | Compatible filters and hidden saved map | `test/application/quest_list_session_test.dart` | quest-list: Compatible filters and hidden saved map | green |
| quest-list → Inspector opens a quest in its real List group | Stale or superseded navigation | `test/application/quest_list_session_test.dart` | quest-list: Stale or superseded navigation; quest-list: A mode round trip invalidates pending navigation | green |
| quest-list → Inspector opens a quest in its real List group | Target moves groups before the focus handoff | `test/application/quest_list_session_test.dart` | quest-list: Target moves groups before the focus handoff | green |
| quest-list → Inspector opens a quest in its real List group | Player interrupts a pending reveal | `test/ui/shell_quest_list_test.dart`; `test/ui/quests/quest_list_view_test.dart`; `test/application/quest_list_session_test.dart` | quest-list: Destination row is offscreen (drag and wheel); quest-list: A pending reveal stops when focus moves; quest-list: Grouping and selection changes cancel pending navigation | green |
| quest-list → Inspector opens a quest in its real List group | End of a short or grouped list | `test/ui/shell_quest_list_test.dart` | quest-list: Destination row is offscreen (width/group/row cases) | green |

## 1. Compact chain geometry

- [x] 1.1 Add a regression with a parent and three children; run the layout test and observe a leading empty row before touching production code. Include a chain with a pass-through slot and a following section.
- [x] 1.2 Trim the minimum occupied slot row across each component before placing nodes and routes. Run the layout tests, including ordering, overlaps, pass-through slots and both budget fallbacks.

## 2. Draw the three scopes with existing Tree behavior

- [x] 2.1 Write failing Tree view and controller tests for membership, isolated and unknown-prerequisite states, Kappa false/unknown and omitted count, cross-trader labels, Done visibility and unchanged Progress totals. Test reward counts and reveal, arrow bounds, both menu inputs, remembered center and each explicit jump from each view.
- [x] 2.2 Implement D1–D4 and D7 using the existing graph, projection, geometry and inspector. Carry C1 and C2 at their delta requirements; update DESIGN.md X15 for the view control and labels. Rerun mapped controller, geometry, inspector, menu, keyboard and Progress tests. Verify hidden input churn prepares no geometry.

## 3. Zoom and fit the active geometry

- [x] 3.1 Write failing real-font tests for 960 × 720, 1,081 × 720 and 1,920 × 1,080. Cover all three views, toolbar reachability in both themes, scaled text and hit targets, minimap extent and scroll, scale limits, Fit below 50%, mode and view transitions, and no new route/dash work on camera or status changes.
- [x] 3.2 Implement viewport zoom, Fit and named controls with the existing minimap and picture admission. Carry C4 at its delta requirement and update DESIGN.md X15. Rerun mapped viewport, geometry and shell tests, including hidden Settings, other areas and tabs.

## 4. Open the selected quest in List

- [x] 4.1 Write failing List and shell tests for actual group, filters individually and together, compatible controls, saved unresolved map, first/last rows, grouped and ungrouped List, docked versus overlay focus, stale mode round trip, newer requests, user interruption and an updated group. Use a catalog-sized group for a long reveal and record work steps, not elapsed time.
- [x] 4.2 Implement validated, last-wins navigation through the shared inspector, shell and List session, with exact row focus and cancellation. Carry C3 at its delta requirement and update DESIGN.md X15. Run the mapped List, inspector and shell tests, including existing focus restoration.

## 5. Verify the integrated pane

- [x] 5.1 Run focused tests after the last edit and rerun every carried scenario in the test map. Run the gaming pre-check before pinned analysis, fast offline tests and any artwork cache fetch needed by those tests; if playing, use the equivalent pushed CI gates. Run strict OpenSpec validation and the release-note check. Nothing reads the real profile or launches a game.
- [x] 5.2 [evidence] Capture and inspect Whole trader at Fit at 960 px in light Ember with the bundled fonts → evidence/whole-fit-960-light.png
- [x] 5.3 [evidence] Capture and inspect Whole trader zoomed in at 960 px in light Ember with the bundled fonts → evidence/zoomed-960-light.png
- [x] 5.4 [evidence] Capture and inspect Around selected with an emphasized prerequisite path at 960 px in light Ember with the bundled fonts → evidence/around-960-light.png
- [x] 5.5 [evidence] Capture and inspect Kappa path with a selected unknown-flag prerequisite at 960 px in light Ember with the bundled fonts → evidence/kappa-960-light.png
- [x] 5.6 [evidence] Capture and inspect List immediately after Open in List with the real row focused at 960 px in light Ember with the bundled fonts → evidence/list-960-light.png
- [x] 5.7 [evidence] Capture and inspect Whole trader at Fit at 1920 px in dark Ember with the bundled fonts → evidence/whole-fit-1920-dark.png
- [x] 5.8 [evidence] Capture and inspect Whole trader zoomed in at 1920 px in dark Ember with the bundled fonts → evidence/zoomed-1920-dark.png
- [x] 5.9 [evidence] Capture and inspect Around selected with an emphasized prerequisite path at 1920 px in dark Ember with the bundled fonts → evidence/around-1920-dark.png
- [x] 5.10 [evidence] Capture and inspect Kappa path with a selected unknown-flag prerequisite at 1920 px in dark Ember with the bundled fonts → evidence/kappa-1920-dark.png
- [x] 5.11 [evidence] Capture and inspect List immediately after Open in List with the real row focused at 1920 px in dark Ember with the bundled fonts → evidence/list-1920-dark.png
- [x] 5.12 Use a real-size offline catalog for main captures and a small true/false/unknown fixture for boundary tests. Check captures for cut-off text, unreadable marks, jumping or overlapping controls, empty gaps and inaccurate wording. Recapture and inspect after any visual fix.

## Workflow follow-up

- Run Claude pre-ship review, ship and watch the PR, sync and archive on the PR branch, and verify CI on the archive head. Never merge.

## Verification

- Pinned analysis found no issues. Strict OpenSpec validation and the release-note check passed. The pinned map pack check verified 1,020 sources and 166 canonical PNGs.
- The full local app test run passed 4,494 tests with two opt-in screenshot tests skipped, and failed one unrelated artwork Settings test while seeding its synthetic Factory map (`test/maps/support/runtime_artwork_fixture.dart:250`). The run stopped before package tests; the pinned progress package passed all 166 tests when run separately. The hosted gates run the same analysis and offline test commands.
- Focused runs passed 25 layout, dash and keyboard tests; 114 Tree scope, inspector and Progress tests; 63 zoom, minimap and shell tests; and 37 List and inspector tests. The 220-row List fixture reached the exact last row in 37 compact and 38 docked test frames, with an interruption case that does not take focus.
- Inspected ten fixture images: 960 px light and 1,920 px dark, each showing Ref (the largest connected trader chain) fitted and zoomed, Around selected, Kappa path with Chemical - Part 3 set Unknown in the fixture, and the focused Active List row. The 960 px dark and 1,920 px light captures were omitted; real-font layout tests cover both widths in both themes. Reproduce captures with `mise exec -- flutter test --dart-define=QUEST_VIEWS_EVIDENCE_DIR=<output-dir> test/ui/quests/quest_tree_views_evidence_test.dart`. No app executable or game was launched.

Pre-ship review: 112 focused tests passed after fixing per-mode camera restore and menu teardown. Added assertions for zoom steps and Fit on resize, per-mode scope, retained and retired Around selected centers, and canceled List reveals.
