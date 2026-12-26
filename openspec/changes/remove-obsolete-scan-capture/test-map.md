# Deletion and proof map

Base 8b94f75. All numbers are base lines. Scope is the tracked tree, not build output, outside inputs or the old install. Do not execute anything under windows/capture, even to establish a baseline.

## Whole files

Each row inherits the reverse-use proof in its last column. A support file leaves with its last caller. Named types include private messages, nested native types and typedefs. Constants and entry points go with their file.

| Delete | Types | Proof |
|---|---|---|
| lib/data/capture/capture_failure.dart | CaptureFailure, TargetGone, TargetNotForeground, TargetMinimised, WrongTargetKind, WrongTarget, RoiOutsideClient, CaptureTooLarge, TargetChanged, BlankCapture, FrameBudgetExceeded, CaptureFailed, CaptureBusy, CaptureTimeout, CaptureClosed, CaptureUnavailable, ShutdownIncomplete, TriggerFailure, AlreadyStarted, TriggerUnavailable, StopTimedOut, CaptureResult, CaptureSuccess, CaptureRejected, FrameReleasedError | L |
| lib/data/capture/capture_frame.dart | CapturePixelFormat, CaptureRowOrder, CaptureFrameMetadata, FrameView, FrameRegistry, FrameRegistryFactory, CaptureFrameTicket, CaptureFrame | L |
| lib/data/capture/capture_geometry.dart | CapturePlan, PlanResult, PlanOk, PlanFailure | L |
| lib/data/capture/capture_native.dart | BgcRect, BgcWindowSnapshot, BgcTriggerEvent, BgcCaptureResult, BgcFrameView, RawCapture, RawCaptureResult, RawCaptureOk, RawCaptureError, TriggerDrain, RawHotkeyStatus, CapturePlatform, CapturePlatformFactory, CaptureLibraryException, NativeFrameRegistry, NativeCapturePlatform | L |
| lib/data/capture/capture_policy.dart | CapturePolicy | L |
| lib/data/capture/capture_service.dart | _State, CaptureService, _WorkerInit, _Capture, _Close, _Flush, _Ready, _OpenFailed, _Closed, _Reply | L |
| lib/data/capture/capture_snapshot.dart | CaptureRect, WindowSnapshot, TriggerSource, TriggerEvent, CaptureMode | L |
| lib/data/capture/capture_target.dart | No named types | L |
| test/data/capture/capture_frame_test.dart | No named types | T |
| test/data/capture/capture_geometry_test.dart | No named types | T |
| test/data/capture/capture_native_qualification_test.dart | No named types | T |
| test/data/capture/capture_native_test.dart | No named types | T |
| test/data/capture/capture_policy_test.dart | No named types | T |
| test/data/capture/capture_service_test.dart | No named types | T |
| test/data/capture/native_guard_test.dart | No named types | C |
| test/data/capture/support/fake_capture_platform.dart | FakeFrameRegistry, FakeCapturePlatform | V |
| test/data/capture/support/holdable_capture_platform.dart | HoldableCapturePlatform | T |
| test/data/capture/support/native_guard.dart | No named types | C |
| test/data/vision/support/shared_frame_registry.dart | FinalizingFrameRegistry | V |
| test/qualification/support/targeted_region_replay.dart | ReplaySkip, ReplayFrame, ReplaySession, ReplayVerdict, ReplayMissCause, ReplayFrameResult, ReplaySummary | R |
| test/qualification/targeted_region_replay_support_test.dart | No named types | R |
| test/qualification/targeted_region_replay_test.dart | No named types | R |
| windows/capture/CMakeLists.txt | No named types | B |
| windows/capture/capture.cpp | No named types | B |
| windows/capture/capture.h | bgc_rect, bgc_window_snapshot, bgc_trigger_event, bgc_capture_result, bgc_frame_view | B |
| windows/capture/capture_internal.h | Ring, HookEnv, HotkeyEnv, HotkeyRegistrar, HotkeyState, HotkeySlot, HookInstaller, FrameMemory, Registry, Slot, ProcessEntry, TitleReaderFn, HotkeyPostFn, FrameAllocFn, FrameFreeFn | B |
| windows/capture/frames.cpp | No named types | B |
| windows/capture/hook.cpp | ThreadStart | B |
| windows/capture/selftest.cpp | Kind, Outcome, Case, TitleFake, Probe | B |
| windows/capture/selftest.ps1 | No named types | B |
| windows/capture/unittest.cpp | Outcome, Case, TitleFake, Call, Refusal, Rig, Requester | B |
| windows/capture/unittest.ps1 | No named types | B |
| docs/qualification/m2/REPLAY.md | Obsolete operator instructions | R |

### L. Application imports

The only imports of the capture subtree from elsewhere in lib are vision_job.dart:1 and vision_service.dart:8. The latter owns the worker part. No tool imports it. No import from the retained image path to the native implementation is needed. The service and job import only capture_frame, which pulls support types. The other entry points are tests below. Delete all eight files including capture_target's title and executable constants and predicates, not the independent application-launch safety checks. V and R remove the last external test dependencies. Do not remove ScanFrame, VisionImage, InspectionFrameKind, image decoding or the historical trigger fields in latency data. Keep test/fixtures/m0/scanner/capture_geometry.json, a frozen input listed in test/fixtures/m0/manifest.json:17030, not a build input or an implementation.

### B. Native and package closure

- windows/CMakeLists.txt:104-113 is the parent edge. Remove the subdirectory, Runtime install, CAPTURE_DLL_HASH computation and file write. Remove BLACKGRID_CAPTURE_SOURCES and all three targets in windows/capture/CMakeLists.txt: blackgrid_capture, blackgrid_capture_selftest and blackgrid_capture_unittest. Their sources, headers, exports, compile settings, user32 and gdi32 target links disappear with them. No runner linkage to this ABI. Remove mise.toml:118-124 capture:selftest and capture:unittest and their scripts. No workflow invokes either. Do not run them.
- capture.h:105-164 exports bgc_abi, bgc_hook_start, bgc_hook_stop, bgc_hook_drain, bgc_hotkey_set, bgc_snapshot, bgc_process_name, bgc_capture, bgc_frame_info, bgc_frame_release, bgc_frame_live_count, bgc_frame_finalize, bgc_qpc_now, bgc_qpc_frequency. These are resolved only inside the cut, including the direct finalizer lookup in capture_native_qualification_test.dart:40. The retained Windows clock opens kernel32 directly in lib/data/vision/vision_service.dart:27-42.
- Delete tool/vision/bundle_inventory.json:13-14, roles capture and capture-binding, and correct the role description there and tool/vision/check_bundle.dart:237-238. No separate ZIP or Setup file list to edit: tool/release/src/package_step.dart:90 enumerates the bundle and windows/installer/targrid.iss:61-63 copies it recursively. Keep packaging and installation rules. A stale incremental build must fail rather than be silently cleaned by packaging.
- In test/tool/vision/check_bundle_test.dart remove fixture DLL and generated hash at 106,169-170. Replace 613 (missing pair used to fail) by absence passing and either file present failing, both separately and together, with nested mixed-case variants and named failures. Drop 686 (capture hash mismatch) because there is no binding. Keep 696,702,722 for the remaining sidecar, manifest and third-party pins. Existing inventory walk already rejects any unlisted DLL. Reject the old sidecar without banning unrelated hashes. Check all files including subdirectories, not just manifest entries.

### T. Capture tests and fakes

The frame, geometry, native ABI, policy, service and guard cases below exercise only the deleted interface. The holds and platform fakes have no independent product use. The two ABI checks moved here in part 3 end here. Geometry:122 checks only band reach, not actual FIR detection. Preserve FIR checks in V. There is no reason to port a native hook test. The separate audit stays in place, see A.

### V. Owned images and vision tests

- In lib/data/vision/vision_service.dart remove registryFactory, _registry, _sentFrameId, submitFrame, frame parameters, _Request.frame, handOff, _releaseSentFrame and every frame branch in admission, dispatch, failure, finish, reply and exit. Keep _Request.image until transferred or finished, _OwnedImageInit.copy and the original WeakReference lifetime. In vision_worker.dart drop _WorkerInit.registryFactory, _Run.ticket, registry lookup, adoption and release, not runtime disposal on fatal start stamp failure. In vision_job.dart drop VisionJobInput.frame, _frame, frameMetadata and lent views. Keep VisionJobInput.image with a non-null owned image and withImage. Fix comments about lending, trigger QPC and optional registries including screenshot_scanner.dart:62 and scan_result.dart:282. No change to job algorithms.
- test/data/vision/vision_service_test.dart: remove _forbidRegistry, workerFailingRegistryFactory, frameMetadata, submitAndDrop, Rig.frames/newFrame and registry wiring. Move collectGarbageUntil from support/shared_frame_registry.dart:45 into its only remaining consumer here. Preserve 1312, which proves a dropped service stops its worker, including the assertion after bounded collection. Convert 1327 to an owned image and rename it "a service dropped during warm start stops the worker when it becomes ready". Hold the opener, submit from a separate helper that returns only a weak reference to the service, wait until openCount is 1, collect with the bounded helper and assert the service is gone. Then release the opener and assert one native close, one engine disposal and no operations. Drop only its frame and finalizer assertions. This is the only proof of the ready branch for a dropped service, vision_service.dart:785-787.
- Drop 737 (exactly one native release) and 750 (superseded ticket release). Keep pending order and supersession at 448,465. Use the existing held first call and a small mutable pending sample, change the caller bytes after submit, then verify the original byte through the probe result. Keep the existing order and no-overlap checks. Release held calls on failure before closing and freeing shared state.
- Convert 773 to malformed image with a valid owned pending job. At 811 replace the failing registry with a worker-only clock read failure at job start, not clock factory failure. Keep the unavailable answer, exit, unavailable state and both disposal counters. Use the existing top-level factory pattern with caller ticks working. Keep 835 unsendable parameters and successful next request, 885 throwing job, 914 typed native failure, 993 unsendable result, 1023 successful direct QPC, 1076 failed ordered stamps, 1097 unavailable clock. Drop 1045 ticket refusal only, success already at 1023. Convert 1133 closed admission, 1155 close during startup, 1212 close drain, 1245 incomplete shutdown and 1279 active, pending and later requests on worker death to owned submissions. Remove only ticket observations. Keep 1183 late startup failure and all other service tests.
- test/data/vision/inspection_job_test.dart: remove frameMetadata, registry setup and teardown. At 466 use owned firFrame for both request kinds. Drop only the metadata-only origin loop. Keep Yes and the exact search rectangle. For clipped origin keep the independent client dimensions and translated marker/corner checks at test/qualification/inspection_fir_test.dart:294-333,444-481. Remove only its _noFrames stub, import and two factory arguments. Keep the synthetic crop and clipping checks even when private input is absent. Convert 506 FIR and title after transfer, 540 native FIR failure, 1027 evidence crop and text and 1282 bounded preview and source coordinates to owned images. Assert result bytes survive caller mutation and isolate transfer. Preserve all failure codes, crop lengths, FIR reasons and cache bounds. Do not change marker gates.
- At 875 the fake QPC does not stop Timer expiration during worker startup. Use D4 around the rig's submission, not the worker event loop. Verify the deadline timer was installed and canceled without advancing fake time, no peaks, score 0.6, one peak call and one best-score call, no OCR. Keep explicit timeout tests separate. This is a Windows CI rule 3 fix, name the rule in the commit or PR. No production timer edits.
- test/qualification/m2_vision_worker_test.dart:59 only proves that the capture DLL opens in an isolate and returns positive ticks. Delete that case, import, path and comment. Keep real vision open and both warm iterations at 66-149. Require positive submitted QPC there as well as ordered stamps. No hook or app launch.

### R. Recording replay and obsolete corpus pass

- Delete the targeted recording tests, support and REPLAY.md. Only their own runner consumes the session parser, band, verdicts and report. This is not the latency report. Replace the obsolete directions and link in docs/qualification/m2/CORPUS.md with the full screenshot run, accepted manifest fields, required baseline, failure rules and shape run. Do not erase historical evidence, rewrite frozen fixtures or promise crop reports.
- test/qualification/inspection_corpus_test.dart:36-225, 'corpus coverage and false positives do not regress against the baseline', is the other targeted crop and fallback consumer. Remove it and its private skip. The stricter full-frame test at 240 and shape test at 378 stay. Keep bundleEnv, corpusEnv, _jobLimit, input collision checks and all shared fixtures. In support/inspection_corpus.dart remove fullClientDeadlineMs, clientSizeMismatch, unused family getter, targetedRegion, BgrxImage and its crop, decodePngBgrx, cropToPng, TimedRecognition, CorpusRecogniser, CorpusMatcher, CropWriter, CaseReport, evaluateCase, _bestScore, BaselineComparison, compareWithBaseline and buildReport. Keep CorpusCase with legacy kind/cursor parsing, Baseline, Tally, tallyOutcomes, screenshot and provisional comparisons and output guard. Only the two corpus tests and retiring replay use these helpers. Check copied private collector compatibility before cutting.
- test/qualification/inspection_corpus_support_test.dart: retire _item, _snapshot, _evidence, _read and _report when their old cases go. Drop 158 centre, 173 cursor independence, 188 scale, 209 cursor bounds for the retired cropper, 223 subrectangle copy, 235 grayscale PNG round trip and 260 non-PNG refusal for the deleted private codec. Preserve the live decoder proof in test/data/vision/scan_image_test.dart:72, screenshot_scanner_test.dart:1493 and scan_input_test.dart:515,692. Move 243 matching and 249 mismatched dimensions to ScreenshotCaseReport.dimensionMismatch. Move 287 coverage loss, 296 new false positive and 305 successful improvement to compareScreenshotWithBaseline at 317. The old ignore-extra policy is gone. Keep exact missing and extra failures. Drop 541 targeted synthetic report. Move 637 all peaks ranked to recognition_matcher_test.dart:170. Keep 106,117 manifest checks, 269,276 baseline parsing and tally, 317,403,448 strict comparisons, 692-718 output guard and 728 missing catalog.
- lib/application/recognition_matcher.dart:65-114 loses matchRecognitionOffUi and the duplicate private forwarding layer. The only other callers are test/application/recognition_matcher_test.dart, test/application/scan_input_test.dart and retired runners. Fix lib/application/scan_input.dart:622. Keep matchScreenshotRecognitionOffUi, recognitionInputFor, buildTitleMatchIndexOffUi and rankOutcome. Do not change domain/title_matching.dart:1424-1482 or enable recovery for pure ranking. In scan_input_test.dart:860 retain both screenshot recoveries and wrong-mode failure. Replace 989-1016 and 1074-1097 with direct rankOutcome controls using recognitionInputFor, no recovery, same targeted and full-only ambiguity assertions. Call them pure controls, never the live path.
- recognition_matcher_test.dart:133 transfer real isolate index and acceptance to a full screenshot. Retire 150 targeted fallback and 204 targeted rejection from the adapter. Keep their ranking assertions in test/domain/title_matching_test.dart:751-842, including best scores and the no-evidence case, moving any missing assertion there. Use screenshot adapter at 170 for ranked full peaks, 189 for empty full input, 222 for injected isolate failure and 254 for intact ties and unreadable text. Keep both error scores via the existing two-input fixture, and test the actual full-only failure. Preserve index errors at 247 and all input mapping cases. No change to the pure targeted fixture contract.

### C. CI without a capture test

- tool/ci/qualification_skips.yaml loses only the plain Requires BLACKGRID_CORPUS_DIR entry and BLACKGRID_RECORDING_DIRS entry. Retain the distinct Unverified screenshot reason, shape, FIR, panel and the covered host-platform exception. Update comments there and tool/ci/qualification.dart:12-13. No substitute skip. Keep .github/workflows/gates.yml:127 and workflow_test.dart:357,388 unchanged. The hosted-only restriction in ADR 0024 remains. No developer setter.
- test/tool/ci/qualification_audit_test.dart: remove native_guard import, _captureFile, _replayFile, _replayReason and old _corpusReason. Replace 130 replay and old corpus fixtures with live private cases, preserving Windows path normalization and exact listed names. At 225 the two native refusal reasons die with the guard. Keep rejection of launch refusal and missing inputs, including 154,174,196,213,587,640. At 640 remove synthetic process listings, not _selfCheckSkipReason or required environment bans. Assert retired skips are no longer accepted with synthetic reports. No process enumeration.
- test/tool/ci/support/no_games_scan.dart:42-47 remove obsolete guard exemptions. Remove the qualification audit exemption if it no longer names the variable, otherwise keep its pure-test restrictions and correct the reason. Keep anti-setter detection including identifier fixtures. Retarget no_games_scan_test.dart:84,115 to remaining exempt test paths, keeping both process and impure import negatives. Do not remove the scanner, shared toPlain or coverage for release tests.

### A. Final offline audit

Keep test/data/capture/capture_source_audit_test.dart and test/data/vision/vision_worker_audit_test.dart, including the latter's import of collectReachableDartFiles. Retarget 193 from the deleted directory to the remaining product, keep 203 non-vacuity, 216 input bans, 266 and 281 lexical controls, 291 graph with no data-only exceptions and its synthetic traversal. Replace 249, safety of the deleted fake-only executable, with absence of the entire native subtree and build edges. Remove permittedDataOnlyCaptureFiles. Keep the screenshot owner positive and coordinator and trigger bans.

Use the existing comment-aware identifier matcher, with A/W variants and literal lookups, on all first-party Windows C/C++ sources and headers recursively, plus all lib Dart files, including unreferenced files. Include actual CMake inputs, mise tasks and source loaders in the final tracked-file check. Do not traverse generated plugin links or build output. Fail closed on missing roots. Check SetWindowsHookEx, mouse and keyboard hooks, RegisterHotKey, raw/key-state input, foreground window probes, GetWindowDC, BitBlt, StretchBlt, PrintWindow, desktop duplication and graphics capture, the retired ABI prefix and library name. Preserve process, memory and synthetic input bans. Distinguish the existing two internal PostMessage notifications by file and destination, not a global exemption. Do not reject benign plugin UI events or legacy data fields. Test synthetic unreachable sources, loader strings, normal and raw literals, A/W suffixes, comments and clean sources. Use only shipped code, executable configuration and synthetic inputs. Never open prose in a test.

Final proof: inspect tracked imports, exports, parts, ABI lookups, dependencies, target definitions and install rules across lib, tool, windows, mise.toml, .github and tests for the file names, types and APIs above. Include paths and symbol strings, not just imports. Classify hits: no executable implementation, target or load, only negative checks, historical fields and retained fixture semantics. Confirm clean target list and existing inventory, PE import checks and archive inputs on the same fresh Release tree. No generic ban on third-party engine window APIs. Compare retained native inputs and loader sites with main. The audit defends against reintroducing this product path, not hostile obfuscation or tampering after packaging.

## Whole-file tests removed

Each line names the assertion or native case at the base line. Every one ends with its subject, not a replacement game test. The registry and trigger ABI are gone. Native labels below expand function underscores to spaces. The lists contain 86 Dart cases and 47 registered native cases. See V, R, C, A and B above for mixed files and live proofs.

### test/data/capture/capture_frame_test.dart

- 62: pixels after release throw frameReleased
- 78: release and handOff are refused while pixels are lent
- 95: a lend ends when the callback throws
- 106: an asynchronous callback is refused before it runs
- 133: second release is a no-op
- 148: a new frame attaches a finalizer and exposes its layout
- 157: handOff moves ownership across isolates
- 202: fake registry refuses a frame beyond its capacity

### test/data/capture/capture_geometry_test.dart

- 47: targeted region for all 16 resolution and DPI cells
- 67: targeted region is the same for any in-client point
- 80: targeted region on a 1920x1200 client starts at the top
- 92: targeted region on a 1366x768 client floors each term
- 104: negative-origin monitor maps to client and back
- 122: translated complete corner below former band is captured
- 148: trigger outside client is roiOutsideClient
- 165: fallback plans the whole client
- 174: fallback clips to the virtual desktop
- 191: band inside a visible client is not clipped
- 204: right-edge region is clipped not padded
- 221: top-left region is clipped not padded
- 238: off-desktop region is roiOutsideClient
- 255: 3840x2160 fallback is within bounds
- 262: 7680x4320 fallback is captureTooLarge

### test/data/capture/capture_native_qualification_test.dart

- 43: abi and struct sizes match capture.h
- 52: snapshot of destroyed handle is targetGone
- 72: hook starts and stops and drains nothing after stop
- 95: second hook start returns alreadyStarted
- 120: finalizer entry releases the slot

### test/data/capture/capture_native_test.dart

- 9: decodeTriggerEvent reads the native source value
- 17: BgcTriggerEvent is 40 bytes with source at offset 32

### test/data/capture/capture_policy_test.dart

- 92: snapshot decode keeps signed negative origins
- 135: valid target passes validation
- 148: foreground change is targetNotForeground without capture
- 154: minimised target fails without capture
- 164: wrong executable is wrongTarget without capture
- 179: pid change is targetGone without capture
- 190: stable pre and post return the frame
- 206: pre snapshot differing from validated is targetChanged and releases
- 214: moved client is targetChanged and releases
- 219: dpi change is targetChanged and releases
- 224: allZero frame is blankCapture and released
- 232: targeted frame reports layout and desktop origin
- 244: frame carries request id identity and ordered timestamps
- 260: clipped frame reports both rectangles
- 272: targeted frame reports the validated client size
- 283: clipped fallback frame reports full client width
- 295: fallback captures the whole client and BE executable is allowed
- 306: native capture failures pass through and hold no frame
- 312: executable name is cached per hwnd pid tid

### test/data/capture/capture_service_test.dart

- 75: second request while active is captureBusy
- 88: caller isolate keeps ticking during a 3 s native hold
- 103: overrun times out stays busy and releases late frame
- 117: request admitted after late reply
- 129: close while idle exits worker and refuses later captures
- 140: close during capture returns captureClosed and releases
- 153: close reports shutdownIncomplete after 2 s without killing
- 167: frame after shutdownIncomplete is released
- 178: ticket reply in unavailable state is released
- 193: worker that cannot open the platform makes the service unavailable
- 212: caller registry that cannot open refuses before any frame exists

### test/data/capture/native_guard_test.dart

- 15: refuses without the explicit no-games confirmation
- 37: runs when confirmed and no known game is listed
- 48: still refuses a listed game even when confirmed
- 60: refuses when the process listing fails
- 71: skips off Windows

### test/qualification/targeted_region_replay_support_test.dart

- 58: keeps a targeted line with an image and no clipping
- 70: skips and counts lines without an image, clipped and full-client
- 90: tolerates an unparseable final line
- 97: accepts CRLF line ends and an empty file
- 117: rejects an unparseable line that is not the last, naming it
- 121: rejects a schema problem on any line, naming it
- 141: rejects a session with more lines than the recorder writes
- 151: is the centred band from planTargeted at 1080p
- 164: is null for a cursor outside the client
- 176: contains a marker by its top-left point
- 187: agreement, both rejected, conflict and miss
- 201: a miss names its cause
- 213: the JSON form carries the outcomes, times and verdict
- 234: reports nearest-rank percentiles
- 246: is empty with no samples
- 259: counts shares, conflicts, misses and job times
- 283: has no share without a full-client accept
- 291: holds the summary, sessions with skips, and frames
- 323: refuses a report inside an input folder
- 335: allows a report in a separate run folder

### test/qualification/targeted_region_replay_test.dart

- 61: the targeted band never accepts what the full-client pass does not

### windows/capture/selftest.cpp

- 121: filter accepts target release with signed point
- 150: filter rejects other title
- 161: filter rejects non left release messages
- 176: filter rejects null foreground
- 184: filter skips own process without title read
- 206: hook proc always calls next hook
- 242: append returns without drain and keeps order
- 256: ring drops oldest and reports count
- 271: signal coalesces until drain
- 288: append after drain resignals
- 314: install failure reports error and ends thread
- 335: hook module is the module containing the procedure
- 349: overlong title is refused not truncated
- 369: all zero ignores fourth byte
- 381: all zero false for one colour byte
- 408: registry refuses fifth frame
- 450: exe name from toolhelp for own pid
- 475: guard requires exact no games confirmation
- 485: guard refuses when listing contains game
- 592: capture checks skip when not foreground
- 646: captures own window pattern and geometry
- 757: abi argument validation
- 788: real hook install and remove
- 825: hotkey registered with norepeat
- 838: hotkey second registration from another thread conflicts
- 853: hotkey unregistered at stop

### windows/capture/unittest.cpp

- 228: hotkey press over target window
- 248: hotkey press over another window
- 271: hotkey press over blackgrid
- 286: hook mouse release keeps its source
- 305: swap registers with norepeat and no modifier
- 316: hotkey two presses append two events in order
- 341: ring mixed sources drain in append order
- 366: hotkey press appends and signals without waiting
- 389: ring overflow across sources keeps newest 16 and counts 4
- 419: swap register a free key
- 432: swap key held elsewhere returns unavailable with the os code
- 446: api hotkey set while stopped returns not started
- 461: api unsupported key returns invalid argument
- 485: swap off unregisters
- 504: swap rebind registers new before releasing old
- 522: swap refused rebind keeps the old key
- 537: swap same key is a no op
- 547: request timeout reserves the slot until answered
- 593: request abandoned swap releases only the new key
- 631: request abandoned off keeps the current key
- 667: thread exit unregisters every hotkey id and completes a pending request
