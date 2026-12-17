# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Installer calls store/writer and worker; controller consumes the install result. |
| T2 State | No | No disk state or progress transition changes. |
| T3 Concurrency | Yes | Download batches and a preparation isolate settle before publication. |
| T4 Boundaries | Yes | The install result is shared by the controller, fixture helpers and qualification. |
| T5 Volume | No | New failure data is bounded by the fixed map inventory per run. |
| T6 Risk | No | No authority, retention or publication rule changes. |

TIER: FULL

## Context

The owner approved using Orca's precreated `feat/record-artwork-install-failures` branch on 2026-12-17 after the branch gate stopped on non-main. It was clean and had zero commits ahead of or behind `origin/main` at `31f709ad9976b09ad740f201274385957e527e60`. The approval covers the branch only.

The installer currently returns status separately from mutable `lastError`, and emits map failures only through progress (`lib/maps/runtime_artwork_install.dart:38-55`, `:148-175`). Its controller maps those to player-facing feedback (`lib/application/runtime_map_artwork_controller.dart:177-205`). Startup already uses `debugPrint` for local storage diagnostics (`lib/application/app_services.dart:393-394`). The store accepts an injected directory rename and publishes only by renaming a complete staged generation (`lib/maps/runtime_artwork_store.dart:104-108`, `:358-410`); an existing test injects a refusal and checks the older Factory identity survives (`test/maps/runtime_artwork_store_test.dart:97-126`). The preparation worker returns typed exceptions after exit, preserving filesystem error codes (`lib/maps/runtime_artwork_prepare.dart:166-202`). The source worker can perform concurrent cache reads and writes (`lib/maps/runtime_artwork_download.dart:84-125`).

`MapDiagnostics` already observes services using `ListenableBuilder` and renders its status as a column of plain `Text` (`lib/ui/map_diagnostics.dart:72-80`, `:102-116`, `:159-178`). Settings composes Map inputs before Scans and Data sources in `lib/ui/settings/settings_diagnostics_body.dart:24-35`.

No Targrid handle was shown to remain under staging at rename. Output writes await `writeAsBytes`; the installer awaits the preparation isolate's result and exit (`lib/maps/runtime_artwork_prepare.dart:65-71`, `:169-194`, `:210-222`). The writer awaits the receipt write and fully walks the stage before rename (`lib/maps/runtime_artwork_store.dart:368-370`, `:416-422`, `:547-561`). Dart 3.14.3's Windows directory listing unwinds its search handles before reporting completion (`runtime/bin/directory.cc`, `ListNext`, and `runtime/bin/directory_win.cc`, `DirectoryListingEntry` destructor). The profile lock and map lease files are not below staging (`lib/maps/runtime_artwork_store.dart:118-119`, `:203-206`, `:243-251`). The test child holds a published generation's separate lease and does not change its working directory (`test/maps/runtime_artwork_store_test.dart`, search `Process.start`). `openfiles /query` could not enumerate local handles because local tracking was disabled; its remote query was denied. The observed error 5 does not name a process.

## Decisions

### D1: Return failure details with the run

- **Choice:** Return an immutable outcome containing status, existing stop message and the first failure. Each failure holds only a fixed step, an optional admitted map ID and an optional OS code. The controller writes the safe fields to the existing `debugPrint` stream once per settled run; it keeps rendering the same messages as before. Once the installer starts, every `Exception` that ends the run, including one from a ready callback or writer close, settles as a stopped outcome. A cleanup or writer-close failure is kept only if no earlier failure was kept. The controller records a plan-load failure with a fixed plan-loading step, no map and any OS code. Record codes from typed OS errors, including filesystem and socket errors, without parsing their messages.
- **Rejected:** Rely on progress or mutable last-run diagnostics; progress can omit a run-wide refusal and a later run could replace mutable state before a consumer reads it.
- **Reversal cost:** Low.
- **Important:** No.
- **Chosen by:** Agent.

### D2: Attribute failures where the operation runs

- **Choice:** Track the sequential installer step and map locally; use operation-scoped attribution for concurrent cache callbacks, candidate verification inside the preparation worker and narrower store lease failures. Preserve expected lock contention and fallback. Send operation-local failures to one run-owned first-failure recorder before cleanup can mask them. A later exception may still determine the existing stop status and message. Preserve existing stop-versus-continue decisions and UI copy. A deferred prune failure keeps the map whose old generation or lease could not be removed, and uses the cleanup step even when the next map's publish raises it (`lib/maps/runtime_artwork_store.dart:347`, `:416-428`, `:443-450`). If no later map publishes, the run still completes; the cleanup error is recorded if it was the first failure.
- **Rejected:** Infer the step from progress or exception text; progress groups multiple operations and cannot identify concurrent cache writes.
- **Reversal cost:** Low.
- **Important:** No.
- **Chosen by:** Agent.

### D3: Exercise the real writer with an injected rename refusal

- **Choice:** Extend the existing rename seam and synthetic tests. Fail a named replacement after an earlier map publishes, verify the previously installed generation is still readable and no candidate is exposed, then explicitly retry and count requests for its already cached sources. Check result and expected ready map IDs at all test and qualification callers; partial fixture installs assert their intentional failures, not universal success.
- **Rejected:** Open a real Windows handle to reproduce the symptom; that introduces OS-sharing dependencies without improving the proof of installer behavior when rename fails.
- **Reversal cost:** Low.
- **Important:** No.
- **Chosen by:** Agent.

### D4: Keep one latest failure record in the artwork controller

- **Choice:** On settlement, the controller sends the first safe failure record to the existing log and retains that record as the latest failed install in the session. Map inputs listens to the artwork controller alongside its existing services and conditionally renders the last row as plain `Text`, using the map label and fixed step words. End-of-run notification updates an already open section. For an unknown map omit the map part; when the OS code is absent omit the Windows error clause.
- **Rejected:** Read the console log from Settings or persist a second copy, which needs parsing or storage and can disagree with the logged record.
- **Reversal cost:** Low.
- **Important:** No; the owner chose the visible behavior in S2 and delegated its mechanics.
- **Chosen by:** Agent.

### D6: Drain the preparation worker before deleting its stage

Cancellation sends a stop request rather than killing the isolate. The worker yields and checks for a stop before starting file operations and at their boundaries, including cached inputs. If a file is already open, its operation and close settle before the worker exits. The installer waits for the real exit before removing the unpublished stage. An early or repeated stop has the same result as one stop; an actual failure still reaches Diagnostics. There is no deletion retry.

The Windows runner quits on close; Flutter disposal starts service shutdown without awaiting it in the widget. Settings has no install Stop button or in-place profile switch. Service disposal still drains the worker before releasing its dependencies. Do not add a timeout that kills a worker holding a file.

### D5: Bound and cancel retries at the publication rename

- **Choice:** Keep verification, the private stage, the profile writer and applicable leases in place. Retry just `Directory.rename` on Windows errors 5 and 32, using one writer-wide sequence of 50, 150, 350, 750 and 1,200 ms waits (2,500 ms total). At refusal and again before a reattempt, require an absent destination and a directory at the stage path without following links. If a check fails or a stop has been requested, report the most recent refusal. A requested stop or expired deadline stays in effect for the writer run: check it before starting a wait and, after the path checks, immediately before each reattempt. Stopping during a wait completes it at once. A move already in progress may finish; a successful move creates no failure record. Tests inject the timer, rename and Windows check. Another window's writer admission is non-blocking, and the change adds at most 2,500 ms of scheduled delay per writer run, excluding the filesystem calls themselves.
- **Rejected:** Retry the whole publish or reinstall the map; that repeats verified work and lengthens the writer hold.
- **Reversal cost:** Low.
- **Important:** No; the owner chose the behavior in S3 and delegated the bounds and mechanics.
- **Chosen by:** Agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Deliberate cancellation | No cancellation failure; keep any preceding storage error | Log deliberate stops as errors | Low | Yes | User |
| S2 | Diagnostic visibility | Last failure in Map inputs and existing log | Console only | Low | Yes | User |
| S4 | Failure selection | Keep the first real failure per install | Later errors replace the first | Low | Yes | User |
| S3 | Temporary Windows move refusal | Bounded retry only at the move | Leave the refusal unfixed | Low | Yes | User |
| D1 | Failure ownership | Return with status, log in controller | Mutable diagnostics or progress only | Low | No | Agent |
| D2 | Failure attribution | Attribute at operation boundaries | Infer from progress or text | Low | No | Agent |
| D3 | Regression seam | Inject the real writer's rename | Depend on Windows handle sharing | Low | No | Agent |
| D4 | Display ownership | One controller record consumed by Map inputs | Parse the log or persist another copy | Low | No | Agent |
| D5 | Retry boundary | One cancellable writer-wide move budget | Retry the complete publication or install | Low | No | Agent |
| D6 | Worker cancellation | Drain the current file before exit | Kill the worker immediately | Low | Yes | User |

## Assumptions

- **A1:** The original failures may have been caused by a rename refusal. The reported observations and forced reproduction do not prove that cause. No decision or task depends on it.

## Carried constraints

- **C1:** Log only admitted map IDs, fixed step labels and optional numeric codes; never log raw exception text or paths. Kind: invariant. Destination: spec: specs/prepared-map-packs/spec.md → Requirement: Artwork installation records the failed step.
- **C2:** Attribute a failure where its operation runs, before cleanup can mask it. Attribution must not change the exception type that decides stop or continue, or the text shown to players. Kind: invariant. Destination: doc comment: `lib/maps/runtime_artwork_install.dart` `RuntimeArtworkInstaller.install`.
- **C3:** A prune failure after the last publication leaves the run complete even when reported. Kind: deliberate gap. Destination: doc comment: `lib/maps/runtime_artwork_store.dart` `RuntimeArtworkWriter.publish`.
- **C4:** The optional Diagnostics line uses the same safe record as the log and is session-only. Kind: invariant. Destination: spec: specs/prepared-map-packs/spec.md → Requirement: Map inputs shows the last artwork installation failure.
- **C5:** Retry only the publication rename on eligible Windows refusals, without repeating verification or cache writes. Kind: invariant. Destination: spec: specs/prepared-map-packs/spec.md → Requirement: Windows artwork publication tolerates a temporary move refusal.
- **C6:** Never kill the preparation worker while it may hold a file, even on a timeout. Kind: invariant. Destination: doc comment: `lib/maps/runtime_artwork_prepare.dart` `RuntimeArtworkPreparation.cancel`.

## Diagrams (FULL)

T1 — components:

```mermaid
flowchart LR
  C[Artwork controller] --> I[Installer]
  I --> W[Store and writer]
  I --> P[Preparation worker]
  C --> D[Existing app diagnostics]
```

T3 — ordering:

```mermaid
sequenceDiagram
  participant I as Installer
  participant C as Cache callbacks
  participant P as Preparation isolate
  participant W as Writer
  I->>C: Acquire sources concurrently
  C-->>I: Batch settles
  I->>P: Prepare and verify
  P-->>I: Result and exit
  I->>W: Publish complete stage
  W-->>I: Commit or report refusal
```

T4 — result boundary:

```mermaid
flowchart LR
  R[Run result] --> A[Status and existing stop message]
  R --> B[First safe failure]
  A --> U[Existing UI behavior]
  B --> L[Existing log and test assertions]
  B --> M[Controller retains latest record]
  M --> D[Last line in Map inputs]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| First failure | Installer run | Settled result lifetime | Fresh run starts empty | Immutable settled result |
| In-progress operation | Operation that owns the failure | One operation or map | Replaced at each boundary | Operation-local context |
| Published generations and cache | Existing writer and store | Profile | Existing verification and retention | Verified files |
| Latest failure | Artwork controller | Current app session | Replaced by a newer failure; empty on restart | Same safe record sent to the log |
| Rename wait budget | Profile writer | One admitted run | Consumed as waits begin; new writer starts fresh | Writer's next wait |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Store and writer | Lease, storage or publish refusal; no partial generation becomes visible | Existing cleanup and verified fallback | Explicit retry via existing path | App diagnostics and result; existing UI status |
| Downloader | Source admission fails or cache operation refuses | Existing map/run rules | Verified cache entries remain reusable | App diagnostics and result; existing UI status |
| Preparation worker | Preparation or verification fails before publication | Existing stage cleanup after isolate exit | Explicit retry | App diagnostics and result; existing UI status |
| Controller | Plan loading fails, or the installer settles with failures; only safe fields reach diagnostics | Keep the latest safe failure in memory | Existing action only | Existing diagnostic stream and Map inputs |

## Resource Bounds (FULL)

| Resource | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Failure collection | At most one failure per install | No new work scheduled | Run deadline unchanged | Fixed plan admission keeps bound |
| Controller history | One failure record | Replace on newer failure | Session lifetime | Constant size |
| Rename wait | D5, no more than one live timer | Last refusal stops the run | Cancels at requested stop or run deadline | Same writer-wide bound |
| Cache, staging and requests | 8 MiB per body and 128 MiB per run (`lib/maps/runtime_artwork_plan.dart:13-16`), existing cache admission (`lib/maps/runtime_artwork_cache.dart:81-89`), scratch output check (`lib/maps/runtime_artwork_prepare.dart:58-61`) and four download workers (`lib/maps/runtime_artwork_download.dart:115`) | Existing refusal behavior | Existing request and run deadlines | Same bounds; no added work queue |

## Flow & State Gaps (FULL)

Partial completion remains visible map by map (`lib/maps/runtime_artwork_install.dart:113-163`). A busy second writer returns before any requests (`lib/maps/runtime_artwork_install.dart:94-95`). Existing verification decides whether earlier data is usable, including after restart (`lib/maps/runtime_artwork_store.dart:121-185`, `lib/application/runtime_map_artwork_controller.dart:105-115`). Concurrent source operations label their own failures; the first failure selected by the downloader remains the result of that batch (`lib/maps/runtime_artwork_download.dart:109-122`). On restart diagnostics are not replayed.
 
Requested cancellation records no failure. A deadline or download-limit stop records the active step and map, with no OS code. When cancellation follows a storage error, preserve the storage failure independently of the downloader's stop signal and keep the existing stopped message. A deadline captures its map and step when the timer expires; it never replaces a failure already recorded.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Safe result and existing log | Yes | Two tests obscured the operation that failed | A replacement shared diagnostics contract |
| Rename injection | Reuse | Deterministic proof at publication boundary | Existing seam no longer reaches real writer |
| Bounded rename retry | Yes | Windows error 5 stopped publication twice; no proven Targrid stage-handle leak | A demonstrated owned handle can be closed at its source |
| Retries outside this move, new log or longer timeout | No | Out of scope | Separate owner-approved change |

## Risks / Trade-offs

- A broad catch can misattribute a failure: attach narrow context at the failing operation, particularly for concurrent source callbacks and cleanup.
- A best-effort fixture install can legitimately finish with failed maps: make its expected ready set and intentional failures explicit.

## ADRs

- In force: ADR-0062 (per-map atomic publication and leases), ADR-0063 (pinned source admission and local fallback), ADR-0065 (artwork controller ownership).
- To record during apply: none.
