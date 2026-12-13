# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The rail, top bar, palette and shortcuts sheet gain a shared description. |
| T2 State | Yes | The selected workspace has three states (`lib/ui/shell.dart:661-699`); its representation changes, not its transitions. |
| T3 Concurrency | No | The refactor retains existing deferred focus and map-save guards (`lib/ui/shell.dart:334-342`, `lib/ui/shell_palette.dart:159-176`); it adds no asynchronous work. |
| T4 Boundaries | Yes | The frame and Quests replace their boolean interface (`lib/ui/shell.dart:691-696`, `lib/ui/quests/quests_screen.dart:122-126`). |
| T5 Volume | No | Existing navigation covers a fixed set of destinations (`lib/ui/shell_rail.dart:5-15`). |
| T6 Risk | No | No persistence or data work is in scope. |

TIER: FULL

## Context

- The rail defines its own names, icons and tooltips, the palette repeats key caps, and the sheet repeats names and keys (`lib/ui/shell_rail.dart:5-24`, `lib/ui/shell_palette.dart:24-44`, `lib/ui/shortcuts_sheet.dart:103-106`). The domain reserves numeric keys even for future areas (`lib/domain/map_shortcuts.dart:94-103`).
- Mounting uses numeric positions; the inspector and top-bar name default to Map (`lib/ui/shell.dart:661-699,747-779,799-803`).
- The Quests view switch has two entries. Tree stays mounted even when hidden; Progress is only built when selected. Search and opening a quest select Tree (`lib/ui/quests/quests_screen.dart:40-46,164-187,444-462`).
- Manual branch gate (owner-approved Orca workaround): pinned `sw` 0.39.1 reported interface 3; `sw vcs state` reported clean Git worktree `feat/refactor-area-descriptions` at `2b2e5317fbb1709c3a7119e07ef5df02fa6560a2`. `origin/main...HEAD` was `0 0`; planning and code resolve to the same worktree. No branch or bootstrap was needed.

## Decisions

### D1: Typed destinations and one frame description module

- **Choice:** Keep a typed identity for the three mounted workspaces and collect ordered rail entries and their kinds (workspace, Settings, utility, coming later) in `shell_area_descriptions.dart`, a part of the shell library that can use its private state. Route by kind and keep existing utility actions. Require content, inspector, default focus, top-bar context (name or view control), and menu state (including explicit no-menu) for every workspace. No frame consumer derives identity from display text or numeric position; a position is only an index into the already ordered stack. Use required fields and exhaustive cases without a Map fallback. Keep Settings as a layer with a typed back destination. The shell imports the Quests UI library, not the reverse. Share reserved numeric names and keys through a small pure definition in `lib/domain/area_keys.dart`; comma remains a frame binding.
- **Rejected:** Keep positional indices and a parallel metadata table. A new area could still be omitted from rendering or selection and silently get another area's content.
- **Reversal cost:** medium; several callers share the interface but nothing is persisted.
- **Important:** yes (interface for later areas).
- **Chosen by:** agent.

### D2: Drive tabs and content from ordered Quests view definitions

- **Choice:** Use an enhanced enum `QuestView` in the Quests UI library. The enum values are the ordered descriptions and the IDs, so no separate list can omit an ID. Each value supplies its label, icon, test key, mount policy and a builder. The Tree builder is a static or top-level function in the same library that invokes the existing private Tree renderer on the supplied `QuestsScreenState`; the frame cannot call that renderer. Both segmented and compact controls iterate the enum, and the top bar measures the widest label multiplied by the number of segments, preserving today's equal-width control. The shell writes the session-local selection. `QuestsScreen` gets a read-only listenable and a synchronous request callback, used by search and quest opening to select Tree. Keep Tree as the initial view and keep the shared area inspector and existing focus paths unchanged. A third view adds one enum definition with its renderer; generic controls and content selection need no new branch.
- **Rejected:** Add a third case to several parallel tab, content, and layout switches. That requires matching edits for every future view.
- **Reversal cost:** low; the selection is session-local.
- **Important:** yes (interface consumed by M14 change 5).
- **Chosen by:** agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Preserve behavior; no List | Combine with feature or behavior fixes | Low | yes | user |
| S2 | Keys | Share only area keys | Move all actions now | Low | yes | user |
| D1 | Destinations | Required typed frame descriptions, including top-bar context and open menus | Parallel index tables | Medium | yes | agent |
| D2 | Quests views | Ordered enhanced enum with shell-owned selection | Parallel view switches | Low | yes | agent |

## Assumptions

None.

## Carried constraints

- **C1:** Tree stays mounted while hidden; Progress need not. Adding a view does not change the destination of tree-specific actions. Kind: invariant. Destination: doc comment: `lib/ui/quests/quests_screen.dart QuestView`.
- **C2:** Numeric keys 1 to 6 remain reserved even for areas that cannot open yet, so a saved Map binding does not lose its key when a destination ships. Kind: invariant. Destination: doc comment: `lib/domain/area_keys.dart AreaKey`.

## Diagrams (FULL)

```mermaid
flowchart LR
  K[Reserved area keys] --> D[Frame descriptions]
  K --> R[Map binding validation]
  D --> N[Rail and keyboard]
  D --> P[Palette and shortcuts sheet]
  D --> B[Top bar]
  D --> W[Mounted content and inspector]
```

```mermaid
stateDiagram-v2
  [*] --> Map
  Map --> Scanner: activate Scanner
  Map --> Quests: activate Quests
  Scanner --> Map: activate Map
  Scanner --> Quests: activate Quests
  Quests --> Map: activate Map
  Quests --> Scanner: activate Scanner
  note right of Quests: Settings layers over any workspace; it does not replace the remembered workspace.
```

```mermaid
flowchart LR
  V[Ordered Quests view descriptions] --> T[Top-bar segments or menu]
  V --> C[Quests content]
  T --> I[Selected view ID]
  I --> T
  I --> C
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Workspace and Settings back destination | Shell | Session | Existing navigation and Settings transitions | Typed workspace selection |
| Quests view | `_BlackgridShellState` | Session | Tab selection or synchronous Tree request | Shell's `ValueNotifier<QuestView>`, exposed to Quests as a `ValueListenable` |
| Rail roving focus, inspector state and focus scopes | Existing owners | Frame session | Existing focus and layer rules | Existing state; descriptors add no copy |

## Failure & Visibility (FULL)

| Component | Fails / dies mid-operation → | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Frame descriptions | Omitted required workspace implementation | Compile error or failing coverage test; no Map fallback | Not applicable | Developer |
| Quests views | Missing label, icon, mount rule or renderer for a new view | Required enum fields prevent compilation; iteration covers every value | Not applicable | Developer |
| Navigation and Quests view selection | Opener no longer eligible or deferred navigation stale | Keep existing focus fallback and revision guards | No new retry | Player sees the same eligible destination |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Descriptions, workspace scopes and view definitions | Ten rail entries, three mounted workspaces, two view definitions in this change | New entries require source edits | None | Work grows linearly with source-defined entries, not catalog or profile size. Revisit mounting cost before adding many live workspaces. |

## Flow & State Gaps (FULL)

The shell keeps its existing navigation-revision guard across map writes and deferred focus. Modal layers continue to block lower layers' input. A restart starts at Map; Tree remains the initial Quests view. No new state crosses process, isolate or storage boundaries.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Required typed workspace descriptions | Yes | Several surfaces now have to agree; consumers cannot silently choose Map | Not applicable |
| Registry with runtime registration | No | All destinations are known at compile time | A real dynamic destination source |
| New action table or focus dispatcher | No | Existing action and focus policy stays in place | The scheduled action-table work or a separately approved behavior change |

## Risks / Trade-offs

- Before moving code, test choosing a view from the compact menu, remembering Progress across area and Settings changes, the sheet's area rows, conflict and restore handling for keys 1 to 6, and the full ordered rail tooltip list. Extend existing frame tests for any missing key and focus coverage. Use bundled fonts for layout assertions.
- Run the same behavior assertions after the move. Adapt `quest_widget_harness.dart` to the new interface without changing what its tests assert.
- The concurrent portrait change touches Quests, inspector and palette rendering. Limit edits there to the view and destination seams.

## ADRs

- **In force, constraining this change:** ADR-0066 (frame, layer precedence and eligible focus in C11), including its use of ADR-0064 for Settings writes.
- **To record during apply:** none. This is the implementation of the existing frame contract.
