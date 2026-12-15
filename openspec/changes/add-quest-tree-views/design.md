# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Tree viewport, List session, shared inspector and shell focus. |
| T2 State | Yes | Three graph views and two zoom states (Fit and manual). |
| T3 Concurrency | Yes | List row mounting and focus occur after the shell switches views. |
| T4 Boundaries | Yes | Graph slices and inspector-to-List navigation cross existing module boundaries. |
| T5 Volume | Yes | Catalog-sized views, routed edges and lazy List rows. |
| T6 Risk | No | Read-only view and focus changes; existing edit paths remain. |

TIER: FULL

## Context

- See [proposal.md](proposal.md). Manual branch gate: the owner approved reusing the clean Orca branch. Pinned Specwright 0.39.1 reported interface 3; after the fenced main fetch, `origin/main...HEAD` was `0 0` at `40388ef6ad8ac2d3730fac394a4ac12bae6ccb76`. Neither main ref had an archive of this name; planning and code resolve to the same worktree. No bootstrap or branch creation was needed.
- `QuestGraph` already owns trader slices, prerequisite traversal, direct unlocks and cross-trader edges (`packages/targrid_progress/lib/src/quest_graph.dart:79-114`, `:130-181`). The shared projection supplies quest status and Kappa membership (`lib/application/quest_state_projection.dart:153-190`). List's session owns mode-local status, trader, map, Kappa and selection controls (`lib/application/quest_list_session.dart:26-32`, `:66-157`); its existing lazy row and focus registration does not reveal unmounted rows (`lib/ui/quests/quest_list_view.dart:55-82`, `:221-242`).
- Tree separates geometry and reveal (`lib/ui/quests/quests_screen.dart:403-484`), caps routing (`lib/ui/quests/quest_tree_layout.dart:134-152`) and cached dash pieces (`lib/ui/quests/quest_canvas.dart:17-48`). For one parent with three immediate children, the first forward pass places the children on rows 0, 1, 2 and the backward pass moves the parent to row 1. The second forward pass moves the children to rows 1, 2, 3 and the second backward pass moves the parent to row 2. Row 0 stays empty before rectangles and routes are emitted (`lib/ui/quests/quest_tree_layout.dart:442-469`, `:187-217`). Confirm this fan-out with a failing regression before changing the layout.
- Public `/tasks` responses from `json.tarkov.dev` checked on 2026-12-15 yielded the counts below. Counts include the selected node and use raw `taskRequirements` edges; all referenced IDs were present. The 11 marks are exactly Collector and its 10 prerequisites with 10 links. The view traces four branches to Collector but cannot establish requirements beyond the catalog's marks and links. The older `packages/targrid_progress/test/fixtures/quest_graph/` snapshots are not the source of the live counts; see A1.

| Mode | Quests | Direct median / max | Full before + direct after median / max | Isolated | Kappa true / false / unknown | Extra prerequisites in Kappa path |
|---|---:|---:|---:|---:|---:|---:|
| Regular | 506 | 2 / 7 | 2 / 21 | 246 | 11 / 495 / 0 | 0 |
| PvE | 502 | 2 / 7 | 2 / 19 | 243 | 11 / 491 / 0 | 0 |
| Seasonal PvP | 465 | 1 / 7 | 1 / 13 | 240 | 11 / 454 / 0 | 0 |

## Decisions

### D1: Around selected keeps the route in and the next step out

- **Choice:** Whole trader is default. Around selected includes the selected quest, all known prerequisite ancestors and immediate unlocks, not prerequisites of siblings or unrelated downstream branches. Follow selection changes, including across traders, without changing the saved Whole trader choice. An absent selection prompts a choice in Whole trader; an isolated quest gets a short no-known-links note.
- **Rejected:** One hop each way loses the route; full descendants can turn one selection into a trader-sized graph.
- **Reversal cost:** low. **Important:** yes, visible scope. **Chosen by:** user.

### D2: Keep connector quests in Kappa path

- **Choice:** Seed from the shared affirmative flag and traverse known prerequisite edges once across the union. Keep Done quests and any known prerequisite marked false. For the latter, show text in the inspector that the quest is not itself marked for Kappa. Show a no-marked-quests state when there are no seeds.
- **Rejected:** Filter to marked quests alone, which would cut routes if a feed adds an unmarked prerequisite.
- **Reversal cost:** low. **Important:** yes, visible scope. **Chosen by:** user.

### D3: Unknown is distinct from false

- **Choice:** Keep an unknown-flag prerequisite on the path and identify its Kappa status as Unknown in the inspector. Omit other unknown-flag quests and report their count once in the view. Do not change the Progress tally.
- **Rejected:** Remove all unknowns and break the route, or infer membership from connectivity.
- **Reversal cost:** low. **Important:** yes, visible meaning. **Chosen by:** user.

### D4: One slice feeds the existing canvas

- **Choice:** Retain per-mode view choice in Tree session controls. Make an immutable slice in catalog order using existing graph facts and the existing normalized layout input. In Whole trader, only the current trader's quests count as local, with the existing header, count, exterior labels and trader jumps. In narrowed views, every drawn quest counts for layout and totals; trader names and owning-trader menu actions are presentation facts, independent of layout membership. The graph-view control sits in the Tree toolbar with the trader picker. It sets the scope of Tree, not a new area view; ADR-0066 C1 still applies to List, Tree and Progress. DESIGN.md X15 records it. Every narrowed-view node shows its written trader name, or “Other trader” if unknown. The node menu and Tree inspector offer the owning-trader jump for every quest with a listed trader in a narrowed view. The narrowed header names the view and counts all drawn chain and standalone quests. The existing oversized fallback draws all slice members and names the view. Show unknown prerequisite coverage separately from “no linked quests.”
- Memoize Whole trader by graph and trader, Around selected by graph and center, and Kappa by graph. Cheap membership queries can run while hidden; layout, routing and dashes cannot. Only a drawn node or edge can be marked. Keep global and per-trader reward totals and report the narrowed view's drawn count, including zero and cross-trader matches. Reveal the first match owned by the current trader in Whole trader, or the first drawn match in a narrowed view, if any. Arrow focus stays among drawn nodes. In Around selected, draw immediate unlocks and their links at normal emphasis; the actual prerequisite path remains stronger. Trim leading empty rows once per component using the minimum of real and routed dummy slots.
- The Tree view owns a temporary menu anchor. Right-click or keyboard menu selects the target, but holds the previous slice until the menu dismisses or acts. Apply the new Around selected center on dismissal if graph/mode/selection/view still match; a navigation action supersedes it and an input change closes the stale menu without replay. Use the existing selected-path data independently of this held geometry.
- **Rejected:** Maintain separate layout and painter implementations or rebuild all trader and selected paths on every view switch or edit.
- **Reversal cost:** medium. **Important:** yes, establishes behavior when an action targets a hidden node. **Chosen by:** agent, with navigation specified by D7.

### D5: Zoom is a viewport transform, not another layout

- **Choice:** Keep the existing two scroll axes and default to 100%. Keep scale with each mode's Tree viewport across view switches and align or clamp offsets to the new view. Manual zoom steps multiply or divide by 1.25, through 50–200%; from Fit below 50%, Zoom in enters manual mode at 50% and Zoom out is disabled. Fit uses the drawn, unscaled bounds including section labels, not the viewport-padded canvas; cap Fit at 100%. Scale content and extents around the viewport center on manual zoom. While Fit is active, recalculate it when the graph view, drawn graph or viewport changes. Manual zoom keeps its scale and clamps offsets. Accessibility text scaling stays in layout; the camera scales text, node and hit rectangle together. Menu and toolbar text and targets stay unscaled. Translate the viewport to graph coordinates for the existing minimap and reveal logic. Keep the minimap threshold and strip geometry from DESIGN.md. Reserve space for the named zoom controls at the canvas edge so they cannot cover Fit or the last node. Keep the existing wrap/search layout and shared controls.
- **Rejected:** Remeasure and reroute on zoom, or clamp Fit at a readable scale and falsely claim the graph fits.
- **Reversal cost:** medium. **Important:** yes, viewport behavior. **Chosen by:** agent, for build approval.

### D6: List owns atomic reveal admission and scrolls lazily

- **Choice:** One shell command validates the inspector's shown quest and scope, closes the compact overlay without restoring the opener, and switches to List. The List session atomically sets the selection and real group using the existing filter predicates, clears a saved unresolved map ID or filters that hide the row, preserves other controls and publishes one superseding request. Shell navigation revision and normal restore (`lib/ui/shell.dart:299-324`, `:367-433`), together with the current mode, quest and group, guard the handoff. Leaving List, opening a higher focus layer, superseding or changing mode invalidates the request. Player scrolling, a List filter, status or grouping change, another row selection or moving focus also cancels it. A reveal canceled by player input does not run the normal focus restore. If progress moves the row to another group before focus, cancel rather than switching groups again.
- Keep the existing lazy scroll view and natural extents. Reveal mounted rows directly. For an unmounted row, compare its ordinal in the existing display order with mounted row ordinals; advance toward it in bounded overlapping viewport steps using the actual scroll position. Take at most one step per completed layout, stop on the exact row or a bound with no progress, and revalidate the request before every step. Row intervals, not a duration, bound the scan; each step must advance toward the target or consume a bounded leading/trailing non-row region. No guessed variable-height offset or independent scroll region. Focus the exact row only after it is mounted and visible. Normal shell restore remains the only fallback; suppress it while this explicit handoff owns focus.
- **Rejected:** Recenter the viewport on an internally anchored sliver, which gives the last row blank space below it or needs another scroll-position mechanism; render every row at once or guess heights.
- **Reversal cost:** medium. **Important:** yes, cross-view focus contract. **Chosen by:** agent, for build approval.

### D7: Explicit jumps reveal; ordinary view changes retain context

- **Choice:** The user approved the transitions below. A quest jump always ends with the requested row selected, visible and focused. A jump changing view updates the control without an extra notice or dialog. The remembered center is separate from the visible selection. When the center is not drawn, there is no selection, path or path dimming; reward dimming applies and the inspector shows its no-selection or reward content. A trader pick keeps a valid center. Escape or an empty-canvas click clears both.

| Action | Whole trader | Around selected | Kappa path |
|---|---|---|---|
| Pick trader | Show that trader | Open Whole trader for that trader | Open Whole trader for that trader |
| Pick quest from search or another explicit quest jump | Select and reveal in owning trader | Select and recenter on target; update saved trader | Stay for a drawn target; otherwise open Whole trader for its owner; update saved trader |
| Open in owning trader from node menu | Open Whole trader for owner | Open Whole trader for owner | Open Whole trader for owner |
| Ordinary view switch | Keep the current trader; mark a selection only if drawn | Reuse the valid remembered quest, or show the prompt | Mark the selection only if drawn |
| Plain node selection | No trader change | Rebuild and reveal around the new center without trader change | No trader change |
| Escape or empty-canvas clear | Clear selection and remembered center | Clear selection and show prompt | Clear selection and remembered center |
| Catalog refresh or mode round trip | Prune retired IDs/trader; use destination mode controls | Rebuild around valid destination center | Drop retired IDs; retain only drawn focus |

- **Rejected:** Switch to Whole trader for every explicit jump, which needlessly leaves Around selected and Kappa path; or keep the current view for every jump and risk hiding the target.
- **Reversal cost:** low. **Important:** yes, visible navigation. **Chosen by:** user.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | M14 change 10 and leading-gap fix | Lightkeeper, standing, List redesign | Low | Yes | User |
| D1 | Around selected | Ancestors and immediate unlocks | One hop or all descendants | Low | Yes | User |
| D2 | Kappa false prerequisites | Keep and label | Break the path | Low | Yes | User |
| D3 | Kappa unknown flags | Keep on-path with Unknown, count other unknowns | Infer or hide on-path flags | Low | Yes | User |
| D4 | Tree slice | One input and existing canvas | Separate layouts or repeated traversal | Medium | Yes | Agent |
| D5 | Zoom | Transform viewport over cached geometry | Reroute or false Fit | Medium | Yes | Agent |
| D6 | List reveal | Atomic filters, bounded lazy reveal and focus | Recentered viewport, estimated offsets or eager mount | Medium | Yes | Agent |
| D7 | Explicit jumps | Always select, reveal and focus; stay narrowed when applicable | Always switch or always stay | Low | Yes | User |

## Assumptions

- **A1:** Live catalog counts are observations from the three public responses, not assertions about shipped data. The older frozen graph fixtures, which mark 13 Kappa quests per mode, do not confirm the current live counts. D1–D3 do not depend on these counts remaining stable.

## Carried constraints

- **C1:** Do not recalculate visibility-independent progress or mutate quest facts when selecting a view. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Kappa path shows catalog evidence without guessing.
- **C2:** Keep global reward counts distinct from drawn matches. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Reward search distinguishes drawing from match totals.
- **C3:** Discard stale List reveal requests before applying focus. Kind: invariant. Destination: spec: specs/quest-list/spec.md → Requirement: Inspector opens a quest in its real List group.
- **C4:** Zoom, progress and reward changes do not regenerate routing or dashes when geometry inputs are unchanged. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Tree zoom uses the drawn geometry.

## Diagrams (FULL)

```mermaid
flowchart LR
  G[Existing graph and quest state] --> S[Active Tree slice]
  S --> L[Existing layout and edge cache]
  L --> V[Zoomed viewport]
  L --> M[Minimap]
  V --> M
```

```mermaid
stateDiagram-v2
  [*] --> WholeTrader
  WholeTrader --> AroundSelected: choose Around selected
  AroundSelected --> AroundSelected: select or clear
  AroundSelected --> WholeTrader: choose Whole trader
  WholeTrader --> KappaPath: choose Kappa path
  KappaPath --> AroundSelected: choose Around selected
  AroundSelected --> KappaPath: choose Kappa path
  KappaPath --> WholeTrader: choose Whole trader or jump outside path
```

```mermaid
sequenceDiagram
  participant I as Shared inspector
  participant S as Shell
  participant L as List session
  participant R as Lazy rows
  I->>S: Open in List for shown quest and scope
  S->>L: Validate and publish actual group, filters, selection and request
  S->>R: Show List
  R->>L: Recheck current request and row identity after layout
  R->>R: Focus exact mounted row and consume request
```

```mermaid
flowchart LR
  P[Shared quest projection] --> F[Existing List filter predicates]
  F --> R[One exact reveal request]
  R --> L[Existing List row and focus registration]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Tree choice, trader, selection and keyboard target | Tree controller | Session, per mode | Prune against current graph and slice | Current mode session |
| Remembered center | Tree controller | Session, per mode | Cleared by the player or when its ID leaves the catalog | Current mode session |
| Slice and geometry | Tree controller for slice, visible Tree for geometry | Only current inputs; no historical graph cache | Graph, active slice, metrics or viewport grid width | Current catalog and visible geometry |
| Fit/manual zoom, offsets and minimap outline | Tree viewport | Session, retained while hidden | Clamp on extents change; reset Fit when requested; no layout while hidden | Scroll positions and viewport transform |
| List filters and reveal intent | List session | Mode-local controls and one pending reveal | Replaced by a newer request; retired on view/scope loss | Current session |
| Open menu anchor | Tree viewport | One open menu | Release on dismissal, view or scope change | Existing menu opener and held slice |
| Focus and scroll reveal | List view under shell navigation revision | Active List handoff | Drop stale frame callback; clamp to live row geometry | Actual row FocusNode and existing scroll position |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Graph | Unavailable or rejected | Existing catalog recovery | Yes | Player sees existing message |
| Narrowed graph | No selection, no known links or no Kappa marks | Choose Whole trader or a valid quest; preserve controls | Yes | Player sees a distinct explanation |
| Geometry | Routing or dash budget exhausted | Existing fallback | On next geometry change | Player can still inspect known links |
| Reveal | Stale scope, target gone or destination left | Cancel; never focus an unrelated row | New explicit action only | Current destination stays in place |

## Resource Bounds (FULL)

| Work | Bound | At the bound | Timeout | At 10× / 100× |
|---|---|---|---|---|
| View projection | One traversal of reachable nodes and edges per relevant slice change; one deduplicated node/edge set | Existing accepted catalog and graph limits | Synchronous | Linear; no per-seed closure or drawing-time traversal |
| Routing and dashes | Existing 2,000 gutter crossings and 16,384 dash pieces per layout | Existing grid and solid strokes | Synchronous | No growth beyond existing drawing budgets |
| Zoom and minimap | One scroll transform; one minimap geometry derived from active layout | Clamp extents; no second layout or requests | One frame per update | No extra node count or path work on zoom; geometry cost unchanged |
| List reveal | One pending request, one overlapping viewport step per completed layout, at most rows plus leading/trailing regions; only shown rows are built | New request replaces old; no movement or exhausted bounds cancel | Frame-driven, no timer or retry | An explicit long jump traverses more viewports, but only one viewport is built at once |
| Pictures and writes | Existing picture visibility leases and Manual write fence | Existing admission and recovery | Unchanged | Zoom and views cause no eager fetches or writes |

## Flow & State Gaps (FULL)

- Hidden Tree can accept intent and catalog updates; membership needed by the inspector and controller stays available, but Tree must not build layouts or dashes until shown. On show use current inputs before revealing or restoring offsets. Zoom does not change logical keyboard targets.
- Handle switching modes between List admission and mounting, including a round trip, and leaving List or opening another focus layer with a callback pending. Resolve the current group at admission and cancel if progress moves the row before it can be focused.
- No restart restores a temporary view, zoom or reveal. No operation introduces a new persistence dependency.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| One filtered slice and shared geometry | Yes | Independent layouts would drift on status, routes and hit tests | A different approved graph renderer |
| Viewport transform with cached geometry | Yes | Rebuilding routes on zoom would regress #174 | A renderer inherently separating view and route work |
| One mode-scoped last-wins reveal | Yes | Layout is deferred; old callbacks could steal focus | Shell supplying a synchronous mounted destination |
| Second evaluator, renderer, history or retry queue | No | Existing modules already own the facts and work | A separately approved contract change |

## Risks / Trade-offs

- Fit may make long real chains too small to read. It is an overview; Zoom in, node tooltips and inspector restore detail. Verify controls, clipping, hit targets, lock wording and path contrast at both widths and in both themes.
- Navigation is the highest-risk seam. Test first and last rows, grouped and ungrouped rows, unresolved saved map filters, stale requests and actual keyboard focus. Keep scope M by reusing the existing focus and lazy row mechanisms, without a new indexing dependency, state store or renderer.

## ADRs

- **In force, constraining this change:** 0053 (catalog graph), 0055 (availability), 0059 (goal coverage), 0066 (frame and selection), 0068 (mode and read ownership), 0069 (picture policy).
- **To record during apply:** None. Update DESIGN.md's Tree instructions and inspector action.
