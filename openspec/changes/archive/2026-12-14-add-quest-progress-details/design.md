# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Progress will read the same quest projection as List and Tree and add an inline item checklist (`lib/ui/quests/quest_progress_view.dart:102-116`, `lib/application/quest_state_projection.dart:158-190`). |
| T2 State | Yes | A found tick is a durable fact, separate from the current objective and player registers (`lib/domain/local_progress.dart:417-439`). |
| T3 Concurrency | Yes | The existing write fence and readback hold cover async progress I/O (`lib/application/manual_progress_controller.dart:599-645`). Rows also take picture leases after composition (`lib/ui/trader_badge.dart:28-50,196-247`). |
| T4 Boundaries | Yes | Typed v1 register names and the strict reader have a downgrade contract (`lib/domain/local_progress.dart:375-381,417-439`; ADR-0059). |
| T5 Volume | Yes | Kappa tasks follow the effective catalog size and the checklist follows Collector objectives (`packages/targrid_progress/lib/src/parse_progress_catalog.dart:91-109,153-173`). |
| T6 Risk | Yes | Treating a found mark as objective completion could turn Keep into Sell (`lib/domain/decision_engine.dart:233-242`). |

TIER: FULL

## Context

- See [proposal.md](proposal.md) for scope. Progress reads the effective catalog and existing finish tally separately from the graph. The current card stacks at compact pane widths (`lib/ui/quests/quest_progress_view.dart:102-118,243-282`). Settings reads `playerLevelTarget` (`lib/ui/settings/your_progress_panel.dart:242-256`). The shared projection already owns Kappa membership, group and availability for each quest (`lib/application/quest_state_projection.dart:153-190`); presentation labels the checked reasons before the unchecked ones (`lib/ui/quests/quest_availability_text.dart:32-65`).
- Targrid downloads `/tasks` from the route that matches its current mode (`lib/data/catalog_client.dart:56-68,95-115`, `lib/domain/catalog.dart:5-16`). The parser preserves `lightkeeperRequired` and separately reads `taskRequirements` (`packages/targrid_progress/lib/src/parse_progress_catalog.dart:167-181`). The [upstream Task schema](https://github.com/the-hideout/tarkov-api/blob/main/schema-static.mjs#L1181-L1207) declares a Boolean Lightkeeper flag and a separate list of task requirements. Generic prerequisite links do not identify a Lightkeeper path.
- Direct task responses checked on 2026-12-14 contained 0 true flags and no missing flags: [regular](https://json.tarkov.dev/regular/tasks) (506 false), [PvE](https://json.tarkov.dev/pve/tasks) (502 false), and [seasonal PvP](https://json.tarkov.dev/pvp-season/tasks) (465 false). The shipped regular quest source also gives 0/503 positive flags, and `assets/quests/corrections.json:1-5` has no overrides. ADR-0059 treats those modes as unavailable, not as having zero requirements. The owner deferred the chain on 2026-12-14.
- Each live feed includes one quest with `normalizedName: collector` and 44 required `giveItem` objectives. Each has count 1, a single item, `foundInRaid: true`, and no objective map. None are find objectives. These are instructions, not recorded inventory. The app maps task-log transitions only to task-state writes (`lib/domain/task_log_events.dart:51-62`, `lib/data/database_progress.dart:564-570`). The Map checklist is the objective editor; it needs a matching marker objective and a started task (`lib/application/manual_progress_controller.dart:383-394`, `lib/ui/map_quests_section.dart:298-307`). The joined quest projection reads nullable objective facts without turning absence into false or zero and does not infer hand-ins from a Finished state (`lib/application/quest_state_projection.dart:218-239`, `lib/application/quest_checklist.dart:21-45`).
- `ItemIcon` already uses the shared item picture cache and releases when a view hides or the widget unmounts (`lib/ui/item_icon.dart:51-87`). The Progress viewport already tracks clipping for managed portraits (`lib/ui/trader_badge.dart:28-50,196-247`). Since an inline checklist's mounted rows can scroll offscreen without unmounting, visibility must also follow the scroll clip.

## Decisions

### D1: Summarize, do not reevaluate

- **Choice:** Read level from the same register as Settings, gated on the current publication. Aggregate the shared quest state by affirmative Kappa membership. Keep the existing headline finish count separate from open counts. Use Available now and Active as separate rows; exclude Done. Count each Locked quest once, by the first checked reason or otherwise the first unchecked reason, the same priority as List. Put the reason-to-summary-label mapping in `quest_availability_text.dart` beside the existing labels, sharing reason selection with the per-quest presenter; no view evaluates gates again. Aggregate differences in quest, trader and threshold into a small fixed set of reason classes. Keep checked and unchecked cases distinct when the words would otherwise imply a fact the app cannot confirm. Examples: "Need a higher level", "Need a trader level", "Prerequisite quests", and "Talk to a trader"; omit empty groups. A Kappa alternative lock is a reason for a quest, not a count of season pick-one groups. If the projection is unreadable, show unknown counts; if it is readable and no listed quests remain open, say so. Use `formatCount` and plural-safe labels, preserving the existing explanation of what the headline excludes.
- **Rejected:** Re-run M11 gates, use only recorded state, subtract finished from required, or put each prerequisite's name in its own summary row. These give conflicting counts or replace a compact card with a quest list.
- **Reversal cost:** Low.
- **Important:** yes, affects the displayed rows and counts.
- **Chosen by:** user. The owner approved this breakdown on 2026-12-14.

### D2: Separate item marks from task and objective facts

- **Choice:** Extend the v1 ledger with `collectorItem`/`found`, keyed by the exact item ID from a currently eligible Collector row. Accept manual Boolean and manual unset only. This describes the item, not a quest objective; a refreshed objective can keep the same item, and reusing an objective ID for a different item must not transfer its mark. Leave the existing objective count and completion and `ProgressFacts` consumers unchanged. An older reader rejects a wipe with the new event, even after Undo; do not migrate, erase or filter history. Reuse the existing manual writer, pending readback hold and guarded compensation. Extend the fence with a separate live eligibility check for Collector set, Undo and Redo. Check it at admission and when the existing queue checks the fence (`lib/application/task_log_progress_controller.dart:421-430,541-555,574-587,604-618`). If the exact item no longer qualifies, return the existing scope-changed result; do not write an event or show a failure against the replacement catalog.
- With no active wipe, let only one Progress action create the first wipe. Use Manual's existing pending and readback state for both Collector and Lightkeeper. If either action is pending, the other controls ignore writes until the attempt settles and any new wipe is read back. Once a wipe is current, use the existing per-register pending behavior. Do not queue a second edit with a no-wipe fence or give a pending tick the appearance of a saved mark.
- **Rejected:** Putting found in `objective.complete` or `.count` could change Scanner advice. Spare values or fabricated IDs would break the type guarantee and may mislead old consumers. A separate table or settings store would avoid the new ledger tag but need its own rules for scope, restart, replay, guarded compensation and publication.
- **Reversal cost:** High once written. A requirement to support downgrades would favor a separately approved store before any events are written.
- **Important:** yes, changes the persisted contract and the downgrade story; present at build approval.
- **Chosen by:** user. The owner approved the register, downgrade cost and first-write serialization on 2026-12-14.

### D3: Build a checklist only from an identifiable item list

- **Choice:** Find the unique effective task with catalog `normalizedName == 'collector'`, without matching a localized name or hardcoding IDs. Ignore explicitly optional objectives and treat unknown optional flags as required. A row is a single-item, single-unit `giveItem` objective with one corresponding catalog item. If the required set is empty or cannot be represented without guessing, show items unavailable instead of a partial denominator. Share this interpretation between the row projection and Manual's eligibility check.
- Read the current joined objective facts for hand-ins. Count a row once if it has a found mark or a recorded complete objective. A complete hand-in keeps the checkbox checked and cannot be unchecked. Guarded Undo and Redo affect only the manual mark and leave the count unchanged while the hand-in is complete. An explicit incomplete record shows as recorded incomplete. A found mark never changes the hand-in text. A recorded Finished quest gets a completion message instead of the checklist or its fraction. When progress is readable but nothing is marked or recorded complete, show "None marked yet". Keep catalog order out of the stored data.
- The ledger keys objective records by raw ID, not by task. If Collector and another task share an objective ID, keep the exact item row and its manual checkbox. Show the hand-in as Unknown even if the ledger has a record for that ID. The manual mark still counts as found. The owner confirmed this during pre-ship review.
- Missing hand-in records are explained by a single note under the Collector header, not repeated in each row. Accessible names still include the hand-in state. An ambiguous shared-ID record keeps its own “Hand-in: Unknown” line; no record means no secondary line.
- **Rejected:** Infer hand-ins from quest completion, item scans, catalog requirements or an objective ID shared by tasks; infer missing rows from another mode; or admit a write for an obscured or stale identity.
- **Reversal cost:** Medium; a new objective shape needs explicit rules for item quantities and alternatives.
- **Important:** yes, defines missing data and checkbox behavior; present at build approval.
- **Chosen by:** agent recommendation for the checklist. The owner confirmed the shared-ID rule on 2026-12-14.

### D4: Keep the list in the card and share picture admission

- **Choice:** Use the existing Progress viewport and goal card placement. The box icon, label, count and chevron are one named expansion button. Each item name and checkbox forms a single focusable row action, with the same error and guarded compensation behavior as Lightkeeper. During readback or a first-write lock, any temporarily blocked Collector row or compensation action ignores activation and is announced as unavailable, but stays focusable. An active Undo or Redo is its own named action and does not toggle the row.
- Freeze the order on open: unmarked, then marked; case-insensitive displayed name, exact item ID for ties. A different mode, replacement of an existing wipe or changed list identities closes the list. When the first edit creates a wipe from none, refresh the row facts and fences without moving or closing the rows. Wrap labels and use one column at 960 px and two when the wide card can fit them, in row-first reading and keyboard order. Do not add a nested scroll area. Use `ItemIcon` with the Progress viewport's existing clip check. Keep other item icon callers and the trader table unchanged. Only the first-write lock changes Lightkeeper's control; access meaning, persistence and compensation stay the same.
- Open a closed list only after current progress can supply its order. While it cannot open, show the unavailable state and reason, keep the line focusable, and announce the reason. If a read fails while the list is open, keep its order and show indeterminate checkboxes named “Found: Unknown” until progress is readable.
- Only the last row changed in this opening offers guarded Undo or Redo. Its named icon button and tooltip sit at the right edge, with the same space reserved in all rows. One-line rows without a secondary line are 44–48 px high. A mark, Undo or Redo does not move or rewrap rows; a failure can add a line.
- **Rejected:** Put the marks in a dialog, add a second scroll view, reorder on each tick, or acquire pictures for the entire expanded list. These change the approved design, move the focus target, or fetch pictures the player has not shown.
- **Reversal cost:** Low; only the remembered order and expanded state are view-local.
- **Important:** no; owner supplied the visible design and this chooses implementation ownership.
- **Chosen by:** agent recommendation for the view. The owner confirmed the read-recovery rule on 2026-12-14.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Lightkeeper | Keep fallback and manual access; separate later chain | Hardcoded quests or Tree changes in M14 change 9 | Low | yes | user |
| S2 | Collector checklist | Per-mode, per-wipe found marks in Progress | Treat finds as hand-ins or leave all found progress unknown | Medium | yes | user |
| D1 | Kappa details | Shared states and first lock reason; one count per quest | New gate rules or one row per named prerequisite | Low | yes | user |
| D2 | Storage | Independent manual item register and existing guarded writer | Objective completion, encoded settings or separate store | High | yes | user |
| D3 | Checklist facts | Unique catalog items and nullable hand-in facts | Estimated quantities, implicit hand-ins or a partial list | Medium | yes | agent; shared-ID rule confirmed by user |
| D4 | View state and pictures | Stable open order and existing cache with shared clip admission | Reorder on each tick or prefetch pictures | Low | no | agent; read-recovery rule confirmed by user |

## Assumptions

None.

## Carried constraints

- **C1:** A Collector mark never changes advice or satisfies any item need. Kind: invariant. Destination: spec: specs/local-progress/spec.md → Requirement: Progress values are independent typed registers.
- **C2:** Only the displayed mode, wipe, eligible item and shown manual winner may be changed or compensated by that control. Kind: invariant. Destination: spec: specs/manual-progress/spec.md → Requirement: Collector found marks use guarded manual entries.
- **C3:** The open checklist does not move the focused item on mark, Undo or Redo. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Collector checklist order stays stable while it is open.
- **C4:** Without affirmative Lightkeeper coverage there is no path action or fabricated data. This change adds no chain. Kind: deliberate gap. Destination: spec: specs/quest-tree/spec.md → Requirement: Goal text distinguishes listed quests from unavailable requirements.

## Diagrams (FULL)

```mermaid
flowchart LR
  P[Shared quest state] --> LT[List and Tree]
  P --> K[Kappa summary]
  C[Effective mode catalog] --> I[Collector rows]
  P --> I
  W[Current Collector winners] --> I
  I --> R[Progress card]
```

```mermaid
stateDiagram-v2
  [*] --> Closed
  Closed --> Open: build order from current rows
  Open --> Open: mark, compensate, read back
  Open --> Closed: close or retire scope/list
```

```mermaid
sequenceDiagram
  participant UI as Collector checkbox
  participant M as Manual progress
  participant Q as Existing write queue
  participant R as Progress reader
  UI->>M: Mark or compensate with shown scope
  M->>Q: Validate eligible item and enqueue
  alt Still eligible in the displayed scope
    Q-->>M: Save outcome
    M->>R: Read back current wipe
    R-->>UI: Publish saved value and release hold
  else The shown winner was replaced
    Q-->>M: Refuse compensation without writing
    M->>R: Refresh the current winner
    M-->>UI: Report the conflict
  else Stale scope or item
    Q-->>M: Drop without writing
  end
```

```mermaid
flowchart LR
  L[Progress ledger] --> A[Raw advice facts]
  L --> M[Collector found register]
  A --> S[Scanner decision]
  M --> P[Collector checklist]
  O[Recorded complete objective] --> P
```

## State & Ownership (FULL)

| State | Owner | Lifetime and invalidation | Authoritative copy |
|---|---|---|---|
| Manual found state | Existing local progress ledger / Manual writer | Mode, wipe and item ID; same read and replay as other manual fields | Winning event |
| Pending, compensation, failure | Manual progress | Scoped action through applicable readback; existing failure clearing | Store outcome and published winner |
| Quest states, level and objective facts | Existing Progress reader and quest state projection | Current publication, retired on mode or wipe change | Effective catalog and joined winners |
| Collector inventory and Kappa counts | Derived queries over the current catalog and projection | Recompute only when their inputs change or first requested | No private persistence |
| Expanded state, sorted order and focus | Progress checklist | One open list; retired with scope/list identity | Widget state |
| Item image | Existing picture cache and shown widget | Matching ID/link and visible clip | Existing picture lease |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Catalog | No valid Collector data for this mode | Existing item data refresh; no alternate catalog | Yes | Player sees items unavailable |
| Progress read | Missing, stale or failed read | Existing read and progress notice | Yes | Player sees Unknown, no stale count or edit |
| Save or compensation | Storage failure or replaced winner | Keep saved value; show guarded conflict or failure and use existing readback | Explicit action only | Player sees the affected row |
| Mode, wipe or item changes during a queued action | The shown target no longer matches | Drop the action; draw the current scope's facts | No replay | Player sees only the current data |
| Item picture | Not shown, missing, refused or stale lease | Release it or show the existing placeholder | Existing picture policy | Player sees the item name and placeholder |
| Older app | Strict decode rejects the event | Open in a version that understands the tag | No retry on older version | Player sees the existing unreadable-wipe notice |

## Resource Bounds (FULL)

| Work | Bound | At the bound | Timeout | At 10× / 100× |
|---|---|---|---|---|
| Summary | One pass over projected quests with fixed reason buckets | No per-quest UI or second gate evaluation | Synchronous | Linear in the accepted catalog; fixed-size summary |
| Checklist | One row per distinct validated item in one catalog quest; sort only on open | Single Progress scroll owner; do not build row content while collapsed | Synchronous | Linear projection, one sort per open; rendered rows follow the opened list, picture work follows visibility and existing cache bounds |
| Writes | Existing shared queue; one actionable operation per displayed item register | Repeated activation while held does not append another event from the old value | Existing store policy | More distinct marks use the same queue and existing ledger bounds |
| Pictures | Existing request, download and disk limits | Hidden or clipped rows release the lease; no new fetch or retry policy | Existing cache deadline | Active picture work follows visible rows and existing cache limits, not the complete list |

## Flow & State Gaps (FULL)

- Mode and wipe changes cannot reuse old winners or apply a pending UI action in the new scope. An old closure is fenced even on a mode round trip. A catalog update that removes an item while its write is waiting rejects that queued action; a missing picture cannot block a mark.
- The first mark can create a wipe through existing rules. A failed write never optimistically changes a mark. A committed mark follows the readback; if the app stops before repaint, it reads the winner on reopen. A read failure is not an empty ledger.
- A recorded completion that belongs to Collector counts without writing a mark. If a separate hand-in record arrives while the list is open, update the row state and count but not its order. Record no new facts from the completed quest state.
- Existing navigation via Ctrl F and the inspector stays independent of the deferred Lightkeeper path action.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| New typed register; reuse queue, fence and undo | Yes | This is player data, and mixing it with objective completion changes Keep/Sell. Reusing the writer preserves scoped durability. | An owner requirement to allow downgrades after writing marks |
| Shared gate projection and text | Yes | Two sets of rules could disagree about the same quest. | None in this change |
| Stable open order and clip-aware item icons | Yes | Prevent moving a focused row on a tick and downloading unseen items. Reuse existing clip admission. | A different approved UI surface with its own shown semantics |
| Second store, inventory inference or log collection | No | The app has no source of Collector findings or hand-ins; no need to change ingested data. | An approved new source and contract |
| Numbered Lightkeeper chain | No | None of the current feeds identifies it. | At least one mode catalog supplies the requirements |

## Risks / Trade-offs

- Older builds cannot read wipes with this tag. Keep the strict behavior and explain the downgrade restriction in the release notes.
- Keep an explicit test against Scanner's actual decision path, with a sale route and a still-needed item, so it would fail if a found tick satisfied the need.
- An unsupported Collector list shape gets a readable unavailable state rather than a denominator made from partial rows. Verify layout with the bundled fonts and inspect final fixture screenshots in both themes. Do not launch the game or use the real profile.
- This fits M with one register and the existing queue, pictures, goal cards and viewport. A separate compatible store would warrant a split before building.

## ADRs

- **In force:** ADR-0041 (typed event ledger and compensation), ADR-0044 (scope and queue), ADR-0046 and ADR-0068 (progress reads and authority), ADR-0053 and ADR-0055 (quest facts and gates), ADR-0059 (Lightkeeper coverage and older-reader policy), ADR-0066 (frame and tokens), ADR-0022 and ADR-0069 (picture policy).
- **To record during apply:** Add an ADR extending ADR-0041 with the Collector found register, its independence from objective progress and its downgrade behavior. Update the architecture index and the ledger row with the ADR. Record the approved Progress treatment in DESIGN.md X15 and the deferral in the roadmap.
