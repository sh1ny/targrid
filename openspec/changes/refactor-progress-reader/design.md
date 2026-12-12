# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The new reader sits between Catalog, the progress queue, Authority and Manual. |
| T2 State | Yes | The reader owns load and read state. The migration changes `progress_events`. |
| T3 Concurrency | Yes | Mode, catalog and write notifications can arrive during an asynchronous read. |
| T4 Boundaries | Yes | The change adds a shared read interface and upgrades the database schema. |
| T5 Volume | Yes | The upgrade copies a ledger that has no history cap. |
| T6 Risk | Yes | The ledger includes manual history that the game logs cannot recover. |

TIER: FULL

## Context

`ProgressAuthority` reads from `catalog.mode`; Manual currently follows `mapSession.effectiveMode` and listens to the catalog separately (`lib/application/app_services.dart:159-163`, `:214-221`). The app applies the session mode to the catalog before awaiting cache I/O (`lib/application/app_services.dart:477-497`, `lib/application/catalog_controller.dart:129-145`). Each current reader coalesces its own requests. Both call the same queued operation, which resolves the wipe in the queue (`lib/application/progress_authority.dart:144-184`, `lib/application/manual_progress_controller.dart:804-869`, `lib/application/task_log_progress_controller.dart:648-659`).

Manual fences writes by mode epoch and active wipe. An objective or Lightkeeper edit holds its control until a read begun after the successful write result returns (`lib/application/manual_progress_controller.dart:182-214`, `:682-710`, `:842-869`). Manual reprojects aliases when a new catalog arrives and retains its previous winners on a failed read; advice uses raw winners and clears its facts on a failed read (`lib/application/manual_progress_controller.dart:778-788`, `:842-865`, `lib/application/progress_authority.dart:170-181`).

Schema 12 stores `source_rank` as an integer, checks it against the decoded payload, and writes the enum index. The domain comparator also uses that index (`lib/data/database.dart:195-208`, `:338-372`, `lib/data/database_progress.dart:296-318`, `:419-435`, `lib/domain/local_progress.dart:501-509`). Undo finds the predecessor with the same comparator after decoding bounded sequence pages (`lib/data/database_progress.dart:994-1033`).

`QuestTreeController` imports `QuestViewInput` from `ui/` and maps `QuestGraph`'s `FormatException` text to three causes (`lib/application/quest_tree_controller.dart:8-12`, `:550-568`; `packages/targrid_progress/lib/src/quest_graph.dart:17-24`, `:41-45`, `:63-65`).

## Decisions

### D1: One reader follows the applied catalog mode

- **Choice:** Add an app-scoped `ProgressReader` with one immutable read state, backed by `LocalProgressAccess` and `CatalogController`. It owns the applied mode and epoch, active cycle, catalog status and bundle, and read ordering. The bundle holds the exact upstream snapshot and the accepted quest view for that mode; the read state keeps raw winners and their derived quest join. Advice facts come only from raw winners. Quests consumes the reader's matching catalog and joined progress via Manual's existing view and edit interface. Do not copy catalog data or apply quest aliases to advice, reminders or timers. `AppServices` constructs the reader once, before its consumers, and disposes consumers before the reader and its sources. Keep Map's mode application, log ingestion and Stats wiring unchanged.
- **Rejected:** Move mode selection into Manual or make catalog and progress callers pair separate reads. Neither gives the later quest list one mode-scoped input, and either can pair different catalog and read generations.
- **Reversal cost:** Medium.
- **Important:** Yes. The reader interface binds the next quest changes. The owner selected one mode source and delegated the shape and ordering.
- **Chosen by:** Agent.

### D2: Share read admission and publication, keep each view's validity rules

- **Choice:** The reader starts with advice's existing launch, applied-mode, load, availability and progress-change requests. It admits one queued read and coalesces further requests. A read carries its mode epoch, availability generation, and a monotonic start number. Its returned scope must match the current active wipe before publication. A usable catalog may arrive before progress and can rejoin the last raw winners for its mode without waiting for a read. Catalog-status-only changes neither recompute facts nor queue a read.
  
  Manual still requests a refresh on first attach, a new catalog identity while attached, completed writes and explicit undo conflict. While attached, Manual also takes part in every read started by a mode, load, availability or progress change, and receives its success or failure. While detached, it takes part in no read: an advice-only result neither makes its projection current nor clears its row failures. A read that began before Manual attached does not satisfy the attach request.
  
  Track which requests a read satisfies. A Manual-only refresh does not retire or restore advice facts, and the Authority view does not notify advice consumers on unrelated Manual or catalog changes. When both views request a read, apply the result to both. Manual keeps its validators, write fences, feedback and holds. It uses reader start and completion markers and does not own another store snapshot or loop. Test doubles must report an active wipe that agrees with their scoped result.
- **Rejected:** Treat every read as advice's and Manual's unconditionally. A catalog-only reread could turn current advice into Check on a store failure. Removing Manual refreshes instead would change attach, retry and pending action behavior.
- **Reversal cost:** Medium.
- **Important:** Yes. The read interface binds later quest views. Existing action, failure and advice behavior stays in force.
- **Chosen by:** Agent.

### D3: Migrate the indexed rank, not the event

- **Choice:** Schema 13 changes `progress_events.source_rank` to non-null text. For pre-8 installs, create the current table directly. For schemas 8 through 12, use a Drift table migration within the existing upgrade transaction. Disable foreign-key enforcement before opening the transaction and enable it on open as before.
  
  Translate the literal legacy ordinals `0` and `1` to `manual` and `log`. Before the copy, select legacy text and real ranks in bounded sequence pages. Fetch text ranks as bytes and decode them as strict UTF-8 before parsing with `int.tryParse`. Read real ranks through the same `QueryRow.read<int>` used by schema 12 (`lib/data/database_progress.dart:306`). Drift 2.35.4's integer mapping calls `int.parse` for a string and `double.toInt` for a real, so either can become a recognized rank. Invalid UTF-8, an unsuccessful integer conversion, a BLOB or an ordinal other than `0` or `1` remains unrecognized. SQL failures still abort the upgrade.
  
  Save only values whose prior integer conversion succeeds as `0` or `1` in a temporary lookup keyed by event sequence. The copy uses the same two names for regular integers and lookup matches. Encode every unrecognized rank with an invalid prefix, its old SQLite type and its value. Use hex for text and BLOB values to preserve all bytes, including NULs. Do not consult the payload to choose the rank. A rank that disagrees with its payload still disagrees. Drop the lookup in the transaction. Test text and real ranks that v12 accepts, an unknown rank, malformed UTF-8 and a rank/payload mismatch. In the damaged cases, the upgrade must complete and a healthy cycle must keep its winners.
  
  Copy all other columns exactly, including `sequence`, and preserve the `sqlite_sequence` high-water even if it is greater than the greatest surviving row. Retain the foreign keys and indexes. Mark `user_version` in the same transaction, as the last write, so an interruption cannot leave named rows with the old version. New inserts store the name and envelope validation compares that name with the payload. The comparator ranks manual below log, so log wins an equal-time tie. It does not use lexical order or enum position. Update the schema fixtures and generated code. Keep v12 as the input fixture and use `log`, a recognized name, in the existing mismatch test.
- **Rejected:** Decode canonical payloads to infer the rank or rebuild the heads in the upgrade. The former silently repairs damage; the latter changes state outside the existing cycle-read rules. Neither is needed to change the rank representation.
- **Reversal cost:** High once shipped. A fixture upgrade must prove version, history, scope, revision, receipt links, unreadable cases and winner behavior.
- **Important:** Yes. This changes a durable format. The owner selected named ranks and delegated the migration steps.
- **Chosen by:** Agent.

### D4: Keep quest data and graph errors below the UI

- **Choice:** Move the immutable `QuestViewInput`, its factory, `QuestViewEdge` and their graph-only helpers to `lib/application/quest_view_input.dart`. Expose the immutable quest order to the layout. Leave pixels, layout and widgets in `ui/`. Define typed graph failures for duplicate quest ID, unresolved prerequisite (including the dependent ID), and cycle in `targrid_progress`. The failures still implement `FormatException` and keep its messages for package callers. The controller matches on type to return the same player-facing causes.
- **Rejected:** Keep a UI-owned data object and give graph strings stable prefixes. The application would still depend on UI, and text edits would still affect control flow.
- **Reversal cost:** Low.
- **Important:** No. This changes implementation interfaces only, with unchanged player text and recovery.
- **Chosen by:** Agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Reader, rank migration and two quest refactors | Later M14 UI and quest rules | High | Yes | User |
| D1 | Mode and data | One reader follows `catalog.mode`; raw and joined inputs stay distinct | Mode ownership in Manual or pairing separate reads in consumers | Medium | Yes | Agent |
| D2 | Read ordering | One queue client, separate view validity rules | Treat all refreshes as advice refreshes or remove Manual refreshes | Medium | Yes | Agent |
| D3 | Migration | Store names and preserve event history and damage in one transaction | Repair ranks from payloads or rebuild heads | High | Yes | Agent |
| D4 | Quest interfaces | Application view input and typed graph failures | UI-owned input and message-prefix parsing | Low | No | Agent |

## Assumptions

- **A1:** Drift's v13 table rebuild and native version write can preserve the event sequence, foreign references and upgrade atomicity as specified. This has not been run on a fixture yet. The migration task proves these properties, including failure before commit and reopening. D3 depends on that proof.

## Carried constraints

- **C1:** Read only `catalog.mode`; old mode or wipe results cannot become current. Kind: invariant. Destination: `doc comment: lib/application/progress_reader.dart ProgressReader`.
- **C2:** Advice uses raw facts. A confirmed quest alias joins task-state winners for quest consumers only. Kind: invariant. Destination: `docs/adr/0068-one-progress-reader-for-the-applied-mode.md`, which retains the join rule in ADR 0057.
- **C3:** Success, retries and failure handling may not rewrite progress events or repair damaged ranks in the upgrade. Kind: invariant. Destination: `spec: specs/local-progress/spec.md → Requirement: Named source migration preserves existing progress`.
- **C4:** This reader does not classify quests or calculate goal or loyalty summaries. Kind: deliberate gap. Destination: `doc comment: lib/application/progress_reader.dart ProgressReader`.

## Diagrams

```mermaid
flowchart LR
  Catalog[CatalogController] --> Reader[ProgressReader]
  Queue[LocalProgressAccess] --> Reader
  Reader --> Authority[ProgressAuthority]
  Authority --> Advice[Advice, alerts and timers]
  Reader --> Manual[ManualProgressController]
  Manual --> Quests[Quests, checklist and settings]
  Manual -->|validated writes| Queue
```

```mermaid
stateDiagram-v2
  [*] --> Loading
  Loading --> Local: first accepted success
  Local --> Local: same-mode read pending or successful
  Loading --> Unavailable: blocked or failed advice read
  Local --> Unavailable: blocked or failed advice read
  Local --> Loading: known mode change or store closes
  Unavailable --> Local: successful advice refresh
  Unavailable --> Loading: known mode change or source recovers
```

```mermaid
sequenceDiagram
  participant C as Catalog
  participant R as Reader
  participant Q as Progress queue
  C->>R: Apply PvP
  R->>Q: Read PvP
  C->>R: Apply PvE and publish its catalog
  Note over R: Clear PvP and keep one pending demand
  Q-->>R: Complete PvP read
  R->>Q: Discard PvP and read PvE
  Q-->>R: Complete PvE read
  Note over R: Join PvE winners with the latest PvE catalog
```

```mermaid
flowchart LR
  Old[Schema 8 through 12 ledger] --> Copy[Copy rows and translate rank values]
  Copy --> Preserve[Keep sequence high-water, links and indexes]
  Preserve --> Version[Mark schema 13 and commit]
  Copy -->|transaction fails| Old
  Preserve -->|transaction fails| Old
```

## State & Ownership

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Applied mode, catalog snapshot and accepted quest corrections | `CatalogController` | App session | Synchronous mode application clears catalog; cache or refresh can publish the next catalog | Current catalog publication |
| Mode epoch and accepted read, raw and joined winners, advice status and facts | `ProgressReader` | App session, current mode only | Mode change clears previous mode; blocked or failed advice clears facts; refresh recomputes from an accepted result | Current active-wipe read through the progress queue |
| Pending read demand and start/completion numbers | `ProgressReader` | Active request and latest read | New demand joins the next read unless already satisfied; mode/disposal invalidates obsolete results | Reader only |
| Wipes, revision and admitted ledger operations | `TaskLogProgressController` | App session and database | New wipe changes current cycle. Serialized writes publish revision changes. | Existing wipe store and ledger |
| Attach counts, validation, action fences, pending actions and failure messages | `ManualProgressController` | App session; displayed projection while attached | Detach retires the displayed read requirement and releases held actions; stale scope drops fenced writes | Existing write results and reader read markers |
| Historical events, heads and log receipts | `BlackgridDatabase` | Durable | Upgrade changes rank representation only. The existing scoped recovery owns head rebuild. | SQLite transaction state |
| Quest selection, graph and trader view data | `QuestTreeController` | App session | Mode or corrected catalog identity change rebuilds the graph or reports its typed failure | Matching catalog bundle and existing per-mode UI state |

## Failure & Visibility

| Module | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Reader | Old mode, wipe, or availability generation finishes late | Discard it and service pending current demand | Yes | No obsolete results appear |
| Reader | Store returns a failure or throws | Leave no current Manual projection; advice becomes unavailable on its failed read. A new qualifying request can recover. | Yes, no automatic retry | Existing progress status and read warnings; exceptions keep a diagnostic |
| Catalog | No matching catalog, or refresh fails | Keep existing missing/stale behavior and never pair another mode's catalog with this progress | Yes | Existing catalog and Quests states |
| Manual | Fenced action is obsolete or the store rejects it | Keep existing drop, conflict, failure, and retry rules | Only with the existing fence rules | Existing control and toast |
| Graph | Duplicate, unresolved edge or cycle | Suppress Tree graph; keep Progress and other catalog consumers independent | Yes, on catalog change | Existing Tree cause and recovery action |
| Migration | Database interruption or SQL failure | Roll back schema, rows and version | Yes, on another open | Existing storage open error |
| Migration | Old rank is damaged | Keep the event and mark only the affected cycle unavailable on read | No automatic retry or repair | Existing unavailable/wipe failure |

## Resource Bounds

| Work or state | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Projection requests | One queued or running read and one pending demand per app | Coalesce by demand, not by notification count | Existing access contract | No new queue growth |
| Winners, facts and joined projection | One active mode, proportional to its winning registers; reuse the raw map if no alias matches | Existing store pages; no full-history allocation | None new | Linear in recorded registers, not historical events per register |
| Catalog bundle | References to one accepted catalog publication, no copy | Replace on publish | Existing catalog policy | No extra catalog buffer |
| Manual actions and messages | Existing per-mode/register state; one pending action per register | Existing admission rule | None new | No new pending queue |
| Schema copy and index rebuild | One one-time SQL transaction with work and temporary disk proportional to ledger size | SQLite reports storage failure and rolls back | Existing SQLite lock behavior | More I/O and disk, no Dart history buffer |

## Flow & State Gaps

- A same-mode progress reread keeps advice facts until that read fails or a later accepted result replaces them. Unknown mode, load failure, unavailable wipe and mode changes cannot expose advice for another mode. Keep the existing distinction between an empty, readable wipe and an unavailable read.
- Manual displays the previous same-mode winners where it does today, while callers that require a current projection check the active wipe and read validity before enabling controls. A mode round trip expires old write fences even if it returns to the same wipe. Mode validation is checked both at admission and in the write queue; detaching UI does not dispose the shared reader.
- A catalog refresh can update aliases while a read waits behind writes. Publish the completion against the latest matching bundle and leave raw facts unchanged by the join. Where a catalog change closes a menu, preserve the current identity check. A queued ordinary task-state edit resolves its target through the newest accepted pair when it runs, subject to its mode and wipe fence. A queued Undo or Redo validates the pair it was shown and reports a conflict if that pair changed.
- Read completion may occur before or after a write acknowledgement. Do not release an absolute objective or Lightkeeper control on a read that began before the acknowledgement. Release the hold on the first qualifying completion even if that read fails or its result is discarded, or when no read can be admitted. On a conflict, keep the failure through the read it triggers. An older read must not delete a replacement failure.
- Migration does not replay logs, fetch the catalog or touch the player's profile during verification. Older builds keep their newer-schema refusal. Fixture tests use real schemas and temporary files only.

## Mechanism Ledger

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Mode/availability generation and checked read scope | Yes | A late read or mode round trip may publish into the wrong wipe | A store interface that cancels on mode or wipe change before returning |
| Shared admission and per-request completion marker | Yes | Both views read the same queue; Manual uses read order to release actions | Removal of attach-only refresh and absolute-edit hold semantics |
| Distinct raw and joined winners | Yes | ADR-0057 excludes provisional joins from advice | An owner-approved replacement for ADR-0057 |
| Single transactional rank conversion | Yes | The ledger includes events that cannot be recreated | None; the migration must preserve those events |
| Separate cache for inactive modes, automatic retries, quest availability projection | No | The reader needs none of these to serve existing consumers | A later reviewed change supplies a requirement |

## Risks / Trade-offs

- A naive migration could lose receipt links or reset the autoincrement high-water. Prove a reopen, referenced rows and the next insertion against a v12 fixture. A failed transactional copy must leave v12 openable.
- Sharing a read loop can alter notification order. Use held reads and explicit signals to check the published scope, matched catalog, status and action eligibility, with existing consumer tests for unchanged text and behavior.

## ADRs

- **In force, constraining this change:** ADR-0041, ADR-0044, ADR-0046 and ADR-0057.
- **To record during apply:** Record the shared read owner and the persisted source names in an ADR. It partly supersedes ADR-0046 D1, only where that decision makes `ProgressAuthority` the owner of the mode subscription and read loop. `catalog.mode`, the status rules and the facts stay in force. It extends ADR-0041 by storing the indexed source rank as a name, without changing winner precedence. Mark ADR-0046 as partly superseded in the architecture index and update its progress ownership entries.

## Branch gate

The owner approved reusing Orca's `feat/refactor-progress-reader` because of [sh1ny/specwright#258](https://github.com/sh1ny/specwright/issues/258). OpenSpec resolved planning to this worktree. Before creating the change, pinned Specwright 0.39.1 reported interface 3 and a clean Git worktree. A fresh fetch put `origin/main`, local `main` and `HEAD` at `1e25924be3220d73eedd42cbe97b2188bbb0c0c9`. The symmetric difference contained zero commits on either side. Neither main ref had an archive with this name. No branch was created or switched.
