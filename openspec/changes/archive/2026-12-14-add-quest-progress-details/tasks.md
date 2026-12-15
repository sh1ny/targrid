# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| `local-progress` → Progress values are independent typed registers | Independent objective fields | `test/domain/local_progress_test.dart` | `absolute objective counts do not replace completion` | green |
| `local-progress` → Progress values are independent typed registers | Lightkeeper access round trip | `test/application/lightkeeper_access_test.dart` | `access survives reopening in its own mode and wipe and undo leaves quests alone` | green |
| `local-progress` → Progress values are independent typed registers | Invalid access event | `test/data/local_progress_store_test.dart` | `rejects non-manual or non-Boolean Lightkeeper access without appending` | green |
| `local-progress` → Progress values are independent typed registers | Unset and invalid counts | `test/domain/local_progress_test.dart` | `unset wins without resurrection and negative counts reject` | green |
| `local-progress` → Progress values are independent typed registers | Found does not satisfy a Collector requirement | `test/application/collector_found_test.dart` | `a saved Collector mark leaves Scanner's Keep decision and remaining need unchanged` | green |
| `local-progress` → Progress values are independent typed registers | Invalid found event | `test/data/local_progress_store_test.dart` | `rejects invalid Collector marks without appending any event in their batch` | green |
| `local-progress` → Progress values are independent typed registers | An older reader opens a wipe with a Collector mark | `test/data/local_progress_store_test.dart` | `Collector marks round trip and an unrecognized register fails a wipe closed` | green |
| `manual-progress` → Collector found marks use guarded manual entries | Mark, unmark and compensate | `test/application/collector_found_test.dart` | `mark, unmark, Undo and Redo follow committed readback` | green |
| `manual-progress` → Collector found marks use guarded manual entries | Mark survives restart and stays in its scope | `test/application/collector_found_test.dart` | `a mark survives reopen in only the original mode and wipe` | green |
| `manual-progress` → Collector found marks use guarded manual entries | First mark creates the wipe | `test/ui/quests/quest_collector_progress_test.dart` | `the first mark holds sibling rows until its wipe is read back` | green |
| `manual-progress` → Collector found marks use guarded manual entries | Only one Progress action can create the first wipe | `test/application/collector_found_test.dart` | `the first Collector or Lightkeeper write excludes the other until readback` | green |
| `manual-progress` → Collector found marks use guarded manual entries | An edit or Undo is stale | `test/application/collector_found_test.dart` | `queued edits drop when scope or item changes and reject a replaced winner` | green |
| `manual-progress` → Collector found marks use guarded manual entries | Marking fails | `test/ui/quests/quest_collector_progress_test.dart` | `failed save or compensation preserves the row and count` | green |
| `quest-tree` → Progress shows the recorded player level and open Kappa work | Open work agrees with the other views | `test/ui/quests/quest_progress_test.dart` | `Kappa open counts agree with the shared statuses and first lock reason` | green |
| `quest-tree` → Progress shows the recorded player level and open Kappa work | Level is set or unset | `test/ui/quests/quest_progress_test.dart` | `Progress shows the Settings level or Unknown without an editor` | green |
| `quest-tree` → Progress shows the recorded player level and open Kappa work | Current progress cannot be evaluated | `test/ui/quests/quest_progress_test.dart` | `reading another wipe never shows stale level or open Kappa counts` | green |
| `quest-tree` → Progress tracks Collector items found separately from hand-ins | Keep track of found items | `test/ui/quests/quest_collector_progress_test.dart` | `marking one item replaces None marked yet without changing Unknown hand-ins` | green |
| `quest-tree` → Progress tracks Collector items found separately from hand-ins | A recorded hand-in counts as found | `test/ui/quests/quest_collector_progress_test.dart` | `recorded complete stays found once after undoing the manual mark` | green |
| `quest-tree` → Progress tracks Collector items found separately from hand-ins | An incomplete record is not a missing record | `test/ui/quests/quest_collector_progress_test.dart` | `recorded incomplete is distinct from an unknown hand-in` | green |
| `quest-tree` → Progress tracks Collector items found separately from hand-ins | A hand-in ID is shared by tasks | `test/ui/quests/quest_collector_progress_test.dart` | `a shared hand-in record stays Unknown but a manual find counts` | green |
| `quest-tree` → Progress tracks Collector items found separately from hand-ins | Catalog or progress is missing | `test/ui/quests/quest_collector_progress_test.dart` | `unavailable catalog and unreadable marks explain different states` | green |
| `quest-tree` → Progress tracks Collector items found separately from hand-ins | Collector itself was recorded finished | `test/ui/quests/quest_collector_progress_test.dart` | `finished Collector does not imply a count of found or handed-in items` | green |
| `quest-tree` → Collector shows an exact list of items | A distinct item for every required objective | `test/application/collector_found_test.dart` | `Collector uses distinct required items and skips explicitly optional objectives` | green |
| `quest-tree` → Collector shows an exact list of items | Collector list cannot be represented exactly | `test/application/collector_found_test.dart` | `missing, ambiguous and unsupported Collector catalog facts yield no partial list` | green |
| `quest-tree` → Collector checklist order stays stable while it is open | Open and mark an item by keyboard | `test/ui/quests/quest_collector_progress_test.dart` | `the row keeps focus and only reopening reorders the marks`; `Collector announces one disclosure button with its state` | green |
| `quest-tree` → Collector checklist order stays stable while it is open | Undo and Redo by keyboard | `test/ui/quests/quest_collector_progress_test.dart` | `keyboard Undo and Redo keep focus and row order through readback` | green |
| `quest-tree` → Collector checklist order stays stable while it is open | Scope or list changes while open | `test/ui/quests/quest_collector_progress_test.dart` | `scope or catalog replacement closes the checklist but the first wipe does not` | green |
| `quest-tree` → Collector checklist order stays stable while it is open | Progress becomes readable after a failed read | `test/ui/quests/quest_collector_progress_test.dart` | `unavailable catalog and unreadable marks explain different states` (retry while closed or open) | green |
| `quest-tree` → Collector checklist order stays stable while it is open | Scroll or resize with long item names | `test/ui/quests/quest_collector_layout_test.dart` | `Collector rows wrap and scroll at 960 in light`; `Collector rows wrap and scroll at 1920 in dark` | green |
| `quest-tree` → Quests has a Progress view | Switch views and return | `test/ui/quests/quest_progress_test.dart` | `Progress shows goals and loyalty and preserves the Tree selection and scroll` | green |
| `quest-tree` → Quests has a Progress view | Missing catalog | `test/ui/quests/quest_progress_test.dart` | `Progress does not show facts from an earlier mode or wipe` | green |
| `quest-tree` → Quests has a Progress view | Unreadable progress with catalog data | `test/ui/quests/quest_progress_test.dart` | `read failure leaves catalog counts and names the failure (false)` | green |
| `quest-tree` → Quests has a Progress view | The graph cannot be drawn | `test/ui/quests/quest_progress_test.dart` | `invalid Tree does not hide Progress` | green |
| `quest-tree` → Quests has a Progress view | Graph error and unreadable progress | `test/ui/quests/quest_progress_test.dart` | `read failure leaves catalog counts and names the failure (true)` | green |
| `quest-tree` → Quests has a Progress view | Open List and return to the mounted Tree | `test/ui/shell_quests_test.dart` | `Quests opens on List and Tree keeps its selection after a List visit` | green |
| `quest-tree` → Goal text distinguishes listed quests from unavailable requirements | Kappa counts recorded finishes only | `test/ui/quests/quest_progress_test.dart` | `Seasonal goals explain missing requirements and count only Kappa finishes` | green |
| `quest-tree` → Goal text distinguishes listed quests from unavailable requirements | Lightkeeper root missing | `test/ui/quests/quest_progress_test.dart` | `Seasonal goals explain missing requirements and count only Kappa finishes` (check that the path action remains absent) | green |
| `quest-tree` → Progress cards show known quest counts | Known goal counts | `test/ui/quests/quest_progress_test.dart` | `goal cards show partial and complete recorded quest counts` | green |
| `quest-tree` → Progress cards show known quest counts | All listed quests finished with unchecked flags | `test/ui/quests/quest_progress_test.dart` | `unchecked flags keep a full Kappa bar neutral` | green |
| `quest-tree` → Progress cards show known quest counts | A fraction cannot be shown | `test/ui/quests/quest_progress_test.dart` | `unknown, unavailable and zero totals do not paint a goal bar` (both read states) | green |
| `item-icons` → Icons download only for shown items | Showing an uncached item downloads its icon once | `test/application/item_icon_cache_test.dart` | `first acquire of an uncached item sends one GET and becomes ready` | green |
| `item-icons` → Icons download only for shown items | A catalog refresh downloads nothing | `test/application/app_services_item_icons_test.dart` | `refreshing catalogs with picture links downloads no pictures` | green |
| `item-icons` → Icons download only for shown items | An item without a picture sends no request | `test/application/item_icon_cache_test.dart` | `an item with no icon link stays generic and sends nothing` | green |
| `item-icons` → Icons download only for shown items | A hidden answer does not request an icon | `test/ui/item_icon_test.dart` | `an icon on a hidden tab acquires nothing until shown` | green |
| `item-icons` → Icons download only for shown items | Only visible Collector rows request icons | `test/ui/quests/quest_collector_progress_test.dart` | `collapsed and fully clipped Collector rows hold no item icons` | green |

## 1. Save independent Collector marks safely

- [x] 1.1 Write the new ADR and update the architecture index as reviewed. Document the independent named register, scope, compensation and older-reader failure; check it against ADR-0041 and ADR-0059.
- [x] 1.2 Add failing store, catalog, Manual and Scanner cases mapped above. Use temporary or in-memory stores and explicit queue and readback barriers. The Scanner fixture needs a sale route and a still-needed FIR item, so satisfying the objective would reverse the result. Prove older-reader behavior with the named v1 wire form and an unrecognized-register fixture; do not install an older app or open the real profile.
- [x] 1.3 Add the typed register, shared Collector row admission and scoped set and compensation controls. Preserve C1 and C2 at their spec destinations. Rerun the mapped storage and Manual cases, Lightkeeper access, and the Scanner decision test. Verify unsupported or removed items cannot write, first entry does not admit a second no-wipe mark, and valid objective and advice facts do not change.

## 2. Show level and Kappa work in Progress

- [x] 2.1 Add failing cases for recorded and unknown level, shared first lock reasons, confirmed Available now versus Active, terminal and restartable failures, and stale progress. Update existing assertions that print ungrammatical singular counts with their replacements.
- [x] 2.2 Show level and summarize the shared projection using the shared reason presenter. Keep the existing headline finish count separate and carry C4 at its spec destination. Keep Lightkeeper manual access and X17 loyalty intact. Update the roadmap for the owner's Lightkeeper deferral and Collector checklist. Run Progress and shared quest-state consumers, including existing Tree preservation, List initial view, fallback and loyalty cases.

## 3. Add the inline Collector list and visible item pictures

- [x] 3.1 Write failing fixture tests for the checklist state, found versus hand-in text, readback and save failure, focus and row order, first wipe, scope and catalog changes, and visible item pictures. Drive keyboard and row actions through the widget and observe explicitly held writes and readbacks. Use bundled fonts at 960 and 1,920 px and keep existing intermediate layout cases.
- [x] 3.2 Implement the checklist with focused rows and scoped write feedback, plus the shared viewport's clip admission for the existing item icon. Document X15 layout, counts and interaction in `DESIGN.md`, and carry C3 at its spec destination. Run Progress, tracker layout, visible icon and existing portrait tests. Check that the ordinary hidden item icons, Lightkeeper, and X17 table keep their existing behavior.

## 4. Verify the integrated pane and record screenshots

- [x] 4.1 Run the touched offline tests after the last edit. Run pinned analyze and offline gates per the gaming check and CI policy. Run strict OpenSpec validation and the release-note check. No fixture reads a real profile or launches a game.
- [x] 4.2 [evidence] Capture Progress at 960 px in one Ember theme, with the Collector list closed, an unset level and several Kappa lock reasons → evidence/progress-960-closed.png
- [x] 4.3 [evidence] Capture the 44-item list open at 960 px with wrapped names, manually marked rows, one Undo, a recorded hand-in, and item pictures → evidence/progress-960-open.png
- [x] 4.4 [evidence] Capture Progress at 1,920 px in the other Ember theme, with the list closed, a recorded level and several Kappa lock reasons → evidence/progress-1920-closed.png
- [x] 4.5 [evidence] Capture the same 44-item list open in two columns at 1,920 px → evidence/progress-1920-open.png
- [x] 4.6 Use the bundled fonts in all four fixture captures and inspect them for cut-off text, singular and plural labels, clarity of found versus handed in, and color roles. Recapture and inspect after any visual fix. Verify there is no Lightkeeper path action. No Tree screenshot is required because the chain is deferred.

Verification: pinned analysis found no issues. `mise run test` passed 4,467 app tests and 166 progress-package tests. `mise run maps:check` verified the fixture artwork cache. Strict OpenSpec validation and the release-note check passed.

The 960 × 920 light and 1,920 × 1,080 dark screenshots came from a 44-item widget fixture and were inspected in both checklist states. The open views show three marks made through the UI, one Undo button, one recorded incomplete hand-in, three fixture pictures and one note for unrecorded hand-ins. Long names wrap without truncation. Lightkeeper has no path action. To recapture, run `mise exec -- flutter test --dart-define=COLLECTOR_EVIDENCE_DIR=<output-dir> test/ui/quests/quest_collector_layout_test.dart`. No app executable or game was launched.

## Workflow follow-up

- Run Claude pre-ship review. Ship and watch the PR, archive and sync on the PR branch, and verify CI on the archive head. Never merge.
- Pre-ship fixes: 51 targeted Progress tests passed after the read-recovery change. All four fixture captures reproduced byte for byte.
