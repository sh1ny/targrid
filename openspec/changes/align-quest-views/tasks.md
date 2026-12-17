# Tasks

## Test map

| Coverage | Tests and evidence |
|---|---|
| Line icon sources, mismatch detection and CI/release order | `test/tool/ui_icons/icon_set_test.dart`: Current assets reproduce; An icon is stale, missing, or unexpected. `test/tool/ci/workflow_test.dart`: ordered gate steps. `test/tool/ci/release_workflow_scripts_test.dart`: An otherwise eligible tag predates the UI icon check; Tag has partial UI icon tooling. |
| Wide and tight List columns, Map action, Kappa star and ready label | `test/ui/quests/quest_list_layout_test.dart`: List aligns columns and drops the map tag first (1920.0 at 1.0; 1081.0 at 1.5); Docked List keeps trader and state words intact at 150%. |
| Trader roster, loading row and empty filters | `test/ui/quests/quest_list_view_test.dart`: Larger text in the trader sidebar; Trader filter and rank zero; the loading row matches a Windows quest row with a Map action; Several single removals would work; Recover Locked with map/trader alternatives; Several filters must change; Status is genuinely empty. |
| Inspector goals, rewards, truthful objective evidence and navigation | `test/ui/quests/quest_inspector_test.dart`: quest-tree: Full details; Only a loyalty lock explains the next trader level; quest-tree: Unknown flags and rewards. `test/ui/quests/quest_objective_details_test.dart`: Recorded count and completion show next to unknowns; Current progress cannot be read; Keyboard activation reveals a long objective without growing its row; Picture missing or rebound. `test/ui/shell_quest_list_test.dart`: Compact Inspector fits its Kappa label at 1.0 and 1.5; Tree destinations work from List; Map action with no marker on the destination. |
| Tree dots, gutter, off-path contrast and outlines | `test/ui/quests/quest_tree_geometry_test.dart`: Tree grid dots repeat every 22 logical pixels; Selection dims unrelated quests in dark and light; graph geometry at both widths. `test/ui/quests/quest_keyboard_test.dart`: Tree keeps keyboard focus separate from pointer selection. `test/ui/shell_quests_test.dart`: Quest search jumps show an outline only for keyboard activation; compact inspector returns keyboard focus to the opening quest; pointer-opened Inspector restores focus without a node outline. |
| Progress goals, loyalty, table layout and Collector | `test/ui/quests/quest_progress_test.dart`: goal cards show partial and complete recorded quest counts; unchecked flags keep a full Kappa bar neutral; Kappa count explanation opens from keyboard focus; Recorded level meets next loyalty requirement. `test/ui/quests/quest_progress_layout_test.dart`: real-font Progress layout fits at each frame size; Progress uses the work column at the docking threshold; sticky heading releases a covered trader portrait. `test/ui/quests/quest_collector_layout_test.dart` and `test/ui/quests/quest_collector_progress_test.dart`: Collector layout and recorded-state controls. |
| Docked/overlay inspector retention and explicit Find admission | `test/ui/quests/quest_progress_test.dart`: Ctrl F on Progress returns to Tree and focuses search; Progress hides and restores the compact Inspector. `test/ui/shell_quests_test.dart`: Ctrl F belongs only to unobscured Quests. `test/ui/app_frame_test.dart` and `test/ui/command_palette_test.dart`: frame and command-palette regressions. |
| Visual agreement and remaining differences | Compared the four fixture surfaces at 960 × 720 dark and 1,920 × 1,080 in both themes; pairs and classified differences kept outside the checkout. Live checks are owner-only. |

## 1. Rebuild and check UI icons

- [x] 1.1 Verify A1: extract standalone sources from the archived sprite and compare a pinned compile of the existing glyphs with the bundled bytes. If geometry cannot be reproduced, stop and apply the drift rule before replacing any asset.
- [x] 1.2 Write failing icon tests for stale, missing and additional glyphs and read-only success. Implement the compile and check tools, enum coverage and source layout; run the icon tests and the byte check. Carry C5.
- [x] 1.3 Write gate-order and tagged-release tests before wiring CI. Keep the historical skip inside the unconditionally entered step, test current/legacy/partial trees, and document the contributor check and rebuild commands. Run the workflow tests. Commit this group before quest view edits.

## 2. List and its loading rows

- [x] 2.1 Test actual two-line row, skeleton, reveal and trader geometry with real fonts, including compact columns and large text. Align the roster, row grid, header, map actions, selected treatment and placeholders together; verify List view and layout tests and record the values in X15 and X24.
- [x] 2.2 Test all three filter recovery outcomes, priority ties, current catalog/progress availability, and focus. Derive candidates from the current catalog in one pass, without repeated plans; test filters and suggestion inputs, and record C1 in X15 and its delta.
- [x] 2.3 Test populated, pending and ready-empty next-raid presentations, then align the row without changing its ranking or inputs; rerun the List tests.

## 3. Shared quest inspector

- [x] 3.1 Test mixed recorded zero, complete and unrecorded objectives, plus unreadable progress, read-only marks and retained picture cache behavior. Compact the rows and keep the count truthful; run inspector and objective tests and update X15.
- [x] 3.2 Test actions below objectives, positive and unchecked flags, loyalty-lock visibility and phase tags. Align inspector rendering and touched line glyphs; rerun state-edit, Undo and navigation coverage.

## 4. Tree geometry, contrast and focus

- [x] 4.1 Add gutter bounds and 22 px grid proof; check the 26 px candidate including selected and multi-column routes before using it. Run frozen-catalog geometry tests and record the settled values in X15.
- [x] 4.2 Test both rooms' actual off-path contrast and pointer versus keyboard focus, including Enter and closing a menu opened by each input method. Adjust rendering without changing quest selection, reward matches, state edits or Undo. Run the Tree geometry, navigation, evidence and menu tests.

## 5. Progress and inspector routing

- [x] 5.1 Test goal and loyalty values, card height with Collector open, compact and wide panels, and met player level versus dashed unchecked standing. Align the cards/table without intrinsic sizing of the Collector. Run Progress and Collector tests and record C3, dimensions and column rules in X15.
- [x] 5.2 Test Progress hiding the inspector at docked and overlay widths, retaining intent across ordinary tab switches, ignoring Escape and the hidden toggle, and giving explicit Find its focus. Implement one effective visibility/admission gate, preserve visible-overlay behavior on List and Tree, run shell and Quests tests, and record C2 and C4 in X11, X15 and X16 and their deltas.

## 6. Fixture comparison and integration

- [x] 6.1 Capture List, Tree, Progress and inspector with bundled fonts and Windows density at 960 px dark and 1,920 px light, plus 1,920 px dark for the key screens. Outside the checkout, pair every render with the approved design and classify each visible difference in comparison.md; fix and recapture any unexplained difference.
- [x] 6.2 Verify impacted test files, the pinned analyzer, strict OpenSpec validation and icon freshness. Run each locally allowed gate once or record the identical CI run if the gaming check bars heavy local work. No live app or profile checks; the in-game check stays at milestone close.

## Workflow follow-up

- Run Claude pre-ship review, ship and watch the PR as instructed. Archive on the PR branch after implementation; do not merge.
