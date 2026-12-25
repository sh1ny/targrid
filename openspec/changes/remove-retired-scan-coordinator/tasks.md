# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| scan-pipeline / Timing log is bounded and never blocks scanning | Rotation | test/data/scan_timing_log_test.dart | rotation on disk keeps the old file as scan-timings.1.jsonl | green |
| scan-pipeline / Timing log is bounded and never blocks scanning | Disk stalled | test/data/scan_timing_log_test.dart | v4 overflow never decorates the next line | green |
| scan-pipeline / Timing log is bounded and never blocks scanning | Log folder not writable | test/data/scan_timing_log_test.dart | a logs path that is a file is unavailable, not thrown | green |
| scan-triggers / Hook callback never does capture, recognition or UI work | Event passed on | windows/capture/selftest.cpp | hook_proc_always_calls_next_hook | green |
| scan-triggers / Hook callback never does capture, recognition or UI work | Dart isolate is busy | windows/capture/selftest.cpp | append_returns_without_drain_and_keeps_order | green |
| scan-triggers / Hook callback never does capture, recognition or UI work | Blackgrid's own window is foreground with a blocked UI thread | windows/capture/selftest.cpp | filter_skips_own_process_without_title_read | green |
| scan-triggers / Trigger queue is bounded | Queue overflow | windows/capture/selftest.cpp | ring_drops_oldest_and_reports_count | green |
| scan-triggers / Trigger queue is bounded | Coalesced signal | windows/capture/selftest.cpp | signal_coalesces_until_drain | green |
| scan-triggers / Trigger queue is bounded | Release during a drain | windows/capture/selftest.cpp | append_after_drain_resignals | green |
| scan-triggers / Hook lifecycle is explicit | Start then stop | windows/capture/selftest.cpp | install_failure_reports_error_and_ends_thread | green |
| scan-triggers / Hook lifecycle is explicit | Stop with a hotkey registered | windows/capture/selftest.cpp | hotkey_unregistered_at_stop | green |
| scan-triggers / Hook lifecycle is explicit | Second start | windows/capture/selftest.cpp | install_failure_reports_error_and_ends_thread | green |
| scan-triggers / Hook lifecycle is explicit | Installation refused by the OS | windows/capture/selftest.cpp | install_failure_reports_error_and_ends_thread | green |
| scan-triggers / Hook lifecycle is explicit | Hook thread does not end in time | windows/capture/hook.cpp | unchanged native guard, see N below | n/a, native timeout cannot be induced safely here |
| scan-triggers / Hook lifecycle is explicit | Normal startup | test/data/capture/capture_source_audit_test.dart | every app route excludes trigger and capture activation | green |
| scan-triggers / Hotkey triggers share the bounded queue | Mixed sources in order | windows/capture/unittest.cpp | ring_mixed_sources_drain_in_append_order | green |
| scan-triggers / Hotkey triggers share the bounded queue | Dart isolate is busy | windows/capture/unittest.cpp | hotkey_press_appends_and_signals_without_waiting | green |
| scan-triggers / Hotkey triggers share the bounded queue | Overflow across sources | windows/capture/unittest.cpp | ring_overflow_across_sources_keeps_newest_16_and_counts_4 | green |
| scan-triggers / Hotkey registration is explicit and reports conflicts | Register a free key | windows/capture/unittest.cpp | swap_register_a_free_key | green |
| scan-triggers / Hotkey registration is explicit and reports conflicts | Key held by another application | windows/capture/unittest.cpp | swap_key_held_elsewhere_returns_unavailable_with_the_os_code | green |
| scan-triggers / Hotkey registration is explicit and reports conflicts | Request while stopped | windows/capture/unittest.cpp | api_hotkey_set_while_stopped_returns_not_started | green |
| scan-triggers / Hotkey registration is explicit and reports conflicts | Unsupported key | windows/capture/unittest.cpp | api_unsupported_key_returns_invalid_argument | green |
| scan-triggers / Hotkey registration is explicit and reports conflicts | Turned off | windows/capture/unittest.cpp | swap_off_unregisters | green |
| scan-triggers / Rebinding keeps the previous key on failure | Rebind to a free key | windows/capture/unittest.cpp | swap_rebind_registers_new_before_releasing_old | green |
| scan-triggers / Rebinding keeps the previous key on failure | Rebind to a held key | windows/capture/unittest.cpp | swap_refused_rebind_keeps_the_old_key | green |
| scan-triggers / Rebinding keeps the previous key on failure | Same key again | windows/capture/unittest.cpp | swap_same_key_is_a_no_op | green |
| scan-triggers / Rebinding keeps the previous key on failure | Input thread does not answer | windows/capture/unittest.cpp | request_timeout_reserves_the_slot_until_answered | green |
| scan-triggers / Rebinding keeps the previous key on failure | Late answer after a timeout | windows/capture/unittest.cpp | request_abandoned_swap_releases_only_the_new_key | green |

Green means existing coverage of unchanged behavior, not a local execution claim. Native rows describe only the remaining ABI, not app use. For the write failure also run test/ui/scan_diagnostics_test.dart, "one timing set for newest save and ten completion summaries", for publication and recovery. No new runtime behavior. The stronger offline absence check in 2.1 starts red.

N. For every native row require `git diff --exit-code 21c1c58 -- windows/capture` and retain the named cases. The native stop timeout has no safe injected case. Its guard, late release and second-start refusal must remain byte-identical at windows/capture/hook.cpp:459-463,516-522,573-596. Do not equate the deleted Dart timeout fake with proof that the OS timed out. For ordered re-signalling use the retained exclusive sections at 40-75 with the named drain checks. For the busy receiver keep the non-waiting check and ordered append checks at windows/capture/unittest.cpp:316-388. No local self-test, hook, screen capture or forced OS timeout. Run the existing fake-only `mise run capture:unittest` and rely on hosted CI for its existing guarded qualification. Report unexecuted native checks as such.

## Builder boundaries

Start cold after owner approval on feat/remove-retired-scan-coordinator. Read AGENTS.md, openspec/specwright.yaml, the plan including test-map.md, review.md and ADR 0073. Use Gemini Neon for the build. Follow the project apply and group commit rules. Load the project's Dart testing, pattern, documentation and analysis skills, plus the Flutter widget test skill for UI tests. Run focused files with the pinned mise toolchain, format edited Dart only. No UI, copy or behavior decisions. Ask before changing scope, splitting or waiving a gate.

Read review-scope, simplest-first, libraries-first, plan-size, windows-ci-tests and test-inputs under F:/Dev/Orca/Workspace/Mastermind/rules. Respect the design's size gate throughout, including the archive and sync projection. At 510,000 bytes stop and ask. Use small synthetic fixtures, event barriers, a single injected clock, no sleeps or retries. Never read prose from a test.

Before heavy work run `pwsh -NoProfile -File F:/Dev/Orca/Workspace/Mastermind/tools/gaming-check.ps1`. Wait on exit 1. One heavy suite at a time. No visible windows or app launch. Never touch the game, its processes or the owner's real Screenshots folder. Never set BLACKGRID_NO_GAMES_RUNNING locally. No private images, text from them, nicknames or individual case data in Git, prompts, review or GitHub. No Hindsight.

## 1. Move surviving proofs before deletion

- [x] 1.1 Recheck the file census in test-map.md against the checkout and the read-only Q1 and Q2 hash inventories. Stop on drift or missing proof. Make M1 and M2 use the image owner directly. Check analysis of both callers and run screenshot_report_test. Defer the private runs to 3.2.
- [x] 1.2 Move P and carry K and E at the shared boundary. Keep workers and memory alive through shutdown. Run screenshot_scanner_test, screenshot_report_test and scan_decision_feed_test. Prove the same captured provenance, failed-build reuse, accepted evidence, pixel order and invalid descriptor outcomes without the trigger adapter.
- [x] 1.3 Move trigger:239,247 into the offline native data test per the census. Run that file. Check both source tags and byte offsets without opening a DLL. The old file must no longer declare those tests.

## 2. Remove the Dart path in one compiling group

- [x] 2.1 First strengthen the M7 audit in place. Run that case and confirm failure because the two retired files still exist. Keep all positive and negative reachability checks. No documentation inputs.
- [x] 2.2 Delete the nine old paths and apply M3 through M5, including all forced callers, exhaustiveness fixes and comments. Run both audits, scan_input_test, app_services_scan_test, settings_test, labels_test, scan_image_test, scan_evidence_panel_test and the retained scanner and service tests in the map. Confirm 2.1 passes and no importer or executable reference remains in lib, tool or kept tests. Check N without touching real input.
- [x] 2.3 Apply M6. Keep bounded FIFO, rotation, failure recovery and close. Run all three timing rows, scan_diagnostics_test, screenshot_report_test, and both test/qualification/scan_latency_*_test.dart files. Require v1 skip count, v2 proxies, v3 counts and verdicts including recording exclusions, and separate strict v4. Do not change the report or write older formats.
- [x] 2.4 Correct openspec/architecture.md:93,98,108,198,199,236,295. Remove the coordinator row and stale part 3 claims. At 199, say that a new line is dropped and counted in memory and that no written line carries the count. Keep the close and write-error text. Keep the capture worker, CaptureService and inert DLL through part 4. Correct STRATEGY.md:45 to screenshot save to answer, 300 ms p95 target, not a measurement. Check against ADR 0073, PRODUCT.md:28 and README.md:67-73,267. Leave historical strategy, archived plans, changelog, accepted ADRs and current preference guidance intact. Manually set only openspec/specs/scan-triggers/spec.md Purpose to "Describe the dormant native input interface. It can queue events for an explicit native caller, but Targrid does not start it or consume its events." Archive does not set it. Confirm the pipeline Purpose already covers saved screenshots. Validate both deltas and check the release notes.

## 3. Verify the final code

- [ ] 3.1 Confirm all dispositions and scenario checks. Run `mise run analyze` and the complete offline `mise run test`, in sequence. Check the final diff size including projected archive and sync, verify no changes to part 4 or unrelated files and record results. No local live qualification.
- [ ] 3.2 Run both private comparisons once each on the final code per test-map.md against the fixed before files in F:/Temp/targrid-m15-p2-frozen/. Report sanitized aggregate equality, counts and zero failures. A miss or changed refusal blocks delivery. If code changes after qualification, re-establish affected proof on the final revision. Close handles and remove only your scratch.

## Workflow follow-up

- After group commits run Specwright pre-ship on the full branch with the Claude route only. Set ANTHROPIC_MODEL=claude-opus-5-6 for that process only. Require actual_model claude-opus-5-6 on the receipt. No Gemini, agy, omp or fallback. At most three rounds including the initial review. Subsequent rounds check fixes and their effects only. Escalate a failed route, new machinery or remaining blockers to the owner, never waive them yourself.
- After a pass, open the PR, follow CI and handle every review thread under the project's PR rules. Fence gh as KintsugiBot, sh1ny only for the authorized review request. Use the required commit identity and final trailer. Do not merge. On the branch verify and archive with spec sync, check the exact manual Purpose from 2.4 survived and that all other requirements outside the deltas are intact. Push the archive and confirm CI and threads on the final head. Hand the ready PR to the owner. Only the owner merges, regardless of merge: agent. No release through part 4. Live checks remain unverified here.
