# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| screenshot-intake → Wait before reading another picture | Burst during a slow answer | test/application/scan_input_test.dart | watcher waits before the next payload and protects the batch | green |
| screenshot-intake → Wait before reading another picture | Invalidation during a wait | test/application/scan_input_test.dart | folder replacement or removal releases unread names | green |
| screenshot-intake → Wait before reading another picture | File disappears while waiting | test/application/scan_input_test.dart | folder replacement or removal releases unread names | green |
| screenshot-scan-input → Shared owned image path | Matching sources | test/application/scan_input_test.dart | held input and fixture submit only owned pixels | green |
| screenshot-scan-input → Shared owned image path | Invalid image | test/application/scan_input_test.dart | held input and fixture submit only owned pixels | green |
| screenshot-scan-input → Pending encoded byte measurement | A burst waits for the reader | test/application/scan_input_test.dart | pending bytes exclude the active head | green |
| screenshot-scan-input → Pending encoded byte measurement | A folder change discards pending work | test/application/scan_input_test.dart | rebind drops only waiting bytes | green |
| screenshot-scan-input → Receipt precedes queueing | Reader falls behind | test/application/scan_input_test.dart | queued receipts survive mode and session changes | green |
| screenshot-scan-input → Receipt precedes queueing | Late older file | test/application/scan_input_test.dart | delivery order does not rewrite save or receipt | green |
| screenshot-scan-input → Receipt precedes queueing | Folder changes mid-read | test/application/screenshot_report_test.dart | abandoned work never publishes a timing | green |
| scan-pipeline → Timing log is bounded and never blocks scanning | Rotation | test/data/scan_timing_log_test.dart | rotates before passing maxBytes | green |
| scan-pipeline → Timing log is bounded and never blocks scanning | Disk stalled | test/data/scan_timing_log_test.dart | v4 overflow never decorates the next line | green |
| scan-pipeline → Timing log is bounded and never blocks scanning | Log folder not writable | test/data/scan_timing_log_test.dart | open failure sets unavailable and later appends retry | green |
| scan-latency-report → Screenshot timing lines | Normal line | test/application/screenshot_report_test.dart | emitted v4 round trips without private fields | green |
| scan-latency-report → Screenshot timing lines | No usable origin or decision | test/qualification/scan_latency_report_test.dart | future and unapplied count without samples | green |
| scan-latency-report → Screenshot timing lines | Inconsistent timing | test/qualification/scan_latency_report_test.dart | impossible stages never become fast answers | green |
| scan-latency-report → Screenshot timing lines | Extra data | test/qualification/scan_latency_report_test.dart | v4 rejects every undeclared field even null | green |

## Apply boundaries

Read design.md, the named deltas and test-map.md together. Group commits only, no subagents. ID codes below refer to test-map.md. Before and after each group reforecast the entire archived patch including deletions, remaining work, review fixes and synced specs. Apply the design Size gate. Never bridge the inputs with a flag. Keep mouse and scan key as the only working input. No production screenshot subscription.

Use the project Dart skills and pinned mise toolchain, format edited Dart files and use the smallest tests for each step. For each changed row demonstrate the specified failure before implementation, then run its mapped test and flip only proven rows green. Keep all inherited assertions with equivalent inputs and re-run every green row in the owning group. Follow the offline, privacy, gaming, testing and temporary-file rules in test-map.md. No live-game test, application launch, visible UI, capture, game access or CI bypass. Never commit private output.

## 1. Check the original evidence and differences

- [x] 1.1 Verify A1 and the unchanged-main runs in test-map.md against the local handoff and every frozen hash before editing. Check both case inventories and the 3a and part 1 guards. Confirm ADR 0073 and the architecture index carry C4 and C7 without claiming the app has switched. Stop on missing evidence. (Verified all 8 frozen SHA-256 hashes; Q1 34/34 IDs + PvP c5010941; Q2 50/50 IDs + seasonal 84555bf4; 141/141 guard tests passed; ADR 0073 and architecture.md carry C4/C7 and keep Live scan + v3 active.)

- [x] 1.2 Decide and record a reason for accepting or correcting each reported difference: authorized frozen PvP c5010941 instead of 33aee4aa, verified headless 0.13.0+639 payload instead of the shared bundle that failed release-notes, ScanRejected.evidence and displayEvidence with null outcome instead of a new OutcomeRejectReason, and ScreenshotVisionPort extending the image contract without importing the coordinator. Check the first two against the frozen hashes and the others against R1, A3 and ticket ownership. Stop for owner input on scope or contract changes. (Accepted all four: c5010941 and 0.13.0+639 match frozen hashes and test-map.md; ScanRejected.evidence/displayEvidence keeps outcome null for pipeline rejections while preserving R1 single-entry evidence; ScreenshotVisionPort in scan_result.dart decouples ScreenshotScanner from scan_coordinator.dart while preserving ScanVisionPort ticket ownership.)

## 2. Establish red evidence and verify the carried reader

- [ ] 2.1 Demonstrate behavioral red for I2, R1 and A3. The handoff has only green for these. Use the pre-change behavior in an isolated scratch copy, adapting only the test boundary where the API differs. For a new owner with no old equivalent, temporarily remove the relevant behavior in scratch and show the mapped assertion fails. Record test, revision or exact reversal, expected and actual result. A compile error or missing symbol is not red. Check I1, I3, L1, L2 and owned-only A2 red evidence against the report and old sources. Reproduce any missing proof.

- [ ] 2.2 Verify every oracle in the reader test map, not just the named green groups. Check I2 close and cleanup, R1 failed index and snapshot replacement, A3 healthy burst, worker loss, startup and late-close paths in particular. Fill any test gap or fix a mismatch test-first within the approved contract. Verify all mapped tests and the matching, shutdown and decode guards used by the switch. Check C2 and C5 at their delta destinations.

- [ ] 2.3 Re-run the 3a and part 1 guards, existing startup, Map, worker, recognition, ticket and legacy overflow tests. Prove only the old path can start in the app, v3 still carries drops and there is no visible change. Confirm the full archived forecast again.

## 3. Qualify the final reader

- [ ] 3.1 Run mise run analyze, the full offline development suite (mise run test), the targeted qualification and CLI checks in test-map.md, release-note check and ordinary and strict OpenSpec validation. Record actual exits and counts. Keep qualification offline, no CI bypass.

- [ ] 3.2 Run Q1 and Q2 once on the final code for this PR, before merge. Join by neutral case ID. Compare every accepted item ID or exact refusal with the frozen before result and independent expectation, not totals alone. Stop for a lost correct result, wrong name, failed reader, job or matcher, missing evidence, missing or duplicate case, unexplained refusal change or skip. Never relabel. Share only aggregate counts, pass/fail and sanitized reasons. If code changes after qualification, repeat affected gates on the final revision. Preserve the frozen inputs for both PRs. Record the counts here.

## Workflow follow-up

- Run the independent pre-ship review, then open the PR, check CI and handle review feedback. Recheck the size gate and qualification after fixes. Archive on the branch only after the PR gates clear. No release through part 4. Keep the frozen files intact for part 2b.

- Archive syncs four deltas but does not update Purpose. In the archive commit set the following Purpose text by hand and verify it against the synced specs. Check every changed and retired requirement. Do not edit other Purposes.
- `openspec/specs/scan-latency-report/spec.md`: Report screenshot save-to-answer latency separately from the historical trigger figures.

## Carried work from 8ec0de6

These are the original groups, not a second implementation checklist. Their test-first instructions describe the required evidence, not proof of red. Use tasks 1.1–2.3 above to settle it. References to groups 3 and 4 mean the switch. C1 and C8 apply only there.

- Original 1.1 Verify A1 before any implementation: confirm main revision, gaming clearance, verified local bundle, both scratch corpus copies, labels, dimensions, catalog revisions and before collectors per Q1/Q2. Check the per-ID inventories are complete. If not, stop as unverified. No activation or weakening a gate. (Verified main 9a576e7; gaming-check exit 0; shared Release bundle failed release-notes, so built verified headless Release bundle 0.13.0+639 in worktree, vision DLL SHA-256 d9d34bde35f6902e07bde51bbfd7c48af4231a70b995e1fddbb7366516d2b9b5, manifest SHA-256 e63fcfa2ba34c56244e75b05937e594945b128bd773df75f56e40372f8d5c40a; Q2 50 cases, 35 items/15 rejects, 0 dim mismatches, seasonal catalog 84555bf4; Q1 34 cases, 23 singles/4 pairs/7 negatives, 0 dim mismatches, cached PvP catalog 33aee4aa was replaced on 2026-12-23 by c5010941; coordinator authorized freezing c5010941 once read-only, SHA-256 a94b8a0070765c4fdb56098d1825e7ec75824961f9627a72f37339b9437eadf5.)
- Original 1.2 Run Q1 and Q2 on unchanged main, freeze both identity/refusal files and the independent expectations, and verify every case and both count sets. Run the existing 3a and part 1 guards named in test-map.md, including the pending-byte, cleanup, rebind, receipt, report, clock and latency guards. Record only counts and guard results in this task, never private files. Stop on any discrepancy. Then write ADR 0073 and update the architecture index and affected sections per design, carrying C1, C4, C7 and C8. Check the supersedes/amends list and clearly distinguish the still-active input through group 2 from the target state. (Q1 before: 23/23 singles matched, 21/23 accepted including 312/320, 2/2 ties 317/338, 4/4 multipleWindows, 7/7 noMarker, 0 false finds, 34/34 provisional identity match, 0 failed. Q2 before: 32/35 items correct including 0007, 0012/0013 ambiguous, 0051 refused, 15/15 negatives refused, 0 wrong IDs, 0 failed; unmodified Q1/Q2 tests passed; before files frozen read-only outside Git. 3a/part 1 guards: 134/134 passed. ADR-0073 written and architecture index updated.)
- Original 1.3 Start with the omitted clock case of I3 and L1/L2 red. Require D2’s run context for every adapter and fixture frame, remove the independent stage reader, migrate all callers, preserve epoch and timing semantics, enforce strict v4 reads and stop overflow metadata entering v4. Keep historical reads and live v3 behavior. Verify I3 clock coverage, L1/L2, the screenshot report, image/qualification helper, writer, latency reader and CLI rows, including C5 in the timing delta. Document the required clock at the interface.
- Original 2.1 Demonstrate I1/I2 red at actual watcher admission, then implement D1 with the existing read gate, capacity wait, suffix invalidation and hold release. Keep automatic pacing attachable before binding, with no Scanner wired into production yet. Prove C2 in the intake delta and pass the 10/100 bursts, missing file, close, rebind, cleanup, equal bytes, explicit read and Map scan-end cases. Preserve the separate offline pending-byte and receipt tests. Document the producer/consumer wait direction.
- Original 2.2 Start with R1, A3 and the owned-only registry case red. Build D3’s offline owner, move only the image binding and shared conversions, separate ticket registration, preserve specific failures and catalog evidence and resolve the catalog at matching entry. Inject the registry explicitly on the still-active prior path. Keep the audits narrow as the owner moves. Verify the remaining I3 cases, R1, A3, ticket ownership, templates, job, index, retirement-independent recognition and current-input startup tests. No production subscription or visible change.
