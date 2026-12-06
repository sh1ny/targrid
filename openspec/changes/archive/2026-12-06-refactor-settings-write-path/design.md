# Settings write path

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Section widgets submit edits to `SettingsController`, which writes through Drift and notifies `AppServices` consumers (`lib/ui/settings/settings_page.dart:374-405,473-514`; `lib/application/settings_controller.dart:107-144`; `lib/application/map_session_controller.dart:220-222,242-262`). |
| T2 State | Yes | The writer gains waiting edits and saves the existing preferences row (`lib/application/settings_controller.dart:107-165`; `lib/data/database.dart:648-655`). |
| T3 Concurrency | Yes | An edit can arrive during an asynchronous save, a cooldown write, or the import commit and reload (`lib/application/settings_controller.dart:89-104,149-165`; `lib/ui/import_dialog.dart:81-103`). |
| T4 Boundaries | Yes | The change replaces the shared preference-edit interface and moves the section widgets behind named inputs. SQLite and native contracts stay unchanged. |
| T5 Volume | Yes | The number of submitted edits waiting for storage can grow. |
| T6 Risk | Yes | Saving a stale full snapshot can replace settings from a successful save. SQLite writes the whole row (`lib/data/database.dart:648-654`). |

TIER: FULL

## Context

- Purpose and milestone: [proposal.md](proposal.md). The owner approved the manual branch gate for the clean Orca-created `feat/refactor-settings-write-path` worktree. Before scaffolding, HEAD, `main`, and fetched `origin/main` all resolved to `5bd3588734c8a66026765b2d88ea3b2b456c443b`; the change was absent from both archives.
- `SettingsController.save` rejects overlap and `_write` snapshots the pending cooldown starts, merges them, and publishes only after Drift returns (`lib/application/settings_controller.dart:107-165`). Its pin actions use the same busy indication and flush pending starts when they finish (`lib/application/settings_controller.dart:262-299`).
- Map session mode comes from logs if known and falls back to the saved mode (`lib/application/map_session_controller.dart:105-111`). `AppServices` publishes mode changes before asynchronous catalog work ends and fences late results (`lib/application/app_services.dart:459-485,511-517`).
- Scanner tracks saves to order live scan and hotkey actions. It starts only after saving On, stops before saving Off, and restores a hotkey if its save fails (`lib/application/scan_coordinator.dart:1782-1818,1930-2012`).
- Settings mixes section layout with several sections' control implementations and disables several controls while a preference saves (`lib/ui/settings/settings_page.dart:280-315,374-405,473-527,604-621`). Text fields currently defer the close-time flush of one field behind another field's save (`lib/ui/settings/commit_field.dart:14-29`).
- Import commits preferences, pins, history and the receipt in one transaction. The database documents that an overlapping save can overwrite the import before reload (`lib/data/database.dart:805-855`). The dialog distinguishes failed commit from failed reload (`lib/ui/import_dialog.dart:81-111`).

## Decisions

### D1. Order and result of preference edits

- **Choice:** `SettingsController` serializes edits in submission order. Apply each field edit to the last successful settings, then report that edit's own result. Continue after a failed save. Replace `save(AppSettings)` with field edits computed when the writer runs them. The owner chose the order and separate results on 2026-12-05.
- **Rejected:** Merge waiting edits by field. That hides intermediate values and ties the results of unrelated changes to one write.
- **Reversal cost:** medium.
- **Important:** yes, defines the result of overlapping edits and binds later sections.
- **Chosen by:** user.

### D2. Existing section interfaces

- **Choice:** The Settings page owns navigation, headings, flush scope and shared notices. Section widgets own rows, drafts and validation. Pass only the values, edit callbacks or feature controllers each section needs. Keep existing feature action owners for Scanner, data refresh, progress and artwork. The current Maps section moves as-is behind its interface.
- **Rejected:** Pass `AppServices` into each section. That leaves hidden dependencies and makes the rail change depend on unrelated sections.
- **Reversal cost:** low.
- **Important:** yes, the owner requested separate interfaces for later placement in the rail; concrete constructor shapes are local to the current section widgets.
- **Chosen by:** user.

### D3. Share write admission without changing unrelated controls

- **Choice:** Run preference edits, admitted pin mutations, and the explicit import through the controller's single write scheduler. Keep pin and other Map controls' busy rules. The scheduler covers import's settings and pins readback before the next preference edit starts. It does not wait for catalog, map data, scanner or history work to finish before admitting the next preference edit.
- **Rejected:** Keep import concurrent and make each setter read SQLite before constructing a new snapshot. That repeats reads for every edit and still leaves ordinary callers and pin state exposed to competing app-side publication.
- **Reversal cost:** low.
- **Important:** no, keeps existing feature behavior and storage contracts; only coordinates the writer and readback.
- **Chosen by:** agent.

### D4. Pending choices in Settings

- **Choice:** The edited control shows the latest choice at once, so a second tap can reverse it. The rest of the app uses the last saved value. If the save fails, the control returns to that value unless a newer edit is waiting. The owner chose this after design review.
- **Rejected:** Show only saved values and compute inversions in the writer. That would let a second tap on a switch toggle again, but the selected mode and theme would still hide how to reverse a pending change.
- **Reversal cost:** low.
- **Important:** yes, changes what players see while a save runs.
- **Chosen by:** user.

Controls that accept repeated preference edits track the latest choice and completion, not a projected copy of all settings. This covers the General selectors and timer, alert, Game files and Maps preferences. Keep scan activation and native hotkey admission rules. A failed save's message stays visible when another edit already in the queue succeeds; do not clear the shared save error between writes in a single batch.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Overlapping edits | Queue the second edit | Refuse while saving | Low | Yes | User |
| S2 | Section scope | Split existing sections | Bundle artwork or app frame | Low | Yes | User |
| D1 | Order and result | One result per edit in submission order | Combine waiting edits | Medium | Yes | User |
| D2 | Section interfaces | Named inputs for each section | Pass the app composition root through | Low | Yes | User |
| D3 | Write admission | One scheduler, keep other controls' existing rules | Add per-edit reads and leave competing publication | Low | No | Agent |
| D4 | Pending choice | Show it in the edited control only | Show only saved values and invert in the writer | Low | Yes | User |

## Assumptions

None.

## Carried constraints

- **C1:** Each valid preference edit saves in submission order against the last successful settings and a failed edit does not discard the next one. Kind: invariant. Destination: spec: specs/settings-page/spec.md → Requirement: Changes save as they are made.
- **C2:** Ordinary settings writes and the explicit import share admission. Import keeps its transaction and publishes settings and pins before another preference edit proceeds. Kind: invariant. Destination: ADR 0064.
- **C3:** The Settings page composes sections. A section accepts only its own inputs and does not acquire a second preference writer. Kind: invariant. Destination: ADR 0064.
- **C4:** Automatic cooldown writes do not replace an unreadable record or a committed import whose settings readback failed. At most one automatic write waits behind already submitted edits. Pending starts merge into a later allowed save. Kind: invariant. Destination: doc comment: lib/application/settings_controller.dart `recordScavCooldownStart`.
- **C5:** Close admission after the scanner and raid timer sources stop. Complete admitted writes before disposing Settings and closing SQLite. Kind: invariant. Destination: ADR 0064.
- **C6:** Schedule every claimed draft at page close before waiting for any result. Kind: invariant. Destination: doc comment: lib/ui/settings/commit_field.dart `SettingsFlushController.flush`.
- **C7:** An older field result cannot replace a newer draft, and a draft that differs from the field's latest submitted text is submitted, including a draft equal to the old saved value. Kind: invariant. Destination: doc comment: lib/ui/settings/commit_field.dart `CommitField`.
- **C8:** Pending choices stay in the edited control. App consumers use committed settings. A separate queued success does not erase a save failure. Kind: invariant. Destination: spec: specs/settings-page/spec.md → Requirement: Changes save as they are made.

## Diagrams (FULL)

T1 and T4: section and write interfaces.

```mermaid
flowchart LR
  Page[Settings page]
  Section[Section widget]
  Feature[Existing feature controller]
  Writer[SettingsController]
  Db[(Drift preferences and pins)]
  Page -->|compose| Section
  Section -->|preference callback| Writer
  Section -->|feature action| Feature
  Feature -->|live scan or hotkey edit| Writer
  Writer -->|save or import transaction| Db
```

T2: a preference edit's states.

```mermaid
stateDiagram-v2
  [*] --> Submitted
  Submitted --> Saving: at head of queue
  Saving --> Published: transaction commits
  Saving --> Failed: previous settings kept
  Published --> [*]
  Failed --> [*]
```

T3: two edits and a failed first write.

```mermaid
sequenceDiagram
  participant UI as Callers
  participant Writer as SettingsController
  participant DB as Drift
  UI->>Writer: Edit log folder
  Writer->>DB: Save candidate
  UI->>Writer: Edit screenshot folder
  DB-->>Writer: First save fails
  Writer-->>UI: First result: failed
  Writer->>DB: Save screenshot change on previous settings
  DB-->>Writer: Commit
  Writer-->>UI: Publish saved settings and report success
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Published preferences and pins | `SettingsController`, including readback after explicit import | App run | Load on startup or import; publish a successful edit only after the transaction | Existing SQLite rows |
| Waiting operations and caller results | `SettingsController` | From submission through completion | Dequeue once; return success or failure to that caller | In-memory queue |
| Pending cooldown starts | `SettingsController` | Until a save includes them or app exits | Keep latest per mode and remove entries only after they are saved | Published plus pending maximum per mode |
| Pending control values, text, and focus | Section widgets, fields and Settings page | Mounted view; pending choice until its result | Show newest submitted choice; once it settles, show the published value unless a newer draft exists | No separate durable value |
| Save notices | `SettingsController` for the shared error; control for its own failure | Shared error persists through the batch of admitted writes; a row's failure stays until that control gets a newer result | Clear shared error at the next idle-to-busy batch, not between queued writes | No separate durable value |
| Settings reload needed | `SettingsController` | From a committed import through successful preferences readback | Keep set if the read failed; a later user edit must read before computing its candidate | Committed SQLite preferences row |
| Closing admission | `SettingsController` | From graceful close onward | Refuse new edits; finish those already in the queue | In-memory close state |
| Effective mode and scan lifetime | Existing mode and scan controllers | App run | Existing catalog checks and scan intent fences | Saved preference plus current feature state |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Preference writer | SQLite rolls back; previous values remain and queued edits continue | The player may submit the failed edit again | Yes; each edit sets its requested fields | Caller gets its own result; existing row and Settings messages remain |
| Cooldown writer | A failed write leaves pending starts effective but not stored | Next normal save merges pending starts; a later recorded start can also prompt a save after a readable record is available | Yes, later time wins | Settings save message; timers still see the pending start |
| Pin writer | Storage failure uses the existing pin error notice | The player can retry | As today | Map pin caller and existing notice |
| Import | Commit failure rolls back; readback failure after commit keeps the existing restart message | If settings readback failed, reload it before constructing any later candidate; a later edit fails without writing if the read still fails | Do not repeat an already committed import | Import dialog, then the caller if its save also fails |
| Scanner and hotkey | Existing activation and native rollback rules still apply if a preference fails | Existing retry actions | Existing rules | Live scan rows |
| Process exit | A crash can lose in-memory edits whose transactions did not commit | Graceful close stops admission and drains accepted writes; restart reads committed rows only | No automatic retry of ordinary edits | No crash-time confirmation for an uncommitted edit |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Preference and exclusive operations | One active operation; waiting preference requests have no fixed count. Each waiting request stores the requested edit and its completion, not a settings snapshot. | No dropping or combining accepted edits. These requests come from local controls; cooldowns use the separate bounded map below. A cap would refuse valid edits or lose their separate results. | Existing SQLite operations; no new timeout or retry loop | Writes and waiting records grow linearly with edits. No parallel writes. |
| Pending cooldowns | One timestamp per mode and at most one waiting write | Keep only the later start for a mode; merge new starts into the waiting operation | None | A burst still holds one timestamp per mode and one waiting write |

## Flow & State Gaps (FULL)

- Compute each candidate at execution time. Nested timer, alert and marker edits read the current nested settings then, so an earlier edit to another value is kept. Leave the existing last-intent policy for a scanner action that has not submitted a preference edit yet.
- Switches invert the control's latest pending or saved value. Segmented controls select the pending mode or theme. Use each submission's completion to clear only its own pending state. No pending choice changes map behavior, effective mode, alert firing or cleanup admission.
- Publish each successful settings transaction before advancing to the next preference edit. Listeners can submit an edit during publication; it waits behind prior submissions. Keep the existing `_modeTransition` fence so catalog reads may finish out of order without reverting the applied mode.
- Funnel cooldown writes through the same scheduler, behind the edits already submitted. At most one cooldown operation waits; later starts merge into the pending map. Starts arriving during a write remain pending until included in a successful write. Do not retry a failed idle cooldown save without a new edit or newer start. If settings readback failed after import, automatic cooldown writes leave the imported record alone until a successful read.
- Text-field submission enters the shared ordering on Enter, blur or page flush. Flush submits all claimed drafts before unmount and waits for their results, not before submitting the next. A field submits its draft when the draft differs from the field's latest submitted text, or from the published value when nothing is pending, so a draft equal to the old saved value is submitted while a newer value is pending. A previous text result cannot replace a newer draft.
- Leave immediate Scanner Off, hotkey registration before save, and pin/Map busy rules in place. Use the scanner's tracked future for action lifetime, not a second preference writing queue.
- An import follows already admitted writes and updates the controller from readback before the next ordinary save. Separate any other app refresh work from preference serialization. If preferences could not be reloaded, a new ordinary edit must read the imported row before writing anything.
- `AppServices.dispose` waits for `scanner.dispose` and `mapSession.close`, then disposes `RaidTimersController`. Stop Settings admission and drain admitted operations before `settings.dispose` and `database.close`. New preference and pin submissions while closing return false without a write or notification; automatic recording has no effect after admission closes.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Serialized field edits | Yes | A busy refusal loses the second edit; queued full snapshots overwrite unrelated fields. | Owner changes the Settings contract. |
| Import readback before the next preference edit | Yes | The transaction and app reload are currently separate, with a known stale overwrite window. | A single per-field storage representation can make the readback unnecessary. |
| Readback failure flag | Yes | The next edit must not use a pre-import snapshot after a successful import and failed read. | Import returns the committed snapshot directly. |
| Close admission and drain | Yes | Scanner and page-close edits can outlive their caller; draining before closing SQLite finishes accepted writes. | Every caller can prove it has drained before app shutdown. |
| Bounded cooldown admission | Yes | An automatic write must not overtake waiting preference edits or allocate one job for every replayed start. | Cooldowns move to a separate durable store. |
| Keep pin admission on the same scheduler | Yes | Pin commands already exclude overlapping writes; the scheduler preserves that while letting the second preference edit wait. | Pin and settings admission no longer share a busy contract. |
| Per-control pending choice and failure notice | Yes | Without it, a second switch tap submits the previous target again and an unrelated queued success can erase the failure notice. | The owner changes the pending control behavior. |
| Section-local widget interfaces | Yes | The page currently contains several sections' controls and must later move them into the rail. | A section is removed or changes its owner. |
| App-wide optimistic settings snapshot, new database schema, durable queue, or automatic preference retry | No | The control's pending value is enough; the rest of the app needs only committed settings. | Evidence that an uncommitted preference must survive a process crash. |

## Risks / Trade-offs

- A single preference row still requires a write per edit. Queuing field edits avoids stale snapshots without a data migration.
- Adding a new section must not bypass the writer. Tests cover two distinct preferences, overlapping mode saves, a failed first write, and the existing notifier and feature contracts.

## ADRs

- **In force, constraining this change:** 0002 (composition root and notifiers), 0003 (transactional SQLite), 0019 (native hotkey ordering), 0031 (cooldown max merge), 0047 (alert sound and playback).
- **To record during apply:** 0064, one Settings writer and section interfaces. Amend 0002 for the Settings lifecycle only, and 0031's rejected write path description for the removed busy refusal. Keep the cooldown invariants.
