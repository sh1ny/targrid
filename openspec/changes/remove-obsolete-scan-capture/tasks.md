# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| scan-triggers / No global scan input | Screenshot input only | test/data/capture/capture_source_audit_test.dart | every app route excludes trigger and capture activation | green |
| scan-triggers / No global scan input | A hook returns | test/data/capture/capture_source_audit_test.dart | unused hook or hotkey fails the source audit | green |
| inspection-capture / No window acquisition | Saved images only | test/data/capture/capture_source_audit_test.dart | no capture code or build targets remain | green |
| inspection-capture / No window acquisition | Acquisition returns outside the application entry graph | test/data/capture/capture_source_audit_test.dart | unreachable pixel copy and DLL lookup fail the audit | green |
| vision-worker / Requests take an owned image snapshot | Caller changes its pixels | test/data/vision/vision_service_test.dart | pending image retains submitted pixels | green |
| vision-worker / Requests take an owned image snapshot | Malformed owned image | test/data/vision/vision_service_test.dart | malformed owned image leaves the pending job intact | green |
| vision-worker / Worker loss ends admission | Worker dies during a request | test/data/vision/vision_service_test.dart | worker exit makes active pending and later requests unavailable | green |
| vision-worker / Worker loss ends admission | Normal completion | test/data/vision/vision_service_test.dart | owned images complete without capture | green |
| vision-worker / Answers carry monotonic stage timestamps | Timestamps of a completed request | test/data/vision/vision_service_test.dart | completed answer reports ordered submit, start and end timestamps | green |
| vision-worker / Answers carry monotonic stage timestamps | Request answered without running | test/data/vision/vision_service_test.dart | superseded answer reports submission only | green |
| vision-worker / Answers carry monotonic stage timestamps | Owned images without capture installed | test/data/vision/vision_service_test.dart | owned images complete without capture | green |
| vision-worker / Answers carry monotonic stage timestamps | Vision fails on an owned image | test/data/vision/vision_service_test.dart | failed owned jobs retain clock stamps | green |
| release-bundle-integrity / Release inventory excludes capture files | Complete bundle passes inventory | test/tool/vision/check_bundle_test.dart | inventory passes on synthetic complete bundle | green |
| release-bundle-integrity / Release inventory excludes capture files | Unexpected DLL | test/tool/vision/check_bundle_test.dart | inventory fails naming unexpected dll | green |
| release-bundle-integrity / Release inventory excludes capture files | Previous executable left in the bundle | test/tool/vision/check_bundle_test.dart | inventory fails naming the stale Blackgrid executable | green |
| release-bundle-integrity / Release inventory excludes capture files | Missing expected file | test/tool/vision/check_bundle_test.dart | inventory fails naming missing model | green |
| release-bundle-integrity / Release inventory excludes capture files | Either obsolete file remains | test/tool/vision/check_bundle_test.dart | inventory rejects either retired capture file anywhere | green |
| release-bundle-integrity / Release inventory excludes capture files | Marker template missing | test/tool/vision/check_bundle_test.dart | inventory fails naming missing marker template or metadata | green |
| release-bundle-integrity / Runtime bindings and third-party pins remain mandatory | Bindings and pins agree | test/tool/vision/check_bundle_test.dart | hash step passes when manifest, sidecar and lock agree | green |
| release-bundle-integrity / Runtime bindings and third-party pins remain mandatory | Binding disagrees with file | test/tool/vision/check_bundle_test.dart | hash step fails naming file and both hashes | green |
| release-bundle-integrity / Runtime bindings and third-party pins remain mandatory | Third-party file differs from pin | test/tool/vision/check_bundle_test.dart | pin step fails when bound file diverges from lock | green |
| continuous-integration / Only hosted qualification may set the no-games confirmation | Shared hosted qualification | test/tool/ci/workflow_test.dart | the qualification step of the gates workflow alone sets the no-games confirmation and the bundle inputs | green |
| continuous-integration / Only hosted qualification may set the no-games confirmation | Another step or file sets the confirmation | test/tool/ci/workflow_test.dart | no other tracked file, including ci.yml and release.yml, sets the no-games confirmation | green |
| continuous-integration / Qualification skips are audited against a committed allowlist | Only allowlisted tests skip | test/tool/ci/qualification_audit_test.dart | allowlisted private-input skips pass and are listed | green |
| continuous-integration / Qualification skips are audited against a committed allowlist | A host-platform skip is covered on CI | test/tool/ci/qualification_audit_test.dart | passes when the covering test ran and succeeded | green |
| continuous-integration / Qualification skips are audited against a committed allowlist | An unlisted skip | test/tool/ci/qualification_audit_test.dart | an unlisted skip fails naming the file and reason | green |
| continuous-integration / Qualification skips are audited against a committed allowlist | The report is missing or unreadable | test/tool/ci/qualification_audit_test.dart | a missing report fails the audit | green |
| continuous-integration / Qualification skips are audited against a committed allowlist | A test fails | test/tool/ci/qualification_runner_test.dart | a failing flutter test exits non-zero even when the audit passes | green |

Green means existing coverage to rerun, not a local execution claim. Red means a new check or one to migrate. Show red for new exclusions with synthetic inputs or the static old target list, never a real hook. For unchanged behavior preserve proof across the cut rather than force a failure. Flip each row after verification. The companion test-map.md is part of every group. If an extra caller or sole live proof turns up, stop before cutting it.

## 1. Remove replay and keep full screenshot comparisons

- [x] 1.1 Recheck L, R and B against tracked imports, symbols, tests, CI and package inputs. Confirm the frozen collector can use the retained full-image helpers. Read only the hash inventory at this step. Do not run native capture, launch an app or view private content.
- [x] 1.2 Apply R to the two qualification runners and their support. Remove targeted_region_replay and the obsolete first corpus case, not Q1 or Q2. Port dimension, baseline and ranking assertions before dropping old helpers. Run inspection_corpus_support_test and scan_image_test. Keep path safety, malformed input, missing catalog and strict per-ID checks.
- [x] 1.3 Apply R to recognition_matcher, scan_input and their tests. Remove the unused adapter and correct both live-path comments. Run recognition_matcher_test, scan_input_test and title_matching_test, including real isolates, recovered and ambiguous titles, error scores and wrong mode. Confirm no call to the old adapter remains.
- [x] 1.4 Remove the two obsolete private skips and related synthetic entries per C. Prove matching on both file and exact reason, including rejected old reasons and missing prerequisites. Run qualification_audit_test and qualification_runner_test.

## 2. Keep only the owned vision path

- [x] 2.1 Apply D4 to the inspection rig. Use the existing QPC fake plus manual deadline, not a larger value. Check the no-peak case and the complete inspection_job_test after conversion. Mention Windows CI rule 3 in the commit or PR. If an app change is needed for the timer, stop and ask instead.
- [x] 2.2 Move live cases in V to owned inputs before deleting transport. Use an explicit signal for the held first request, prove pending copy isolation, preserve failure and teardown assertions including worker-only clock failure. Move the collection helper, not the registry. Keep both dropped-service proofs, during warm start and while a job runs. Retain the five inspection job cases, independent FIR geometry and real clock proof. Remove the capture-only worker qualification case.
- [x] 2.3 Remove the ticket API, service fields, worker alternative and job view from V together. Keep only required owned wire data. Preserve admission, generation, overrun and close handling. Remove shared_frame_registry.dart. Check no registry import or submitFrame caller survives outside the pending cut.
- [x] 2.4 Run vision_service_test, inspection_job_test, screenshot_scanner_test, screenshot_report_test, scan_decision_feed_test and vision_worker_audit_test. Verify invalid input, supersession, worker loss, timeouts, drain, FIR, result copies and QPC order. Check that the retained real worker and FIR qualification tests compile. Never run private pictures as a substitute for these synthetic tests.

## 3. Delete capture and exclude it from the build

- [x] 3.1 Strengthen A and B first. Exercise synthetic clean and contaminated trees and bundles including nested mixed-case files, the lone sidecar, both files together, lookup strings and a dormant source. Confirm the new exclusions catch the old inputs without running them. Keep existing process safety and graph positives.
- [x] 3.2 Complete C, keeping the hosted-only restriction. Delete guard imports and exemptions, then all T files and L. Keep the two source audits. Run no_games_scan_test, workflow_test, qualification_audit_test, qualification_runner_test and release_workflow_test. Confirm the self-check still refuses unsafe launches and a skip cannot turn that refusal into a pass.
- [x] 3.3 Remove all ten windows/capture files and B's targets, exports, tasks and install entries. Drop both inventory rows and the obsolete hash fixture. Keep all other binding checks. Run capture_source_audit_test, vision_worker_audit_test and check_bundle_test. Confirm there is no executable capture code or loader, not merely an unreachable path.
- [x] 3.4 Repeat the final A tracked-file and dependency audit. Build a fresh Windows Release with the pinned tools and verified inputs, no app launch. Run mise run bundle:check -- build/windows/x64/runner/Release and the offline m2_bundle_integrity_test and m2_vision_worker_test against it. Check the target inputs, both package inputs and PE report. Inspect ZIP entries and Setup source selection from that checked bundle. Neither obsolete basename may occur. Keep installer_script_test and package tests green. Do not publish or install locally.

## 4. Correct the current contracts

- [ ] 4.1 Update openspec/architecture.md:92-94,97,107,167,197,212,232-233,294. Remove the two dormant rows, capture ABI and remnants, stale directory and future packaging claims. Describe owned requests, direct QPC and the final audit. At line 97 name matchScreenshotRecognitionOffUi instead of the deleted adapter. Keep historical supersession links. In the repository's Dart test guidance replace only the deleted holdable_capture_platform example path with test/data/vision/support/holdable_vision_native.dart. No safety policy or ADR changes.
- [ ] 4.2 Update README.md:82,98-100,212,223,555,580-583,587 and the M2 instructions in R. Explain both unused files and uninstall then reinstall or a fresh ZIP folder, preserving settings and progress. Remove deleted commands, stale local confirmation advice and replay skip. At line 82 say that the offline test checks Targrid's own sources, not capture code. Keep hosted-only limits. Review the release note and run mise run release-notes -- --check openspec/changes/remove-obsolete-scan-capture/proposal.md. Check links manually, not from a test.
- [ ] 4.3 Set each Purpose below by hand in openspec/specs before archive. Do not let sync leave a dormant contract. Only the first two get requirement deltas. Validate the change and compare the synced outcomes in a disposable copy. No changes to timing semantics, fixture kinds, pure title rules or historical records.

  - scan-triggers/spec.md: Keep global hooks and hotkeys out of item scanning. Only saved screenshot arrivals initiate automatic scans.
  - inspection-capture/spec.md: Keep window acquisition and the native capture interface out of the product. Scanner reads owned screenshot images.
  - inspection-recognition/spec.md: Find and read inspections in owned screenshots. Exercise both full and cropped images as offline recognition fixtures.

## 5. Prove the final behavior

- [ ] 5.1 Check every map disposition and row. Run mise run analyze then the full offline mise run test. Run scan_latency_report_test and scan_latency_cli_test explicitly, including mixed files: v1 counted unsupported, v2 proxies, v3 verdicts and recording exclusions, v4 screenshot results. No v1 samples. Check diff size including projected sync and archive.
- [ ] 5.2 On final code run Q1 and Q2 below once each. Compare every case to the frozen before-files, not just totals. Report sanitized counts and equality only. Any missing proof or changed outcome blocks delivery.
- [ ] 5.3 Record the final source and clean bundle audit results for the PR. Confirm no old DLL, sidecar, loader, target or hooks remain. Check private and offline results refer to the final code. If code changes, stop and re-establish affected proof, never retry a flaky check for green.

## Builder and gates

Gemini Neon starts cold. Read AGENTS.md, the Dart skills it names, proposal, design, review and both maps. Run pwsh -NoProfile -File F:/Dev/Orca/Workspace/Mastermind/tools/gaming-check.ps1 before heavy local work. Wait on exit 1. One heavy suite at a time. Never launch or inspect the game, start any capture target or open a visible app. Never direct any operation at the owner's real screenshot folder. Never set BLACKGRID_NO_GAMES_RUNNING locally. Hosted qualification and compiled installer checks belong to CI. Do not run the whole qualification tier locally. Keep live checks unverified for the owner at milestone close.

Use openspec/changes/archive/2026-12-24-prepare-screenshot-scan-reader/test-map.md:13-17 and openspec/changes/archive/2026-12-26-remove-retired-scan-coordinator/test-map.md:186-191. Verify hashes, collector, catalog revisions, inputs, dimensions, labels and the frozen vision payload against F:/Temp/targrid-m15-p2-frozen/group1-2-report.md. Keep the frozen folder read-only. Work from disposable local copies only. Use the same verified vision files without loading any old capture DLL. If a throwaway collector references a removed adapter, change only its wiring to the retained image path. Keep comparison logic and baselines unchanged. No private images, OCR, names, IDs or paths in review or commits. Clean only your own scratch after closing handles.

- Q1: inspection_corpus_test.dart, local shape set distinguishes inspection counts. Frozen q1_manifest.json, PvP c5010941, before/q1_cases.json. All 34 IDs, 21 of 23 singles correct, two ties, four multipleWindows and seven noMarker. Keep provisional agreement separate.
- Q2: same file, full screenshots preserve labeled outcomes. Frozen seasonal 84555bf4, before/q2_baseline.json and before/q2_cases.json. All 50 IDs, 32 of 35 items correct, all 15 negatives refused, no wrong IDs. Both runs must match each accepted ID or exact refusal including known exceptions, with no duplicates, extras, skips or reader, matcher or job failures.

Size at 8b94f75: 18 tasks in 5 groups, 0 new capabilities, 5 requirement deltas plus 1 Purpose-only spec. Whole code and test deletion inputs measure 112,683 and 157,207 bytes respectively before mixed hunks and patch headers. Budget 175,000 handwritten code and build, 260,000 tests, 0 generated, 185,000 planning, final review, docs, archive paths and synced specs. Count deleted lines and the plan once at its final location. Total 620,000 diff bytes, about 181,643 review tokens at ceil(bytes / 3.5 + 4,500). Stop and ask at 50% growth or 859,250 bytes, whichever comes first, or sooner if a review limit is reached. Never waive a size gate.

## Workflow follow-up

Commit groups with Specwright trailers and the required author, committer and sole final co-author. Before shipping use Specwright's Claude route only, Opus 5.6 medium, ANTHROPIC_MODEL=claude-opus-5-6 for that process only. Verify the receipt. No Gemini, omp, agy or fallback. At most three code review rounds. Later rounds check fixes and their effects only. Escalate failed route, new machinery, size drift or remaining blockers to the owner. After a pass open the PR, follow CI and handle every review thread. Fence every gh call as KintsugiBot, sh1ny only for the authorized review request. Verify and archive with sync on the branch after review. Confirm all three manual Purposes survive, every unaffected requirement stays intact and both retired contracts contain only their new exclusions. Push the archive and confirm CI and threads on that head. Ignore merge: agent. Only the owner merges. No release.
