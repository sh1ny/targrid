# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| continuous-integration → Bundled UI icons reproduce from source | Current assets reproduce | `test/tool/ui_icons/icon_set_test.dart` | Current assets reproduce | red |
| continuous-integration → Bundled UI icons reproduce from source | An icon is stale, missing, or unexpected | `test/tool/ui_icons/icon_set_test.dart` | An icon is stale, missing, or unexpected | red |
| continuous-integration → CI runs the gates in order and stops at the first failure | All gates pass | `test/tool/ci/workflow_test.dart` | All gates pass | red |
| continuous-integration → CI runs the gates in order and stops at the first failure | Analysis fails | `test/tool/ci/workflow_test.dart` | Analysis fails | red |
| continuous-integration → CI runs the gates in order and stops at the first failure | The bundle check fails | `test/tool/ci/workflow_test.dart` | The bundle check fails | red |
| continuous-integration → CI runs the gates in order and stops at the first failure | Packaging fails | `test/tool/ci/workflow_test.dart` | Packaging fails | red |
| continuous-integration → CI runs the gates in order and stops at the first failure | The installer probe fails | `test/tool/ci/workflow_test.dart` | The installer probe fails | red |
| release-publishing → The published bundle passed every offline gate | All gates pass | `test/tool/ci/release_workflow_scripts_test.dart` | All gates pass | red |
| release-publishing → The published bundle passed every offline gate | A gate fails | `test/tool/ci/release_workflow_scripts_test.dart` | A gate fails | red |
| release-publishing → The published bundle passed every offline gate | Gates match CI | `test/tool/ci/release_workflow_scripts_test.dart` | Gates match CI | red |
| release-publishing → The published bundle passed every offline gate | Installer verification fails | `test/tool/ci/release_workflow_scripts_test.dart` | Installer verification fails | red |
| release-publishing → The published bundle passed every offline gate | An otherwise eligible tag predates the UI icon check | `test/tool/ci/release_workflow_scripts_test.dart` | An otherwise eligible tag predates the UI icon check | red |
| release-publishing → The published bundle passed every offline gate | Tag has partial UI icon tooling | `test/tool/ci/release_workflow_scripts_test.dart` | Tag has partial UI icon tooling | red |
| quest-list → List rows align quest work | Wide List | `test/ui/quests/quest_list_layout_test.dart` | Wide List | red |
| quest-list → List rows align quest work | Tight List | `test/ui/quests/quest_list_layout_test.dart` | Tight List | red |
| quest-list → List rows align quest work | Larger text at the docked width | `test/ui/quests/quest_list_layout_test.dart` | Larger text at the docked width | red |
| quest-list → List rows align quest work | Larger text in the trader sidebar | `test/ui/quests/quest_list_layout_test.dart` | Larger text in the trader sidebar | red |
| quest-list → List rows align quest work | Trader loyalty is known or missing | `test/ui/quests/quest_list_layout_test.dart` | Trader loyalty is known or missing | red |
| quest-list → List rows align quest work | Missing next-raid suggestion | `test/ui/quests/quest_list_layout_test.dart` | Missing next-raid suggestion | red |
| quest-list → Empty-filter actions restore quests | Several single removals would work | `test/ui/quests/quest_list_view_test.dart` | Several single removals would work | red |
| quest-list → Empty-filter actions restore quests | Several filters must change | `test/ui/quests/quest_list_view_test.dart` | Several filters must change | red |
| quest-list → Empty-filter actions restore quests | Status is genuinely empty | `test/ui/quests/quest_list_view_test.dart` | Status is genuinely empty | red |
| quest-list → Empty-filter actions restore quests | Catalog or progress is not ready | `test/ui/quests/quest_list_view_test.dart` | Catalog or progress is not ready | red |
| quest-list → Empty-filter actions restore quests | Recovery moves focus to the List | `test/ui/quests/quest_list_view_test.dart` | Recovery moves focus to the List | red |
| quest-list → Inspector keeps quest navigation below objectives | Quest with several navigation destinations | `test/ui/quests/quest_inspector_test.dart` | Quest with several navigation destinations | red |
| quest-list → Inspector keeps quest navigation below objectives | Flag does not apply or loyalty is not blocking | `test/ui/quests/quest_inspector_test.dart` | Flag does not apply or loyalty is not blocking | red |
| quest-list → Quest details show catalog pictures and recorded objectives | Recorded count and completion show next to unknowns | `test/ui/quests/quest_objective_details_test.dart` | Recorded count and completion show next to unknowns | red |
| quest-list → Quest details show catalog pictures and recorded objectives | Current progress cannot be read | `test/ui/quests/quest_objective_details_test.dart` | Current progress cannot be read | red |
| quest-list → Quest details show catalog pictures and recorded objectives | Picture missing or rebound | `test/ui/quests/quest_objective_details_test.dart` | Picture missing or rebound | green |
| quest-list → Quest details show catalog pictures and recorded objectives | Map action with no marker on the destination | `test/ui/quests/quest_list_view_test.dart` | Map action with no marker on the destination | red |
| quest-planning → Progress distinguishes met level from unchecked standing | Recorded level meets next loyalty requirement | `test/ui/quests/quest_progress_test.dart` | Recorded level meets next loyalty requirement | red |
| quest-planning → Progress distinguishes met level from unchecked standing | Level is below the requirement or unknown | `test/ui/quests/quest_progress_test.dart` | Level is below the requirement or unknown | red |
| quest-planning → Progress distinguishes met level from unchecked standing | Lightkeeper requirements unavailable | `test/ui/quests/quest_progress_test.dart` | Lightkeeper requirements unavailable | red |
| quest-planning → Next-raid suggestions rank explicit objective maps | Rank stable maps by unique quests | `test/ui/quests/quest_list_view_test.dart` | Rank stable maps by unique quests | red |
| quest-planning → Next-raid suggestions rank explicit objective maps | Missing evidence and empty suggestions | `test/ui/quests/quest_list_view_test.dart` | Missing evidence and empty suggestions | red |
| quest-planning → Next-raid suggestions rank explicit objective maps | Catalog lists a map without a pin | `test/ui/quests/quest_list_view_test.dart` | Catalog lists a map without a pin | red |
| quest-planning → Next-raid suggestions rank explicit objective maps | Only required objectives count | `test/ui/quests/quest_list_view_test.dart` | Only required objectives count | red |
| quest-planning → Next-raid suggestions rank explicit objective maps | Card names the unavailable input | `test/ui/quests/quest_list_view_test.dart` | Card names the unavailable input | red |
| quest-planning → Next-raid suggestions rank explicit objective maps | Refresh keeps an eligible result | `test/ui/quests/quest_list_view_test.dart` | Refresh keeps an eligible result | red |
| quest-tree → Tree keeps dimmed quests readable | Selection dims unrelated quests | `test/ui/quests/quest_tree_evidence_test.dart` | Selection dims unrelated quests | red |
| quest-tree → Tree keeps dimmed quests readable | A link spans occupied columns | `test/ui/quests/quest_tree_geometry_test.dart` | A link spans occupied columns | red |
| quest-tree → Tree focus and pointer selection remain distinct | Keyboard movement | `test/ui/quests/quest_keyboard_test.dart` | Keyboard movement | red |
| quest-tree → Tree focus and pointer selection remain distinct | Keyboard activation keeps focus visible | `test/ui/quests/quest_keyboard_test.dart` | Keyboard activation keeps focus visible | red |
| quest-tree → Tree focus and pointer selection remain distinct | A click follows keyboard navigation | `test/ui/quests/quest_keyboard_test.dart` | A click follows keyboard navigation | red |
| quest-tree → Inspector shows the selected quest | Full details | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Full details | green |
| quest-tree → Inspector shows the selected quest | Unknown flags and rewards | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Unknown flags and rewards | green |
| quest-tree → Inspector shows the selected quest | Lightkeeper requirements are unavailable | `test/ui/quests/quest_inspector_test.dart` | Lightkeeper requirements are unavailable | red |
| quest-tree → Inspector shows the selected quest | Reward item missing from item data | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Reward item missing from item data | green |
| quest-tree → Inspector shows the selected quest | Prerequisite needing a status other than finished | `test/ui/quests/quest_inspector_test.dart` | quest-tree: Prerequisite needing a status other than finished | green |
| quest-tree → Inspector shows the selected quest | Locked quest has the same reason in both views | `test/ui/quests/quest_inspector_test.dart` | Locked quest has the same reason in both views | red |
| quest-tree → Quest navigation from Progress returns to Tree | An inspector quest link returns to Tree | `test/ui/quests/quest_progress_test.dart` | An inspector quest link returns to Tree | red |
| quest-tree → Quest navigation from Progress returns to Tree | Find takes precedence over a covering overlay | `test/ui/quests/quest_progress_test.dart` | Find takes precedence over a covering overlay | red |
| quest-tree → Quest navigation from Progress returns to Tree | A visible overlay keeps Find unavailable | `test/ui/quests/quest_progress_test.dart` | A visible overlay keeps Find unavailable | red |
| quest-tree → Quest navigation from Progress returns to Tree | Find preserves a docked inspector | `test/ui/quests/quest_progress_test.dart` | Find preserves a docked inspector | red |
| quest-tree → Quest navigation from Progress returns to Tree | Ctrl F returns to Tree | `test/ui/quests/quest_progress_test.dart` | Ctrl F returns to Tree | red |
| quest-tree → Quest navigation from Progress returns to Tree | An ordinary switch keeps Tree hidden | `test/ui/quests/quest_progress_test.dart` | An ordinary switch keeps Tree hidden | red |
| quest-tree → Quest navigation from Progress returns to Tree | Tree destinations work from List | `test/ui/quests/quest_progress_test.dart` | Tree destinations work from List | red |
| quest-tree → Progress fits both Quests widths with the real fonts | Both real-font widths | `test/ui/quests/quest_progress_layout_test.dart` | Both real-font widths | red |
| quest-tree → Progress fits both Quests widths with the real fonts | Narrowest docked pane | `test/ui/quests/quest_progress_layout_test.dart` | Narrowest docked pane | red |
| quest-tree → Progress fits both Quests widths with the real fonts | Long names or many traders | `test/ui/quests/quest_progress_layout_test.dart` | Long names or many traders | red |
| quest-tree → Goal text distinguishes listed quests from unavailable requirements | Kappa counts recorded finishes only | `test/ui/quests/quest_progress_test.dart` | Kappa counts recorded finishes only | red |
| quest-tree → Goal text distinguishes listed quests from unavailable requirements | Lightkeeper root missing | `test/ui/quests/quest_progress_test.dart` | Lightkeeper root missing | red |
| quest-tree → Progress cards show known quest counts | Known goal counts | `test/ui/quests/quest_progress_test.dart` | goal cards show partial and complete recorded quest counts | green |
| quest-tree → Progress cards show known quest counts | All listed quests finished with unchecked flags | `test/ui/quests/quest_progress_test.dart` | unchecked flags keep a full Kappa bar neutral | green |
| quest-tree → Progress cards show known quest counts | A fraction cannot be shown | `test/ui/quests/quest_progress_test.dart` | A fraction cannot be shown | red |
| workspace-shell → Quests Progress does not show an inspector | An open docked inspector returns | `test/ui/quests/quest_progress_test.dart` | An open docked inspector returns | red |
| workspace-shell → Quests Progress does not show an inspector | Progress does not activate a hidden overlay | `test/ui/quests/quest_progress_test.dart` | Progress does not activate a hidden overlay | red |
| workspace-shell → Quests Progress does not show an inspector | Progress does not change hidden Inspector state | `test/ui/quests/quest_progress_test.dart` | Progress does not change hidden Inspector state | red |
| workspace-shell → Quests Progress does not show an inspector | The restored overlay receives focus | `test/ui/quests/quest_progress_test.dart` | The restored overlay receives focus | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Wide navigation | `test/ui/app_frame_test.dart` | Wide navigation | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Narrow navigation and disabled timers | `test/ui/app_frame_test.dart` | Narrow navigation and disabled timers | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Anchored search results and explicit selection | `test/ui/app_frame_test.dart` | Anchored search results and explicit selection | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Confirmed item picks lead to a visible answer | `test/ui/app_frame_test.dart` | Confirmed item picks lead to a visible answer | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Tools reach the right edge on a very wide window | `test/ui/app_frame_test.dart` | Tools reach the right edge on a very wide window | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Wide tools alignment | `test/ui/app_frame_test.dart` | Wide tools alignment | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Terminal top bar fallback | `test/ui/app_frame_test.dart` | Terminal top bar fallback | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Segmented area switch | `test/ui/app_frame_test.dart` | Segmented area switch | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Three segments at 960 pixels | `test/ui/app_frame_test.dart` | Three segments at 960 pixels | red |
| workspace-shell → Top bar keeps navigation and timers reachable | Areas stay mounted | `test/ui/app_frame_test.dart` | Areas stay mounted | red |

## 1. Rebuild and check UI icons

- [ ] 1.1 Verify A1: extract standalone sources from the archived sprite and compare a pinned compile of the existing glyphs with the bundled bytes. If geometry cannot be reproduced, stop and apply the drift rule before replacing any asset.
- [ ] 1.2 Write failing icon tests for stale, missing and additional glyphs and read-only success. Implement the compile and check tools, enum coverage and source layout; run the icon tests and the byte check. Carry C5.
- [ ] 1.3 Write gate-order and tagged-release tests before wiring CI. Keep the historical skip inside the unconditionally entered step, test current/legacy/partial trees, and document the contributor check and rebuild commands. Run the workflow tests. Commit this group before quest view edits.

## 2. List and its loading rows

- [ ] 2.1 Test actual two-line row, skeleton, reveal and trader geometry with real fonts, including compact columns and large text. Align the roster, row grid, header, map actions, selected treatment and placeholders together; verify List view and layout tests and record the values in X15 and X24.
- [ ] 2.2 Test all three filter recovery outcomes, priority ties, current catalog/progress availability, and focus. Derive candidates from the current catalog in one pass, without repeated plans; test filters and suggestion inputs, and record C1 in X15 and its delta.
- [ ] 2.3 Test populated, pending and ready-empty next-raid presentations, then align the row without changing its ranking or inputs; rerun the List tests.

## 3. Shared quest inspector

- [ ] 3.1 Test mixed recorded zero, complete and unrecorded objectives, plus unreadable progress, read-only marks and retained picture cache behavior. Compact the rows and keep the count truthful; run inspector and objective tests and update X15.
- [ ] 3.2 Test actions below objectives, positive and unchecked flags, loyalty-lock visibility and phase tags. Align inspector rendering and touched line glyphs; rerun state-edit, Undo and navigation coverage.

## 4. Tree geometry, contrast and focus

- [ ] 4.1 Add gutter bounds and 22 px grid proof; check the 26 px candidate including selected and multi-column routes before using it. Run frozen-catalog geometry tests and record the settled values in X15.
- [ ] 4.2 Test both rooms' actual off-path contrast and pointer versus keyboard focus, including Enter and closing a menu opened by each input method. Adjust rendering without changing quest selection, reward matches, state edits or Undo. Run the Tree geometry, navigation, evidence and menu tests.

## 5. Progress and inspector routing

- [ ] 5.1 Test goal and loyalty values, card height with Collector open, compact and wide panels, and met player level versus dashed unchecked standing. Align the cards/table without intrinsic sizing of the Collector. Run Progress and Collector tests and record C3, dimensions and column rules in X15.
- [ ] 5.2 Test Progress hiding the inspector at docked and overlay widths, retaining intent across ordinary tab switches, ignoring Escape and the hidden toggle, and giving explicit Find its focus. Implement one effective visibility/admission gate, preserve visible-overlay behavior on List and Tree, run shell and Quests tests, and record C2 and C4 in X11, X15 and X16 and their deltas.

## 6. Fixture comparison and integration

- [ ] 6.1 Capture List, Tree, Progress and inspector with bundled fonts and Windows density at 960 px dark and 1,920 px light, plus 1,920 px dark for the key screens. Outside the checkout, pair every render with the approved design and classify each visible difference in comparison.md; fix and recapture any unexplained difference.
- [ ] 6.2 Verify impacted test files, the pinned analyzer, strict OpenSpec validation and icon freshness. Run each locally allowed gate once or record the identical CI run if the gaming check bars heavy local work. No live app or profile checks; the in-game check stays at milestone close.

## Workflow follow-up

- Run Claude pre-ship review, ship and watch the PR as instructed. Archive on the PR branch after implementation; do not merge.
