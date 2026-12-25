# Review

## Metadata

- **Round:** 1 (split review)
- **Prior round:** none for the split. The unsplit plan ended at round 2, approved with all four required changes confirmed applied.
- **Reviewer:** independent Claude Opus 5.6, fresh context, read-only (Read, Grep, Glob)
- **Reviewed:**
  - **Supplied text:** the original, paired and target proposal, design, tasks, test map and deltas; the four owner rule sets on scope, simplicity, libraries and plan size; the CI, test-input and design-fidelity rules; UI decisions §§1–8; the new roadmap text.
  - **Read in full in the checkout:** `docs/adr/0073-screenshot-only-scanning.md`, `lib/application/screenshot_scanner.dart`, `lib/application/scan_decision_feed.dart`, `openspec/specs/screenshot-scan-input/spec.md`.
  - **Read in part:** `openspec/architecture.md` (component rows, scan status, ADR index), `lib/application/app_services.dart`, `lib/application/screenshot_intake.dart`, `lib/data/scan_timing_log.dart`, `openspec/specs/scan-pipeline/spec.md`.
  - **Searched only:** `lib/data/screenshot_directory_watcher.dart`, `openspec/roadmap.md`, and requirement headings in the affected main specs.

**Limits:**
- I had no Git access, so I did not diff against `9a576e7` or `8ec0de6`. Preservation was judged by reading the supplied texts side by side.
- I did not open the frozen Q1/Q2 folder, the Mastermind mockup or any private input.
- Nothing was run. This review does not claim red proof, comparison results, app checks or pictures.
- Other ADRs were checked through their index rows, not their full text.

## Findings

### Critical (blocking)

None.

### Moderate

None.

### Suggestions

These are non-blocking notes, listed once. None needs a change before the build.

1. **Shifted ADR index lines.** The target's ADR section cites `openspec/architecture.md:235-245,265`. The staged index has moved those rows down by two: ADR-0010 is at line 237, ADR-0019 at 246 and ADR-0040 at 267. The `9a576e7` line-number convention names the evidence, decisions and inventory, not the ADR section. The rows are easy to find by ADR number.
2. **Future-dated file.** The sentence saying an erroneous future file can hold the lead until a later save or restart now sits only in the reader's D2, but it describes a switch effect. Nothing is lost: the target's "Newest saved screenshot controls publication" requirement decides it, and test D1 injects a future save. The target's Latency risk covers only the backwards clock step.
3. **Reader bounds table (paired plan).** The row for the index, evidence and ten summaries went only to the target. The offline owner already holds that state (`lib/application/screenshot_scanner.dart:220-221,243-248`). The code is bounded, so this only affects where the bound is documented.
4. **Publication order in the prepared reader.** The reader calls the report callback before it replaces its latest report (`lib/application/screenshot_scanner.dart:413-432`). The target already names this and assigns the fix to D2, which claims the pair before any notification. The builder should treat it as real switch work, not as finished in 2a.

### What would an experienced operator set up here?

The same thing: read the game's own screenshots from the watched folder, one at a time, with one lazily started reader. Merge the inert reader first, then replace the old input in one commit. A feature flag or a period with both inputs would be worse and is rejected. No simpler standard setup covers saved-time authority, the epoch checks and the cleanup holds. The split adds no new mechanism or dependency.

### What can we delete?

Nothing further in this part. The target no longer repeats the reader's pacing, startup, clock and strict-timing work, except where it wires them in. Its one remaining mechanism, the saved-time comparison with a synchronous feed, replaces the two ID marks and the listener at `lib/application/scan_decision_feed.dart:25-61`. Deleting the coordinator and the DLL is correctly left to parts 3 and 4.

### Has the split lost, added or changed anything?

No behavior, owner rule or gate was lost, and no new player-facing behavior was added.

| Item | Result |
|---|---|
| Capabilities | The original 19 are all assigned. The target has 17 and the reader has 4. `scan-pipeline` and `screenshot-scan-input` appear in both, with different requirements in each. |
| Shared capabilities | The reader takes the bounded timing log, shared image path, pending bytes and receipt requirements. The target keeps the rest. No requirement is modified twice, so archiving in order is safe. |
| Scenario rows | The reader's 17 rows and the target's remaining rows account for the original table. No red row moved to the reader or turned green in the move. |
| Test IDs | The reader has I1–I3, R1, A3, L1–L2 and the owned-only part of A2. The target has A1, the rest of A2, D1–D3, K1–K3 and U1–U8, and reruns the reader's tests as guards. |
| Constraints | C2, C4, C5 and C7 go to the reader. C1, C3, C6 and C8 go to the target. Target task 4.2 checks all eight. |
| Purposes | The original five are split one to the reader and four to the target, each with explicit text to set by hand at archive. |
| Removed requirements | Every requirement the target removes from the main specs I searched exists there under that exact name. |
| Decisions | D1 moves whole. D2 and D3 are divided between preparing and wiring. D4, its four adjudicated drawing differences and the binding design reference stay in the target. |
| Release notes, upgrade, rollback, owner play checks | Kept in the target. |

These intended changes are consistent with the brief:
- Both parts use one frozen baseline with the authorized `c5010941` catalog. Each repeats Q1 and Q2 case by case on its own final code.
- The size forecast is recounted. The target's 700,000 bytes gives 204,500 review tokens, and its stop at 859,250 bytes is the earlier of the two limits. Its five tasks, two groups and 17 changed capabilities match the plan.
- ADR 0073 is recorded in stages. The target applies it without editing it and updates the index.

### Does each part merge alone with one working input?

**Part 2a: yes.**
- `AppServices` still builds only `ScanCoordinator` and the existing feed (`lib/application/app_services.dart:223-243`).
- No application code constructs `ScreenshotScanner`. Pacing is attached only inside its `start()` (`lib/application/screenshot_scanner.dart:275-287`), so screenshots start no scan.
- The timing log still carries dropped counts on non-v4 lines (`lib/data/scan_timing_log.dart:172-175`), so live v3 logging is preserved.
- The main spec still requires the v3 line and its dropped count until the target removes that requirement (`openspec/specs/scan-pipeline/spec.md:199-200`).

**Part 2b: yes, once 2a is archived and merged.**
- The entry check requires the merged reader, its archive and synced specs, and a clean difference with no reader code, tests, ADR, index or roadmap changes.
- Group 3 then lands as one commit that removes every route to the old input as the subscription goes in. A dual-input checkpoint is forbidden.
- Audit A2 checks reachability from every launch route, and A1 covers startup with old settings saved on.
- The local roadmap and main specs do not show the reader yet. That is the declared pre-merge state, not a defect.

### Other areas checked

- **Ownership:** the scanner owns evidence, the feed alone advances the session record, and the settings writer owns preferences. There are no competing writers.
- **Failure visibility:** the target maps each inherited reader failure to a player-visible place and adds the context-change and history failures.
- **Backpressure and stale work:** both are inherited from the reader. The target attaches before the first binding, stops admission before the first await on close, and never replays old reports.
- **ADR compatibility:** the partial replacement of ADR-0017 and ADR-0018 matches the source. The epoch, mode and catalog checks are kept, and only the listener and ID marks go.

## Verdict

The split preserves the approved plan, assigns each piece of work clearly, and keeps exactly one Scanner input on main after each merge. No scope failure of type (a), (b) or (c) was found.

VERDICT: APPROVE

## Required Changes

None.

CHANGES_APPLIED: n/a

## Rebuttals

None. There are no Critical or Moderate findings to answer.