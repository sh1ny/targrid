# Design

## Triage

| Trigger | Applies? | Evidence on 867fc9e |
|---|---|---|
| T1 Components | Yes | Settings drives the coordinator and recorder through AppServices, `lib/application/app_services.dart:227-247`. |
| T2 State | Yes | Recording has starting, on and stopping states, `lib/ui/settings/live_scan_settings.dart:115-136`. |
| T3 Concurrency | Yes | The reader awaits decode and consumption, `lib/application/scan_input.dart:217-254`. |
| T4 Boundaries | Yes | Vision opens a clock in another isolate, `lib/data/vision/vision_worker.dart:162-169`. |
| T5 Volume | Yes | Pending entries hold encoded bytes, `lib/application/scan_input.dart:94-103,176-195`. |
| T6 Risk | Yes | Existing private sessions belong to the player, `docs/adr/0015-opt-in-scan-frame-recording.md:47-50`. |

TIER: FULL

## Context

### Requirements before implementation

See proposal S1. M15 step 3a must:

1. Stop recording frames, including copies and captures made only for the writer. Remove its UI without touching saved files or changing how mouse and key scans work. Preserve history, decisions, timing consumers and Map.
2. Prove offline that only current, ordered arrivals enter the adapter. Keep cleanup out until the last reader releases. Measure pending encoded bytes before any live subscription.
3. Run owned images on the same monotonic time scale as live recognition without opening the capture DLL for vision timing. Keep native frame submission available for the current Scanner.

Who we defend against: nobody hostile. Account for bursts, files still changing or gone, a folder change during delivery or a scan, a failed reader, map and trader pictures without items, and Targrid's own cleanup. No protection from external file replacement. Never interact with the game.

Not building: a live screenshot subscriber, simultaneous inputs, a mode flag, trigger or packaging removal, new recognition or matching rules, a fix for half-covered titles, better exit-list reading, trader standing, the workspace redesign, first run, settings migration or deletion of recordings. No UI changes from the later steps. No release between 3a and 3c.

### Where the three changes meet

`lib/application/screenshot_intake.dart:268-286` delivers the raw arrival first, then checks the folder revision before issuing the ordered event. A raw listener can synchronously switch folders, which increments the revision and emits a binding change at `:296-311`. The adapter listens to both streams at `lib/application/scan_input.dart:160-175`. When that listener runs first, the adapter can stamp the old raw arrival with its *new* epoch. This is the hole to reproduce. No change to intake or its other readers is needed.

The native clock reads Windows QPC at `windows/capture/capture.cpp:254-263`. Both the caller and worker currently use the capture platform for time, `lib/data/vision/vision_service.dart:487-497` and `lib/data/vision/vision_worker.dart:162-169`. Only a ticket needs a registry, `lib/data/vision/vision_worker.dart:211-217`. The v3 latency reader rejects a missing boolean at `tool/qualification/scan_latency_report.dart:162-163` and excludes old true rows at `:244-245`.

## Decisions

### D1: Delete the recorder, not the existing readers

- **Choice:** Remove the producer and its UI together. No migration. Keep the existing wire format for timings. Serialize the literal `false` for `recording` in every new v3 line, including superseded scans. Do not retain a mutable flag or rewrite old logs.
- **Rejected:** Disabling the switch leaves pixel work and session plumbing available. Removing the JSON key makes otherwise valid scans malformed for the current reader.
- **Reversal cost:** medium
- **Important:** yes, removes a player control. The v3 shape is unchanged.
- **Chosen by:** user

Keep `_finish` as the one end path. It publishes synchronously before logging the decision and handles worker loss, `lib/application/scan_coordinator.dart:2831-2867`. Drop its recording-only return and call it in place of `_conclude`. Preserve `_run`'s `finally` and `_retire` for pending triggers at `:2468-2490`. Do not delete the ordinary fallback or the vision worker's frame release. Delete no user data, including partial sessions. `test/qualification/targeted_region_replay_test.dart:11,95,264` imports the recorder for a filename. Give that reader the literal `frames.jsonl` locally until 3c. No runtime compatibility layer.

#### Binding appearance

Mastermind `designs/targrid-m15-scan-ui/decisions.md` and `mockup.html` at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f` are binding. Their change 3 spans this split. Apply section 3 only here. Delete the recording toggle, its help, status, counts, folder, stop reason, semantics and the Scanner stop note. No stub, gap, notice or new string. Keep the exact release line in the proposal once. `live_scan_text.dart` also supplies the remaining state and key labels to Settings and the inspector at `lib/ui/settings/live_scan_settings.dart:73-110` and `lib/ui/scanner_inspector.dart:64-70`. Remove only the recording parts now. Delete the rest with their callers in 3b.

The mockup shows the later switch, not an intermediate Settings section. For these two deletions the planned view is the current view minus those elements. `test-map.md` defines the headless comparisons. Keep the current Settings order, navigation, status bar, diagnostics, Scan evidence, keyboard behavior and import text. In Live scan keep the rows in this order:

| Row | Explanation | State and control |
|---|---|---|
| Live scan | Read the item under the cursor while you play. | Existing toggle. Keep `Live scan is off`, `Live scan is starting…`, `Live scan is ready`, `Live scan is stopping…`, `Live scan unavailable: {reason}` with `unknown reason` fallback. |
| Scan key | The key that scans at the cursor. | Keep the 120 logical pixel picker, `Choose a scan key`, Off and F1 through F24. Enable only off or ready and not rebinding. Keep `{key} scans at the cursor`, `{key} unavailable: {reason} (mouse scans still work)`, `Scan hotkey off`, `{key} is used while live scan is on` and the existing error. |

Keep the warning, save error and `Timing log unavailable: {error}` below those rows, the latter only on failure. Keep the inspector's `{status}. Turn it on or off in the status bar or in Settings.` On Scanner the answer stays above the padded scrolling column. Why and Prices are side by side from 720 logical pixels of column width, stacked otherwise, followed by Scan evidence. Keep `EmberSpace.lg` padding and `EmberSpace.xl` gaps, colors, type and marks. See `lib/ui/scanner_screen.dart:73-107` and `lib/ui/live_scan_text.dart:10-34`. New UI choices go to the coordinator for Claude Opus 5.6 and owner approval, never to the builder.

### D2: Use the ordered event and the existing hold

- **Choice:** Subscribe synchronously once to `intake.events` before binding. Handle `ScreenshotIntakeArrival` with the existing synchronous retain and enqueue. Handle `ScreenshotIntakeBindingChanged` by advancing the epoch and releasing queued entries. Ignore baseline and scan end. Remove the raw subscription and its cancellation. Keep raw arrivals available to other listeners.
- **Rejected:** Comparing the folder when the raw callback runs cannot recover the source revision of an old arrival. A second watcher duplicates stable reads.
- **Reversal cost:** low
- **Important:** yes, the owner requires this boundary before 3b.
- **Chosen by:** user

Preserve each ID and UTC file time, order and shared bytes. No reopening files, newest-only reduction or waiting for scan end. Only the head decodes. Keep the post-decode and post-consumer epoch and close checks at `lib/application/scan_input.dart:148-159,225-253`. A stale success or error never reaches either callback. On close invalidate immediately, cancel the sole subscription, abandon queued entries without decoding and await the active consumer. Keep each release in the existing one-shot path, including enqueue failure. Do not clear the intake counts on rebind. Other readers have independent holds, `lib/application/screenshot_intake.dart:203-237`.

Measure, do not impose an arbitrary queue cap. Add one read-only test observation on `IntakeScanInput` that sums `entry.bytes.lengthInBytes` over the waiting queue on demand. No running counter, copies or production calls. A blocked test knows the active head size separately. Record the observed high water and the scale calculation in the build evidence. Neither the file limit nor a finite test implies a memory cap. A cap that drops an arrival would break the approved delivery rule.

### D3: Read Windows QPC directly

- **Choice:** Replace the vision-only capture platform factory and separate caller override with one sendable clock factory that yields a local tick reader in each isolate. Use the existing FFI dependency and `kernel32.dll` `QueryPerformanceCounter` directly. Keep raw ticks, not elapsed durations. Use the same factory for caller, worker and job context. Test factories capture only the shared fake clock address.
- **Rejected:** Independent stopwatches have different origins. A wall clock can jump. A new native export or package is unnecessary. The existing capture wrapper cannot run without the capture bundle.
- **Reversal cost:** low
- **Important:** no, the time base, ownership contract and wire values stay the same.
- **Chosen by:** agent

Use the system library lookup pattern at `lib/application/vision_self_check.dart:335-341` and `pubspec.yaml:20`. Cache the function per isolate. Keep the signed 64-bit output local, with no pointer crossing isolates or unowned allocation. Preserve the existing startup failure path for an unavailable clock, not a fallback clock or fabricated success. Keep the caller's lazy clock available for submissions answered before startup. Do not open a capture platform to get a frequency. Live conversion still uses the activation frequency at `lib/application/scan_coordinator.dart:2327,3170`. Only real frame handoff and recovery may resolve the registry. Remove obsolete platform parameters in one cut. Do not change the hook, workers' deadlines, native ABI, or the application's active scan source.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Prepare only | One cutover or dual inputs | medium | yes | user |
| D1 | Recording | Delete producer, retain files and v3 format | Hidden writer or broken old reader | medium | yes | user |
| D2 | Offline input | Ordered events and burst measurement | Raw callbacks or dropped frames | low | yes | user |
| D3 | Timing | Read the same Windows counter | Separate clocks or a new DLL | low | no | agent |

## Assumptions

None. The size and volume examples below are estimates, not measured runtime results.

## Carried constraints

- **C1:** Do not touch existing sessions. Kind: invariant. Destination: spec: specs/scan-frame-recording/spec.md → Requirement: No new frame recordings
- **C2:** Keep the v3 boolean until the timing format changes. Kind: invariant. Destination: spec: specs/scan-pipeline/spec.md → Requirement: Each finished scan is logged as one JSON line
- **C3:** Only ordered events survive the raw listener rebind check. Kind: invariant. Destination: doc comment: lib/application/scan_input.dart IntakeScanInput
- **C4:** Pending bytes have been measured, not capped. Kind: deliberate gap. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Pending encoded byte measurement
- **C5:** Owned images must not depend on the capture DLL. Kind: invariant. Destination: spec: specs/vision-worker/spec.md → Requirement: Answers carry monotonic stage timestamps

## Diagrams (FULL)

```mermaid
flowchart LR
  MouseOrKey --> Coordinator --> Capture --> Vision
  Coordinator --> DecisionFeed
  Coordinator --> TimingLog
  Intake --> Map
  Intake --> OfflineAdapter --> TestConsumer
```

```mermaid
stateDiagram-v2
  [*] --> Held
  Held --> Active: head
  Held --> Released: rebind or close
  Active --> Released: settle current or stale
  Released --> [*]
```

```mermaid
sequenceDiagram
  Intake->>RawListener: raw arrival A
  RawListener->>Intake: change folder
  Intake->>Adapter: binding changed
  Note over Intake: revision changed, suppress A
  Intake->>Adapter: ordered arrival B
  Adapter->>Intake: retain B synchronously
  Adapter->>Reader: await B
  Adapter->>Intake: release B in finally
```

```mermaid
flowchart LR
  QPC --> Submission
  QPC --> JobStart --> Evidence --> JobEnd
  Submission --> Answer
  JobEnd --> Answer
  Answer --> LiveTimeline
  TriggerQPC --> LiveTimeline
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation | Authority |
|---|---|---|---|---|
| Folder revision and reader counts | Intake | Binding and individual holds respectively | Advance revision without deleting counts | Intake, never the Scanner |
| IDs, epoch, pending bytes, active entry | Adapter | One subscription | Rebind or close abandons waiting entries, active releases on return | FIFO and current epoch |
| Native frame ticket | Service then worker | Until release or recovery | Existing generation check | Registry |
| Tick reader | Each isolate | Local clock use | End of isolate or service | Windows QPC, shared test control in tests |
| Reports and timing lines | Coordinator | Activation and log rotation | Existing supersession rules | Published report and appended v3 line |
| Old recordings | Player | Until player deletes | None in Targrid | Existing files |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Observer |
|---|---|---|---|---|
| Intake | File incomplete, gone or oversized | No unstable delivery, leave existing rescan policy intact | Only normal reconciliation | Existing screenshot status, no Scanner message |
| Adapter | Decode fails or consumer throws | Current failure goes to consumer or error callback, release then continue | No replay | Offline caller |
| Adapter | Binding changes or close begins | Discard queued work and suppress stale completion | No | Caller sees only current results |
| Vision | Clock or runtime cannot open, job fails, worker dies | Report startup or typed job failure, retain existing recovery for frame tickets | No automatic retry | Service caller, live status for live failures |
| Log | Write fails | Scanning continues | No new retries | Existing Settings error |
| App | Exits during work | No writer or durable queue, next start takes a fresh baseline | No replay | Player retains prior files |

## Resource Bounds (FULL)

| Resource | Bound | At limit | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Encoded inputs | Watcher default 64 MiB per file, `lib/data/screenshot_directory_watcher.dart:106,442-470`. No count cap on offline adapter. | Refuse oversized file before delivery. Retain one reference and hold per delivered entry. | No adapter timeout | For 1 MiB inputs and one active head, 10 or 100 arrivals leave 9 or 99 MiB pending. At the file limit that is 576 or 6,336 MiB pending. Do not allocate those examples. |
| Decode and transfer | One head, up to 8192 per side and 24 Mi pixels, `lib/data/vision/vision_image.dart:8-11,36-42`. At four bytes per pixel up to 96 MiB per packed image, plus decoder and admission copy at `lib/data/vision/vision_service.dart:275-281`. | Invalid image becomes decode failure | No new timeout | Serial, no decoded backlog |
| Worker | One active and one pending per service, ADR-0011 lines 17-21,41 | Existing supersession, overrun and close handling | 1.5 s deadline, 2 s close drain | More waiting or existing live supersession, no extra workers |
| Timing lines | 32 waiting, two 1 MiB files, `openspec/specs/scan-pipeline/spec.md:226-228` | Count drops and rotate | Asynchronous | Same caps, no recorder queue |

Offline bursts are controlled. Preserve every arrival rather than silently losing a result. Report measured exposure to 3b before live use. If a live limit requires changing delivery, stop for the owner.

## Flow & State Gaps (FULL)

Files that stabilize later arrive later. A folder change during decode skips consumption. During consumption it suppresses callbacks, not work already running. A hung consumer keeps its own hold. Close waits for it. No restart replay or disk queue. Identical names may remain excluded across bindings until the old reader finishes. Map retains its own newest-only rule. No player decision comes from an offline test.

## Mechanism Ledger (FULL)

| Mechanism | Build? | Reason | Reconsider when |
|---|---|---|---|
| Existing ordered events, epoch and holds | Reuse | A raw delivery can cross a folder change | Intake changes delivery guarantees |
| On-demand pending size | Test observation only | File count alone does not measure encoded bytes | Another owner can report the same queue |
| Direct system counter | Yes | The capture wrapper prevents owned-only startup | The platform exposes raw ticks without FFI |
| Separate watcher, spool, lock, background writer, retries, flag or memory policy | No | Duplicate ownership, private files or lost arrivals | Owner changes delivery requirements |

## Removal and change list

Paths below are relative to the named directory. `test-map.md` gives the named proof. The builder checks for remaining callers with the analyzer and the searches in R4. Do not put source or prose searches in tests.

| Area | Delete or change | Proof |
|---|---|---|
| `lib/data/` | Delete `scan_frame_recorder.dart` including writer isolate, file format producer, buffers and status. Remove `LocalPaths.scanFrames` from `local_paths.dart`. | R1, R4 |
| `lib/application/` | In `app_services.dart` remove both recorder options, construction, field, injection, path and disposal. In `scan_coordinator.dart` remove recorder option, status, setters, lifecycle calls, recording fields on `_Scan` and `ScanReport`, copies, handoff, extra capture, recording-only helpers and flags. Keep the literal in D1. | R1 to R4 |
| `lib/ui/` | Trim `settings/live_scan_settings.dart`, `settings/settings_section.dart` comment and `live_scan_text.dart`. Remove `RecordingStopNote` and its import from `scanner_screen.dart`. No edit to `scanner_inspector.dart`. | U1 to U3 |
| `test/` | Delete `application/scan_coordinator_recording_test.dart`, `data/scan_frame_recorder_test.dart`, `data/scan_frame_writer_test.dart`. Adapt `application/scan_coordinator_hotkey_test.dart`, `application/scan_report_test.dart`, `data/local_paths_test.dart`, `support/m1_harness.dart`, `support/m1_widget_harness.dart`, `ui/support/scan_ui_support.dart`. Remove recorder setup, writers, temp roots, old assertions and unused imports. | R1 to R4 |
| `test/application/` | Extend `scan_coordinator_flow_test.dart` for fallback abandonment. In `support/fake_scan_ports.dart:84-101,122-132,161-178` remove the recording-only pixel allocator, seed, views and lend log after dropping the hotkey test's pixel requests at `scan_coordinator_hotkey_test.dart:734,767`. Keep release tracking. Use the existing `app_services_scan_test.dart` guards. | R2, R3 |
| `test/ui/` | Adapt `live_scan_settings_test.dart`, `settings_page_test.dart`, `settings_page_flows_test.dart`, `scanner_workspace_test.dart`, `shell_test.dart`. Remove recorder-only flows. Preserve key, disabled and saving behavior for remaining controls, narrow layout, catalog and progress failures. | U1 to U3 |
| Offline intake | `lib/application/scan_input.dart`, `test/application/scan_input_test.dart`. Drop the raw listener. No new subscription in `AppServices`. | I1 to I3 |
| `lib/data/vision/` | Replace the platform clock in `vision_service.dart` and `vision_worker.dart`, update `vision_job.dart` clock comments. Keep the system clock helper local to this library. | V1 to V3 |
| `test/` | Replace `data/vision/support/clock_capture_platform.dart` with a sendable fake reader factory beside `FakeVisionClock` in `data/vision/support/holdable_vision_native.dart`. Migrate `data/vision/vision_service_test.dart`, `data/vision/inspection_job_test.dart`, `application/scan_coordinator_flow_test.dart`, `application/scan_pipeline_isolate_test.dart`. Keep capture factories used for actual frame tests. | V1 to V3 |
| `test/qualification/` | Drop clock-only fake platforms and bundle factories from owned-image jobs in `inspection_corpus_test.dart`, `inspection_fir_test.dart`, `inspection_recognition_test.dart`, `m2_vision_worker_test.dart` and `targeted_region_replay_test.dart`. Apply D1's filename change. Keep the independent capture-open check in `m2_vision_worker_test.dart` until 3c. | V1 to V3, R4 |
| Specs and prose | Apply the ten deltas listed in proposal.md at archive. During apply update `openspec/specs/scan-frame-recording/spec.md` Purpose to describe non-recording and preservation, not the retired producer. Update `DESIGN.md:676`, the affected component and decision rows in `openspec/architecture.md:94-101,236-245`, and retire the switch instructions in `docs/qualification/m2/CORPUS.md:111-150` and `docs/qualification/m4/PROTOCOL.md:41-45`. Preserve old format instructions for existing files. Leave historical evidence, previews, changelog, ADR files, README and PRODUCT alone. | R4, release check |

No persisted record preference exists, `docs/adr/0015-opt-in-scan-frame-recording.md:16`. Keep `liveScan`, `scanHotkey`, Map conflicts, import behavior, mouse trigger and waits. No dependency, lockfile, generated code, native target, packaging or CI skip change. The image decoder and FFI still have users. Keep `mise.toml:63`, `tool/qualification/build_corpus.dart`, the latency reader and their tests for existing data. The capture DLL and frame transport still serve the key and mouse. 3c owns their removal, targeted replay, packaging, skip inventory and final audit.

## Risks / Trade-offs

- Rollback: close Targrid and revert the preparation change before 3b. If dependent steps have landed, undo in reverse order. No schema or preference downgrade. Recording was session-only. An upgrade ends that session on normal exit. Existing files are neither resumed nor deleted. The saved Live scan state and key still apply on this intermediate branch. The release after 3c ignores those old settings. No lost historical log compatibility or irreversible file conversion.
- The owner accepted the partly covered title limit. Do not reopen it or infer a new recognition rule from a timing change.
- Size including removed lines: 9 tasks, 3 groups, 0 new and 10 changed capabilities. The recorder and three deleted test files account for about 93 KB alone. Budget 95 KB code, 140 KB tests, 0 generated and 105 KB planning, about 340 KB or 98,000 review tokens including context. The earlier 310 KB estimate allowed 75 KB for planning. The ten deltas, proposal, test map and design already use 67 KB before tasks, review, roadmap and archive. At the previous 65% overrun the revised total is about 561 KB and 162,000 tokens, below 1 MB and 250,000. Stop at 50% growth or a limit, before expanding the plan. Recount 3b after merge, not against the original combined estimate.

## ADRs

- **In force, constraining this change:** ADR-0010, 0011, 0012, 0013, 0014, 0016 and 0019 retain the current live path and raw QPC units. ADR-0020 still governs v3 and ADR-0049 as amended by 0072 governs cleanup. ADR-0015's producer and the capture-specific clock source in ADR-0011 are the two intentional departures during this unreleased interval. ADR-0020's recording condition is always false for new lines.
- **To record during apply:** none in 3a. Mark these transitions in the architecture index without editing accepted ADRs. The single replacement ADR belongs to 3b as assigned in the roadmap.

## Review scope

Ask first what an experienced operator would set up. A simpler standard solution meeting every requirement blocks custom machinery. Otherwise block only a concrete breach of this brief or a spec, harm by an in-scope actor in today's install, or a regression from main. Name the category and steps. List other notes once, do not fix or repeat them. Answer "what can we delete?" and flag anything not requested. No new table, job, lock, retry scheme, process, cache or config flag to close a finding. Stop and ask the owner about cutting the cause or accepting risk. Prefer library settings. Independent model family only. At most two design and three code rounds. From round two check only fixes and their effects. Escalate remaining blockers together at the cap. A code review must see the planned and built images and an honest difference list, not just tests.
