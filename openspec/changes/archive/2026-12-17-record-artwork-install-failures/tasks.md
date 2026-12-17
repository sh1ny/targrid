# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| prepared-map-packs → Artwork installation records the failed step | Installation succeeds or another writer has the lock | `test/maps/runtime_artwork_install_test.dart` | a second writer does not request anything and later uses published maps | green |
| same | Publishing a map is refused by the operating system | `test/maps/runtime_artwork_store_test.dart`; `test/application/runtime_map_artwork_controller_test.dart` | rename refusal preserves published maps and retry uses verified cache; diagnostics log map, publishing and code without raw error text | green |
| same | One map fails a check without an OS error | `test/maps/runtime_artwork_install_test.dart` | candidate verification failure is recorded while other maps finish | green |
| same | Installation stops before reaching a map | `test/maps/runtime_artwork_install_test.dart` | writer lease failure names no map | green |
| same | Closing the writer fails after another failure | `test/maps/runtime_artwork_install_test.dart` | closing a failed writer keeps the first failure | green |
| same | Cleanup is the first failure | `test/maps/runtime_artwork_store_test.dart` | closing the predecessor lease reports lease (move failed: false) | green |
| same | Checking retained files fails for a known map | `test/maps/runtime_artwork_store_test.dart` | retained storage budget refusal names the map | green |
| same | Earlier cleanup stops a later map | `test/maps/runtime_artwork_store_test.dart` | deferred cleanup refusal names the map whose cleanup failed | green |
| same | The player or app cancels installation | `test/maps/runtime_artwork_install_test.dart` | an interrupted map resumes from the verified source cache | green |
| same | Cancellation follows a storage error | `test/maps/runtime_artwork_install_test.dart` | cancellation does not hide a prior cache write failure; cancellation does not hide a prior publication storage error | green |
| same | A stop arrives while the preparation worker owns a file | `test/maps/runtime_artwork_prepare_test.dart` | cancellation drains an open file before permitting stage deletion; cancellation before the worker starts is idempotent; stopping an open cache read releases the input file | green |
| same | The run deadline expires | `test/maps/runtime_artwork_install_test.dart` | deadline while downloading records the active map | green |
| prepared-map-packs → Map inputs shows the last artwork installation failure | No failure has been recorded this session | `test/ui/runtime_artwork_diagnostics_test.dart` | Map inputs has no failure row in a fresh session | green |
| same | An install fails while Diagnostics is open | `test/ui/runtime_artwork_diagnostics_test.dart` | open Map inputs shows the sanitized Windows failure as its last line | green |
| same | A newer failure has no OS code | `test/ui/runtime_artwork_diagnostics_test.dart` | the next failure replaces the line and omits a missing code | green |
| same | Success or requested cancellation follows a failure | `test/application/runtime_map_artwork_controller_test.dart` | success and requested cancellation keep the last failure | green |
| same | One install records several failures | `test/application/runtime_map_artwork_controller_test.dart` | a lock release failure does not replace the failure that stopped the install | green |
| prepared-map-packs → Windows artwork publication tolerates a temporary move refusal | An eligible move refusal clears on retry | `test/maps/runtime_artwork_install_test.dart` | retries each eligible Windows code and publishes once | green |
| same | The move remains refused through the wait budget | `test/maps/runtime_artwork_install_test.dart` | rename exhaustion keeps the final code and no visible generation | green |
| same | The move cannot safely be retried | `test/maps/runtime_artwork_install_test.dart` | noneligible code, non-Windows platform and changed stage or destination do not retry | green |
| same | Cancellation interrupts a pending move retry | `test/maps/runtime_artwork_install_test.dart` | cancelling a move wait keeps the refusal but makes no new attempt | green |
| same | A stop arrives outside the wait | `test/maps/runtime_artwork_install_test.dart` | a stop during a move or retry check prevents another move | green |
| same | Several maps meet temporary refusals | `test/maps/runtime_artwork_install_test.dart` | maps in one run share the rename wait budget | green |

## 1. Record failures and assert installation outcomes

- [x] 1.1 Add the mapped regression assertions test-first. Use the existing rename seam at the real writer, synthetic inputs, and explicit barriers or controlled time for cancellation and deadline coverage. Observe the focused tests red for missing behavior.
- [x] 1.2 Implement run-owned safe failure details, including narrow operation attribution and preserved storage evidence during cancellation. Keep existing availability and UI copy. Log safe records via the controller's existing diagnostic stream; cover plan-load fallback, reuse and partial completion. Run the mapped tests and mark their rows green.
- [x] 1.3 Migrate every direct install caller and shared fixture, including the AOT helper. Assert status, expected ready maps, intentional partial failures and fallback context before dereferencing; run installer, store, controller and Settings tests.
- [x] 1.4 Carry C1/C4/C5 at the delta requirements and C2/C3 at the named Dart API doc comments. Verify against the spec and changed Dart analysis and run the pinned project checks subject to the gaming boundary.
- [x] 1.5 Preserve the diagnostic-only code and tests in a baseline commit. In the next commit, add the red rename tests and the bounded move retry; inject timers into existing code 5 or 32 rename tests. Verify the mapped tests.

## 2. Show the last failure in Map inputs

- [x] 2.1 Write failing widget assertions for absence without a gap, live update with an OS code, replacement without a code, and omission of paths and raw errors. Use the shipped fonts for text-style and layout assertions.
- [x] 2.2 Show the controller's latest safe failure as the last plain-text row in Map inputs. Verify widget and controller cases and turn the rows green.
- [x] 2.3 Capture light and dark screenshots of Diagnostics with the line in `F:/Temp/ormy-item501/` using an offline Flutter fixture, and report both filenames.

## Workflow follow-up

- After the owner-approved Diagnostics addition passes Claude review, apply and commit the groups, run Claude pre-ship review, and ship/watch the PR as `Refs #246` without merging.
- Archive on the PR branch and confirm Final-head CI. Before reporting ready, compare ten Windows runs at the preserved baseline with ten runs after the fix, in the same file order, subject to the gaming check. Do not retry failed CI.
