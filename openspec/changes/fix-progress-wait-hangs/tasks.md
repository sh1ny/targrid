# Tasks

## Test map

This change declares `skip_specs: true`, so it has no `#### Scenario:` to map. The tests that prove it:

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| n/a (skip_specs) | Forced order: the shell's quest map read is pending when the list joins it | test/ui/shell_quest_list_test.dart | Picking a raid alternate after the popup closes (stay, scanner, tree), with the keyboard; Map action with no marker on the destination (row, inspector, Next raid) |green |
| n/a (skip_specs) | Forced order: the settings writer is held when the mode pick writes | test/ui/shell_quest_list_test.dart | Mode switches while catalog or progress reads are pending |green |
| n/a (skip_specs) | Forced order: a progress operation is queued in the test zone | test/ui/shell_quest_list_test.dart; test/ui/shell_test.dart | Compact Inspector fits its Kappa label at 1.0; the answer, verdict and reason group the same prices |green |
| n/a (skip_specs) | Driver rules, lifetime and admission | test/support/frame_driving_binding_test.dart | all |green |
| n/a (skip_specs) | Binding under test/ui: frame-bound work, ordering, reentrancy, errors, lifetime | test/ui/frame_driving_binding_test.dart | all |green |
| n/a (skip_specs) | Stock binding: the stock call hangs, the helper finishes, admission, lifetime | test/support/run_async_with_frames_test.dart | all |green |
| n/a (skip_specs) | No direct `tester.runAsync` in widget code outside test/ui | test/tool/run_async_guard_test.dart | all | green |

## 1. Forced orders that reproduce the CI hang

- [x] 1.1 Verify A1 and A4: run the eight forced-order tests against the stock binding (test/ui config swapped for a stock one with a 60 s default limit) and confirm each fails with "Test timed out" and "Reentrant call to runAsync() denied"; the quest-map tests also assert the hold saw the read (`entered == 1`)
- [x] 1.2 Add `test/support/frame_bound_work.dart` (`nextRealTurn`, `FrameBoundWork`) and `test/support/test_zone_holds.dart` (`QuestMapReadHold`, `queueProgressInTestZone`, `holdSettingsWriterInTestZone`); verify with `dart analyze test/support`
- [x] 1.3 Use the holds in the 7 quest-map cases, the mode-switch test, the #251 test (replacing its completers) and the #255 test; verify the eight tests fail on the stock binding as in 1.1 (test map rows 1–3 red)
- [x] 1.4 [evidence] Record the red run for the eight tests → evidence/forced-order.md
- [x] 1.5 C6: QuestMapReadHold doc states forwarding and restore; C10: nextRealTurn doc states the real-turn requirement; verify the doc comments are present

## 2. Frame driver, lifetime and admission

- [x] 2.1 Verify A2, A3 and A6 by reading the pinned SDK (`flutter_test` binding.dart `runAsync`, `runTest`, `postTest`, `defaultTestTimeout`; `_binding_io.dart`; test_api 0.7.14 `Invoker.addTearDown`, `runTearDowns`, `_onRun`), and record what holds in design.md Assumptions
- [x] 2.2 Write test/support/frame_driving_binding_test.dart (first turn, one frame per turn, no pump in a guarded call, stop at test end, late result and error dropped, window closing order, error reporting, admission handoff and reentrancy); verify it fails against a driver that breaks each rule (row 4 red)
- [x] 2.3 Implement `driveWithFrames`, `TestLifetime`, `currentTestLifetime`, `admitFrameDriving` and `runAsyncWithFrames` in test/support/frame_driving_binding.dart; verify row 4 green
- [x] 2.4 Write test/support/run_async_with_frames_test.dart (stock call red, helper green, admission, lifetime ends at tear-down); verify it passes on the stock binding (row 6 green)
- [x] 2.5 C2, C4, C9, C11, C12, C13: doc comments on `runAsyncWithFrames`, `driveWithFrames`, `TestLifetime` and `currentTestLifetime`; verify present

## 3. The binding for test/ui

- [x] 3.1 Write test/ui/frame_driving_binding_test.dart (binding installed, frame-bound work, first-real-turn and guarded-call orderings, reentrancy, errors, lifetime); verify the ordering tests fail against a driver that pumps during a guarded call or closes its first window after a microtask (row 5 red)
- [x] 3.2 Add `FrameDrivingTestBinding` and test/ui/flutter_test_config.dart; verify row 5 green and test map rows 1–3 green
- [x] 3.3 C1, C3, C5, C8: doc comments on `testExecutable` and `FrameDrivingTestBinding`; verify present
- [x] 3.4 Verify A5's outcome: the 11 plain files under test/ui pass with the binding (`flutter test` on them)

## 4. Widget code outside test/ui and the guard

- [x] 4.1 Write test/tool/run_async_guard_test.dart with synthetic cases (helper outside test/support, type arguments, wrapped call, other name) and the repository scan; verify the scan fails on the current direct calls (row 7 red)
- [x] 4.2 Convert every direct `tester.runAsync` in the shared helpers and the widget test files outside test/ui to `runAsyncWithFrames`, and allow-list test/support/run_async_with_frames_test.dart with its reason; verify row 7 green
- [x] 4.3 C7: guard doc states the matched forms and the alias gap; verify present

## 5. Integration

- [ ] 5.1 Run the gaming check, then `mise run analyze` and `mise run test`; verify both pass
- [ ] 5.2 [evidence] Record the green run of the eight forced-order tests and the full-suite totals → evidence/forced-order.md

## Workflow follow-up

- Pre-ship review (OMP), PR as KintsugiBot with "Closes #255", watch CI, archive on the branch.
