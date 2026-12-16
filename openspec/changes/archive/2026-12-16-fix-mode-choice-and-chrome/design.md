# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Reader → session controller → catalog and widgets (`lib/application/app_services.dart:457-496`). |
| T2 State | Yes | Save the time of a mode choice with its value (`lib/application/settings_controller.dart:350-352`). |
| T3 Concurrency | Yes | Log scans and preference saves can overlap (`lib/data/session_log_reader.dart:431-436,533-559`). |
| T4 Boundaries | Yes | Preferences gain an optional field; game headers carry millisecond timestamps (`lib/domain/raid_lifecycle.dart:45-70`). |
| T5 Volume | Yes | Session files grow; use the existing scan and bounds (`lib/data/session_log_reader.dart:452-510`). |
| T6 Risk | Yes | Mode affects durable attribution of quests, raids and sales; preserve their independent inputs. |

TIER: FULL

## Context

The owner approved checking the dispatched branch manually (sh1ny/specwright#258). Pinned `sw` 0.39.1 reported interface 3 and a clean Git worktree on `bugfix/fix-mode-choice-and-chrome`. `origin/main...HEAD` was `0 0` at `2e23c06ea4365a8ce16a64700a112918fb3e3a8a`; the planning and code roots resolved to this checkout and the archive had no matching change.

- Mode comes from logs first today (`lib/application/map_session_controller.dart:113-115`). The reader suppresses equal UI modes but parses per-record events for lifecycle consumers (`lib/data/session_log_reader.dart:232-247,533-542,695-711`). Its append provenance already distinguishes file baselines from live records and invalidates on rewrites (`lib/data/session_log_reader.dart:272-305,408-427,520-530`). The tail verifies its previous prefix and carries absolute header offsets (`lib/data/game_log/log_file_tail.dart:29-39,72-82`).
- General writes through Settings directly; the top bar calls AppServices (`lib/ui/settings/settings_page.dart:306-311`, `lib/ui/shell_top_bar.dart:292-298`). The latter waits for the catalog and can return false when another transition supersedes it (`lib/application/app_services.dart:532-538`); a false result in General appears as a save error (`lib/ui/settings/preference_control.dart:32-35`).
- The timer measures styled spans, renders each label/value in one paragraph, and uses asymmetric insets (`lib/ui/raid_timer_strip.dart:15-28,39-55,101-122`). Ember styles Material menus; the top bar and Quests use popups (`lib/ui/ember/ember_theme.dart:122`, `lib/ui/shell_top_bar.dart:292`, `lib/ui/quests/quest_list_view.dart:462,538,900`, `lib/ui/quests/quests_screen.dart:132,1284`).
- Settings already owns section title anchors and focuses the requested section (`lib/ui/settings/settings_page.dart:93-97,143-157`). Existing sidebar rows invoke that jump (`lib/ui/settings/settings_page.dart:239-250`).

## Decisions

### D1: Save picks, not reports

- **Choice:** A known mode picked by hand and its UTC timestamp commit together through the existing Settings writer. The choice time comes from an injected clock at submission, not save completion. A dated application report ends the choice when it is strictly later, or when the reader has direct evidence that the game appended it after the pick to the continuously followed input. Timestamp equality without append evidence keeps the pick. Parse dated reports through the existing `SessionModeChanged` record; do not compare mode enums to detect arrivals. Untimestamped recognized records are compatibility fallback for an undated choice only. Unrecognized or missing records do not change the app mode during a run. Keep the last effective report in memory only. At restart, when no readable report overrides the saved choice, use the saved mode. The import operation clears the choice timestamp in the same commit that replaces its mode, preserving its meaning as an undated fallback behind any report already known or subsequently read. Old and malformed optional timestamps decode as absent without resetting other settings.
- **Append proof:** Capture a per-pick file-end bookmark from the active reader at submission, independently of how far its tail has read. Only complete records starting at or past that checked frontier on the same continuously verified application input count without comparing times. An already-present but unread line is not a new append. If the file cannot be bookmarked, is replaced, is lost or rebound, or the tail must replay its prefix, there is no bookmark proof for that input; use the record's timestamp. A scan triggered manually still uses append proof for bytes the same tail can prove were appended after the bookmark, never for a replay. A later choice replaces the committed choice's bookmark only when its save succeeds. If the save fails, the earlier choice keeps its bookmark, and reports read in the meantime are checked against it. The bookmark is in memory only. The reader does not scan or open a second tail for a pick.
- **Report order:** Within an application input, the recognized report with the greatest byte offset is current, regardless of timestamp or event-batch order. Once a report ends a choice, that choice stays ended for the run until another choice or import commits. The current report of the active input applies, including after replacement or rebind; absent a recognized report, retain the in-memory mode.
- **Rejected:** Automatic persistence of learned reports or a durable high-water mark. The owner withdrew the requirement to keep the last learned report across restarts without a readable log. Comparing mode values or using read time alone cannot distinguish a repeated mode report from replay.
- **Reversal cost:** medium.
- **Important:** yes, durable and player-visible precedence contract.
- **Chosen by:** user, 2026-12-16. The bookmark is the implementation of the requested append proof, not another persisted state.

### D2: Separate active mode from log attribution

- **Choice:** General and the chip share the preference operation; General uses its actual commit result without waiting for catalog readiness. Preserve caller contracts that wait for catalog selection separately. General shows the effective mode when idle; pending and failed edits keep existing Settings behavior. Its help text says a choice stays until the game reports its mode again. History continues to use session evidence: tasks use the same folder and event time; lifecycle captures the reported raid mode and sends the mode on sale transitions (`lib/domain/raid_lifecycle.dart:781-827,1064-1066`). Test the stored history under a conflicting app choice.
- **Rejected:** Pass the active app mode to history writers. This would file events under the wrong mode.
- **Reversal cost:** low.
- **Important:** no; preserves the existing write boundary.
- **Chosen by:** agent.

### D3: Share menu style and timer sizing

- **Choice:** Set the surface in Ember and use one shared compact popup row treatment for mode and all Quests callers where Flutter's theme cannot set row height or radius. Use a minimum height, not fixed, for rich rows. Keep existing popup routing and keyboard behavior. Mark the current mode explicitly without route alignment that places the selected row over the trigger. Keep the existing shared label/value baseline as a regression check. Measurement and painting use the same symmetric inset and styled spans. Test with bundled Geist and Literata.
- **Rejected:** Per-caller styling or estimated timer widths; both drift when fonts, scaling or menu content change.
- **Reversal cost:** low.
- **Important:** no; implementation of approved appearance.
- **Chosen by:** agent.

### D4: Keep a selected destination until content scrolls again

- **Choice:** Use existing title anchors. A click or link selects its target and preserves focus and Diagnostics expansion. On ordinary content scroll, highlight the last title that reaches the top edge, or the last section when the content reaches bottom. When no title has reached the top edge, General is current. Suppress updates from the page's own reveal and resize corrections so two destinations sharing a clamped position still highlight the one chosen. Track other scrolling, including from the keyboard, without moving focus. Keep section order, names and layout.
- **Rejected:** Derive solely from scroll offset; it cannot distinguish destinations clamped to the same endpoint.
- **Reversal cost:** low.
- **Important:** no; implementation of requested navigation behavior.
- **Chosen by:** agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Mode precedence | Manual until new report | Detected always wins | medium | yes | user |
| S2 | Scope | Three fixes | Other visual changes | low | yes | user |
| D1 | Mode choice and order | Save choice with UTC time; in-run append proof; reports in memory only | Persist learned mode or infer from equality/read time | medium | yes | user |
| D2 | Write ownership | App choice separate from history | Rewrite event mode | low | no | agent |
| D3 | Chrome | Shared popup style and timer metrics | Per-caller styling or estimates | low | no | agent |
| D4 | Settings | Anchor tracking plus explicit destination | Offset alone | low | no | agent |

## Assumptions

- A1: The game header's local civil time normally shares the machine clock used for a choice. Game timestamps have no UTC offset (`lib/domain/raid_lifecycle.dart:45-70`). Between runs or absent verified append evidence, a host clock correction can hide the actual wall-clock order. Document that limit; do not add recovery or a second durable clock.

## Carried constraints

- C1: Application reports do not write preferences or determine history through the app mode selector. Kind: invariant. Destination: spec: specs/game-log-input/spec.md → Requirement: A new game mode report replaces a manual choice.
- C2: Do not infer a report was written after the choice from read order or membership in a bind's general live batch. Kind: invariant. Destination: ADR superseding ADR-0031 D6 precedence only.
- C3: Choosing a bottom section must highlight it even if the scroll offset is shared. Kind: invariant. Destination: spec: specs/settings-page/spec.md → Requirement: The sidebar shows the current Settings section.

## Diagrams (FULL)

```mermaid
flowchart LR
  Log[Application parser] --> Report[Mode report and append evidence]
  Log --> Events[Lifecycle events]
  Report --> Session[Map session]
  Events --> History[Task, raid and sales history]
  Settings[Committed saved pick] --> Session
  Session --> UI[Catalog and app chrome]
```

```mermaid
stateDiagram-v2
  [*] --> SavedFallback
  SavedFallback --> Detected: readable recognized report wins
  SavedFallback --> Manual: timed choice takes effect
  Manual --> Detected: later report or verified append
  Detected --> Detected: log unavailable or newer report
  Detected --> Manual: new choice commits
```

```mermaid
sequenceDiagram
  participant P as Player
  participant W as Settings writer
  participant L as Log reader
  participant M as Map session
  P->>L: Bookmark active application input
  P->>W: Request mode and capture time
  L->>M: Deliver report with record evidence
  W->>M: Notify successful save
  M->>M: Apply ordering independent of callback order
```

```mermaid
flowchart LR
  Header[Local log timestamp] --> Compare[Compare timestamps or check append proof]
  Pref[Mode and optional UTC choice time] --> Compare
  Frontier[In-memory application frontier] --> Compare
  Compare --> Applied[Effective mode and source]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Saved mode and optional pick time | Settings writer; existing legacy-import transaction | Durable | Successful user choice replaces both; import replaces mode and clears time atomically. No log-driven writes. | Preferences row |
| Input provenance and bookmark | SessionLogReader | Active input, in memory | Input replacement, loss, rebind or replay invalidates append proof. Capture only a file-end position; do not keep file contents. | Active application tail and snapshot |
| Last effective report and choice it overrides | MapSessionController | App run | Accepted report or committed manual choice changes the winner. Loss is not a report. A newly committed undated import makes its mode the fallback; an existing report remains eligible. | Active log report and committed settings |
| Catalog mode | AppServices | App | Existing effective-mode transitions retire previous results (`lib/application/app_services.dart:474-496`). | Map session's effective mode |
| Selected Settings anchor | Settings page | Page | Click/deep link or other content scroll. Initial selection is General or requested section. | Section key and viewport |

## Failure & Visibility (FULL)

| Component | Failure | Recovery and retry | Who finds out |
|---|---|---|---|
| Settings writer | Choice write fails | Keep last committed choice; keep existing field error. Retry explicit save. | Player |
| Preferences codec | Optional timestamp malformed | Treat it as absent only; preserve all other fields. | No extra notice; old-style fallback |
| Reader | Missing, malformed or rewritten log | Existing log diagnostics and safe reread; retain the effective mode. When append provenance is lost use the dated-record rule. | Player |
| Mode consumers | Cache or network load fails | Use existing mode-specific cache and availability rules. | Player |
| Page | Requested anchor not laid out yet | Existing post-frame reveal; a later selection supersedes an earlier callback. | Player |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Choice evidence | Current choice and latest relevant mode report; one small frontier per admitted pending pick | Drop replaced evidence with the pending edit; no log history kept | None added | Constant per admitted edit and scan |
| Settings edits | Existing writer and admission rules | No extra write queue or automatic saves | Existing writer | No additional growth |
| Header parsing | Existing framing and scan batches | Existing framing rejects excessive or malformed records | Existing scan lifecycle | No extra log-file scan or per-record copy |
| Sidebar | Ten anchors | Walk only existing titles | None | Fixed by section list |

## Flow & State Gaps (FULL)

- A report written after submission can be read while the preference save is pending. A failed save does not introduce a manual choice; a successful save does not hide a report proved newer. A report that was already present when the pick was made cannot win solely because the read occurred after the save.
- Replay of a pre-choice same-mode record does not change mode or source. A later same-mode report can change source without reloading the same catalog.
- A known winning report stays in memory during missing/unreadable states. Restart reconstructs log evidence or shows the saved pick. Import still applies its undated fallback when no report is known; it neither claims to be a new timed pick nor causes old log records to be reread.
- A programmatic reveal and focus move must not clear a selected bottom destination; subsequent content scrolling hands control back to the viewport.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Timestamp on saved pick | Yes | Startup/rebind lose observation order; prevent older records from overriding a newer choice. | Game supplies a better write-order token across folders. |
| In-run append proof | Yes | A confirmed new append must win when its timestamp is not later; a previously unread line must not. | Same absolute-order token available at choice and report. |
| Persist log mode or automatic saves | No | The contract saves player choices only and allows the saved pick as fallback after restart without logs. | New owner decision. |
| Per-menu hand styling | No | One palette and row treatment cover the requested controls. | A menu with a distinct approved design. |
| Bottom spacer | No | Selecting independently of the clamp preserves the layout. | A requirement that every heading must reach the top. |

## Risks / Trade-offs

- A clock correction between runs can make a newer record compare as old. Use existing timestamp resolution and favor the choice on an unproved tie. Do not recover across runs based on file modification or discovery time.
- Mode-log fixtures with headerless records still cover backwards compatibility. Convert precedence fixtures (`test/application/map_session_controller_test.dart:96-121`) to dated headers when the test means to prove new report behavior.
- Exercise mouse and keyboard menu selection and dismissal with bundled fonts. Capture screenshots from offline fixtures with temporary stores; do not open a real profile or run a live-game check. Report very narrow layout issues without widening the change.

## ADRs

- **In force:** ADR-0030 supplies application-only Map state; ADR-0031 D6 supplies the timer/catalog boundary; ADR-0044, ADR-0045 and ADR-0060 govern task attribution; ADR-0046 defines the applied-mode progress authority; ADR-0064 keeps one Settings writer and does not change.
- **During apply:** write a superseding ADR for the old log-first clause of ADR-0031 D6 only. Keep timer math, cooldown attribution and the `catalog.mode` consumer contract. Update the architecture index.

At the build gate on 2026-12-16, the owner chose “Use game log” in both the top bar and General. Clear the saved pick and time; use the last recognized report in this run, or show Unknown if there has been none. Disable the action if there is no saved pick to clear. The current-mode mark stays on the reported mode rather than the action.
