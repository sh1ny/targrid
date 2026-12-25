# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Intake, vision, selection and UI. See Context. |
| T2 State | Yes | Remove saved values; change latest-result and reader state. |
| T3 Concurrency | Yes | Folder replacement, cleanup, worker, disk and disposal. |
| T4 Boundaries | Yes | Preferences, owned pixels and timing JSONL. |
| T5 Volume | Yes | A burst has no count limit. |
| T6 Risk | Yes | Cleanup can move pictures. Avoid global input and disclosure of picture contents. |

TIER: FULL

## Context

Start only after merging main with part 2a, prepare-screenshot-scan-reader. Source ranges in the original evidence, reader decisions and inventory refer to main at 9a576e75a24695d0f69b3029f8913a8bcb44d724, before either part. Use that revision for those ranges. The split preserves decision, test and constraint IDs across both plans. The reader is now available offline. The old application input remains active until the single switch commit.

### Requirements before solution

2. Apply only the newest eligible answer, once, to ordinary selection, history, FIR and correction. Show what happened on failures. Use one save clock and one strict, private timing line per current completion.
3. Switch all app paths together, including startup with old settings. No mouse, key, capture or second input. Keep historical reads, recordings on disk and the unused DLL.
4. Match the approved screens and verify them headlessly. No release through part 4. In-play confirmation belongs to the owner.

**Who we defend against:** nobody hostile. Handle bursts, writing or vanished files, folder changes mid-scan, failed readers, map and trader pictures with no item and Targrid's own cleanup. No new filesystem trust or cross-process guarantee.

**Not building:** deletion of the disconnected coordinator, waits, triggers and remaining key types (part 3); native targets, DLL, packaging, ticket and targeted replay deletion or final bundle audit (part 4); trader standing or UI §§9–10, Scanner redesign, first run, better exit-list reading, half-covered titles with intact checked edges (known limit accepted by the owner), new recognition or matching rules, migration, recording cleanup, switches or a second reader.

**Review scope.** First ask “What would an experienced operator set up here?” and “What can we delete?” Name anything outside the brief. A simpler standard solution meeting every requirement blocks. Otherwise block only (a) a broken brief/spec requirement, (b) actual harm from the listed cases on today's install or (c) a regression from main. Name the category and concrete steps. List all else once as non-blocking, do not implement or raise it again. No new table, job, lock, retry scheme, process, cache or flag to settle a review finding. Stop and ask the owner, including cutting the cause or accepting the risk. Independent model family, at most two design and three code rounds; from round two inspect only fixes and their effects. Send unresolved blockers at the cap as one question, no extra round. Keep the size gate below. No owner approval by default.

### Evidence on the original main

- lib/main.dart:9-18 dispatches the UI or self-check. lib/application/app_services.dart:219-244 installs the old factories and feed; lines 407-420 activate after Map initialization; lines 538-560 await other close work before scanner disposal. lib/application/scan_coordinator.dart:1254-1276 defaults to real ports and lines 1916-1945 start the trigger and read the saved key.
- lib/application/scan_decision_feed.dart:63-108 has separate ID marks and clears an earlier offer before the acceptance fences. Lines 109-145 check mode, revision presence and item membership, then test synchronous application. lib/application/selection_controller.dart:209-255 projects before awaiting history. lib/application/scan_correction.dart:109-136 requires a matching rejection, text and candidates. lib/application/session_scan_state.dart:24-40 keeps an ID mark after clear.
- lib/domain/settings.dart:270-274,342-344,388-415 and lib/application/settings_controller.dart:241-275 persist or reserve the old key. lib/domain/map_shortcuts.dart:118-142 also checks it at load. lib/ui/scan_evidence_panel.dart:189-196 still teaches the key or switch. The recording change already landed (openspec/changes/archive/2026-12-23-prepare-screenshot-scan-switch/design.md:220-221); part 1 hands off activation and the remaining cuts in openspec/changes/archive/2026-12-24-prepare-screenshot-scan-reports/design.md:210-223.

Part 2a supplies the lazy reader and pacing (lib/application/screenshot_scanner.dart:265-292,301-357), index resolution and delivery (lines 359-449), and close (lines 479-520). Wire it once. Keep its failure handling, typed evidence and clock. The current reader calls the report callback before replacing its latest report (lines 408-433). Apply D2 below in the switch, including the claim before notifications.

### Standard options checked

Use the existing watcher, image decoder, verified worker, off-isolate title index, screenshot matcher, decision engine, hold counts, settings queue, theme and latency CLI. No external service, OCR replacement, new parser or scheduler. The remaining decision is when a report may change a selection. No directory-watch option knows any of those app facts.

Use the SDK and existing dependencies selected in part 2a, design §Standard options checked. Its pause, pool and clock comparison and Windows precision probe still apply. No new dependency or mechanism.

## Decisions

### D2: One run context and one saved-time order

- **Choice:** Reuse the required run context from part 2a for selection age, UTC completion and receipt. Compare the pair (modifiedAtUtc, arrivalId) once for every current report.
- **Rejected:** ID alone lets a late older file win. A separate watermark for acceptance lets a stale success overwrite a newer miss.
- **Reversal cost:** medium, affects shared tests and reporting.
- **Important:** yes, saves and outcomes define what players see and the benchmark.
- **Chosen by:** user

Make ScanDecisionFeed consume a ScreenshotReport synchronously instead of listening to a coordinator. Compare against the newest published evidence, retained for the run across rebind and epoch changes; consume the new pair before any notification. No separate replay path. A late report goes only to diagnostics history and logging. On a winning acceptance clear an older offer even when fenced. Check the receipt epoch against the current mode-transition and session pair, actual matched mode, revision presence and current catalog membership. Do not reject solely because a refresh retained the item under a newer revision. Use selectScan with the original FIR; a matching synchronous selection.scan is the success signal. Retain the session advance/clear and return rules. For a winning miss only consider the existing eligible correction, with the same epoch and matched mode fences. Never infer a new offer from a generic failure. Preserve dismissal, edit, manual and history semantics. The feed returns whether a decision took effect; it does not wait for history. Keep IDs for identity, not saved-time comparisons.

At current-result delivery, run that synchronous step, stamp decision only on success and publication for each current outcome, finalise once, then publish the coherent state and append timing.toLogMap with completion UTC. Use that same timing in Diagnostics. No provisional or duplicate lines. Keep newest evidence and the last accepted evidence separately from the eligible session return target; fenced acceptance is evidence, not advice. Recent rows are completion summaries (ID, name/reason, end, optional Total), not retained reports. Never resurrect an old decision on refresh.

### D3: Wire the existing reader once

- **Choice:** One app-scoped ScreenshotScanner owns the adapter, image service lifetime, index and evidence. AppServices creates it, passes the feed and log, and attaches before the first binding. Use the existing worker on demand and existing matching gates.
- **Rejected:** Converting the trigger coordinator in place keeps a route to capture. Eager startup loads vision even for an empty folder. A second worker duplicates native state.
- **Reversal cost:** medium. No new storage or service protocol.
- **Important:** yes, binds parts 3 and 4 to the owned-image path.
- **Chosen by:** agent

AppServices installs the feed, context, adapter and watcher pacing together, before mapSession.initialize, once even on repeated initialize. The constructor can attach synchronous subscriptions; no scan before the first watched arrival. At dispose mark closed, detach the feed and stop admission synchronously before the first await. Invalidate unread reservations and settle the adapter and service, then drain the log, Map and intake before closing dependencies. Preserve independent finally cleanup. UI listens to screenshot state and intake status, never starts a reader. No navigation or Settings rebuild renews the subscription.

### D4: One visible cutover

- **Choice:** Remove activation, preference handling and controls together. Follow the binding design in the deltas. Keep recording files intact.
- **Rejected:** A hidden switch still controls the player’s input. A second status action duplicates Screenshots. A preferences migration cannot restore key ownership safely.
- **Reversal cost:** high, lost preferences cannot be reconstructed after a write.
- **Important:** yes, changes the upgrade and all scan surfaces.
- **Chosen by:** user

The binding reference for changed regions is Mastermind `designs/targrid-m15-scan-ui/mockup.html` and `decisions.md` §§1–8 at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f`. Use existing theme roles in both rooms. The earlier change numbers in that file are not roadmap numbers. Apply §§1–8 only. Use the exact state tables in scanner-evidence and workspace-shell, together with the other UI deltas. Prefer jobRejection to its generic wrapper. Keep the explicit multipleWindows, incompleteName and imageDecodeFailed types. No new notice or candidate for those, noMarker, scaleOutOfRange or markerPeaksOverflow. Keep the old offer on a newer non-offer, without calling it the last scan. Use the usual 13 px regular body for next steps and earlier-item line. In Diagnostics, keep raw codes, never print raw paths or decoder internals in the open view. Subscribe to log failure status only where shown.

Four adjudicated differences from the drawing; decisions.md governs changed regions. List them on the comparisons, not as silent drift:

1. Keep the 352 px dock above 1080; at or below 1080 keep the initially closed overlay up to 86% of the column, not the drawing’s 210 px dock at 560. Inspector placement is not redesigned.
2. Keep the history icon and existing empty help (`No items yet.` and `Pick or scan an item to add it here.`). Only the pinned note goes.
3. Keep actual Logs status words (including `Logs watching folder`), not the sample `Logs · read just now`. §4 does not change Logs.
4. Shorten indices [1,3,4] sequentially as needed, then only [0] becomes a dot. Spacer before 2. The sketch shows three abbreviations at once, not a new fit algorithm.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Input | Atomic screenshot cutover | Dual mode | high | yes | user |
| D2 | Authority | One context, saved time then ID | Separate clocks or arrival order | medium | yes | user |
| D3 | Lifetime | One lazy reader | Convert trigger coordinator or start eagerly | medium | yes | agent |
| D4 | Upgrade | Remove controls and ignore keys | Hidden opt-in or migration | high | yes | user |

## Assumptions

- **A1:** Both private corpora, labels, catalog revisions and verified Release vision payload are available to the builder. Not checked because no private data or builds belong in planning. Depends on it: the entry check and 4.1. Verify before editing. Missing evidence blocks activation.

## Carried constraints

- **C1:** No app route into retired input, even during staged deletion. Kind: invariant. Destination: ADR 0073.
- **C3:** Saved-time order across every outcome, not report ID alone. Kind: invariant. Destination: spec: specs/scan-decisions/spec.md → Requirement: Newest saved screenshot controls publication
- **C6:** Occlusion with intact header edges can still mislead the reader. Kind: deliberate gap. Destination: spec: specs/screenshot-scan-input/spec.md → Requirement: Single inspect window
- **C8:** Capture artifacts stay unused until removal, not as a fallback. Kind: deliberate gap. Destination: ADR 0073.

## Diagrams (FULL)

T1. Application dependencies

```mermaid
flowchart LR
  Watcher --> Intake
  Intake --> Map
  Intake --> Scanner
  Scanner --> Vision
  Scanner --> Matcher
  Scanner --> Feed --> Selection
  Scanner --> Timing
  Scanner --> Evidence
```

T2. Application lifetime

```mermaid
stateDiagram-v2
  [*] --> Subscribed: before binding
  Subscribed --> Watching: initialize
  Watching --> Watching: rebind or change epoch
  Watching --> Closing: stop admission and detach feed
  Subscribed --> Closing: dispose
  Closing --> Closed: finish outstanding work
```

T3. Publication

```mermaid
sequenceDiagram
  Scanner->>Feed: Current report
  Feed->>Feed: Compare and claim newest pair before notification
  opt Winning and eligible
    Feed->>Selection: Apply once
  end
  Feed-->>Scanner: Decision applied or not
  Scanner->>Scanner: Finalise and publish
  Scanner->>Log: Append without waiting for disk
```

T4. Data boundaries

```mermaid
flowchart LR
  File -->|stable encoded bytes| Decode
  Decode -->|owned pixels| Worker
  Worker -->|bounded evidence| Report
  Report -->|session only| Diagnostics
  Report -->|allowlisted timing| JSONL
  JSONL -->|separate generations| CLI
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Winner and recent summaries | ScreenshotScanner | Run | Newer pair, bounded completion list | Final reports; claim pair before feed callbacks |
| Decisions, offers and return target | SelectionController; feed alone advances SessionScanState | Selection/session | Existing manual, dismissal and epoch rules | Current selection and separate session record |
| Preferences | Settings writer | Profile | Normal edits | Committed JSON without old keys |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| User changes context | Stale acceptance or correction | Retire authority, keep newest evidence, no replay | New picture | Existing earlier-mode/session notice |
| History | Write fails | Keep decision, report failure | No scan replay | Existing item feedback |

For the watcher, active holds, reader, index, timing log and shutdown use part 2a's ownership, failure and resource tables. In the app, decoder failures go to Scan evidence, template, worker and job failures to Evidence and Diagnostics, catalog failures to Evidence and item data status, and timing write failures to Diagnostics. Keep Screenshots and Game files for folder problems. Never publish late UI or log entries.

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Index, evidence and recents | One current snapshot build; at most newest and earlier accepted report; crop limit 256 KiB per entry (lib/data/vision/inspection_evidence.dart:16); ten pixel-free summaries | Replace on change, evict oldest summary | No new timeout | Constant retention except catalog size and in-flight work |

## Flow & State Gaps (FULL)

- A failed decode, unavailable reader or late save cannot change an eligible earlier decision. An accepted but unapplied result has no Total. A refusal or failure ends at publication even when only in recent history. No replay on restart; baseline again. History and log durability are independent, not a transaction.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why (harm nobody catches / expensive later) | Evidence that would change the call |
|---|---|---|---|
| One recency comparison and synchronous feed | Yes | Newer failed save otherwise loses to late success | Different owner definition of newest |

## Retirement inventory and proof

Paths below are the cut list, not a second implementation. Test IDs refer to test-map.md. Before archive, repeat the reachability and caller checks against the final tree, including package and relative imports, exports, parts, factory defaults, settings JSON and test helpers. Inspect every residual hit; no compatibility alias or skip. No automated test reads these documents.

| Area | Remove or change in this part | Keep and proof |
|---|---|---|
| lib/application/ | app_services.dart: remove coordinator import, constructor injections for capture, platform, waiter, settle and fallback, their defaults and startFromSettings. Replace vision injection with owned-only binding. Connect the part 2a reader per D2–D3. scan_decision_feed.dart and scan_correction.dart: drop AcceptedScanSource, pass reports, separate marks and markDecided callback. scan_result.dart: keep shared outcomes, retire live use of capture/trigger codes, superseded and pass-only fields. | Keep session_scan_state.dart identity dedup after the saved-time fence, selection_controller.dart, map_session_controller.dart and their epoch/FIR contracts. I1–I3, R1, A1–A3, D1–D3. |
| lib/application/scan_coordinator.dart | Cut settings dependency, live preference intent/saves, rebind state/errors/rollback, initial key registration, switch/setters, real openDefaultScanCapture, openDefaultScanPlatform, openDefaultScanVision, native platform/trigger wrappers and constructor defaults. Remove source interface if unused. The image adapter moved in part 2a. Keep capture and trigger ports out of it. Require explicit fake ports, loader and test activation/stop for the remaining isolated flow tests using the existing activation body. No application import even for a type. | Dormant pass timeline, trigger-only payloads and residual codes needed to compile isolated tests, waits, fake port adapters and input_trigger_source.dart until part 3. No new test mode in AppServices. A1–A3, isolated flow/wait/isolate/report tests. |
| Preferences | lib/domain/settings.dart remove liveScan and scanHotkey fields, defaults, copy, read/write and decode-only helpers. Keep any residual key enum only with dormant consumers. lib/domain/map_shortcuts.dart remove scanKey from conflict/fromJson and reserved-key check. lib/application/settings_controller.dart remove scanHolds, rebindScanKey and scan-specific writer paths. Correct obsolete local-input descriptions in lib/domain/import_preview.dart and lib/data/database.dart. | No database schema, forced rewrite or change to normal serialization of unrelated settings. Keep historical import fixture and lib/ui/import_dialog.dart wording. K1–K3. |
| lib/ui/ | Delete live_scan_text.dart and settings/live_scan_settings.dart. Cut SettingsSection.liveScan, icon, block, link, key picker, scanHolds and key warnings in settings/{settings_section,settings_page}.dart. Cut shell.dart switch failure strip (status-live-scan-error), shell_status_bar.dart live-scan item, _LiveScanCopy, _liveScanCopy, _liveWords, live-scan-state-dot and live shortening. Drop LiveScanNote and pinned container in scanner_inspector.dart. Remove retired imports or notes in scanner_screen.dart only if still present. | scanner_sections.dart layout stays. scan_evidence_panel.dart, labels.dart and correction_offer_block.dart: apply tables, remove window/trigger/pass and unreachable supersession labels, preserve reader labels. Keep scan-phase, use scan-log-status, scan-timing-received and pass-free vision/matching/total keys. U1–U8, D3. No second recording removal. |
| test/application/ | Delete scan_coordinator_hotkey_test.dart and scan_coordinator_lifecycle_test.dart after moving current equivalents. Drop obsolete trigger-only startup/decision assertions in app_services_scan_test.dart. Replace support/fake_accepted_scan_source.dart with direct report delivery; adapt support/fake_scan_ports.dart for isolated tests only. Update scan_coordinator_flow, scan_coordinator_wait, scan_pipeline_isolate, scan_report, scan_service_ports (_test.dart) for explicit ports, keeping relevant offline checks. | Update scan_correction, scan_decision_feed and scan_decision_precedence. Keep the reader tests from part 2a. Reuse support/screenshot_report_driver.dart. No duplicate test driver. Keep session, selection and Map tests. |
| Other tests | Delete test/ui/live_scan_settings_test.dart. Migrate test/support/{m1_harness,map_widget_harness,test_zone_holds}.dart, test/ui/support/scan_ui_support.dart. Use an ordinary queued settings save in place of rebind in the test-zone hold; preserve shell_quest_list_test.dart:723-732 ordering. Review/update test/ui/ stems command_palette, ember_surfaces, labels, latest_scan_card, map_floor_rail, map_help, scan_diagnostics, scan_evidence_panel, scanner_workspace, settings_page_flows, settings_page_shell, settings_page, settings_row, shell_status_bar, shell, shortcut_settings, shortcuts_sheet, scan_correction_card, scanner_screen, fir_controls and shell_quest_list where they drive retired inputs or assert old text. | Test map gives surviving assertions. Migrate test/{data/{legacy_import,scan_timing_log,vision/scan_image},domain/settings}_test.dart; test/qualification/{support/{scan_input,inspection_corpus},inspection_corpus_test,inspection_corpus_support_test,scan_latency_cli_test,scan_latency_report_test}.dart. Keep trigger_source_test.dart isolated. Strengthen test/data/{capture/capture_source_audit,vision/vision_worker_audit}_test.dart and retain ticket and template tests. |
| Dependencies, native and packaging | No pubspec, lockfile, generated code, native target, release entry or pinned runtime deletion. Remove the Dart dependency edges above, not the binaries. | windows/CMakeLists.txt:104-114 keeps add_subdirectory, install and hash sidecar. windows/capture/CMakeLists.txt:9-32 retains blackgrid_capture, blackgrid_capture_selftest and blackgrid_capture_unittest. Keep DLL, sha256, release checks, capture tasks and targeted_region_replay_test.dart until part 4. No execution of capture. A2 verifies absence from the running graph, not the package. |
| Specs and docs | Sync the 17 switch deltas and set the four Purposes by hand. Retire only the listed requirements; scan-triggers and inspection-capture describe the dormant test boundaries until parts 3 and 4, not permission to wire them. Update README.md:23,71-83,191-195,262-263, PRODUCT.md:24-53, DESIGN.md:584-586,644-683,714,876,896-897,972, openspec/architecture.md and the ADR index as described below. Remove stale startup, privacy, settings JSON, key reservation, trigger latency and status instructions. | Keep historical commands and limitations clearly dated, not a claim that the DLL is gone. Check links, privacy wording and Settings destinations manually. Preserve the exact one-time recording line from openspec/changes/archive/2026-12-23-prepare-screenshot-scan-switch/proposal.md:51-57; do not duplicate it. |

Data and tool cuts already in part 2a stay in place. Data-only capture_frame, capture_failure and capture_snapshot types are permitted transitively until part 4. No capture_native, capture_service, input_trigger_source, capture_policy or hook factory reachable. Keep v2/v3 CLI and old file rotation. A2, A3, L1–L2.

## Size gate

5 tracked tasks in 2 groups. No new capabilities, 17 changed. Estimate against main after part 2a, excluding the identical reader files. Count deleted lines, fixes, evidence, docs, planning files at their archived destination, archive metadata and synced specs. Count the plan once in the net diff. No private artifacts. Review tokens are bytes divided by 3.5 plus 4,500, rounded up.

| Production bytes | Test bytes | Generated bytes | Plans, docs and sync bytes | Total bytes | Review tokens |
|---:|---:|---:|---:|---:|---:|
| 115,000 | 220,000 | 0 | 365,000 | 700,000 | 204,500 |

The estimate includes the old tests and coordinator code that must go. The old hotkey/lifecycle tests alone cost 60.6 KB, other measured test blocks include 10.8 KB live settings, 30 KB evidence/diagnostics, 20.4 KB helpers and 16.6 KB services. Selected coordinator cuts cost 18.1 KB before integration. Part 1 came in at 275 vs 361 KB; earlier builds grew 18% and 65%. The 17 deltas, scenario table, test instructions, proposal, design, review, manual Purpose edits and synced deletions are in the planning allowance.

Before and after each group and before committing, project the complete base-to-archive patch including untracked work and work left. Stop and ask the owner before 859,250 bytes (the earlier of 50% growth and 859,250 bytes), any smaller actual prompt limit, 250,000 review tokens, 1 MB, more than 40 tasks, eight groups or three new capabilities. Do not rely on a larger tool ceiling. No split, waiver or partial cutover on the builder's authority.

## Risks / Trade-offs

- **Upgrade:** even if Live scan was off, the watched folder now supplies item scans. Existing files are baseline only. No configured/discovered folder means no scans. Ignore old switch and key silently, never bind or reserve the key. It is an ordinary Map choice. Recording was session-only; ignore any stray old flag. No recording message. Leave scan-frames untouched. No release before the later removals.
- **Rollback:** stop Targrid. Revert the switch group and its dependent documentation together or restore the complete previous build, never mix DLLs and executables. No schema downgrade. Untouched old preferences can reactivate capture in an old build; check them before reuse. A subsequent settings write drops those values permanently. Restore a pre-update settings backup or reselect the old switch/key explicitly if returning, checking Map conflicts. Old tools may not understand v4; retain the logs. No hidden fallback.
- **Latency:** pay cold startup once and include backlog, even on a miss. Report any measured p95, including failure or insufficient data. Never make a slower machine fail correctness tests. The precision probe does not qualify the app. A backwards clock step can hide newer screenshots until time catches up or the app restarts. A slow or unresponsive disk may delay the batch; no automatic deletion or weaker hold.
- **Design fidelity:** test-map.md V describes the side-by-sides. Any additional difference needs a fix or explicit owner decision. No code-only visual sign-off.

### Owner only, in play at M15 close

1. With the game and Targrid running under your control, check the Screenshots folder. Open one unobstructed inspect window off centre and take a game screenshot. Check the name, FIR, answer and history once. A click alone must not change the answer.
2. Take two pictures quickly, then one map-only picture and one with two inspect windows. Check the newest explanation, earlier item label, unchanged advice and Map panel. Check a covered title only when its missing edge is apparent.
3. Check Diagnostics against a new picture. Collect at least 20 timed answers and report the screenshot p95 against 300 ms using the local report. Share counts and times only. Record unverified until the owner reports it, never an agent-run game check.

## ADRs

- **In force, constraining this change:** see openspec/architecture.md:235-245,265 and docs/adr/0072-in-process-screenshot-read-holds.md. Keep ADR-0017 selection/history and 0018 correction except for the source and ID-mark mechanisms superseded below, 0040 FIR evidence and 0048/0049 as amended by 0072 for cleanup. The 3a and part 1 handoffs are covered by staged ADR 0073 from part 2a.
- **At cutover:** apply docs/adr/0073-screenshot-only-scanning.md without editing it. Update architecture index, graph, ownership, runtime, privacy and budgets in the same commit. Supersede 0010 (input/capture), 0014 (waits), 0015 (recording, already withdrawn), 0016 (target band) and 0019 (global key). Amend 0012 and 0013 for owned full images, one serial subscriber, hold lifetime and saved-time order. Partly supersede 0017 (only the `AcceptedScanSource` listener and consumed-report mark) and 0018 (only `AcceptedScanSource.latest` and the separate offered mark), replacing them with synchronous report delivery and one saved-time order. Keep their epoch, mode and catalog fences, selection ownership, manual history, and the rule that a correction never advances the accepted scan. Mark both rows in the architecture index accordingly. Reconcile 0011: retain warm worker, deadlines, ownership and raw QPC ticks from the independent Windows clock, not the capture DLL. Reconcile 0020: v2/v3 remain historical, new lines are v4, save-to-answer rather than trigger-to-pass. Preserve FIR gates, not the retired targeted geometry. No accepted ADR edits. Document the temporary inert Dart and native remnants and which later part removes each.
