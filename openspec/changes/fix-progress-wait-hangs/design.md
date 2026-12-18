# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components (new component, or 3+ with directed relationships) | yes | A new test binding, a frame driver, a shared helper, a per-directory test config, forced-order holds and a guard test, with directed use between them |
| T2 State (persistent state, caches, 3+ state machine) | no | No persistent state; one admission and one test lifetime per binding |
| T3 Concurrency (background work, workers/isolates, async, retries) | yes | The change is about the fake-async test zone, the real zone and frames: which future can complete in which zone |
| T4 Boundaries (data format, migration, shared interface, IPC, external) | yes | A shared test interface every widget test uses (`runAsync` under `test/ui`, `runAsyncWithFrames` elsewhere) |
| T5 Volume (grows without a fixed bound) | no | One frame per real event-loop turn while one callback waits; no collection grows |
| T6 Risk (security, money, data loss, unrecoverable user data) | no | Test code only |

TIER: FULL

## Context

The proposal gives the CI failure and the scope. What the approach depends on:

- Stock `runAsync` runs its callback in the real zone, pumps no frames, and refuses a second call while one is in flight; the test body's fake-async microtasks run only when the binding flushes them, which a pump does (A2). A widget test's default time limit is 10 minutes, set by the binding, not by `dart_test.yaml` (A2); that is the limit the CI tests hit.
- The shell starts the quest map read when it mounts, in whatever zone builds it: `initState` calls `_syncQuestMaps` (`lib/ui/shell.dart:217-218`), which calls `updateMapInventory` unawaited (`lib/ui/shell.dart:163-171`). `updateMapInventory` returns the lookup's `update` (`lib/application/quest_list_session.dart:114-122`), and `update` returns the same pending read while the pack version is unchanged (`lib/maps/quest_map_lookup.dart:79-90`). The lookup reads through `rootBundle.load` unless a source is injected (`lib/maps/quest_map_lookup.dart:58-61`); the shell injects none (`lib/application/quest_list_session.dart:38-39`, `lib/ui/shell.dart:88`). The asset it reads is the pack's marker source, `${pack.assetRoot}$mapSourceEvidencePath` (`lib/maps/quest_map_lookup.dart:101-103`).
- The Quests screen gets the shell's own session: `QuestsScreen(list: shell._questList)` (`lib/ui/shell_area_descriptions.dart:163-166`).
- `_openListWithMaps` reads that session from the screen and calls `updateMapInventory` inside `tester.runAsync` (`test/ui/shell_quest_list_test.dart:51`, `:57-59`), so it joins the read the shell started in the test zone.
- The progress controller serializes reads and writes on one future chain: `enqueueProgress` chains on `_queue` from the caller's zone (`lib/application/task_log_progress_controller.dart:326-330`). `appendManual` runs through `_access` (`lib/application/task_log_progress_controller.dart:542-547`), which calls `enqueueProgress` (`lib/application/task_log_progress_controller.dart:400-408`). `recordPlayerLevel` calls `appendManual` (`test/support/m1_harness.dart:110-114`).
- Settings writes chain on `_tail` (`lib/application/settings_controller.dart:131-150`). `setMode` and `rebindScanKey` both go through `_admitPreference` (`lib/application/settings_controller.dart:357-367`, `:266-275`), which calls `_enqueue` (`lib/application/settings_controller.dart:223-225`). `AppServices.setMode` waits on `settings.setMode` through `chooseMode` (`lib/application/app_services.dart:532-538`, `lib/application/map_session_controller.dart:162-176`).
- Creating the widget test binding installs an HTTP override that answers every request with 400 and an asset handler for `flutter/assets` (A3). A plain `test` file gets no binding unless it asks for one. The messenger's `allMessagesHandler` sees every outgoing message together with the handler registered for its channel (A4).

### The six CI tests and the #255 test

CI run 50174674851 failed these six cases. They are parameterizations of three test groups; the groups also run cases that did not fail.

| CI case | Group | Runs in `runAsync` and joins |
|---|---|---|
| Picking a raid alternate after the popup closes (scanner), (tree) | `test/ui/shell_quest_list_test.dart:559-568`, 4 cases; hold at `:571`, joined at `:597` | `_openListWithMaps` → quest map read |
| Map action with no marker on the destination (row), (inspector), (Next raid) | `test/ui/shell_quest_list_test.dart:654-658`, 3 cases; joined at `:676` | `_openListWithMaps` → quest map read |
| Mode switches while catalog or progress reads are pending | `test/ui/shell_quest_list_test.dart:694`; hold and call at `:723-729` | `setMode` → settings writer |

The forced orders cover all 7 cases of the first two groups, not only the 5 that failed, and also "Compact Inspector fits its Kappa label" (the #251 test, progress queue, `test/ui/shell_quest_list_test.dart:254`, `:278-279`) and the #255 test (`test/ui/shell_test.dart:181`, `:195-196`).

### Inventory

Counted at `4985f64`, reproducible with `git ls-files` and `git grep`:

- `runAsync(` appears 705 times under `test/` (`git grep -c "runAsync(" 4985f64 -- test`).
- `test/ui` has 96 test files; 85 call `testWidgets`, 11 do not: `ember_theme_test.dart`, `evidence_source_time_label_test.dart`, `font_notice_test.dart`, `labels_test.dart`, `map_answer_visibility_test.dart`, `plain_language_source_test.dart`, `quests/quest_availability_text_test.dart`, `quests/quest_dash_test.dart`, `quests/quest_tree_layout_test.dart`, `requirement_rows_test.dart`, `theme_source_test.dart`. What the binding changes for them is the `dart:io` HTTP override and the `flutter/assets` channel. None of them opens a `dart:io` `HttpClient` or reads through `rootBundle`, an `AssetBundle` or the messenger. Five read repository files straight from disk (`ember_theme_test.dart:11-12`, `font_notice_test.dart:61-90`, `plain_language_source_test.dart:181-200`, `theme_source_test.dart:10-11`, and `quests/quest_tree_layout_test.dart:56` through `test/support/quest_tree_fixtures.dart:13-20`), which the binding does not touch. `quests/quest_dash_test.dart` builds a `QuestTestRig`, whose catalog client is a `package:http` `MockClient` (`test/support/quest_test_rig.dart:147-150`), not a `dart:io` client. Outside `test/ui`, 266 test files call no `testWidgets`, and 9 do: `test/application/catalog_controller_test.dart`, `test/data/catalog_client_test.dart`, `test/maps/map_marker_icons_test.dart`, `test/maps/map_viewport_test.dart`, `test/maps/marker_popup_layout_test.dart`, `test/maps/marker_popup_quest_test.dart`, `test/maps/marker_popup_test.dart`, `test/tool/app_icon/blur_test.dart`, `test/widget_test.dart`. All of them except `marker_popup_quest_test.dart` and `widget_test.dart` call `tester.runAsync` directly.
- Shared helpers that call `tester.runAsync` (`git grep -l "tester.runAsync(" 4985f64 -- test/support`): `m1_widget_harness.dart`, `map_widget_harness.dart`, `pump_async.dart`, `quest_shell_fixture.dart`, `raid_timer_support.dart`. Outside `test/ui`, `test/maps/map_viewport_test.dart` and `test/widget_test.dart` use `m1_widget_harness.dart`, and `test/maps/map_viewport_test.dart` and `test/maps/marker_popup_test.dart` use `map_widget_harness.dart`.

## Decisions

### D1: A frame-driving binding for test/ui, a shared helper elsewhere

- **Choice:** `test/ui/flutter_test_config.dart` installs `FrameDrivingTestBinding`, whose `runAsync` pumps frames while its callback is still waiting. Widget tests outside `test/ui`, and the shared widget helpers, call `runAsyncWithFrames(tester, callback)`, the same mechanism under any binding. The 11 plain `test` files under `test/ui` run with the binding too; none of them depends on the stock `dart:io` HTTP behaviour or the `flutter/assets` channel (Inventory). A widget test that must not see a frame while it waits lives outside `test/ui` and calls the stock `tester.runAsync`, named with its reason in the guard's allow list (D4); no current test needs that, beyond the test that shows the stock call failing.
- **Rejected:** (A) the same binding from a root `test/flutter_test_config.dart`. The config has to create the binding before each file's `main`, so all 266 plain test files outside `test/ui` would get it, with its HTTP and asset mocks. (A1) the root binding with the HTTP mock held back and one expectation changed: it still changes the environment of those 266 files, and a suite run can only show failures, not checks that became weaker. (B) no binding, the helper at every call site: every new widget test under `test/ui` has to remember it, and a forgotten one only fails at random. A local run of (A) is recorded in A5.
- **Reversal cost:** low. Deleting the config restores the stock behaviour under `test/ui`; outside it the converted calls go back to `tester.runAsync` with the helper.
- **Important:** yes; binds future changes: every widget test's `runAsync` behaves differently.
- **Chosen by:** user

### D2: The frame driver's rules

- **Choice:** One function, `driveWithFrames`, runs every frame-driving call. The callback starts in a first real-zone window, exactly where the stock call starts it; that window closes when the callback completes or after one real event-loop turn. A callback done by then sees no frame. Otherwise each round pumps one frame and gives the real event loop one turn. No frame is pumped while a guarded tester call is open (a `tester.pump` or `tester.enterText` the callback made), which the binding learns from `TestAsyncUtils.verifyAllScopesClosed` (A2). An error is reported like the stock call and the call completes with `null`. The driver takes its window, pump, guard and test-identity checks as parameters, so plain unit tests prove each rule by the order of recorded steps.
- **Rejected:** Pumping before the first turn, or pumping regardless of guarded calls. A5 records the local failures each caused.
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### D3: Each test has its own lifetime, and a call keeps the lifetime it started in

- **Choice:** A test lifetime spans one test on one binding. On both bindings the first frame-driving call of a test creates it and adds a tear-down that ends it; a call made by a later tear-down of the same test starts a new lifetime, which a tear-down added then ends (A2). A call checks its own lifetime before each pump and each real-zone window. Once that lifetime has ended, for example after the test timed out, the call opens no more windows, pumps no more frames and never completes, so the body of a timed-out test that awaits it never resumes and cannot start a lifetime the next test would inherit; a late result is dropped, and a late error is dropped rather than reported against the next test. The lifetime is cached only after its tear-down was added. Inside the test, a call that never completes still blocks later calls as reentrant, as on the stock binding. Stopping the driver does not cancel the callback: a callback that drives the tester itself after a real-zone `await` can still do so after its test ended, and the next test can then see its effects. That happens when the test timed out, or when a caller left a frame-driving call unawaited; callers must await every frame-driving call, and nothing detects one left behind (C12).
- **Rejected:** Pumping until the callback completes, whatever the test: a callback that never completes would keep pumping into the next test. Checking only whether some test is running (`binding.inTest`): it cannot tell the test that started the call from the next one. Ending the lifetime in `postTest` on `FrameDrivingTestBinding`: it would be a second mechanism, and a tear-down could not observe it.
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### D4: One admission per binding, owned by a test lifetime

- **Choice:** Each binding holds at most one admission, which records the lifetime of the call that took it. A new call is refused while the admission's lifetime is still running; an admission whose lifetime has ended does not block, so the next test is admitted at once, without waiting for the stranded call's driver to run again. The stock `runAsync` behind the stranded call's last window has finished by then too (A6), so the next test's first window is not refused by the stock check. A call clears the admission when it completes only if the admission is still its own, so a stranded call that completes late never clears a newer call's admission. Under `FrameDrivingTestBinding`, `tester.runAsync` and `runAsyncWithFrames` both go through it. On another binding, `runAsyncWithFrames` uses it too, and each of its windows is a stock `runAsync`, which the stock check refuses while a stock call is in flight; between two windows the stock check would admit a stock `tester.runAsync`, which only an allow-listed file can make (D6). There is no separate no-frames entry point on the binding.
- **Rejected:** A plain in-flight flag: a call stranded by an ended test would refuse every call of the next test until its driver ran again. A `runAsyncWithoutFrames` opt-out on the binding: no test needs it, and it would be a second entry point with its own admission.
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### D5: Forced-order holds at seams the tests already own

- **Choice:** `test/support/test_zone_holds.dart` holds three orders. `QuestMapReadHold` wraps the messenger's `allMessagesHandler`, holds the marker source asset until `release`, forwards every other message (and the held one afterwards) to the channel's handler or the messenger's delegate, and restores the previous handler in tear-down. `queueProgressInTestZone` queues a progress operation, and `holdSettingsWriterInTestZone` takes the settings writer's turn through `rebindScanKey` without writing; both start in the test zone and wait for the next real event-loop turn, so the work behind them can only go on once a frame runs. The holds replace the #251 completers.
- **Rejected:** Injecting the quest map source through the shell: a `lib/` change, which S2 rules out. Replacing the binding's asset handler with a gated copy: it would rewrite flutter_test's asset lookup, which the copy rules forbid. Queuing work that completes inside the same microtask flush: a local run showed it never left work waiting for a frame (A5).
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### D6: A guard against direct `tester.runAsync` outside test/ui

- **Choice:** `test/tool/run_async_guard_test.dart` reads every Dart file under `test/` outside `test/ui` that declares widget tests or takes a `WidgetTester`, test or helper, in any folder, and fails on a direct call on `tester`, `tester.runAsync(`, with or without type arguments (nested ones included) and however it is spaced or wrapped, unless its allow list names the file with a reason. It recognizes widget code by `testWidgets` followed by `(` with any spacing, or by `WidgetTester`. A pure function does the matching, and a unit test checks it on synthetic files: a helper outside `test/support` with no `testWidgets`, a call with type arguments, a call with nested type arguments, a `testWidgets` declaration with a line break before `(`, a call wrapped over lines, and a tester under another name, which it does not catch.
- **Rejected:** Relying on review to catch a widget test added outside `test/ui` later: it would fall back to the hanging call, and that only fails at random.
- **Reversal cost:** low
- **Important:** yes; binds future changes: a new widget test outside `test/ui` must use the helper.
- **Chosen by:** user

### D7: Convert every direct call outside test/ui, not only the ones into services

- **Choice:** Every `tester.runAsync` in the widget test files outside `test/ui` and in the shared widget helpers becomes `runAsyncWithFrames`. Under `test/ui` the two are the same, so the helpers behave as before there.
- **Rejected:** Converting only the calls that reach app services, with allow list entries for the rest: it takes a judgement per call, and the allow list would grow with each new file.
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope of the fix | Every `runAsync` that can wait on frame-bound work, one shared mechanism | Only the six CI tests, or site by site | low | yes | user |
| S2 | Where the fix lives | Test code only | Change app queues | low | no | user |
| D1 | Mechanism | Frame-driving binding for `test/ui`, `runAsyncWithFrames` elsewhere | Root binding (A, A1); helper at every site (B) | low | yes | user |
| D2 | Frame driver rules | Frames after one missed real turn, never inside a guarded call | Pump first or regardless of guarded calls | low | no | agent |
| D3 | End of a call | Each test has a lifetime, ended by a tear-down; a call stops when its own ends | Pump until the callback completes; `binding.inTest`; `postTest` | low | no | agent |
| D4 | Admission | One admission per binding, owned by a test lifetime | A plain in-flight flag; a separate no-frames entry point | low | no | agent |
| D5 | Forced-order holds | Asset-channel hold and test-zone holds released by a real turn | `lib/` seam; copied asset handler; same-flush work | low | no | agent |
| D6 | Keep widget code outside `test/ui` off the stock call | Guard test with an allow list | Review only | low | yes | user |
| D7 | Which calls outside `test/ui` change | All of them | Only service calls | low | no | agent |

## Assumptions

Claims A2 to A4 and A6 are about the Flutter SDK and test_api, which are pinned (Flutter 3.50.3 in `mise.toml:2`, test_api 0.7.14 in `pubspec.lock`) but not tracked in this repository, so a reviewer cannot open it. The author read them in the pinned SDK (`packages/flutter_test/lib/src/binding.dart` `runAsync`, `runTest`, `postTest` and `defaultTestTimeout`; `widget_tester.dart` `testWidgets`; `_binding_io.dart` `mockFlutterAssets`; `test_default_binary_messenger.dart` `send`; test_api 0.7.14 `invoker.dart` `addTearDown`, `runTearDowns` and `_onRun`).

- **A1:** The CI hang in "Picking a raid alternate after the popup closes (scanner)" was the quest map read joined by `_openListWithMaps`. Not checked because the CI log has no stack for the hung await; a forced order reproduces the same hang on that path. Depends on it: none, since the fix covers every frame-bound wait, not only this one.
- **A2:** Stock `runAsync` forks a zone whose microtasks and timers go to the root zone, pumps no frames, and fails a call made while another is in flight; the test body's fake-async microtasks run only when a pump or the binding flushes them. `testWidgets` defaults to the binding's 10-minute time limit and registers `postTest` as the test's first tear-down, so it runs last. A tear-down added while tear-downs run still runs (test_api `Invoker.addTearDown` and `runTearDowns`), and a tear-down runs before every tear-down added earlier. `TestAsyncUtils.verifyAllScopesClosed` throws while a guarded call is open. Not checked in the repository because the SDK is not tracked. Depends on it: D1 to D4; the mechanism tests (stock call red, reentrant call refused, a guarded call held across a driver decision, a test's lifetime ended by the time an earlier-added tear-down runs, on both bindings) prove it on the pinned SDK.
- **A3:** Creating `AutomatedTestWidgetsFlutterBinding` sets a global HTTP override that answers 400 and installs a `flutter/assets` handler. Not checked in the repository because the SDK is not tracked. Depends on it: D1.
- **A4:** `TestDefaultBinaryMessenger.allMessagesHandler`, when set, receives every outgoing message with the channel's registered handler, and sends to the delegate are skipped. Not checked in the repository because the SDK is not tracked. Depends on it: D5; the forced-order tests assert that the hold saw the read (`entered`).
- **A5:** Local runs on 2026-12-18, not reproducible from tracked files alone: (A) the root config had 12 failures in the full suite, 9 plain tests that serve real local HTTP, one plain test whose app services then loaded the map pack from assets and sent an extra `maps` request, and two widget tests (`test/ui/item_icon_test.dart`, `test/ui/quests/quest_objective_details_test.dart`) that failed with a file still locked at tear-down while the driver pumped before the callback's first turn; pumping during a guarded call failed `test/ui/command_palette_test.dart` with "Guarded function conflict"; test-zone holds that completed inside one flush passed on the stock binding. With the design as written the full suite passes. Depends on it: D1, D2, D5; the tasks re-run the suite and record the forced-order results in the pull request.
- **A6:** The next test's body starts only after a real event-loop turn that begins after the previous test's tear-downs (test_api `Invoker._onRun` awaits `Future(() {})` before the body); stock `runAsync` clears its in-flight task in microtasks that run as soon as its callback completes; zero-duration timers run in the order they were created. The driver opens no window once its lifetime has ended, and each window schedules its closing zero-duration timer before `work()` returns, so a zero-duration timer registered after that observes the window closed (the callback itself can schedule an earlier one, which may run while the window is open). The next test's start timer is registered after the previous test's tear-downs, so a window left open by an ended test has finished before the next test's first call. Not checked in the repository because the SDK is not tracked; only the driver's part is proven by `test/support/frame_driving_binding_test.dart` (each window closes before a zero-duration timer registered after it opened, and none opens once the test has ended); the runner's turn before each test and the stock clean-up are rechecked by reading the SDK on an upgrade (C13). Depends on it: D4.

## Carried constraints

- **C1:** Under `test/ui`, `tester.runAsync` pumps frames while its callback waits; the 11 plain files there run with the binding, which is safe only while none of them depends on the stock `dart:io` HTTP behaviour or the `flutter/assets` channel. Kind: invariant. Destination: doc comment: test/ui/flutter_test_config.dart testExecutable
- **C2:** Widget code outside `test/ui` calls `runAsyncWithFrames`; a test that needs the stock call is allow-listed with its reason. Kind: invariant. Destination: doc comment: test/support/frame_driving_binding.dart runAsyncWithFrames
- **C3:** The binding is not installed for all of `test/`, because it gives plain `test` files HTTP and asset mocks they never asked for. Kind: rejected alternative. Destination: doc comment: test/support/frame_driving_binding.dart FrameDrivingTestBinding
- **C4:** The driver pumps no frame for a callback done within its first real turn, none during a guarded call, and stops without completing when its own test lifetime ends; errors are reported like the stock call while the test runs and dropped after it. Kind: invariant. Destination: doc comment: test/support/frame_driving_binding.dart driveWithFrames
- **C5:** One admission per binding, owned by a test lifetime, admits every frame-driving call; there is no separate no-frames entry point. Kind: rejected alternative. Destination: doc comment: test/support/frame_driving_binding.dart FrameDrivingTestBinding
- **C6:** The quest map hold forwards every other message, and the held one after `release`, and restores the previous `allMessagesHandler` in tear-down. Kind: invariant. Destination: doc comment: test/support/test_zone_holds.dart QuestMapReadHold
- **C7:** The guard matches a direct call on `tester` with any type arguments and spacing; a tester under another name is not caught. Kind: deliberate gap. Destination: doc comment: test/tool/run_async_guard_test.dart bareRunAsyncCalls
- **C8:** App queues stay as they are; the test harness, not `lib/`, drives frames for work started in the test zone. Kind: rejected alternative. Destination: doc comment: test/support/frame_driving_binding.dart FrameDrivingTestBinding
- **C9:** Outside `test/ui`, a stock `tester.runAsync` in an allow-listed file can run between two windows of a frame-driving call; the allow list does not keep the two apart. Kind: deliberate gap. Destination: doc comment: test/support/frame_driving_binding.dart runAsyncWithFrames
- **C10:** The progress and settings holds must wait for a real event-loop turn; a hold that completes within one microtask flush leaves nothing waiting for a frame, and the forced-order tests would pass on the stock binding. Kind: invariant. Destination: doc comment: test/support/frame_bound_work.dart nextRealTurn
- **C11:** A test lifetime ends in a tear-down the test's first frame-driving call adds, on both bindings; a stranded call neither blocks the next test nor clears its admission. Kind: invariant. Destination: doc comment: test/support/frame_driving_binding.dart TestLifetime
- **C12:** Stopping a frame-driving call does not cancel its callback; a callback that drives the tester after a real-zone `await` can still do so after its test ended. Callers must await every frame-driving call; one left unawaited is not detected. Kind: deliberate gap. Destination: doc comment: test/support/frame_driving_binding.dart driveWithFrames
- **C13:** The next test is admitted at once only because the runner waits one real event-loop turn after the previous test's tear-downs, stock `runAsync` clears its in-flight task as soon as its callback completes, and each window schedules its closing timer before `work()` returns (A6); recheck the first two on a flutter_test or test_api upgrade. Kind: invariant. Destination: doc comment: test/support/frame_driving_binding.dart currentTestLifetime

<!-- ===== LIGHT tier ends here. ===== -->

## Diagrams (FULL)

How the pieces relate (T1, T4):

```mermaid
flowchart LR
  cfg["test/ui/flutter_test_config.dart"] -->|creates| bind["FrameDrivingTestBinding"]
  bind -->|runAsync| admit["admission, one per binding, owned by a test lifetime"]
  helper["runAsyncWithFrames"] --> admit
  admit --> drive["driveWithFrames"]
  uiTests["test/ui widget tests"] -->|tester.runAsync| bind
  otherTests["widget tests outside test/ui"] --> helper
  support["shared widget helpers"] --> helper
  guard["run_async_guard_test"] -.->|scans| otherTests
  guard -.->|scans| support
  holds["test_zone_holds.dart"] -->|forced orders| uiTests
```

Why the stock call hangs and the driver does not (T3):

```mermaid
sequenceDiagram
  participant T as Test body (fake zone)
  participant S as Shell (mounted in fake zone)
  participant R as runAsync callback (real zone)
  participant B as Binding
  S->>S: start quest map read (continues only on fake microtasks)
  T->>B: runAsync(updateMapInventory)
  B->>R: run callback (first window)
  R->>S: join the pending read
  alt stock binding
    Note over B: no frame is pumped
    Note over R: never completes, later runAsync calls are refused
  else frame driver
    B->>B: one real turn, callback not done
    loop until the callback completes or the test ends
      B->>T: pump a frame unless a guarded call is open
      S->>S: read continues
      B->>B: one real turn
    end
    R-->>B: completes
  end
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Admission per binding | `admitFrameDriving` | One frame-driving call | Cleared by the call that took it when it completes; ignored once its lifetime has ended | The admission |
| Test lifetime | The tear-down the test's first frame-driving call adds | One test | Ended once; the next call starts a new one | The lifetime |
| Previous `allMessagesHandler` | `QuestMapReadHold.install` | One test | Restored by the hold's tear-down | The messenger |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Frame driver | The callback throws | Reported through `FlutterError.reportError`, completes with `null`, as the stock call does | n/a | The test, through `takeException` or the binding's failure |
| Frame driver | The callback never completes | The test hits its time limit; the call's lifetime ends with the test and the driver stops at its next check (D3); the next test is admitted at once (D4) | n/a | The test log names the test; within it later calls are refused as reentrant, as today |
| Guard test | Widget code outside `test/ui` calls `tester.runAsync` | Use `runAsyncWithFrames`, or allow-list the file with a reason | n/a | `mise run test` and CI |
| Quest map hold | The test ends before `release` | Tear-down releases and restores the handler | n/a | Nobody needs to |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Frames pumped while a callback waits | One per real event-loop turn, only while its test runs | The test's time limit ends the test, and the driver with it | The test's own limit, unchanged: 10 minutes by default (A2), shorter where a test sets one | Same per call; frames are only pumped while a callback waits |

## Flow & State Gaps (FULL)

- **Reentrant call:** a second frame-driving call before the first completes fails with the stock message.
- **Stock call while a helper call runs, outside `test/ui`:** between the helper's windows the stock check would admit it. Only an allow-listed file can make a stock call there, so this is accepted (C9).
- **Stranded call when the next test starts:** its lifetime has ended, so the next test is admitted at once; its late completion leaves the newer admission alone, and its late result or error is dropped (D3, D4). A real-zone window it had already opened has finished before the next test's body starts (A6).
- **Callback resumed by the driver's own frame:** a callback that awaits something the driver's frame completes (widget work in the test zone, a post-frame callback, a `Completer.sync`) can resume while the driver's pump still holds its guard; a guarded tester call it makes in that step fails with a guarded function conflict, a reported error rather than a hang. The driver cannot see that resumption, and closing the guard first would mean reproducing `pump` from flutter_test internals. Documented at `driveWithFrames`: pump after the call, or after a real-zone `await`.
- **Stranded callback that drives the tester:** it can still pump or tap after its test ended (C12). A timed-out test leaves one, and so does a caller that did not await a frame-driving call; nothing detects the latter.
- **Callback that drives the tester:** while its own guarded call is open no frame is pumped (D2).
- **Callback that finishes in one real turn:** it sees no frame, as on the stock binding.
- **Test that ends while a call is in flight:** the call stops at its next check and never completes, so its caller never resumes (D3).

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| Frame-driving `runAsync` under `test/ui` | yes | Random CI hangs block every pull request | n/a |
| `runAsyncWithFrames` for widget code elsewhere | yes | Same hang outside `test/ui` | n/a |
| Test lifetime owning admission | yes | A never-completing callback would pump into the next test, or refuse its calls | n/a |
| Guard test with allow list | yes | New widget code outside `test/ui` would silently fall back to the hanging call | n/a |
| `runAsyncWithoutFrames` opt-out | no | No test needs it; the allow list covers it (D4) | A test under `test/ui` that must not see a frame |
| Root config for all of `test/` | no | Changes the environment of 266 plain files (D1) | flutter_test offering a binding without its mocks |
| Raising timeouts, retries or skips | no | Hides the hang; the rules forbid it | n/a |

## Risks / Trade-offs

- [A test under `test/ui` relied on `runAsync` pumping no frames] → The full suite passes; D2 keeps a callback that finishes in one real turn frame-free; such a test can move out of `test/ui` and be allow-listed.
- [The guard's text match misses an aliased tester] → Accepted (C7); review catches an alias.
- [A later flutter_test or test_api release changes `runAsync`, tear-down order or `verifyAllScopesClosed`] → The mechanism tests fail first, before the forced-order tests.
- [A later release drops the runner's turn before each test, or delays the stock clean-up of `runAsync`] → No test detects it; D4's immediate admission of the next test could then meet a stock refusal after a timed-out test. Reread `Invoker._onRun` and `runAsync` on an upgrade (C13).

## ADRs

- **In force, constraining this change:** ADR-0024 (CI runs `analyze` and `test` on every pull request); nothing here changes it.
- **To record during apply:** none. The rule binds test code only and lives in the doc comments of C1 to C13 and in the guard test.
