# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Tree canvas, new minimap, shared inspector and badge. |
| T2 State | Yes | Tree drawing geometry is cached by input and width (`lib/ui/quests/quests_screen.dart:355-377`). |
| T3 Concurrency | Yes | Existing asynchronous portrait leases extend to nodes (`lib/ui/trader_badge.dart:179`). |
| T4 Boundaries | Yes | Tree nodes gain consumers of the shared state and portrait badge. No persistent or external contract changes. |
| T5 Volume | Yes | Edge dash extraction iterates by path length (`lib/ui/quests/quest_visuals.dart:138-148`). |
| T6 Risk | No | Display and navigation only; use the existing state controls without modifying progress writes. |

TIER: FULL

## Context

- M14 change 5 already uses the same inspector for either view. Its details include the cached picture, shared state and trader, Map navigation, objectives, state controls, prerequisites, unlocks and rewards (`lib/ui/shell_area_descriptions.dart:194-215`, `lib/ui/quests/quest_inspector.dart:100-203`). Keep those sections, including the conditions on prerequisite links. No new inspector action ships here.
- Tree stays mounted even when the shell presents a different area or its tab is hidden (`lib/ui/shell.dart:670-675,735-744`, `lib/ui/quests/quests_screen.dart:37-44,530-553`). The pane layout builder calls `_layout`, which also prepares edge paths (`lib/ui/quests/quests_screen.dart:355-377,646-662`).
- Layout already falls back above 2,000 gutter crossings (`lib/ui/quests/quest_tree_layout.dart:13,140-152`). The edge cache eagerly extracts dashes without a piece cap (`lib/ui/quests/quest_canvas.dart:22-48`, `lib/ui/quests/quest_visuals.dart:138-148`). #174 remains actionable on both hidden layout and dash work.

## Decisions

### D1: Share data, not a second set of view rules

- **Choice:** Render from the controller's existing quest projection and `TraderBadge`. Put lock reason and recorded objective summary formatting at the shared presentation boundary. Measure one name and one secondary line with the current text scaler before running the existing chain layout. Keep the reward and error marks, with full truncated text in the tooltip and semantics.
- **Node text:** Put the reward badge on the name line. Reserve space on the second line for save feedback followed by the state word; then fit the external trader name before the lock reason or objective count. Measure both lines using the bundled font styles and current scaler; grow shared node width when necessary for the mandatory labels. Announce the name, external trader, projected state and save feedback; put the full secondary detail in the hint and tooltip.
- **Rejected:** Derive availability in the painter or use a new layout engine. Both would make view behavior diverge from the existing rules.
- **Reversal cost:** Low.
- **Important:** No; implements S1 and S2 without changing state rules.
- **Chosen by:** agent.

### D2: Gate geometry on visibility and paint the minimap from the same rectangles

- **Choice:** Draw only with Quests and Tree selected and Settings closed; Settings can hide the workspace without changing area (`lib/ui/shell.dart:594-601`). An inspector scrim still shows the Tree. Save both scroll offsets before detaching, then restore and clamp them to current extents before applying any newer reveal. Keep the graph's FocusNode attached to a retained Tree host around the drawing subtree; let existing shell focus routing restore it and use the controller's current focused ID. When shown, refresh stale geometry once using current inputs. Reuse node rectangles and scroll positions for the minimap; reserve its own strip at the pane threshold in the spec. Cache rounded locked borders by measured node size, and bound edge dash extraction per geometry update.
- **Rejected:** Keep an offstage drawing subtree or lay out a second miniature graph. Both repeat work the player cannot see.
- **Reversal cost:** Medium.
- **Important:** Yes; affects the canvas allocation and bounds.
- **Chosen by:** agent (internal implementation delegated; Ormy set visible behavior).

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Toolbar scope | Picker and secondary line | New graph modes or zoom | Medium | Yes | User and Ormy |
| S2 | Visual semantics | Ember prerequisites; Locked border; read-only minimap | Neutral or outgoing path; external-trader dashes | Low | Yes | Ormy |
| S4 | #174 | Skip hidden layout and cap dashes | Keep open | Medium | Yes | Ormy |
| D1 | State ownership | Shared projection and badge | Tree-specific rules | Low | No | Agent |
| D2 | Canvas and minimap | One geometry source and explicit visibility | Offstage work and second graph | Medium | Yes | Agent |

## Assumptions

None.

## Carried constraints

- **C1:** Do not infer availability in the canvas. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Nodes show the recorded quest state.
- **C2:** Conditional link facts survive the drawing fallback. Kind: invariant. Destination: spec: specs/quest-tree/spec.md → Requirement: Tree drawing work stays bounded.

## Diagrams (FULL)

```mermaid
flowchart LR
  P[Quest projection] --> T[Tree nodes]
  P --> L[List rows]
  P --> I[Shared inspector]
  C[Picture cache] --> T
  C --> L
  C --> I
  G[Tree geometry] --> T
  G --> M[Minimap]
  V[Scroll positions] --> M
```

```mermaid
stateDiagram-v2
  [*] --> Hidden
  Hidden --> Visible: Quests Tree shown
  Visible --> Hidden: area or tab leaves
  Visible --> Visible: new input or viewport
```


## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Catalog and projected quest state | Existing Tree controller and projection | Current publication | Mode, catalog or progress changes | Current projection |
| Selection, reward filter and keyboard target | Existing Tree controller | Session per mode | Existing controller rules | Controller |
| Tree geometry, paths, offsets and graph focus attachment | Quests Tree view state | Retained host in mounted Quests area | View, text metrics or pane width changes while visible; clamp restored offsets | Geometry from current view; actual scroll positions while mounted |
| Minimap viewport | Tree scroll positions | Visible pane | Scroll or resize | Canvas viewport and offsets; no independent state |
| Portrait files and leases | Existing picture cache and badge | Existing cache/visible widget policy | Catalog links and visibility | Cache |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Projection | Inputs become unreadable | Shared unavailable state, no invented availability | Existing refresh | Player sees reason |
| Badge | Image cannot be used | Initials without moving the label | Existing cache policy | Player sees initials |
| Canvas | Gutter or dash budget hit | Existing grid fallback; solid edges for dash overflow, details unchanged | Geometry rebuild only | Player can inspect prerequisite facts |
| Minimap | No positive finite viewport yet | Do not paint until layout supplies it | Next layout | No incorrect viewport outline |

## Resource Bounds (FULL)

| Work | Bound | At the bound | Timeout | At 10× / 100× |
|---|---|---|---|---|
| Links | Existing 2,000 gutter crossings | Existing All quests fallback | Synchronous | No more routed segments |
| Edge dash extraction | At most 16,384 pieces per geometry build, in route order. Count the required pieces from each conditional path's metrics before extracting; if a route cannot fit the remaining budget, draw it solid. | No partial or truncated link; later fitting routes can still use the remaining budget | Synchronous | Piece count remains fixed; measurement work bounded by routed geometry |
| Locked node border geometry | One dashed rounded path per current node size | Replace when size changes | Synchronous | Shared by all locked nodes |
| Minimap and node rectangles | One pass over active trader's laid-out nodes on geometry changes; repaint viewport separately on scroll | Reuse existing catalog and geometry limits; no second layout or fetch | Synchronous | More drawing marks, not more layout passes on scroll |
| Pictures | Existing cache and visible leases | Existing cache queue/backoff and badge initials | Existing cache | No tree-wide prefetch |

## Flow & State Gaps (FULL)

- Hidden inputs may change repeatedly. On show, use only current input and restore scroll within new extents; explicit current-mode reveals take precedence over restored offsets.
- Keep selection tracing and reward dimming independent of geometry preparation. Selection, scroll and progress changes do not regenerate cached edge strokes. Portrait visibility still follows clipping and area visibility.
- Existing manual writes, failure marks, Undo and Retry remain in their current paths; the Tree reads the published result rather than predicting it.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Visible-only rendering and cached dashes | Yes | #174; work can otherwise run when no Tree is shown or scale with long links | A future renderer that intrinsically bounds both |
| Viewport overview | Yes | Approved design; same layout source as scroll viewport | None for this scope |
| Separate state projection or picture cache | No | Existing owners supply both | No current gap |
| Zoom, graph modes, new persisted state and background rendering | No | Outside this change | Separate approved requirements |

## Risks / Trade-offs

- A docked inspector or enlarged text reduces the useful canvas. Test actual pane width, measure nodes with bundled fonts, and keep search and picker reachable when wrapped.
- Path contrast depends on both themes. Inspect the final fixture screenshots after any visual fix, including states, marks and dashes.

## ADRs

- **In force, constraining this change:** 0041/0057 (existing guarded writes), 0053/0055 (graph and availability), 0066 (frame and selection), 0068 (mode), 0022/0069 (picture cache).
- **To record during apply:** None.
## Follow-up: add-quest-tree-views

The owner moved Open in List, Around selected, Kappa path, zoom and fit to M14 change 10. For Open in List, validate mode and ID before switching; atomically choose the actual group and clear only conflicting filters (including a saved unresolved map filter). Keep compatible filters. Reuse shell focus routing and use one mode-scoped last-wins request. For an unmounted row, consider a lazy sliver anchor with natural scroll bounds and preserved neighboring row position when the target leaves its group. Test first/last rows, stale requests and edits while the inspector owns focus. No reveal code ships here.
