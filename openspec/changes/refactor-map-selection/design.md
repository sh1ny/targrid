# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | App services pass Settings filters to the Map controller, and the workspace independently reads the saved pins (`lib/application/app_services.dart:433-436`, `lib/ui/map_workspace.dart:265-272`). |
| T2 State | Yes | Map needs one selection with three states: none, marker or pin. Today marker and pin have separate owners (`lib/application/map_controller.dart:510-513`, `lib/ui/map_workspace.dart:590-594`). |
| T3 Concurrency | Yes | The Markers controls will submit overlapping saves to the existing writer (`lib/application/settings_controller.dart:132-149`). |
| T4 Boundaries | Yes | The selection becomes a shared read interface for M16 (`openspec/roadmap.md:85`). |
| T5 Volume | No new growing collection | This change keeps one selection and at most one pending value per preference. Settings retains its existing write queue. |
| T6 Risk | No | This changes neither pin writes nor settings storage. |

TIER: FULL

## Context

The owner approved reusing the clean Orca branch `feat/refactor-map-selection` rather than creating a second branch. The code and OpenSpec share one checkout. Pinned `sw` reported version `0.39.1`, interface 3; its branch state was clean, and after fetching main, `HEAD` and `origin/main` both pointed to `a1d739ff05e137b9aea97dc6230ad573ae06b3b4` with zero commits on either side. The fetched main archive had no change of this name.

The workspace checks pin visibility for the bar but not for Escape (`lib/ui/map_workspace.dart:1149-1157`, `lib/ui/map_workspace.dart:376-384`). The red fixture in `test/ui/map_answer_card_test.dart` confirmed the bar was gone after a successful Saved pins write and the answer card remained after the first Escape. The controller checks marker eligibility when categories or quest filters change and when the selected floors change (`lib/application/map_controller.dart:426-433`, `lib/application/map_controller.dart:444-468`, `lib/application/map_controller.dart:775-784`).

Marker rows and group chips currently disable their callbacks while `SettingsController.busy` is true (`lib/ui/marker_preferences.dart:400-410`, `lib/ui/marker_preferences.dart:545-562`). The existing writer calls a field edit against the last committed preferences at its turn (`lib/application/settings_controller.dart:132-149`, `lib/application/settings_controller.dart:191-213`).

## Decisions

### D1: One typed selection in MapController

- Choice: Store one nullable, typed marker or pin identity scoped to the current map. Expose read-only `MapController.selection` independently of a drawable bubble, pin bar or viewport culling. Keep the existing marker admission predicates and put the existing pin checks in the controller: current map, loaded canvas, committed Saved pins filter and record presence. App services pass committed pins and filters together through the existing Map settings sync and run it after first initialization (`lib/application/app_services.dart:408-421`, `lib/application/app_services.dart:433-436`). This keeps startup pins selectable and the controller current without a mounted Map widget. The coordinator approved touching only this Map wiring in `app_services.dart` on 2026-12-13. Confirm the marker browser's captured map and content, current marker visibility or current pin membership on return (`lib/ui/map_workspace.dart:646-662`). An ineligible target leaves the current selection unchanged. Keep hit order, including pin priority over marker hits, and use the same selection for pointer, accessibility and Raid actions. A same-map marker publication with changed content clears only a marker selection. An unchanged publication keeps it, as today (`lib/application/map_controller.dart:488-491`).
- Rejected: Keep pin state in the workspace and check visibility in Escape. This leaves multiple owners. Supplying committed pins through a widget also leaves the app-scoped controller dependent on that widget's lifecycle.
- Reversal cost: medium. M16 will read this selection rather than depend on the workspace.
- Important: yes (binds M16's selection reader).
- Chosen by: agent.

### D2: Escape asks the selection owner to clear

- Choice: Clear on the committed invalidation, before observers render the new map, pins or filters. On a fresh canvas Escape, dismiss a valid pin selection before the answer and review floats, just as today. With no pin selection, no pin can consume Escape. Keep the existing marker Escape behavior, modal, overlay and floor-rail priority, focus restoration on explicit close, and repeat handling.
- Rejected: Remove invalid selection in a build or at the next Escape. A reader between invalidation and that callback could still see a stale target.
- Reversal cost: low.
- Important: yes (the first Escape is visible behavior).
- Chosen by: agent.

### D3: Field edits with shared pending values

- Choice: Keep a pending choice per category or Show all quests in the Markers panel. Group and detail controls read the same value per category, with the last saved value as fallback. Capture the requested target values at activation and send one edit to `SettingsController.save` for only those fields. Each completion removes only the pending values it still owns. Render the canvas from committed settings and leave save errors in the existing Map notice (`lib/ui/map_screen.dart:87-88`). Keep the queue, database and pin/picker busy gates unchanged.
- Rejected: Compute toggles at write time or queue whole settings snapshots. The first can contradict the state shown at the tap after a prior failure. The second can overwrite other edits. Independent pending copies per widget would disagree when a chip and detail row touch the same category.
- Reversal cost: low.
- Important: yes (the controls show pending state and accept edits during saves).
- Chosen by: agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | M14 scope | Selection and Markers only | Wait for M16 or build guide now | low | yes | user |
| D1 | Selection ownership | One typed identity in `MapController`; app services supply committed pins and filters | Workspace-owned pin state or pin supply | medium | yes | agent |
| D2 | Escape | Clear on invalidation; consume only for a selection | Clear during render or at next Escape | low | yes | agent |
| D3 | Pending edits | Shared field values, existing writer | Deferred toggles, settings snapshots or per-widget copies | low | yes | agent |

## Assumptions

None.

## Carried constraints

- C1: There is at most one selection. Removing, hiding or leaving a pin's map clears it without later restoring it. Kind: invariant. Destination: spec: specs/map-controls/spec.md → Requirement: A selected pin has an action bar on the map.
- C2: The selection is a read-only identity independent of viewport and float placement. The controller clears an invalid selection before notifying listeners. Kind: invariant. Destination: doc comment: lib/application/map_controller.dart MapController.selection.
- C3: The canvas reads committed preferences. While Markers is open, its controls share the latest pending choice. Each action fixes its target values when activated and writes only its own fields. Kind: invariant. Destination: spec: specs/marker-preferences/spec.md → Requirement: Markers controls accept edits while saving.
- C4: Escape handles only the top focus layer. Kind: invariant. Destination: ADR 0066.
- C5: The writer alone publishes saved preferences, and pin actions keep their busy rules. Kind: invariant. Destination: ADR 0064.
- C6: A dimmed or offscreen marker can stay selected; a marker made ineligible by a floor, category or quest filter cannot. Kind: invariant. Destination: spec: specs/map-marker-popups/spec.md → Requirement: Offscreen and ineligible selections differ.

## Diagrams

T1 and T4. Map state and its readers:

```mermaid
flowchart LR
  S[Committed Settings] -->|pins and filters via app services| M[MapController]
  A[Pointer, browser, accessibility, Raid] -->|select| M
  M -->|read-only selection| W[Canvas, pin bar, marker details, Escape]
  M -.->|later reader| G[M16 guide]
```

T2. Only one state is active:

```mermaid
stateDiagram-v2
  [*] --> None
  None --> Marker: eligible marker
  None --> Pin: eligible pin
  Marker --> Pin: eligible pin
  Pin --> Marker: eligible marker
  Marker --> None: close, leave map, filter or replace marker content
  Pin --> None: close, leave map, remove or hide pin
```

T3. The next edit can arrive before the first finishes:

```mermaid
sequenceDiagram
  participant P as Markers
  participant S as SettingsController
  participant M as Map canvas
  P->>S: Submit first field edit
  P->>S: Submit second edit while the first saves
  S-->>M: Publish each success, in order
  S-->>P: Finish each edit
  Note over P: Clear pending values only for the matching edit
```

## State & ownership

| State | Owner | Lifetime and invalidation | Authoritative copy |
|---|---|---|---|
| Active selection | `MapController` | One selected map. Clear on explicit dismissal, map change or type-specific invalidation. Do not retain it per map. | One nullable identity. |
| Committed saved pins and preferences | `SettingsController` | Settings publishes them after successful writes or reloads. Map keeps the published pin list by reference. | Settings owns the published snapshots; SQLite is durable. |
| Latest pending Markers choice per field | Markers panel | From edit submission until its completion or panel disposal. A completion cannot clear a newer value. Unmounting the panel does not cancel saves. | The pending value affects the panel only. |

## Failure & visibility

| Module | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Map selection | A browser result or Raid row is no longer eligible, or a pin disappeared. | Ignore a stale action; clear an invalid current selection at publication. | The player may select a current result. | The current Map shows no stale details. |
| Settings writer | One preference save fails. | Keep the last saved value, expose the existing Map error, and continue later admitted edits. | The player can submit a new edit. No automatic retry. | The player sees the existing save notice. |
| Markers panel | The panel unmounts while a write is pending. | The writer finishes admitted edits. A remounted panel reads committed settings; completions do not update a disposed widget. | No replay. | The controls reflect what was saved. |

## Resource bounds

| State or work | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Selection and pin lookup | One identity; pin lookup scans the existing committed list, without copying it. | New selection replaces the old one. | None. | A changed pin list or pin action can cost one scan. Do not scan on unchanged settings notifications or add another scan to each projection. |
| Pending controls | One latest value per saveable category, plus Show all quests. | A newer edit replaces the older pending value for the same field. | Completion follows the existing writer. | Panel state stays fixed even if more writes are queued. |
| Settings queue | Existing FIFO, with one active write and one deferred field edit per admitted action. No hard cap. | Do not refuse a queued preferences edit or add a second queue. | Existing writer behavior. | More human submissions take proportionally longer to drain. Coalescing would change the committed sequence; there is no automated producer in Markers. |

## Flow & state gaps

- Recheck pin membership and category on committed updates. A failed hide or removal cannot clear an otherwise valid selected pin. Unhide or reinsert the same ID does not select it again.
- Map changes clear before binding the next prepared map, whether the change came from the picker or the saved-log map choice. A same-map pan, zoom or search does not clear a target. Preserve existing behavior when another area or inspector covers Map without changing its selected map.
- Keep the browser's existing map, content and visibility fences. A stale browser or Raid action cannot clear a newer selection. A fresh Escape operates at its existing focus layer, never on a hidden stale pin.
- An early completion must not undo newer pending intent, even if the operations overlap on only some categories. Pre-existing save failures retain their Map notice. On restart only committed preferences and pins survive, and there is no selection.

## Mechanism ledger

| Mechanism | Build? | Reason | Evidence that would change the call |
|---|---|---|---|
| Typed selection and synchronous invalidation | Yes | The red test shows what happens when rendering and Escape read different lifetimes. | None for this change. |
| Per-field pending value and edit identity | Yes | Bulk, group and detail controls share fields. Completion of one action must not change a newer displayed choice. | None for this change. |
| New persistence or generic preference framework | No | The existing writer owns durability and the shared pending state is only for Markers. | Another panel needs the same overlapping-field UI. |
| Guide coordinates or bearing | No | M16 needs the selection, but no guide behavior belongs here. | M16 starts. |

## Risks / trade-offs

- Moving marker transitions can disturb reveal or highlight behavior. Keep the existing marker projection and eligibility rules, and rerun their controller, canvas and Raid tests.
- A held save can make the inspector switches differ from the canvas. That is intentional and matches Settings. Use a held-write fixture to prove publication waits for success.

## ADRs

- ADR 0039 keeps Ember selection paint. ADR 0064 keeps one settings writer and pin busy rules. ADR 0066 keeps the focus order and the controls in the Map inspector. ADRs 0050 and 0052 keep the prepared floor policy.
- No new ADR. The Map controller already owns the active map and its marker rules. This change brings pin selection under that owner without changing storage or the frame.
