# Deletion and test map

All locations are on 21c1c58. The scenario table in tasks.md covers the deltas. This inventory covers the deletion, including behaviors no longer in a scenario. The IDs below are locations, not task numbers.

## File and type census

I checked local imports, exports, parts, type and member spellings across lib, tool and test, including strings in audits. Reproduce from the base with `git grep -n -E 'scan_coordinator|input_trigger_source|fake_scan_ports|fake_hook_platform|ScanFakePorts|ScanHotkey|ScanSuperseded|targetedFailure|fallbackFailure|scanVisionPort' 21c1c58 -- lib tool test`. Check each declared name below as a whole word too. Resolve false hits by enclosing library. No tool imports either library. An import that must move is evidence against deleting the file first, not an exemption from migrating it. After the cut repeat against the working files and analyze. Only negative audit strings, unrelated library-private names, old settings data and historical report values may remain.

### Delete these nine files at their old paths

- `lib/application/scan_coordinator.dart`, lines 42-2152. Remove all of these types and their methods:
  - Activation and key: LiveScanState, LiveScanStatus, ScanHotkeyState, ScanHotkeyInactive, ScanHotkeyDisabled, ScanHotkeyRegistered, ScanHotkeyUnavailable, ScanRebindResult, ScanPhase, ScanPass.
  - Reports: PassTimeline, ScanTimeline, PassReport, ScanReport. Remove scanFailureFromCapture, scanFailureFromTrigger, _pickEntry, _passLine, _round4, _recognitionHasCrops, _stripPass and _stripEntry.
  - Ports and aliases: ScanCapturePort, ScanVisionPort, ScanTriggerPort, ScanClock, ScanPlatform, ScanTemplatesLoader, ScanCaptureFactory, ScanVisionFactory, ScanPlatformFactory, ScanIndexBuilder, ScanMatcher, _CaptureServicePort, _VisionServicePort. Remove buildScanIndex, matchScanRecognition, scanCapturePort and scanVisionPort. Do not remove their underlying vision or matching services.
  - Scheduling: _Activation, _Stage, _Pending, _Scan, _PassResult, _PassRecognised, _PassFailed, _PassAbandoned, _MatchResult, _Matched, _NoIndex, _MatchAbandoned, _IndexEntry, ScanWaiter, _timerWaiter and ScanCoordinator. The screenshot owner's private _IndexEntry is a different declaration.
  - No lib importer. Direct test importers are the five application test files below and the four mixed files in M1-M3. The two audit files contain negative checks, not imports. Drop the re-export at 35-39, not its three definitions.
- `lib/data/capture/input_trigger_source.dart`: ScanTrigger, HotkeyResult, HotkeyApplied, HotkeyUnavailable, HotkeyTimedOut, HotkeyNotStarted, HotkeyInvalidArgument, InputTriggerSource, _Listener. Only the coordinator imports it in lib. Test imports are flow:13, isolate:20, trigger:10 and both M3 supports. The raw platform does not import it.
- Under `test/application/` delete `scan_coordinator_flow_test.dart` (_Store and _Rig, move _PixelEchoJob and _pixelEchoJobFactory), `scan_coordinator_wait_test.dart` (_Store and _Rig), `scan_pipeline_isolate_test.dart` (_HeldRecognitionJob, _EmptyStore and _Rig), `scan_report_test.dart` and `scan_service_ports_test.dart` (neither declares types). No other file imports those five. Their local helpers leave with the tests.
- `test/data/capture/trigger_source_test.dart` has no type or importer. Keep only the two independent native data checks at 239 and 247 as `test/data/capture/capture_native_test.dart`, with their FFI imports and allocation cleanup. No setup, signal, hook, DLL or sleep. Delete `test/data/capture/support/fake_hook_platform.dart` (FakeHookPlatform), imported only by that old file at 13.

### Mixed files and forced edits

- M1. `test/application/screenshot_report_test.dart:12,330-351` uses only re-exported template and startup failure mappings. Import screenshot_scanner.dart directly. Keep all cases.
- M2. `test/qualification/inspection_corpus_test.dart:9,283,403` uses only scanVisionPort in the two full-image comparisons. Import screenshot_scanner.dart and use scanImageReader(service) for both. Preserve port start, state diagnostics, submissions and close. Leave the separate targeted path intact. No tool relies on this adapter.
- M3. `test/ui/support/scan_ui_support.dart:269-384` loses ScanFakePorts, used only at wait:91. Drop the coordinator and both capture imports, not ScreenshotScanPorts, ScanUiRig or its matcher at 433-444. In `test/application/support/fake_scan_ports.dart` remove immediateScanWaiter, FakeScanWaiter, FakeScanFrames, FakeCaptureCall, FakeVisionCall, FakeIndexBuilder, FakeScanCapture, FakeScanTrigger, FakeScanClock and FakeScanPlatform. Only flow, wait, isolate and ScanFakePorts use them. Keep ScanEventLog, CallLog, FakeVisionImageCall, FakeMatchCall, FakeScanMatcher and FakeScanVision. Switch the latter to ScreenshotVisionPort. Remove frame calls, submitFrame, frame answer loops and orphaned imports/comments. Remove coordinator-only call-count plumbing such as runningWhenCalled and its traversal. Preserve owned image validation, answers, held start, crash, worker exit, invalidation and close. Other importers: scan_input_test, screenshot_report_test, screenshot_scanner_test, data/vision/scan_image_test, ui/labels_test and ui/support/scan_ui_support. Only `test/application/scan_input_test.dart:667-668` still checks the removed frame-call log. Replace those negatives with the image-only type and keep 665-686 and 1886, including exact request count, bytes, dimensions, policy and outcome. Keep graph and worker evidence below.
- M4. `lib/domain/settings.dart:44-95` loses ScanHotkey and its VK, display and storage helpers. Its only consumers are the retired libraries, tests and doubles. Delete `test/domain/settings_test.dart:208-218` only. Keep malformed saved-setting coverage at 149-175, Map bindings, legacy fixture and import exclusion string (`test/data/legacy_import_test.dart:277`). Those are data, not enum callers.
- M5. In `lib/application/scan_result.dart:15-69,268-325` drop ScanSuperseded, ScanRejected.fallbackFailure and ScanFailed.targetedFailure including constructor parameters. Only the coordinator constructs these cases. Remove the unreachable branches in `lib/application/scan_decision_feed.dart:73`, `lib/application/screenshot_scanner.dart:499-503` and `lib/ui/scan_evidence_panel.dart:312,437,491,513,520,560,595,625`, including the string arm. No surviving label changes. Only the removed mappings produce these ScanFailureCode members: targetGone, targetNotForeground, targetMinimised, wrongTarget, roiOutsideClient, captureTooLarge, targetChanged, blankCapture, frameBudgetExceeded, captureFailed, captureBusy, captureTimeout, captureClosed, captureUnavailable, alreadyStarted, triggerUnavailable and stopTimedOut. Delete those and their sole remaining explicit references at `lib/ui/labels.dart:132-149`. Keep shutdownIncomplete (vision close at screenshot_scanner:95-101), visionSuperseded, visionInvalidated and all image, template and reader failures. Update obsolete activation, pass and future-reader comments. Keep the unrelated capture failures, TriggerFailure family, TriggerEvent, TriggerSource, TriggerDrain, RawHotkeyStatus, FFI and matcher pass types. Their retained consumers include capture_native:145-159,199-212,235-249,516-569, capture_policy_test:55 and vision_service:269-291. Keep historical superseded strings in the latency tool.
- M6. `lib/data/scan_timing_log.dart:79-81,129-131,173-178,191` loses v3 decoration and subtraction only. The screenshot owner appends v4. No production caller needs carried counts. Update `test/data/scan_timing_log_test.dart` and the synthetic failTimingLog append at `test/ui/support/scan_ui_support.dart:511` to use v4 inputs. Keep sink boundary tests, not a new schema checker. Keep tool/qualification/scan_latency*.dart and both latency test files unchanged.
- M7. Retain the bans in `test/data/capture/capture_source_audit_test.dart:103-124,291-333`, including both retired paths and names. In `test/data/vision/vision_worker_audit_test.dart:29-30,48,72-99` replace the dormant exception with a ban. Rename the old path constant, remove the self-skip, assert both deleted files absent and retain the all-app importer scan for both paths. Preserve the positive screenshot owner, transitive graph, synthetic violations, data-only allowance and native safety tests. No test reads documentation.

## Test dispositions

The six old test paths contain 92 test declarations. Move three complete cases. Drop 89 declarations, carrying individual live assertions into the tests below. Two further cases leave mixed files. Line numbers distinguish identical titles. "Gone" concerns the old behavior only. Kept locations refer to the following tests on main:

| Key | Kept proof |
|---|---|
| I | test/application/scan_input_test.dart:232,394,515,1516,1886,2096 covers held reads, rebind, request parity, queued epochs, owned pixels and pacing. |
| S | test/application/screenshot_scanner_test.dart:110,325,1050,1182 covers index capture, serial reader and close, saved order with ten summaries, and callback failure. |
| R | test/application/screenshot_report_test.dart:97,290,471,608,794,950,1065,1214,1293 covers winning evidence, faults, missing index, refusals, abandonment, clock, absent stages, future dates and private-field exclusion. |
| F | test/application/scan_decision_feed_test.dart:83,116,133,213,311 and scan_decision_precedence_test.dart:283 cover FIR, accepted selection, rejection, ordering and recorded decisions. |
| V | test/data/vision/vision_service_test.dart:483,532,737,750,773,1023,1045,1212,1245 covers serialization, invalidation, releases, invalid input, owned jobs and held close. |
| C | test/data/capture/capture_service_test.dart:103,140,167,178,193 covers overrun, release and service failures. |
| U | test/ui/scan_evidence_panel_test.dart:198,457,569 and scan_diagnostics_test.dart:56,241 cover earlier item, failures, evidence, timings and summaries. |
| A | test/application/app_services_scan_test.dart:21 and the M7 audits cover old settings, one reader, no capture and strict timings. |
| L | test/qualification/scan_latency_report_test.dart:126,162,174,226,410,587 and scan_latency_cli_test.dart:50,130,183 cover historical counts, verdicts and field separation. |

### Transfers before removal

- P. Move flow:1578 and its job at 39-83 to screenshot_scanner_test.dart under the same test name. Exercise scanImageReader over the real VisionService with the existing fake opener and clock. Keep the 2 by 2 BGR order, dimensions, screenshot flag and malformed descriptor assertions. No registry. Remove only the disconnected FakeScanCapture counter, which the port never received. V:1023 and M7 cover no capture. Await service shutdown and worker exit before freeing shared memory and deleting the fake directory.
- K. Preserve the extra assertions in flow:1021,1034,1080,1140,1162 at S:110 using its existing build gate. While held change the current mode too. Assert matching waits, then uses the entry mode and revision. Assert one build for the failed snapshot even on reuse, and acceptance on a replacement snapshot with its new provenance. Keep the separate mismatch case. No retry loop.
- E. Carry flow:470's unreadable-corner acceptance through a synthetic winner at R:97 or S:325. Assert accepted with Unknown and the exact reason, one image. At S:1050 keep latest accepted evidence through a newer rejection and failure, in addition to the older and equal-time checks. Check retained crop and summary order without recreating old report objects. The summaries have no image fields (screenshot_scanner:126-162).

### test/application/scan_coordinator_wait_test.dart

| Line | Test and what it proves | Disposition |
|---|---|---|
| 142 | fresh trigger waits the remaining 49 ms before the targeted capture | Gone with both waits and trigger replacement. |
| 164 | a trigger already 120 ms old captures without waiting | Gone with both waits and trigger replacement. |
| 181 | hotkey trigger captures without the settle wait | Gone with both waits and trigger replacement. |
| 192 | switch-off during the settle wait requests no capture and publishes nothing | Gone with both waits and trigger replacement. |
| 210 | quick noMarker publishes fallback phase, then waits to trigger + 200 ms | Gone with both waits and trigger replacement. |
| 228 | fallback start is stamped before the fallback wait | Gone with both waits and trigger replacement. |
| 258 | quick hotkey noMarker falls back at once | Gone with both waits and trigger replacement. |
| 269 | targeted rejection after 260 ms falls back without waiting | Gone with both waits and trigger replacement. |
| 285 | second click during the settle wait supersedes at once | Gone with both waits and trigger replacement. |
| 313 | hotkey during the settle wait supersedes and captures at once | Gone with both waits and trigger replacement. |
| 343 | click during the fallback wait supersedes at once | Gone with both waits and trigger replacement. |

### test/application/scan_coordinator_flow_test.dart

| Line | Test and what it proves | Disposition |
|---|---|---|
| 388 | the epoch is stamped when the scan begins | Trigger stamp gone. I:1516 covers admission. |
| 409 | a trigger queued behind capture keeps its trigger-time epoch | Pending trigger gone. I:1516 covers queued epochs. |
| 435 | accepted targeted scan requests no fallback | Two passes gone. I:515 and S:325 cover single submission. |
| 470 | accepted unreadable FIR neither rejects nor adds a fallback | Carry E. F:283 keeps the decision. |
| 498 | targetNotForeground ends failed without fallback | Gone with the two-pass trigger pipeline. |
| 519 | noMarker publishes fallback phase then accepts from fallback | Gone with the two-pass trigger pipeline. |
| 570 | both passes rejected keeps both evidences | Gone with the two-pass trigger pipeline. |
| 600 | visionTimeout ends failed without fallback | Pass policy gone. R:290 and U:457 retain timeout. |
| 617 | fallback targetGone keeps the targeted rejection | Gone with the two-pass trigger pipeline. |
| 638 | blankCapture twice ends failed with both failures | Gone with the two-pass trigger pipeline. |
| 655 | targeted capture failure then fallback matches without targeted | Gone with the two-pass trigger pipeline. |
| 680 | catalogModeMismatch requests no fallback | Retry policy gone. S:110 retains mismatch. |
| 700 | capture unavailable answer fails the scan and the activation | Gone with the two-pass trigger pipeline. |
| 723 | vision unavailable answer fails the scan and the activation | Activation gone. S:325 retains worker loss. |
| 749 | burst during capture keeps only the newest trigger | Replacement slot gone. S:325 and I:2096 keep every arrival. |
| 782 | pending trigger after captureTimeout fails captureBusy and is logged | Pending-trigger logging gone. C:103 covers overrun. |
| 808 | trigger during the vision stage invalidates at once | Trigger invalidation gone. V:532 covers service invalidation. |
| 839 | a capture answered after a trigger keeps its acquire stamps | Gone with the two-pass trigger pipeline. |
| 858 | a recognition delivered before a trigger keeps its stages | Gone with the two-pass trigger pipeline. |
| 888 | trigger during matching discards the old match | Trigger race gone. R:794 covers stale work. |
| 904 | a new match waits for a superseded match still running | Superseded match gone. S:325 covers serial processing. |
| 927 | droppedBefore is recorded on the scan | Gone with the two-pass trigger pipeline. |
| 939 | switch-off during matching discards the result | Switch gone. R:794 covers abandoned publication. |
| 960 | capture success after dispose is released without notification | Capture callback gone. C:140,167 and S:325 cover close. |
| 979 | switch-off during vision stage publishes nothing and releases the frame | Switch gone. V:737 and S:325 cover release and close. |
| 1004 | a frame still held when the switch is off is released | Switch gone. C:140 and V:737 retain release checks. |
| 1021 | outcome records mode and revision of the current snapshot | Carry K at S:110. |
| 1034 | snapshot change mid-scan keeps the old index for that scan | Carry K. R:97 covers matching in flight. |
| 1062 | no snapshot rejects catalogUnavailable without fallback | S:110 and R:471 retain missing catalog evidence. |
| 1080 | failed index build rejects and retries on next snapshot | Carry K at S:110. |
| 1116 | the index is built only while live scan is on | Gone with the two-pass trigger pipeline. |
| 1140 | a scan waits for an index still being built | Carry K at S:110. |
| 1162 | a mode change while the index builds matches in the index mode | Carry K at S:110. The separate mismatch still rejects. |
| 1197 | accepted targeted scan records start, stages, publication and decision in order | Pass stamps gone. U:56 and R:950 retain v4 stages. |
| 1284 | fallback win keeps the targeted pass's own job stamps | Gone with the two-pass trigger pipeline. |
| 1315 | early capture failure leaves later stages absent | Capture stages gone. R:1065 keeps absent stages absent. |
| 1353 | a listener that throws still leaves one log line without decided | S:1182 keeps the saved pair and no false decision time. |
| 1377 | markDecided ignores another report id, a repeat and a call outside publication | Gone with the two-pass trigger pipeline. |
| 1413 | fallback start precedes its capture request | Gone with the two-pass trigger pipeline. |
| 1447 | recent list keeps the 10 newest | S:1050 and U:56 retain ten ordered summaries. S:325 checks one line per completion. |
| 1463 | crop bytes are kept only on the latest report | Old crop stripping gone. Carry E. U:569 and R:97 keep evidence rules. |
| 1479 | lastAccepted follows the newest accepted scan only | Carry E. S:1050 and U:198 keep the earlier accepted item. |
| 1507 | the clock frequency is read once per activation | Gone with the two-pass trigger pipeline. |
| 1541 | accepted scan changes no selection or history | Detached owner gone. Live acceptance must change selection, F:116. |
| 1554 | rejected scan changes no selection or history | F:133 keeps rejection from changing selection or history. |
| 1578 | owned port delivers independently of native frames | Move P intact to the image adapter. |
| 1665 | accepted targeted scan requests no fallback | Extra capture gone. A:21, I:515 and V:737 cover the surviving contracts. |
| 1690 | superseded fallback releases without submission | Fallback supersession gone. V:750 retains frame release. |

### test/application/scan_report_test.dart

| Line | Test and what it proves | Disposition |
|---|---|---|
| 73 | accepted fallback report encodes v3 with started and decided | v3 generation gone. L retains reading. R:1293 checks new writes. |
| 204 | hotkey report encodes trigger hotkey | Source field gone from new writes. L:410 retains separate strata. |
| 242 | superseded report encodes only the stages reached | No superseded v4 end. L:226 still counts historical entries. |
| 282 | rejected report has fallback started and no decided | No pass timing. R:1065 keeps missing stages absent. |
| 329 | a pass without a marker has no sub-stage stamps | Marker substage logging gone. R:1065 checks unearned stages. |
| 339 | line holds no crop bytes and withoutCrops drops them | Old stripping gone. R:1293 and L:587 protect v4. See E. |

### test/application/scan_service_ports_test.dart

| Line | Test and what it proves | Disposition |
|---|---|---|
| 10 | a service that never failed has no unavailable reason | Adapter gone. C:193 checks the initial null reason. |
| 17 | an unavailable service reports its own reason | Adapter mapping gone. C:178,193 keep worker cause and unavailable state. |

### test/application/scan_pipeline_isolate_test.dart

| Line | Test and what it proves | Disposition |
|---|---|---|
| 224 | trigger during vision invalidates, never overlaps native calls, never publishes the old result | Trigger race gone. V:483,532,737,750 cover serialization, invalidation and release. S:325 covers the burst. |
| 268 | dispose with a held native call completes after the drain and publishes nothing | Combined pipeline gone. V:1212,1245 cover drain, S:325 covers late publication. |

### test/data/capture/trigger_source_test.dart

| Line | Test and what it proves | Disposition |
|---|---|---|
| 44 | starts the hook with the target title and drains on a signal | Stream gone. Native-only start and drain stay in the scenario table. |
| 59 | the first event after drops carries the dropped count | Per-event count gone. Native drain reports a separate count. |
| 77 | events without a listener are dropped, not buffered | Gone with the Dart stream. |
| 91 | a second start returns alreadyStarted | Dart guard gone. Native second start remains. |
| 100 | an OS refusal returns unavailable with the win32 code | Dart translation gone. Native refusal remains. |
| 110 | stop closes the listener and ignores later signals | Listener gone. Native stop remains. |
| 123 | stopTimedOut keeps the listener open and blocks restart | Dart listener lifetime gone. Native guard remains. |
| 139 | restart succeeds once the stuck hook thread has ended | Dart stop retry gone. Native guard still releases at exit. |
| 152 | dispose reports a stop timeout and keeps the listener | Dart dispose gone. Native timeout stays. |
| 170 | dispose of a running source reports success | Dart dispose gone. Native stop stays. |
| 176 | a paused listener drops triggers instead of buffering them | Gone with the Dart stream. |
| 198 | dispose does not wait for a paused listener | Gone with the Dart stream. |
| 207 | a listener added after dispose is closed at once | Gone with the Dart stream. |
| 215 | drained events carry their trigger source | Listener gone. Keep raw decode below and native mixed order. |
| 239 | decodeTriggerEvent reads the native source value | Move to capture_native_test.dart, same name. |
| 247 | BgcTriggerEvent is 40 bytes with source at offset 32 | Move to capture_native_test.dart, same name. |
| 265 | a key is applied with its virtual-key code | VK conversion gone. Free-key status stays native. |
| 271 | off is applied with virtual-key code 0 | Off conversion gone. Native off stays. |
| 277 | a key held by another application is unavailable | Dart result gone. Native conflict code stays. |
| 288 | a thread that does not answer is timed out | Dart result gone. Native timeout stays. |
| 295 | native not-started maps to notStarted | Dart result gone. Native stopped status stays. |
| 301 | native invalid-argument maps to invalidArgument | Dart result gone. Native invalid-key status stays. |
| 310 | a stopped source answers notStarted without calling native | Gone with the Dart stream. |

### Cases in kept files

| File and line | Test and what it proves | Disposition |
|---|---|---|
| test/domain/settings_test.dart:209 | retains virtual-key codes for dormant trigger tests | Drop. The enum and its VK conversion are gone. M4 keeps old preference tests. |
| test/data/scan_timing_log_test.dart:144 | next line written after the queue drains reports the drops | Drop. No legacy carry or reset. Keep the 32-entry order test at 120 and strict v4 drop count and recovery at 285. |
| test/data/scan_timing_log_test.dart:177,198 | oversized and unencodable entries are dropped and counted | Keep both. Assert droppedCount is one, the next entry survives unchanged and no droppedLines field appears. Keep the no-rotation and status checks. |
| test/data/vision/vision_worker_audit_test.dart:72 | the dormant coordinator is isolated from every app source | Adapt in place under M7. Assert absence as well as no imports. |

### Private gates for the builder only

Use the two archived comparison instructions in the switch and reader test-map files under openspec/changes/archive, not a targeted replay. Verify the frozen inventory, hashes, case IDs, dimensions, catalog revisions, labels, collector and verified bundle against F:/Temp/targrid-m15-p2-frozen/group1-2-report.md. Keep that folder read-only. Work only on disposable local copies with absolute paths. If the copied collector imports the retired adapter, make the same M2 substitution there, with no change to fixtures, labels, payload, expected results or comparison logic. Never commit the collector or inputs. Do not send private content to a reviewer.

- Q1, `local shape set distinguishes inspection counts` in test/qualification/inspection_corpus_test.dart. Frozen PvP c5010941, q1_manifest.json and before/q1_cases.json. Match all 34 neutral IDs to their before outcomes and independent provisional expectations. Require 21 of 23 singles correct, two ties, four multipleWindows and seven noMarker. Keep provisional agreement separate.
- Q2, `full screenshots preserve labeled outcomes` in the same file. Frozen seasonal 84555bf4, before/q2_baseline.json and before/q2_cases.json. Check all 50 IDs, 32 of 35 items correct, all 15 negatives refused, zero wrong IDs.

For both, compare the accepted ID or exact refusal per case, including the known exceptions in the archived reader instructions. Stop for missing, extra, duplicate or skipped cases, a changed result, lost correct answer, wrong name, failed reader, job or matcher, or missing proof. Never refresh the baseline to pass. Report counts and sanitized reasons only. Await handle closure and delete only your scratch.
