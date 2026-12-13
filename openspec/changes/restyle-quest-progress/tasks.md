# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| `quest-tree` → Progress cards show known quest counts | Known goal counts | `test/ui/quests/quest_progress_test.dart` | `goal cards show partial and complete recorded quest counts` | green |
| `quest-tree` → Progress cards show known quest counts | All listed quests finished with unchecked flags | `test/ui/quests/quest_progress_test.dart` | `unchecked flags keep a full Kappa bar neutral` | green |
| `quest-tree` → Progress cards show known quest counts | A fraction cannot be shown | `test/ui/quests/quest_progress_test.dart` | `unknown, unavailable and zero totals do not paint a goal bar` | green |
| `quest-tree` → Progress compares loyalty in a read-only data table | Recorded and unknown loyalty | `test/ui/quests/quest_progress_test.dart` | `loyalty pips use catalog ranks without guessing unknown ranks` | green |
| `quest-tree` → Progress compares loyalty in a read-only data table | Scroll the trader table | `test/ui/quests/quest_progress_layout_test.dart` | `Progress pins the trader heading and scrolls to the final row` | green |
| `quest-tree` → Progress compares loyalty in a read-only data table | Standing is unchecked | `test/ui/quests/quest_progress_test.dart` | `next loyalty keeps known, zero and unknown standing unchecked` | green |
| `quest-tree` → Progress compares loyalty in a read-only data table | The sticky header covers a badge | `test/ui/quests/quest_progress_layout_test.dart` | `sticky heading releases a covered trader portrait` | green |
| `quest-tree` → Progress fits both Quests widths with the real fonts | Both real-font widths | `test/ui/quests/quest_progress_layout_test.dart` | `real-font Progress layout fits at each frame size` | green |
| `quest-tree` → Progress fits both Quests widths with the real fonts | Narrowest docked pane | `test/ui/quests/quest_progress_layout_test.dart` | `narrowest docked Progress pane keeps next level requirements` | green |
| `quest-tree` → Progress fits both Quests widths with the real fonts | Long names or many traders | `test/ui/quests/quest_progress_layout_test.dart` | `Progress pins the trader heading and scrolls to the final row` | green |

## 1. Share the Ember progress bar

- [x] 1.1 Add a widget test for 4 px and 8 px tracks, partial and complete fills, and the count semantics. Cover unknown done or total and a known zero total without painting a meter. Confirm the test is red before adding the widget.
- [x] 1.2 Implement `EmberProgressBar` and carry C1 in the class comment. Run `test/ui/ember/progress_bar_test.dart` and update `DESIGN.md` X15, X17 and Saved Green as stated in the design. Keep pips and goal labels outside the shared bar.

## 2. Restyle Quests Progress

- [x] 2.1 Add goal-card regressions and confirm red. Apply the two-card layout to `QuestProgressView`. Preserve the existing written counts, access control, notices and fenced actions. Apply C2 from the goal-card spec and run the Progress behavior tests.
- [x] 2.2 Add table, portrait and real-font layout regressions and confirm red. Use 960 × 720, docked 1081 × 720, 1660 × 870 and 1920 × 1080 fixtures. Check a two-line name and the requirements cell with default and enlarged text.
- [x] 2.3 Build the local table with the shared headings and row widths, sticky heading and visible-only badges. Apply C3, C4 and C5 at their existing ADR and spec destinations without editing ADR-0058. Keep selection, sorting, commerce fields and new editors out of the table.
- [x] 2.4 Run the two Progress test files, the portrait visibility tests and the affected Quests shell tests after the last edit. Record the green scenarios in the test map. Verify strict OpenSpec validation and the release-note section. Use only fixture catalogs, in-memory stores or temporary data folders.
