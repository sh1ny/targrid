# Fix widget tests that hang on work waiting for a frame

## Why

CI on main at `4985f64` failed when six tests in `test/ui/shell_quest_list_test.dart` each hit the 10-minute timeout ([run 50174674851](https://github.com/sh1ny/targrid/actions/runs/50174674851)). The run before, at `48bc05b`, passed with the same tests, so the failure is random. Only the first hung test, "Picking a raid alternate after the popup closes (scanner)", was stuck on its own. Its `runAsync` never returned, so the five tests after it failed with "Reentrant call to runAsync() denied". #251 fixed one path to this hang, a progress read queued in the test zone, test by test. #255 names another call site with the same pattern.

The cause is shared: `tester.runAsync` pumps no frames. Work that a mounted widget started in the test zone only continues when a frame is pumped. If a `runAsync` callback waits on that work, it never returns. The log does not show which await the first test was stuck in. A forced order shows that its quest list opening waits on the shell's quest-map lookup in exactly this way. The progress queue and the settings write chain can be joined the same way. `test/` has 705 `runAsync(` calls at `4985f64` (`git grep -c "runAsync(" 4985f64 -- test`).

This keeps the M14 work (quests in the new frame) mergeable: a random CI hang blocks every pull request behind it.

## What Changes

- One test binding, installed by `test/ui/flutter_test_config.dart` for every file under `test/ui`, makes `runAsync` pump frames while its work is still waiting. It still runs the callback in the real zone, still reports errors the same way, and still refuses reentrant calls. No call site under `test/ui` changes.
- The 11 plain `test` files under `test/ui` run with that binding too, and so get its HTTP override and asset handler. None of them opens a `dart:io` HTTP client or reads through the `flutter/assets` channel (some read repository files straight from disk, which the binding does not touch), and all of them pass; the coordinator accepted this when choosing the scope. Plain `test` files outside `test/ui`, 266 of them, keep the stock environment: a root config would give all of them a binding they never asked for.
- Widget tests outside `test/ui`, and the shared widget helpers, call the same mechanism through a shared helper, `runAsyncWithFrames`.
- A guard test fails when widget code outside `test/ui` calls `tester.runAsync` directly, unless an allow list names the file with a reason. The allow list is also how a test that must not see a frame opts out.
- Tests for the mechanism itself: the frame driver's ordering rules as plain unit tests, and widget tests showing that the stock call does not finish frame-bound work while the binding and the helper do, that a second call is still refused and that an error is still reported.
- Shared forced-order holds in `test/support`: one keeps the shell's quest-map read pending, one queues a progress operation in the test zone (the #251 pattern, moved out of its test), and one queues a settings write there. The six CI tests and the #255 test use them, so each hangs on the stock binding and passes with the override.
- No timeouts raised, no skips, no retries. Nothing under `lib/` changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. Test code only; no app behaviour changes.

## Impact

Test code only: `test/ui/flutter_test_config.dart`, `test/support/frame_driving_binding.dart`, `test/support/test_zone_holds.dart` and `test/support/frame_bound_work.dart` (new), the guard and mechanism tests (new), the shared widget helpers in `test/support`, the widget test files outside `test/ui` that call `tester.runAsync`, `test/ui/shell_quest_list_test.dart` and `test/ui/shell_test.dart`. No app, data, dependency or live-game change.

Branch gate: Orca created this worktree on `bugfix/fix-progress-wait-hangs` at `origin/main` `4985f64`, so the gate's on-main check refused it, and the branch already existed. The branch has no commits of its own, and no change or archive of this name existed. The coordinator chose the gate's "resume the existing branch" option on 2026-12-18, with the owner's approval for Targrid.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Fix the pattern for all tests, not only the six that hung

- **Choice:** Fix every `runAsync` that can wait on work needing a frame, across `test/`, with one shared mechanism, and close #255 with it.
- **Rejected:** Fixing only the six CI tests, or each call site as it hangs, as #251 did. The same pattern hangs again at random elsewhere.
- **Reversal cost:** low
- **Important:** yes; binds future changes, since every widget test's `runAsync` behaves differently.
- **Chosen by:** user

### S2: Test code only

- **Choice:** Change nothing under `lib/`. If the cause turned out to be in the app, stop and ask.
- **Rejected:** Changing service queues so they never wait on a frame. The app is correct; only the test harness strands the work.
- **Reversal cost:** low
- **Important:** no; it follows the task's scope.
- **Chosen by:** user

## Release Notes

Widget tests no longer hang at random in CI when a test waits on work that needs a frame.

### Fixed

- Quest list tests could hang until the CI time limit and fail the tests after them, and one shell price test could do the same (#255).
