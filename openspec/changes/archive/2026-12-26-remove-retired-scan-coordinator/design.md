# Remove the retired scan coordinator

## Triage

| Trigger | Applies? | Evidence on 21c1c58 |
|---|---|---|
| T1 Components | Yes | The retired owner imports capture, input and vision, `lib/application/scan_coordinator.dart:16-25`. |
| T2 State | Yes | Delete activation, pending work and stage state, `lib/application/scan_coordinator.dart:948-1003`. |
| T3 Concurrency | Yes | Remove the settle and fallback waits, `lib/application/scan_coordinator.dart:1685-1687,1731-1733,1784-1796`. |
| T4 Boundaries | Yes | Two offline comparisons use the old vision adapter, `test/qualification/inspection_corpus_test.dart:278-288,398-416`. The writer still has a non-v4 branch, `lib/data/scan_timing_log.dart:170-176,190-192`. |
| T5 Volume | Yes | The writer counts overflow and rotates files, `lib/data/scan_timing_log.dart:97-104,135-148,201-207`. |
| T6 Risk | Yes | A lost assertion could hide an incorrect decision or leak extra log fields. See `lib/application/scan_decision_feed.dart:55-74` and `lib/application/screenshot_report.dart:98-103,122-128`. |

TIER: FULL

## Context

See proposal.md for scope and test-map.md for the file, type and test inventory. Locations refer to main at 21c1c58, before deletion. `AppServices` already gives the feed and timing log to `ScreenshotScanner` and starts it, then closes the reader before the log (`lib/application/app_services.dart:222-258,556-573`). The old coordinator requires explicit ports (`lib/application/scan_coordinator.dart:1124-1145`). Removing it cannot be a runtime input switch. The risks are a dangling test import, lost evidence on the live path and a spec that promises a Dart trigger consumer.

## Decisions

### D1: End the deletion at the Dart stream

- **Choice:** Delete the stream and its listener, not the native interface. The stream attached per-listener drops (`lib/data/capture/input_trigger_source.dart:53-60,165-185`). The native drain returns a separate count (`windows/capture/capture.h:119-123`, `lib/data/capture/capture_native.dart:560-569`). Scope `scan-triggers` to the latter. Keep the event layout and decoder tests without the source fixture. The DLL still exports start, stop and key status results (`windows/capture/capture.h:20-32,109-136`).
- **Rejected:** Splitting `CapturePlatform` would force changes to the platform and both fakes for an interface that leaves in part 4. The retained platform binds the exports together (`lib/data/capture/capture_native.dart:235-249,354-379`), and native qualification still calls them (`test/data/capture/capture_native_qualification_test.dart:72-114`). No items change parts.
- **Reversal cost:** Low. Restore one deletion group before part 4.
- **Important:** no. Implements S1 without changing the ABI or a player control.
- **Chosen by:** agent

### D2: Use the existing image port directly

- **Choice:** Have both comparison callers pass the same service to `scanImageReader`. Its lifecycle and `submitImage` delegate to the same methods as the removed adapter (`lib/application/screenshot_scanner.dart:57-59,74-122`, `lib/application/scan_coordinator.dart:886-942`). Move the real worker pixel check. Keep image and matcher fakes in their existing file.
- **Rejected:** A compatibility export or wrapper would leave two names for one operation. The only other helpers exported from the coordinator already live in the screenshot owner (`lib/application/scan_coordinator.dart:35-39`, `lib/application/screenshot_scanner.dart:27-57`).
- **Reversal cost:** Low. Test imports and two calls.
- **Important:** no. No change to a reader or comparison input.
- **Chosen by:** agent

### D3: Delete the legacy writer, leave the reader alone

- **Choice:** Remove `ScanReport.toLogLine` and the non-v4 overflow decoration. Encode the queued map unchanged. Keep counting drops in memory. The app supplies only the five v4 keys (`lib/application/screenshot_scanner.dart:464-472`, `lib/application/screenshot_report.dart:122-128`). The offline reader skips and counts v1 as unsupported, gives v2 proxies and uses non-recording v3 verdicts separately from v4 (`tool/qualification/scan_latency_report.dart:244-261,350-377,473-475`, `test/qualification/scan_latency_report_test.dart:126-140,162-195,410-443`).
- **Rejected:** Rewriting log files or accepting v1 samples would change existing results. Leaving a dormant writer would retain the obsolete reset semantics.
- **Reversal cost:** Low. No on-disk rewrite.
- **Important:** yes, the owner requires unchanged historical format handling.
- **Chosen by:** user

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Dart deletion only | Combined native removal | Low | yes | user |
| D1 | Cut | Remove stream above native drain | Split platform | Low | no | agent |
| D2 | Comparisons | Use existing image adapter | Compatibility wrapper | Low | no | agent |
| D3 | Timing | Remove old writer only | Migrate logs or interpret v1 | Low | yes | user |

## Assumptions

None

## Carried constraints

None

## Diagrams (FULL)

T1. Only the upper path serves the app. The lower path stays isolated for part 4.

```mermaid
flowchart LR
  Intake --> ScreenshotScanner --> ScanDecisionFeed
  ScreenshotScanner --> VisionService
  ScreenshotScanner --> ScanTimingLog
  NativeTests --> CapturePlatform --> DLL
```

T2. Delete the entire retired lifetime, not just its start method. Stage names come from `lib/application/scan_coordinator.dart:974-990`.

```mermaid
stateDiagram-v2
  [*] --> waiting
  waiting --> capture
  capture --> vision
  vision --> matching
  matching --> waiting: fallback
  matching --> [*]
```

T3. The surviving success path uses `lib/application/scan_input.dart:301-317,383-417,692-696` and `lib/application/screenshot_scanner.dart:410-473`.

```mermaid
sequenceDiagram
  Intake->>Scanner: Held arrival
  Scanner->>Vision: Owned image
  Vision-->>Scanner: Recognition
  Scanner->>Feed: Current report
  Feed-->>Scanner: Applied or not
  Scanner->>Log: Enqueue, no disk wait
  Scanner-->>Intake: Release hold
```

T4. D3 keeps reading and writing independent.

```mermaid
flowchart LR
  Scanner --> V4 --> Report
  OldLogs --> Report
  Report --> SkippedV1
  Report --> V2Proxies
  Report --> V3Verdicts
  Report --> ScreenshotFigures
```

## State & Ownership (FULL)

| State | Owner | Lifetime and invalidation | Authoritative copy |
|---|---|---|---|
| Activation, pending trigger, wait, pass, key and listener | Deleted | No replacement or migration | None |
| Held bytes, receipt and generation | Intake adapter | Release waiting entries on rebind and active entry in `finally`, `lib/application/scan_input.dart:334-369,383-417` | Original receipt, not dequeue time |
| Reader and index | ScreenshotScanner | One start attempt per scanner. Replace the cached future when the snapshot changes, clear on missing snapshot, `lib/application/screenshot_scanner.dart:305-314,372-393` | Reader and snapshot captured for matching |
| Latest evidence and summaries | ScreenshotScanner | Run, newest save then arrival, `lib/application/screenshot_scanner.dart:420-462` | Latest report, last eligible acceptance and pixel-free summaries |
| Decision order | ScanDecisionFeed | Run, claim before callbacks, `lib/application/scan_decision_feed.dart:52-74` | Feed's newest pair |
| Pending lines, drop count and status | ScanTimingLog | One log instance, no reset on a successful write after D3, `lib/data/scan_timing_log.dart:115-148,169-198` | In-memory count and status, files for written timings |

## Failure & Visibility (FULL)

| Component | Failure and recovery | Retry | Who finds out |
|---|---|---|---|
| Removed consumer | Residual imports fail analysis. Migrate the caller, never restore a shim. | After correction | Builder and CI |
| Screenshot reader | A bad image fails that scan. A lost reader stays unavailable. See `test/application/screenshot_scanner_test.dart:399-447`. | Next good image after decode failure, no worker respawn | Scanner |
| Matching and feed | Failed build retains evidence. A throwing callback cannot roll back the saved pair, `test/application/screenshot_scanner_test.dart:232-255,1182-1185`, `lib/application/screenshot_scanner.dart:424-445`. | Changed snapshot or next current arrival | Report or debug log |
| Log | Write failure changes status, not publication. Next append can recover, `test/data/scan_timing_log_test.dart:226-250`, `test/ui/scan_diagnostics_test.dart:183-205`. | Next append, no replay | Diagnostics |
| Private comparison | A failed reader or missing case blocks delivery. Do not edit the baseline. | Only after fixing the cause | Owner receives counts only |

## Resource Bounds (FULL)

| Resource | Bound and action | Timeout | At 10x / 100x |
|---|---|---|---|
| Screenshot and vision | One active payload with producer pacing. Waiting names grow with the batch, not another queue of images. No dropping to meet a latency target. | Existing 1.5 s job deadline and 2 s drain, `docs/adr/0073-screenshot-only-scanning.md:17-18,25-26` | More names and longer waits, no extra workers |
| Index and reports | One snapshot future, latest and last accepted reports, newest ten summaries, `lib/application/screenshot_scanner.dart:221,243-262,379-384,452-462` | No added timeout | Replace index and evict older summaries |
| Timing | One write, 32 waiting, two files up to 1 MiB each. Count excess, oversized or unencodable entries. Rotate before crossing the limit, `lib/data/scan_timing_log.dart:86-105,139-165,175-188,201-207`. | Default close drain one second | More rotations or drops, same queue and strict fields |
| Removed path | No pending trigger, wait timer, capture request or pass report in Scanner | None | No work |

## Flow & State Gaps (FULL)

Rebind and close suppress stale callbacks and settle holds (`lib/application/scan_input.dart:303-315,430-444`). Older completions cannot replace a newer answer. A crash can lose queued diagnostics, not create a second scan source. Startup ignores old keys (`test/application/app_services_scan_test.dart:21-30`, `test/domain/settings_test.dart:149-175`). Reverting this PR alone cannot reactivate mouse input. No partial native migration or installed data change.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Reason | Evidence that would change the call |
|---|---|---|---|
| Existing image port, sealed switches, analyzer and offline tests | Reuse | D2 already covers every retained operation. No new functionality needs a package. | A surviving frame submission in a comparison would stop the cut. |
| New adapter, listener, flag, retry, log converter or audit framework | No | None helps delete code. Existing graph tests already traverse exports and guard the live reader, `test/data/capture/capture_source_audit_test.dart:291-333`, `test/data/vision/vision_worker_audit_test.dart:34-69`. | A changed product requirement needs owner approval. |

## Risks / Trade-offs

- Deleting a mixed test file could silently discard the only image or native-layout proof. Move those checks first, then delete the old fixtures. A stale test collector must change in scratch, never in the frozen folder.
- Current architecture misdates the capture worker removal (`openspec/architecture.md:93,198`). Correct it rather than widening this change. A packaged but unreachable DLL remains a known limitation until part 4. No release in between (`openspec/roadmap.md:47,71-73`).

## ADRs

ADR 0073 already orders this cut and reconciles 0011, 0012, 0013 and 0020 (`docs/adr/0073-screenshot-only-scanning.md:5-6,16-21`). No new decision binds a future change. No ADR text, supersession or amendment. Update the index only. The older implementation strategy is historical (`openspec/architecture.md:3`).

## Size and stop rule

Estimated final main-to-archive patch in bytes, including removed lines, prefixes, context and headers. Count the plan once at its archived path, plus synced specs and manual Purpose changes. Tokens round up `bytes / 3.5 + 4,500`. The second row estimates the next change, not work authorized here.

| Part | Tasks / groups | New / changed capabilities | Code and tools | Tests | Generated | Plan, review, docs, archive and sync | Total | Review tokens | Stop at bytes |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 3 | 9 / 3 | 0 / 2 | 95,000 | 160,000 | 0 | 85,000 | 340,000 | 101,643 | 510,000 |
| 4 estimate | 18 / 5 | 0 / about 7 | 175,000 | 260,000 | 0 | 185,000 | 620,000 | 181,643 | 859,250 |

Part 3 starts with 74,260 bytes of Dart and 110,505 bytes of test files to remove or redistribute, measured with LF on main. Allow for shared-file edits and moved checks. Part 4 starts with about 119 KB under `windows/capture/` including native tests, 119 KB of remaining Dart capture and tests, and 37 KB of targeted replay. Budget the rest for mixed vision and qualification files, packaging, audit, planning and sync. Recount after part 3.

Before each group and before review, project the final diff including outstanding work. Stop and ask at 50% growth or 859,250 bytes, whichever comes first, or sooner if the actual reviewer cannot fit it. Also stop for more than 40 tasks, eight groups, three new capabilities, 1 MB or about 250,000 tokens. The owner decides any split or waiver.
