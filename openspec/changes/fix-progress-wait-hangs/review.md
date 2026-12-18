# Review

## Metadata

- **Round:** 4
- **Prior round:** 3 (REVISE)
- **Reviewer:** cross-model CLI (omp, openai-codex/gpt-6.3-astra)
- **Reviewed:** `proposal.md`, `design.md`, `.openspec.yaml`, round 3 `review.md`, the CI workflow row in `openspec/architecture.md`, ADR-0024, `mise.toml`, `pubspec.lock`, `dart_test.yaml`, the repository test rules and all three requested project skills. Reviewed the cited application and test ranges, shared harnesses, fixtures, database gate, inventory evidence and all eight permitted implementation drafts. No delta specs apply.
- **Verification limitation:** The available tools rejected Git status queries and provided no shell for `git ls-files`. I checked source paths against the worktree's Git index directly. I could not independently verify every file mode or reconstruct the complete inventory at `4985f64`. SDK implementation details and CI execution results remain external evidence. This was a read-only review.

<!-- This verdict covers only the contents reviewed. Editing proposal, specs or design afterward (other than applying Required Changes, or an edit confined to the proposal's `## Release Notes` section) voids it. -->

## Findings

### Critical (blocking)

None. A6 closes round 3's blocking ordering finding under the stated assumptions about the pinned runner and binding.

### Moderate

**M1. A6 states a stronger timer guarantee than the driver provides, and the upgrade risk overstates what the tests detect.**

The ordering needed by D4 is sound, but A6 describes it as:

> each window completes by the first zero-duration timer created after it opened.

The first window invokes the callback through `Future.sync` **before** creating its own zero-duration deadline (`test/support/frame_driving_binding.dart:161-179`). The callback can synchronously schedule a zero-duration timer and then return an unfinished future. That timer runs before the driver's deadline, while the window is still open.

The new driver test correctly places its probe **after** `work()` returns. It proves the weaker guarantee that matters: the driver's deadline is scheduled synchronously before a subsequently registered probe can run. It does not prove the literal first-timer claim.

That distinction does not reopen the blocker. The next test's start timer is registered after teardown, so it comes after the already-open window's deadline. A6's stock-cleanup assumption supplies the remaining ordering.

There is a separate consequence for upgrades. The Risks section says the mechanism tests fail first if `test_api` changes when a test starts. The new test uses a fake `inRealZone` and schedules its own probe. Removing the runner's inter-test turn would not change that test's execution. Neither isolated lifetime test observes the runner starting another test with an outstanding stock window.

C11 carries the admission outcome but not the ordering dependency that makes it safe. A future runner upgrade could therefore invalidate D4 while all the new mechanism tests remain green.

**M2. D3 and C12 restrict late callback effects to already-failed tests without establishing that restriction.**

The revised design correctly distinguishes stopping the driver from cancelling the callback. It then says:

> That only happens in a test that already failed.

Neither D3 nor A2 establishes that every outstanding frame-driving callback necessarily makes its originating test fail before teardown.

For example, a caller can discard a frame-driving future or race it against another future and return when the other future wins. The admission mechanism records the outstanding call, but its lifetime teardown only marks the lifetime ended. It does not check for an abandoned callback or report one.

The existing callback pattern is consequential: `test/ui/command_palette_test.dart:528-531` performs successive tester operations across an asynchronous suspension. C12 correctly acknowledges that such operations can affect a subsequent test.

The unsupported qualification makes the accepted limitation appear confined to failure recovery. A caller could instead leave work behind without explicitly failing its test. The durable documentation should require callers to await frame-driving calls and should not promise that the runner detects every violation unless that behavior is established.

### Suggestions

**S1. Identify the two version pins separately.**

`mise.toml:2` pins Flutter 3.50.3. `pubspec.lock:719-726` records `test_api` 0.7.14. Naming both tracked locations in the Assumptions introduction would make the A6 upgrade dependency easier to audit.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

The revised design resolves the cross-test stock-window ordering objection without adding another synchronization mechanism. The remaining changes concern the precision and durability of that guarantee and the documented boundary of callback cancellation.

## Required Changes

1. **Correct A6 and carry its ordering dependency.** State that each window schedules its closing deadline synchronously before `work()` returns, so a zero-duration timer registered afterwards observes the window closed, subject to the stated stock-cleanup assumption. Preserve the runner's intervening-turn requirement. Add this dependency to C11 or a new carried invariant with exactly one documentation destination, such as `currentTestLifetime`. Amend the Risks section to distinguish the driver ordering covered by the mechanism test from the runner and stock-cleanup assumptions that require rechecking on upgrades.
2. **Remove or substantiate the already-failed-test qualification.** Update D3, C12, Flow & State Gaps and the corresponding `driveWithFrames` documentation to require callers to await frame-driving calls and acknowledge that abandoning a callback can leave tester operations running after its lifetime ends. Retain the qualification only if a checked assumption establishes that such abandonment necessarily fails the originating test.

CHANGES_APPLIED: yes

## Rebuttals

- **Round 3 C1 / required change 1: Closed.** A6 establishes the missing relationship between the stock window and the next test's entry. An outstanding window has already scheduled its closing deadline; teardown prevents the driver from opening another; the runner schedules the next body's turn after teardown; stock admission clears in the intervening microtasks. The admission identity test separately establishes that the expired driver cannot clear its successor's admission. The new timer-probe test establishes the driver-side ordering needed for this argument. M1 corrects the scope of that proof, not its conclusion.
- **Round 3 M1 / required change 2: Closed.** D6 and the revised synthetic guard cases cover nested generic arguments, spaced widget-test declarations, wrapped calls and helpers outside `test/support`. The deliberate alias exception remains explicit in C7.
- **Round 3 M2 / required change 3: Closed.** The five filesystem-reading cases are accounted for. `theme_source_test.dart:10-11` shows the actual read, and `quests/quest_tree_layout_test.dart:56` reaches the manifest and projection reads in `quest_tree_fixtures.dart:13-20`. The proposal and binding configuration now distinguish filesystem access from binding-sensitive HTTP and asset-channel behavior.
- **Round 3 M3 / required change 4: Closed.** Both lifetime wiring tests register an observer before creating the lifetime. The observer runs after the lifetime-ending teardown under A2. Neither scenario requires an earlier test, a shared nullable variable or a particular execution order.
- **Round 3 M4 / required change 5: Substantially closed.** D3 and C12 now explicitly distinguish driver termination from callback cancellation, with one documentation destination. M2 addresses the remaining unsupported restriction on when that limitation can arise.
- **Round 3 S1: Closed.** The ADR paragraph now references C1 through C12.
- **ADR-0024 remains compatible.** The design preserves the offline CI gates without raising timeouts, adding retries or introducing skips.
- **No delta-spec or test-map finding applies.** `skip_specs: true` is explicit, and no reviewed artifact assigns an automatable regression scenario to the user.