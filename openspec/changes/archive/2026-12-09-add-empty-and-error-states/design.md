# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Quests has a private banner; Map and Scanner draw their own states (`lib/ui/quests/quests_screen.dart:1019-1067`, `lib/ui/map_workspace.dart:1219-1258`, `lib/ui/answer_strip.dart:80-105`). X23 adds shared presentation. |
| T2 State | Yes | The marker note has distinct floor, group, quest and search causes. Stats starts with empty totals before a read completes (`lib/application/local_stats_controller.dart:51-59,195-216`). |
| T3 Concurrency | Yes | Catalog cache and refresh completion can overlap; map picture requests finish asynchronously; neither should replace newer state (`lib/application/catalog_controller.dart:113-151,194-242`, `lib/application/map_controller.dart:806-849`). |
| T4 Boundaries | Yes | Show filters opens the shell-owned inspector and selects a tab. Add a read-only catalog failure getter and carry the manual screenshot read's own cause across the watcher and session boundary (`lib/ui/shell.dart:80-84,191-225`, `lib/application/catalog_controller.dart:55-63,235-240`, `lib/data/screenshot_directory_watcher.dart:40-44,510-537`, `lib/application/map_session_controller.dart:33-37,415-438`). |
| T5 Volume | No | The note inspects the existing inventory when filters change. It keeps no list of individual markers and adds no source or queue. |
| T6 Risk | No | Existing actions keep their write, download consent and failure rules. The note, skeleton and banners make no request on display. |

TIER: FULL

## Context

- The owner approved reusing the clean Orca branch rather than creating another worktree (sh1ny/specwright#258). Manual branch gate: repo-local OpenSpec root; installed `sw` 0.39.1 reported interface 3; `sw vcs state` reported a clean `feat/add-empty-and-error-states`; `main`, refreshed `origin/main`, and `HEAD` were all `0998b385d1fe1ce2e677b7a448908d25714caa96`. The branch was zero commits ahead and no change of this name was archived.
- Map builds projected markers only after category, floor and quest eligibility checks. Search assigns `dimmed` on that projection and does not change eligibility. The viewport then culls projections separately (`lib/application/map_controller.dart:858-878,944-1028`). Saved pins are drawn separately, respect their own switch, and dim by pin label (`lib/ui/map_workspace.dart:206-212,1390-1407`). The Markers tab already contains the controls and group labels (`lib/ui/map_inspector.dart:121-140`, `lib/ui/marker_preferences.dart:15-26`).
- Map's layout measures the picker, floor deck, actions, answer stack and bottom controls together. It places an eligible bubble first in free space, then can give back the answer and bottom stacks. A bubble that still cannot fit is not painted (`lib/ui/map_overlay_layout.dart:132-203,215-265`). The shell owns the inspector selection and overlay keyboard scope (`lib/ui/shell.dart:80-94,191-225,617-624`).
- The artwork owner publishes saved check and install state per map. Map reads this status while `MapController` owns scene demand. The controller discards superseded results and retains a previous scene on a failed redraw under the same map and floors (`docs/adr/0065-own-map-artwork.md:14-20`, `lib/ui/map_workspace.dart:921-929`, `lib/application/map_controller.dart:752-809,818-849`). The Map currently displays the controller's raw error (`lib/ui/map_workspace.dart:1224-1257`).
- The catalog publishes a status and player-facing message. Its `CatalogFailure` is private (`lib/application/catalog_controller.dart:55-63`). The controller writes the message where it knows whether the snapshot stayed in use, and expiry is separate from network failure (`lib/application/catalog_controller.dart:13-33,133-151,229-250`). Settings already calls the manual refresh and disables it in unknown mode or while loading (`lib/ui/settings/item_map_data_settings.dart:24-53`).
- The Scanner answer already owns the history, scan review and return actions and renders its error separately (`lib/ui/answer_strip.dart:43-105,150-159`). The history loader fences a return to a selection after a read and preserves the row if the item is missing (`lib/application/selection_controller.dart:412-439`). The inspector can still render retained history rows after a read error (`lib/ui/evidence_panels.dart:399-465`).
- Quests already distinguishes loading, no mode, no data, invalid graph and unreadable progress. Progress reads the catalog without needing a drawable graph (`lib/ui/quests/quests_screen.dart:509-565`, `lib/ui/quests/quest_progress_view.dart:35-97`). Stats currently treats any empty totals as no activity before showing read failures (`lib/ui/stats_dialog.dart:69-99`). Import knows whether a failure happened before or after a commit but both busy operations read "Working…" (`lib/ui/import_dialog.dart:47-82,90-121,274-284`).

## Decisions

### D1: Reuse the X23 patterns without moving controls

- **Choice:** Share simple empty, skeleton and inline banner widgets in `lib/ui/ember`. Views supply their own title, words, severity, row geometry and at most one recovery action. Use X23's centered empty form in a full pane and the left-aligned compact form in narrow inspector panels. Keep the current menu and form footprints; use short text in a search result or missing field rather than adding a panel there. Existing loading labels stay readable alongside static placeholders where content has rows. Leave usable content in place during a refresh. Preserve X10's normal Scanner answer height, ready layout and actions. The catalog failure banner is not a normal answer and may increase that block's height while a failure is present. M15 owns its redraw. This follows the owner's UI rules A1, A2, A4, B6–B8, D16, E19, E22–E23 and F26, F29. X23's still loading rows are stricter than F29's allowance for small fades.
- **Rejected:** A single state widget that decides product copy and retries, or a full-screen state wrapper over the shell. These would hide each area's retained content and bypass its existing actions.
- **Reversal cost:** Low.
- **Important:** Yes. Defines the visible states and preserves the frame.
- **Chosen by:** User (X10, X23 and ADR-0066).

### D2: Search dims; only quest filters hide

- **Choice:** Keep X13's current search behavior. In a search with no matching eligible markers, use "No markers match your search" and "Show filters" when no bubble is open. Use "Filters hide every marker" and the same action for quest filters that remove all otherwise eligible markers. Correct X23 in `DESIGN.md` in this change. A selected dimmed marker stays clickable and its bubble takes precedence over the note.
- **Rejected:** Change search eligibility to hide nonmatches. This would change clicking, keyboard navigation and selection outside the state change.
- **Reversal cost:** Low.
- **Important:** Yes. Changes which text the player sees while preserving a published search contract.
- **Chosen by:** User, Orca reply `msg_d0f9a6c1f6aa`: keep shipped dimming and correct X23.

### D3: Diagnose the active floors before viewport culling

- **Choice:** Read marker eligibility at the existing controller boundary; use the same floor, category, quest and search predicates that feed the projection. Skip the note while map artwork is unavailable, no scene for the active map and floors is ready, or an artwork error needs attention. A redraw while panning a usable scene does not suppress the note. Otherwise classify in this order: no markers on the active floors; floor has markers but all their categories are switched off; at least one enabled floor marker but quest filters exclude all; eligible markers remain but the current search matches none. Quest filters include Quest name, Quest trader and the progress filter used while Show all quests is off (`lib/ui/map_workspace.dart:196-203`, `lib/application/map_controller.dart:1017-1039`). A matching eligible marker anywhere on the active floors suppresses the note, even if panned offscreen. A shown saved pin counts as one marker and uses the same label-search predicate as its painter. Its existing map-wide visibility applies on all floors. The player position never counts. List only switches that affect the current floors; use the Markers heading when its relevant categories are off, or the category's existing display label when only part of a group is off. Join names in inspector order: "Extracts, Quests and Loot are off". Name the action in prose for a turned-off group or empty floor; only quest and search notes add Show filters. Cache the small summary against content, floor and filter changes, not pan, zoom or age ticks.
- **Rejected:** Infer the cause from a zero-length viewport list or parse a filter's text. Panning or a dimmed marker would look like hidden data.
- **Reversal cost:** Low.
- **Important:** Yes. Defines which message wins when filters and switches are active together.
- **Chosen by:** Agent, within the owner's delegated ordering decision.

### D4: Use the existing Map stack and inspector path

- **Choice:** Add a final measured note slot after item and review. Use the same width cap, edge insets and 8 px gap. Feed the note's own measured minimum to the existing top-row fallback, even when it is alone. When an onscreen marker has a bubble candidate and the search note could show, lay out the existing bubble without the note first. If it fits, the note is absent from paint, pointer and focus. If neither bubble position fits, lay out the note and keep the existing read-only marker summary. An offscreen marker also permits the note but keeps the existing behavior of no inspector summary. Do not retry the bubble against the note's new geometry in the same pass. A failed-picture notice over a retained scene uses the same final top-band slot instead of the marker note; it can yield to a bubble fallback under the existing rules for top-band floats. Keep the floor tools for a retained scene. Add no Escape target for either message. Show filters selects the shell-held Markers tab without changing the map, floor, filters or answer. It opens the overlay or uses the docked inspector and focuses Find markers after it is mounted. A quest-filter note also names the quest controls, including Show all quests. On overlay close return to Show filters if eligible, otherwise use the existing fallback. The note never takes focus merely by appearing.
- **Rejected:** Paint a separate overlay above the picker or suppress the note based only on selection. A separate layer bypasses measured rectangles; a selection can exist with no bubble.
- **Reversal cost:** Medium.
- **Important:** Yes. Defines keyboard and pointer access while the frame changes.
- **Chosen by:** Agent for layout arbitration and focus routing; user for the stack, tab destination and no-bubble condition (X18, X23 and ADR-0066).

### D5: Let each data owner explain failure and retry

- **Choice:** `CatalogController` exposes a read-only getter for its current `CatalogFailure`. Use the snapshot to choose the exact X23 heading and forward `catalog.error` unchanged. The typed failure chooses neutral transport, warning if retained for a non-transport failure, or error when no data is usable. A failed cache read with no download failure shows "No item data yet" in the error style. Write "Saved item data could not be opened." in `setMode`, with Refresh as the banner's next step. Do not overwrite an existing download failure if the cache read fails later. Show the banner inline in Item and map data and in Scanner's live answer block, never for a saved history inspection of a different mode. Give the banner one Refresh action through `CatalogController.refresh`. It replaces the regular item refresh action in Settings until the failure clears. On a stale snapshot without an error, report age or stale data without inventing a failed request. While refreshing, keep the current content and disable retry. Choose the top-bar mode rather than offering an inert retry in unknown mode. Quests keeps its existing Item and map data action; no graph and a graph that cannot be drawn keep different copy. Map reads the per-map artwork status. A metadata-load failure reports that map data could not open and suggests restarting Targrid. A scene failure reports whether the active map picture stayed visible. Missing or failed art links to Maps in Settings; checking or installing says to wait and does not call install. Keep a retained drawing or marker snapshot without treating the whole view as empty. Do not change first-run download consent. Preserve the status bar's screenshot words and compose the periodic-check hint with the current next step. For Read latest, add the current read's cause to `ScreenshotUnavailable` and `ReadLatestUnavailable` (unbound, folder missing or inaccessible, file unreadable or too large, not ready). The watcher sets it from that read, and `MapSessionController` passes it through its existing order and context fence. Do not sample the watcher's report after the read or reinterpret a failure as an empty folder.
- **Rejected:** Treat every stale or unavailable status as offline, add a new retry loop, or start a catalog or artwork download by showing a widget. A cached load, metadata failure and transport failure are different states.
- **Reversal cost:** Low.
- **Important:** Yes. Changes displayed failure and recovery without changing ownership or admission.
- **Chosen by:** Agent for precedence and placement; user for exact banner wording and the existing authorities (X23, change 5).

### D6: Keep messages with the operation that produced them

- **Choice:** Scanner chooses history loading before no-item text. A history inspection read failure takes the place of generic missing-item recovery, with Close history and Back to latest scan still available. Correction offers and earlier-mode notices keep their admission and actions. First-scan reading suppresses "No scans yet"; a newer failed scan leaves the accepted evidence visible with a next step for the failure. Quests, Recent items, Raid, Pins and the existing Settings progress rows use the nearest existing action or a plain instruction. `HistoryController` records whether the first `load()` finished. Until then, Recent items names the read and uses static history rows. A failed read or skipped history rows gives a banner; a record-write failure keeps its one-line feedback and no longer substitutes for a read failure. Stats records whether totals for the active mode have loaded, so it displays loading or the read error rather than showing a fake empty total. A failed same-mode reread keeps already usable totals, with the read warning above them. Switching modes clears the old totals. Keep "Stats could not be read." as the message and add the recovery hint on a separate line. Use the current reload triggers. In Import, label preview and save separately and put read or save failures beside the current actions. A post-commit reload failure still says the import was saved and points to restart. Do not change the import flow or hide its deliberate Details view.
- **Rejected:** Use a generic empty message when a read fails or collapse all failures into one app-wide error. This would lose the recovery that applies to the actual operation.
- **Reversal cost:** Low.
- **Important:** Yes. Determines what wins while a view still has retained data or an action in progress.
- **Chosen by:** Agent, within the owner's delegated precedence and retry decision.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | X23 in the current frame | Redesign other areas | Low | Yes | User |
| D1 | State presentation | Share X23 components, keep view actions | Shell-wide state wrapper | Low | Yes | User |
| D2 | Search | Keep dimming and show separate no-match copy | Hide nonmatches | Low | Yes | User |
| D3 | Marker cause | Active floors, groups, quest filters, search | Infer from viewport count | Low | Yes | Agent |
| D4 | Map layout | Measured stack, bubble priority, existing Markers tab | Separate overlay or hide on selection | Medium | Yes | User and agent |
| D5 | Data failures | Use owner text and existing manual actions | Infer offline or start retries | Low | Yes | User and agent |
| D6 | Local view states | Distinguish pending, empty and failed reads | One global failure message | Low | Yes | Agent |

## Assumptions

- **A1:** The longest note headed by the current marker group names and enlarged text can fit with the current Map controls at the required sizes. The code has no note to measure yet. Real-font layout tests use a fixture with every group represented on the floor and switched off. Depends on D4.

## Carried constraints

- **C1:** Search keeps nonmatches drawable, clickable and eligible for a bubble. Kind: invariant. Destination: spec: `specs/map-controls/spec.md` → Requirement: The Map explains why markers are absent.
- **C2:** The note is not an answer, and does not change the scope or lifetime of an inspection. Kind: invariant. Destination: spec: `specs/map-controls/spec.md` → Requirement: Marker notes sit below the answer and lead to filters.
- **C3:** The catalog's own failure text stays intact and rendering the banner never initiates a request. Kind: invariant. Destination: spec: `specs/settings-page/spec.md` → Requirement: Item data failure reports the cause and what stayed available.
- **C4:** Per-map availability still comes from the artwork owner. Kind: invariant. Destination: spec: `specs/map-controls/spec.md` → Requirement: Map artwork states preserve the usable map.
- **C5:** The existing screenshot status and its next step survive switching to polling. Kind: invariant. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: Screenshot polling keeps the next step.

## Diagrams (FULL)

```mermaid
flowchart LR
  Controllers[Catalog, Map, Scanner and progress controllers] --> Views[Current area and Settings views]
  Views --> Empty[Ember empty, skeleton and banner widgets]
  Map[Map marker note] -->|Show filters| Shell[Shell inspector]
  Shell --> Tabs[Existing Markers tab]
```

```mermaid
flowchart TD
  Ready{Map can draw?} -->|No| Artwork[Artwork feedback]
  Ready -->|Yes| Floor{Marker on visible floors?}
  Floor -->|No| NoFloor[No markers on this floor]
  Floor -->|Yes| Group{Marker in enabled category?}
  Group -->|No| Off[Name switches that are off]
  Group -->|Yes| Quest{Any marker passes name, trader and progress filters?}
  Quest -->|No| Hidden[Filters hide every marker]
  Quest -->|Yes| Query{Any marker matches the search?}
  Query -->|No| NoMatch[No markers match your search]
  Query -->|Yes| None[No note]
  NoMatch --> Bubble{Bubble can open?}
  Bubble -->|Yes| None
```

```mermaid
sequenceDiagram
  participant P as Player
  participant V as Item data view
  participant C as Catalog controller
  P->>V: Refresh
  V->>C: Request manual refresh
  C-->>V: Loading, current snapshot if any
  C-->>V: Success or typed failure for current mode
  Note over V,C: No retry without another player action or the existing mode-selection rule
```

```mermaid
flowchart LR
  Watcher -->|typed input state and polling flag| Status[Status bar label and hint]
  Watcher -->|read outcome with its own cause| Session[Map session]
  Session -->|applied, superseded or attributed failure| Read[Read latest feedback]
  Artwork[Artwork owner] -->|status for selected map| Map
  Artwork -->|status for each map| MapsSettings[Maps in Settings]
```

## State & ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Marker cause and current-floor group flags | Map marker projection; UI adds existing saved pins and text labels | Selected content, floors and filters | Content, floor or filter changes; pin changes only affect the pin contribution | Existing Map and pin authorities |
| Note and bubble visibility, measured rectangles | Map layout | Current layout | Note cause, popup fit, resize or enlarged text | Layout result |
| Inspector tab, open state and focus return | Shell | Inspector session | Show filters, tab change, overlay dismissal | Existing Map inspector state and focus tree |
| Explicit screenshot outcome and cause | Watcher for the read cause; session for the superseded decision | One Read latest request | Return with the result of that read, under the existing generation and context checks | Read outcome |
| Item data snapshot, failure and retry | Catalog controller | Effective mode | Cache, refresh or expiry; existing generation checks; read-only getter exposes the current typed failure | Current catalog publication |
| Artwork availability and scene | Artwork owner for availability; Map for drawn scene | Selected map | Verification, installation, floor, view and scene demand | Per-map report and scene |
| Snapshot and recovery for Scanner and quests | Existing selection, scan, history and quest owners | Their existing view and mode lifetimes | Existing notifications | Controller state, no UI copies |
| First history read and separate read or write feedback | HistoryController | App session | The first finished load settles readiness; subsequent operations update their own feedback | History controller |
| Stats read readiness and errors | LocalStatsController | Effective mode | Reset readiness when mode changes; next matching read changes readiness and read error | Stats controller |
| Import operation and notice | Import dialog | One open dialog | Start a new preview or commit, finish or dismiss | Existing dialog state |

## Failure & visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Item data | Connection, HTTP, invalid data or save failure | Current-mode Refresh; keep the last data if it exists | Existing one in-flight request per mode | Player in banner, technical details in Diagnostics where available |
| Map picture | Verification, missing download, missing metadata or draw failure | Wait for a check, use Maps, or restart for metadata; keep drawn art where valid | Same manual install consent and controller checks | Player through Map/Settings, raw cause in Diagnostics |
| Marker note | No floor candidates, groups off, or no filter/search result | Choose a floor, check marker switches or open Markers | No new I/O | Player on Map |
| Screenshot read | Empty folder, missing/inaccessible folder or unreadable file | Save a screenshot, check Game files, or retry the existing read | Existing read admission | Player via Read latest notice and the status bar |
| Local views | Selection, history, quest progress, stats or import read fails | Keep accepted or saved data as applicable; use the current action for that view | No new automatic attempt or write path | Player inside the affected view |

## Resource bounds (FULL)

| Work | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Marker summary | One scan of existing active-map positions when relevant inputs change, at most the fixed marker categories in the result | Stop once a matching eligible marker establishes no note; otherwise summarize the categories | None | Linear on invalidation, no additional scan or list allocation per paint or pan |
| Map layout | One note slot. The existing popup fit runs once; one note fallback layout only when a candidate does not fit | Wrap note action and text, move stack above columns | None | Fixed number of measured slots |
| Skeletons and banners | Fixed placeholder row count for a pane, one banner per existing independent failure | Wrap text; retain the existing scroll owner | None | No widget per unreceived row or stored error history |
| Data requests | Existing refresh, scene load, import and screenshot admission limits | Current guards and existing ready data | Existing deadlines | No new queue, timer, download or retry |

## Flow & state gaps (FULL)

- On a mode change, loading a new mode must not report or display the previous mode as an empty result. A same-mode refresh must not replace a usable graph, answer, scene or table with placeholders. A late response keeps the original generation fence.
- A metadata pack can provide markers independently of artwork. While the selected picture is unusable, its message wins. A ready picture and eligible marker outside the viewport never produce a false notice.
- A search can leave every marker dimmed and still open a bubble. The bubble wins without changing the filters. An onscreen no-fit selection keeps its Markers summary, and a note that can fit is still allowed.
- While the overlay inspector is open, the Map remains mounted under its scrim. On close the opener may have disappeared after a filter change; only restore it if it is visible and focusable.
- The screenshot watcher can poll an empty, loading or faulty folder. Polling text supplements, rather than replaces, the current status instruction. A superseded manual read stays silent.
- If Import commits and the reload fails, the dialog reports the saved data and asks for restart. It never frames that branch as a failed write.
- No agent opens Targrid against a running game. The Map layout tests use real bundled fonts at 960 × 720 with the inspector closed, 1,081 × 720 docked and 1,920 × 1,080 in both rooms; also exercise the top-row fallback. The 320 px case is not a shipping blocker. Record any such limitation separately. Use the cheapest fixture proving each state; no arbitrary sleeps and no prose as test data.

## Mechanism ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Shared presentational state widgets | Yes | Existing private widgets repeat styling and risk different thresholds | A surface with a documented different presentation keeps its own widgets |
| Marker reason beside the eligibility rules | Yes | Comparing only the culled list cannot distinguish floor, switch and filters | None for the approved note |
| Separate form, inspector controller, retry scheduler or error registry | No | Existing owners already know their states and run all actions | A separately approved change that introduces one of those lifetimes |
| Persistent state or cached errors in the new widgets | No | A retained widget result could misstate a new map, mode or action | None |

## Risks / trade-offs

- The note can compete with the Map picker, floor rail and right controls. Cover the moved change 5 layout case with the card, notice, note, bottom attribution and a separately selected pin. Exercise hit testing and Tab order, not just absence of overflow.
- Existing tests pin whole messages. Keep scenarios that prove recovery, retained content and actual actions. Update assertions for approved wording instead of weakening them.
- A new local retry action can alter mode or file ownership. Prefer the already available action or text instruction when the current view cannot retry by itself.

## ADRs

- In force: ADR-0066 (frame and focus), ADR-0065 (artwork owner), ADR-0037 (Ember roles), ADR-0064 (Settings writes), and ADR-0032 (stats).
- To record during apply: no new or superseding ADR.
