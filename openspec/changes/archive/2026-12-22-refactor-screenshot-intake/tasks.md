# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| screenshot-intake → Ordered stable arrivals | Folder cannot be listed at bind | test/data/screenshot_directory_watcher_test.dart | W1 recovery establishes a silent baseline | green |
| screenshot-intake → Ordered stable arrivals | Burst with repeated and missing events | test/data/screenshot_directory_watcher_test.dart | W2 poll reconciles every path after Read Latest | green |
| screenshot-intake → Ordered stable arrivals | Replacement and return | test/data/screenshot_directory_watcher_test.dart | W3 identity lasts one observed presence | green |
| screenshot-intake → Ordered stable arrivals | Unfinished or lost file | test/data/screenshot_directory_watcher_test.dart | W4 late stable file follows successful neighbors | green |
| screenshot-intake → Ordered stable arrivals | Old binding finishes late | test/data/screenshot_directory_watcher_test.dart | W5 invalidation stops a pass between arrivals | green |
| screenshot-intake → Map selects newest evidence | Two readers see different selections | test/application/map_session_controller_test.dart | M1 Map alone reduces a scan | green |
| screenshot-intake → Map selects newest evidence | Manual selection wins | test/application/map_session_controller_test.dart | M2 manual evidence does not consume an arrival | green |
| screenshot-cleanup → Active reads exclude recycling | Readers outlast selection | test/application/screenshot_cleanup_controller_test.dart | C1 last reader protects the claimed batch | green |
| screenshot-cleanup → Active reads exclude recycling | No movable files | test/application/screenshot_cleanup_controller_test.dart | C2 skip all held names without retry | green |
| screenshot-cleanup → Active reads exclude recycling | Move already pending | test/application/screenshot_cleanup_controller_test.dart | C3 cancellation does not release moving names | green |
| screenshot-cleanup → Active reads exclude recycling | Read ends in failure | test/application/screenshot_cleanup_controller_test.dart | C4 failed and stale reads release the name | green |

### Fixtures and expected failures before implementation

W rows are data adapter tests. Control listings, stat, bytes and event delivery with the existing IOOverrides fakes, manual rescans and explicit barriers. M and C rows are application service tests. Use the real intake with controlled IO, recording recognition/port fakes and live eligible synthetic raid transitions. Inject one clock for timestamps, freshness, stability and timers. Use fake time only after the operation signals readiness. Never sleep, race a real deadline, inspect prose, open personal files or launch the app. Await close before disposing unique fixture folders. Red means an expected failure, not a result already observed. Where the API is new, establish the failing observable sequence on today's watcher or controller first, then adapt the harness. A missing import alone is not proof.

- W1: fail listing at bind, recover with A and B, then add C. Expect no archive reads or events before C. Today B leaks. Contrast missing at bind: the first new file must arrive.
- W2: baseline X, list Z and A in reverse order with equal times and identical bytes, repeat Z events, omit A events. Read Latest before poll, poll twice. Expect A then Z exactly once, no X. Today manual read and digest suppression lose arrivals. Also check ascending unequal times against reverse lexical order.
- W3: touch baseline X, then touch again, rewrite bytes, list empty and recreate with the rewritten bytes. Expect first touch, rewrite and return only. Today global digest suppression loses the return.
- W4: empty A, B changing during read, C over a tiny injected limit, D gone at stat, stable newer E. Expect E only, then repaired older A and B once in that order. Today watermark drops both. Repeat with dirty same-stamp read failure and recovery without another hint.
- W5: first prove A precedes B in a two-file pass (today only B). Block B at read, rebind or close, release B. Expect no B, stale status or old scan completion affecting the new binding. Await shutdown outside callbacks.
- M1: subscribe a recorder beside Map. Emit A then newer B together, rename B to C and add older D on separate passes. Expect recognition only for B, recorder A B C D. Today both get B alone. Repeat with a baseline maximum and equal-time lower path to check the initial floor.
- M2: apply latest Z manually before polling. Expect one Map application and one watched Z for the recorder. Today the recorder gets none. Keep disagreement, stale context and pending replacement tests.
- C1: pause the claim after listing A and B. Retain A twice during delivery, rebind, release one, finish claim. Expect only B submitted and one not moved. Today both move. Release last hold and prove eligibility in a distinct claim. Repeat with a hold acquired while an earlier 64-name batch is pending, including case variants on Windows.
- C2: pause an explicit read and separately a watch read before bytes for sole A. Complete cleanup then release. Expect one not moved, no port calls before or after release. Today A is submitted.
- C3: submit newest A, block reply, try manual and watch reads both before and after firing the backstop. Expect no byte access, manual not-ready with unchanged status, no watch emission. Today reads start. Complete original reply with refusal, confirm remaining A readable. Cover synchronous throw, async error, late reply after cancel wait and mixed held/submitted timeout totals.
- C4: for each read route pause A, attempt cleanup (today dispatches too early), then fail IO or rebind and drain the read. A distinct eligible raid can now submit A. Verify no premature release while a second hold remains.

## 1. Record the coordination boundary

- [x] 1.1 Write MADR-short ADR 0072 per D4 carrying C1 from design, index it and check that only ADR-0049's coordination clause is superseded. Leave accepted ADRs unchanged.

## 2. Share intake and keep Map newest-only

- [x] 2.1 Write W1–W5 and M1–M2 first and verify the failures above. Move existing newest-only watcher assertions to Map tests without losing the rename, older-path or manual cases.
- [x] 2.2 Implement D2 stable reconciliation and synchronous arrival and scan boundaries. Verify W1–W5 and existing watcher status cases, mark W rows green and confirm design C2 at Ordered stable arrivals in the delta.
- [x] 2.3 Implement D1 and D3 together: wire a single intake, migrate resolution, listing, lifecycle and Map reduction, update all constructors and fakes, remove obsolete paths. Verify M1–M2, Map, lister, cleanup and settings tests. Mark M rows green and confirm design C4 at Map selects newest evidence.
- [x] 2.4 Update architecture ownership and resource bounds and migrate the screenshot write audit to cover all intake sources. Run the audit and verify every new folder adapter is in scope.

## 3. Coordinate reads with each cleanup dispatch

- [x] 3.1 Write C1–C4 first and verify the unsafe overlap failures with controlled claim, read and port completions.
- [x] 3.2 Implement D4 counted holds for both read paths and delivery. Document design C3 on ScreenshotArrival.retain in lib/application/screenshot_intake.dart. Verify last-release, failure and rebind behavior through the intake in C1 and C4.
- [x] 3.3 Integrate D4 exclusion at each dispatch, including original-future settlement, accounting and empty slices. Verify C1–C4 and existing cleanup tests, mark C rows green and confirm design C5 at Active reads exclude recycling.
- [x] 3.4 Format changed Dart files. Verify integration with `mise run analyze`, `mise run test`, `mise run release-notes -- --check openspec/changes/refactor-screenshot-intake/proposal.md` and `openspec validate refactor-screenshot-intake --strict`. Check all mapped rows are green. Offline only.
