# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | The rail, top bar, status bar and Map answer floats replace chrome currently built by the shell (`lib/ui/shell.dart:268-309,350-437,578-643`). |
| T2 State | Yes | Inspection identity and two independent dismissals add a visibility state machine. The inspection generation today also fences cancellation (`lib/application/selection_controller.dart:159-181,430-441`). |
| T3 Concurrency | Yes | Watch callbacks and periodic polls publish together with asynchronous file reads and folder rebinding (`lib/data/screenshot_directory_watcher.dart:94-153,280-317`). |
| T4 Boundaries | Yes | The watcher-to-session status stream gains typed fields. The shell frame follows ADR-0066 and is shared by the mounted areas. |
| T5 Volume | No | The change adds no unbounded input or collection. Existing icon, screenshot, history and search limits stay in force. |
| T6 Risk | No | The change does not add a write, permission, host or game input. It moves the existing Settings and live scan controls without changing their write and rollback rules. |

TIER: FULL

## Context

- The shell puts a three-area switch, search, timers, inspector, Stats, Import and Settings in the header, and the answer strip above the mounted area stack (`lib/ui/shell.dart:297-321,578-643,717-752`). The current mode menu is in the status bar and changes mode through `AppServices.setMode` (`lib/ui/shell.dart:373-396`). Quests owns its Tree/Progress selection and switches back to Tree for search or a quest link (`lib/ui/quests/quests_screen.dart:61-89,350-381`).
- Inspector open state is initialized once from the window width (`lib/ui/shell.dart:129-138`). The Map inspector draws four stacked sections (`lib/ui/map_inspector.dart:35-68`). `SettingsPage` already receives a section and request number when linked (`lib/ui/shell.dart:184-195,323-336`), and the shell flushes edits before closing it (`lib/ui/shell.dart:205-217`).
- The current Scanner detail scroll starts with the recording note and lays out Why and Prices according to the column width (`lib/ui/scanner_screen.dart:59-100`). The answer strip keeps empty, correction and earlier-mode states and shares one selection with the detail sections (`lib/ui/answer_strip.dart:80-106,150-158`; `lib/ui/scanner_screen.dart:60-67`).
- `SelectionController` already starts manual picks, accepted scans, return-to-scan, corrections and history opens at distinct mutation points (`lib/application/selection_controller.dart:158-173,199-214,250-278,348-377,401-413`). A Found in raid edit only reprojects (`:151-156`); changing authority can reproject without starting an inspection (`:444-451`). Closing history increments the cancellation generation, and import calls that path (`:430-441`; `lib/application/app_services.dart:516-525`).
- Map measures its picker, floor deck, actions, attribution, pin bar and toast together, but gives the popup the full pane (`lib/ui/map_workspace.dart:1091-1136`). Its floor rail and popup swap paint and pointer order with floor rail focus (`:993-1022`). The popup already checks width and height against its compact Close/title layout and handles its own keyboard input (`lib/ui/marker_popup.dart:31-77,123-152`).
- The watcher publishes a status/message pair and marks a failed watch stream as a file error even though polling continues (`lib/data/screenshot_directory_watcher.dart:63-72,125-152`). Its initial list stamps metadata without reading existing files (`:111-124`). `MapSessionController` subscribes separately to screenshot bytes and input status. It may discard bytes for a map mismatch or old context (`lib/application/map_session_controller.dart:193-219`). Its screenshot evidence timestamp and OCR reading status belong to its own processing (`:501-531`).
- The item catalog publishes status and sets its expiry from snapshot observation time, not individual quotes (`lib/application/catalog_controller.dart:218-239`). The existing Item and map data Settings section reads `LiveMapDataController` and shows refresh state there (`lib/ui/settings/item_map_data_settings.dart:18-35,56-74`). The timer view already contains display text and optional explanations (`lib/ui/raid_timer_strip.dart:19-23,47-53`).
- `ItemIcon` already releases its lease when `Visibility.of` is false or the widget is removed (`lib/ui/item_icon.dart:51-94`). Both answer presentations use that existing lease instead of asking the cache directly.

## Decisions

### D1: The shell owns the frame and focus, not the area's view

- Choice: Keep a mounted stack for Map, Scanner and Quests. The rail and frame keys call the same area action, while Stats and Import use the existing dialogs and Settings uses the existing page and flush path. A state-preserving `Visibility` boundary hides areas under Settings so their icon leases release. The overlay inspector excludes covered areas from focus while leaving the Map card visible under the scrim. Quests owns Tree/Progress and publishes its current view to the top bar when Ctrl F or an inspector link switches it to Tree. The shell owns inspector open state and remembers the opener. It holds one Map inspector state object for the session and passes it to `MapScreen` and `MapInspector`. The inspector subtree is rebuilt on open, close and area switch (`lib/ui/shell.dart:533-561`), so the selected interim tab lives in that object. Only Map inspector tab activation changes it. Use the existing Scanner and Quests inspector contents and the section focus rule in X16. Disable I while Settings is open. An open dialog or menu takes precedence over frame keys.
- Rejected: Turn areas or Settings into routes that replace the mounted work area. That would reset map, quest and expansion state; moving area tab state into an app service would also give it a longer lifetime than the area.
- Reversal cost: medium.
- Important: yes, defines the frame contract and the visible keyboard and inspector behavior.
- Chosen by: user (ADR-0066, DESIGN.md X11/X16, and the interim Map tab decision).

### D2: Measure the chrome, then choose the approved fallback

- Choice: Use the incoming constraints, text scale, and actual label metrics for X11/X16 compaction. Keep one set of metrics and paddings per control, shared by its renderer and width calculation. The clock uses the existing timer entries in one chip. Its tooltip names every full timer and the unknown reason, even when labels shorten or it reduces to an icon. One search controller and focus target back both the field and the compact opener. In the compact case the opener shows the same editable search and anchored results without changing the use of Enter. Do not fork item search into a second picker. Keep `Geist` for controls and tabular digits, and the existing shared Ember sizes and colors.

  A confirmed item pick returns to Map if it was the current area or opened Settings. Otherwise it opens Scanner, including picks on Quests or in Settings opened from Quests. This is the owner-approved destination rule for the existing item search, not the command palette. Typing and dismissing results change no area or selection.
- Rejected: Use a fixed window breakpoint for each compaction step. The longest labels, changing timer contents and text scaling would then clip without a width change.
- Reversal cost: low.
- Important: yes, preserves required controls at the three approved widths and enlarged text.
- Chosen by: user (DESIGN.md X11, X16, X20 and change 4).

### D3: The watcher reports input status; session evidence stays separate

- Choice: Replace the status/message tuple with one immutable screenshot input report: status, typed failure cause, diagnostics message, polling-only flag and the last successful read time for the bound folder. The watcher invalidates the previous generation before a new bind resolves. If folder resolution fails, it publishes a typed folder failure with the previous report and polling discarded. Old events and reads cannot publish into the new generation.

  Publish one folder/listing outcome per check. A successful listing clears a folder cause, not an existing file error. Keep a file cause while the same file is present until a stable read succeeds, the failing entry changes or disappears, a newer file reads successfully, or the folder is rebound. A file that vanishes between listing and `stat` is skipped; another `stat` error is a checking failure, not a folder-open failure. Poll and Read Latest both report a changing or incomplete latest file as not ready. Preserve the existing stamp and evidence deduplication rules; a stable read updates watching age even when session processing discards the evidence. A listing is not a read.

  Failure to attach, a stream error or unexpected completion marks polling-only without replacing the input status. Polling continues on its existing timer. When the bound folder changes from missing to accessible, try to attach its watch once at that transition. Clear the flag on a successful watch or a folder change; an attach failure is not a reason to start a timed retry loop.

  The session's OCR phase and diagnostics stay separate, and reading does not overwrite a watcher error. Use each existing catalog, map data, log, scan and progress authority for the other items. The bar derives labels and actions without doing I/O.
- Rejected: Derive `polling` from the last error message, or derive screenshot age from the last accepted map sample. One hides actionable input errors; the other stops updating when the player opens a different map or reads a saved screenshot without position metadata.
- Reversal cost: low, local Dart contract with no stored format.
- Important: yes, changes the status words people rely on. The labels and ownership follow X11; the report structure is local to the watcher and controller.
- Chosen by: user (DESIGN.md X11 and foundation D3); agent (typed Dart report and existing poll reuse).

### D4: Keep one inspection and two Map dismissal identities

- Choice: Add a read-only inspection counter to `SelectionController`. Increment after admitting a manual pick, accepted scan, shown scan, correction or opened history row. Closing an open history row restores the manual pick that opening history preserves (`lib/application/selection_controller.dart:91-92,401-409`). An accepted scan or correction is not restored: opening history already cleared it and a scan or correction had cleared the manual pick (`:202-207,265-268,358-368`). In that case the selection can be empty, and Scanner still offers Back to latest scan when one exists. A real history close advances the counter before publishing. Closing when no row is open is a no-op, including the import call in that state. Leave the existing fences intact for real inspections and a real history close.

  Store the dismissed inspection ID and the dismissed offer `reportId` in the mounted Map's float model. Re-querying or reprojecting the same inspection cannot revive it. Only Scanner has the correction, Found in raid, history close and Back to latest scan controls. Its existing block is first in its own column and retains its answer scroll limit; Why, Prices and evidence keep their layout and scroll. Factor the existing provenance display and verdict treatments rather than reimplementing selection or verdict rules in Map. Keep the card price projection separate from the decision; use X18's price and eligibility rules, X3 freshness and change 4 formatting.
- Rejected: Dismiss by item ID, accepted-scan ID, or the selection's existing generation. Item ID hides rescans of the same item, scan ID misses other inspection sources, and the generation also handles cancellation. Do not retain a second dismissal history for the live item while a history row is open.
- Reversal cost: low.
- Important: yes, changes who sees each answer, and determines whether the same item can come back.
- Chosen by: user (DESIGN.md X10/X18, ADR-0066 and the history-close decision in Orca).

### D5: Each fresh Escape closes one target

- Choice: Preserve the layer order in X16 and Map order in the foundation design's Flow & State Gaps. The floor rail first hands focus back to the canvas. A fresh press then closes a bubble, clears a selected marker without a bubble, or clears a selected pin before dismissing an answer float. With two visible floats, Escape dismisses the one containing focus; otherwise it dismisses the most recently shown. When a new offer appears under an existing card, the notice closes first absent either float's focus. Put visibility, shown order and Escape target in a plain Dart model owned by Map. It takes the inspection ID with decision availability, current offer ID, focused float and event kind, and derives which floats to show and which to dismiss. Record order only when the identity shown changes or a hidden float is shown again; rebuilding or moving focus is not a new showing. Unit-test transitions and permutations there; widgets test focus and geometry. If Dismiss or Escape removes the focused float, move focus to the canvas, without reselecting anything. Floats follow the floor deck in tab order. One press dismisses one float, repeats dismiss none, and the Map action never withdraws the Scanner offer.
- Rejected: Always dismiss the item first, or dismiss both floats together. The first ignores the last-opened layer and the second hides a different result with the same press.
- Reversal cost: low.
- Important: yes, changes the outcome of Escape while an item and review notice are both visible.
- Chosen by: user (Escape priority confirmed in Orca).

### D6: One Map geometry plan for floating controls and the marker bubble

- Choice: Keep placement inside Map and use one per-layout set of pane-coordinate rectangles. Measure the picker, actual visible floor deck, actions and bottom stack. Measure answer text using the same font, wrapping and padding as its widget. Choose X18's side band or top row before laying out controls below it. Use the measured top and bottom reservations and the two side columns to find the nearest free rectangle that meets the popup's shared compact fit check. Preserve the popup's above/below preference and tether in that rectangle. Fallback gives up only the top and bottom reservations. Pass that same layout outcome to painting, pointer exclusion and focus eligibility. Return focus to the map or popup if it was in a displaced float.

  When no rectangle fits an onscreen selected marker, keep the selection and publish the existing `presentMarker` summary into the shell-held Map inspector state. Only Map layout writes the summary. `MapInspector` reads it and shows it above the unchanged Markers controls. Publish only for the current layout and selected marker, clear it on any other placement outcome or when the Map workspace disposes, and do not render a duplicate summary when the bubble fits or an anchor is offscreen. Do not copy this UI state into `MapController` or change the selection rules.
- Rejected: Raise the bubble by paint order alone. The visible bounds would differ from the keyboard and pointer targets; a rail control could cover Close or a hidden float could still receive activation.
- Reversal cost: medium.
- Important: yes, makes overlapping map controls operable and defines how later floats reserve space.
- Chosen by: user (DESIGN.md X18 and ADR-0066); agent (one geometry plan).

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | One frame | Approved frame and two answer presentations | Old switch and global strip | Medium | Yes | User |
| S2 | Map tabs | Existing sections and no-fit summary now, replacement in change 7 | Defer all tabs or redesign them now | Low | Yes | User |
| S3 | Scope | Keep item-only search and route confirmed picks to a visible answer; keep state copy and timer rules | Build later milestone changes now | Medium | Yes | User |
| D1 | State ownership | Mounted areas with lease-aware visibility, shell focus and area-owned views | Area replacement routes | Medium | Yes | User |
| D2 | Chrome layout | Measure and compact in approved order | Fixed breakpoints per step | Low | Yes | User |
| D3 | Screenshot status | Watcher report, separate evidence | Parse strings or count accepted samples | Low | Yes | User and agent |
| D4 | Answer lifetime | One inspection counter, advance on real history close, two independent dismissals | Dismiss by item, scan or cancellation ID, or retain older dismissals | Low | Yes | User |
| D5 | Escape | Model chooses focused float, else last shown; return to canvas | Item first or both at once | Low | Yes | User |
| D6 | Map placement | Measured free rectangles and one fallback outcome | Paint-order overlap | Medium | Yes | User and agent |

## Assumptions

- **A1:** The top bar with all timers fits on one line at 960 × 720 with the real fonts and default text scale. The approved foundation records this as a width sum, not a measured result. The real-font layout tests settle it before ship. Depends on D2.

## Carried constraints

- **C1:** The rail, area views and inspector follow the shared frame; marker settings remain in the Map inspector. Kind: invariant. Destination: ADR 0066 (already recorded in C1).
- **C2:** Ember's shared tokens are unchanged. Amber is reserved for selection and the one primary action, except the existing focus and caret roles. Kind: invariant. Destination: ADR 0066 (already recorded in C2 and C5).
- **C3:** Scanner keeps the answer first, Map shows only its current answer and pending notice, and no other area shows one. Kind: invariant. Destination: ADR 0066 (already recorded in C3).
- **C4:** Ordinary shortcuts work only with Targrid's window focused, and single frame shortcuts do not act when editing text. Menu, dialog, overlay and focused controls keep their own keys. The legacy scan key is unchanged. Kind: invariant. Destination: ADR 0066 (already recorded in C4 and C11).
- **C5:** `Open in Scanner` only navigates and Map never changes Found in raid, the pending offer or history. Kind: invariant. Destination: ADR 0066 (already recorded in C7).
- **C6:** Search retains item-only behavior until change 8; the timer chip retains the three existing projections and has no clock popover until M16. Kind: deliberate gap. Destination: ADR 0066 (already recorded in C8 and C9).
- **C7:** The inspection counter changes for an admitted inspection and for restoring the live selection on a real history close, not for a no-op close, cancellation or projection. Kind: invariant. Destination: doc comment: `lib/application/selection_controller.dart` `inspectionId`.
- **C8:** Map Escape affects only the focused or newest visible float once higher layers and selections are clear. Kind: invariant. Destination: spec: `specs/scan-correction/spec.md` → Requirement: Scanner shows the correction offer and Map shows a review notice.
- **C9:** Preserve grouped prices and counts. Kind: invariant. Destination: spec: `specs/player-facing-text/spec.md` → Requirement: Prices and counts use thousands separators (already recorded).
- **C10:** All app surfaces stay inside Targrid's own window. Kind: invariant. Destination: ADR 0066 (already recorded in C10).
- **C11:** The watcher reports polling separately from folder and file errors. Kind: invariant. Destination: spec: `specs/workspace-shell/spec.md` → Requirement: Screenshot status names what happened.
- **C12:** Preserve tabular Geist for numbers and Geist in inputs, pickers and lists. Kind: invariant. Destination: spec: `specs/interface-theme/spec.md` → Requirement: Controls and numbers use the interface face (already recorded).

## Diagrams (FULL)

T1, mounted frame and action paths:

```mermaid
flowchart LR
  Rail --> Shell
  TopBar --> Shell
  StatusBar --> Shell
  Shell --> Areas[Mounted Map, Scanner and Quests]
  Shell --> Settings
  Shell --> Inspector
  TopBar --> QuestView[Quests view selection]
  Areas --> Selection[Shared selection]
  Inspector --> QuestView
```

T2, visibility and dismissal. The two lanes can be visible together:

```mermaid
stateDiagram-v2
  state Card {
    [*] --> NoDecision
    NoDecision --> ItemVisible: inspection with decision
    ItemVisible --> ItemHidden: dismiss this inspection
    ItemVisible --> NoDecision: selection retired
    ItemHidden --> ItemVisible: admitted inspection or live item restored from history has a decision
    ItemHidden --> ItemHidden: same inspection reprojects
  }
  state Notice {
    [*] --> NoOffer
    NoOffer --> OfferVisible: pending offer
    OfferVisible --> OfferHidden: dismiss this report
    OfferVisible --> NoOffer: offer withdrawn or resolved
    OfferHidden --> OfferVisible: different report
    OfferHidden --> NoOffer: offer withdrawn or resolved
  }
```

T3, watch loss and rebinding:

```mermaid
sequenceDiagram
  participant S as Map session
  participant W as Screenshot watcher
  participant FS as Folder stream and poll
  S->>W: bind folder A
  FS-->>W: watch fails for A
  W-->>S: current status and polling flag
  FS-->>W: poll for A reports missing
  W-->>S: missing, polling still set
  S->>W: bind folder B
  FS-->>W: late event from A
  Note over W: discard old generation
  W-->>S: folder B report without prior age or flag
```

T4, ownership of published status and evidence:

```mermaid
flowchart LR
  Watcher -->|typed input report| Session[MapSessionController]
  Watcher -->|stable bytes| Session
  Session -->|input report and reading phase| Status[Status bar]
  Session -->|associated evidence| Map
  Catalog -->|status and successful observation time| Status
  Status -->|named section| Settings
```

## State & Ownership (FULL)

| State | Owner (sole writer) | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Area, Settings return area and section request, inspector open | Shell | Shell session | Rail, frame keys, sheet dismissal or named Settings action. The width initializes inspector state once. | Shell |
| Tree/Progress and interim inspector tab | Quests area for Tree/Progress; Map inspector tab activation for the selected tab in the shell-held Map inspector state | Mounted shell session | Top-bar request or an existing quest reveal for Tree/Progress; Map tab activation for the selected inspector tab | Area view and shell-held Map inspector state respectively |
| Focus opener and target | Shell for layer opens, focused area for own controls | While layer is open | Replace on a new open; choose destination, eligible opener, visible inspector default or main region when a layer closes | Flutter focus tree |
| Current inspection ID and decision | `SelectionController` | Shell session | An admitted inspection or a real history close bumps ID; catalog, progress and FIR only reproject. | `SelectionController` |
| Pending correction offer | `SelectionController` | Until replaced, withdrawn, corrected or fenced | Existing scan report fences and correction rules | `SelectionController` |
| Map dismissal identities and shown order | Plain Dart model owned by the mounted Map workspace | Inspection and offer lifetimes | New IDs replace display identity. Only Map controls change dismissal. | Map float model |
| Map float and bubble bounds, fallback and read-only no-fit summary | Map layout is the sole writer; `MapInspector` only reads the summary | Current layout, no persisted geometry | Pane, font, selection or overlay geometry changes. Clear on dispose or when no longer a fit failure of an onscreen selected marker. | Map layout result, with summary in shell-held Map inspector state |
| Input status, typed cause, polling flag and last read | `ScreenshotDirectoryWatcher` | Bound folder generation; a file cause lasts until the relevant file is replaced, removed or read, a newer file reads, or rebinding | Watch event, poll result, stable read or rebind. A failed resolution replaces the old report. | Watcher report |
| Screenshot association, OCR and evidence status | `MapSessionController` | Existing session context | Existing context and request fences; derived reading does not overwrite the watch report | Map session state |
| Prices and timer calculations | Existing decision and raid timer authorities | Unchanged | Existing projections and timer scheduler | Existing authorities |

## Failure & Visibility (FULL)

| Component | Fails or dies mid-operation | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Watch stream | Flags polling without turning a readable folder into an error | Existing polls continue; a successful bind or attachment after a missing folder appears clears polling | Yes, existing poll | Status and Diagnostics |
| Screenshot folder or file | Typed missing, inaccessible, too large, unreadable, checking failure or not ready. A failed new-folder resolution invalidates the old watch. | Next eligible poll or read. Paths and underlying errors stay in Diagnostics. | Yes, existing input path | Player through status and Game files |
| Settings section source | Saving fails while a section or mode action is used | Preserve the last saved value and existing failure feedback; no new write path | Existing save rules | Player |
| Answer data | A decision or price is unavailable, or a cached icon cannot decode | Scanner retains its existing recovery states. Map shows no item without a decision, says No price for a missing price and uses the generic icon on image failure. | Existing icon retry rules | Player |
| Map bubble | Neither the free region nor fallback can fit the compact popup | No bubble; the new read-only summary appears above the existing Markers controls. Escape or an empty-map click clears it. | Yes, layout recomputes when space changes | Player |
| Focus destination | The opener is hidden, disabled, detached or behind a scrim | Use the next eligible target in ADR-0066 rather than returning focus to a covered control | Not applicable | Player |

## Resource Bounds (FULL)

| Queue or collection | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Frame destinations | Ten rail items, three mounted areas, two Quests views and four interim Map tabs | Scroll the upper rail, never drop an available destination | None | Future areas explicitly add a rail item; there is no dynamic list from user data |
| Map floats | At most two answer floats and one bubble plus the existing fixed overlays | Compact and use the measured fallback; if the bubble still cannot fit, keep the selection without drawing it | None | No new floats are created per scan or marker; current values replace prior values |
| Dismissals and focus | One ID for each Map float, their current presentation order, one inspector opener | Replace on new identity or open; no history of dismissed IDs | None | Same size regardless of scan or navigation count |
| Screenshot input report | One current report; the existing watcher admits one scan and one pending rerun | Coalesce events and retain the current folder's last successful read | Existing read and poll behavior | No added directory list, file buffer, retry queue or I/O |
| Search and icon work | Existing result cap of 50 and one in-flight request per shown item | Existing refine hint, cache and lease cancellation | Existing limits | No new bulk requests or icon cache |
| Age repaint | One status-bar wakeup for visible changing labels | Schedule the next change of displayed age; no extra refresh or read | No network timeout added | Fixed work for the two timestamp-bearing status items |

## Flow & State Gaps (FULL)

- A scan lands while Settings is open. Selection updates but the area does not change and no hidden answer requests artwork. Returning to Map or Scanner exposes the appropriate answer. Visiting Quests shows neither.
- A correction is re-queried, then replaced. The first report's dismissal survives the query and the second report is visible. A new accepted scan clears the offer and can show a fresh card for the same item. A same-mode import without an open history row and a Found in raid edit do not revive a dismissed card. Closing an actual history row restores the live item to a new presentation, even if the history row also held that item.
- A stale file read returns after rebinding. It may not publish a status, update the new folder's last-read time, or alter its polling flag. Report a failed new resolution without reusing any old folder status. Repeat polls cannot briefly drop a still-current file error while listing; an unstable write is not a failed folder or file read.
- An inspector overlay stays open as Settings opens. Back or Escape restores Settings' eligible opener without focusing the covered area. A named Settings link focuses its section first. Changing width to docked does not steal focus. Changing to overlay moves focus into the visible inspector.
- A top-layer Escape is consumed by that layer, even if a key repeats after it closes. Marker popup Escape, floor rail handoff and Map float dismissal do not operate on the same press. Dismissing a focused float returns focus to the canvas so the next fresh Escape reaches the remaining float.
- Tests at 960 × 720, 1,081 × 720 and 1,920 × 1,080 use the shipped fonts in both Ember rooms. Test 1,081 × 720 at 150% and 640 × 720 for reachable controls. Exercise narrow fallbacks and record any very narrow issue such as 320 px separately; the owner excluded those edge cases from shipping blockers. No-marker wording and its actual note are change 6.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Separate inspection identity | Yes | A same-item reinspection must reopen the card; an import or FIR update must not | None for this contract |
| Per-scan notice dismissal | Yes | Otherwise a re-query can revive a dismissed offer, or future offers stay hidden | None for this contract |
| Window-local focus guard | Yes | Controls that own text and layers must receive their keys without opening an area underneath | None for this contract |
| Watcher failure cause and polling flag | Yes | The same raw error type can mean a missing folder, watch loss, file-size cap or read failure, which need different next actions | None for this contract |
| New polling retry loop or watchdog | No | Existing polling recovers input without changing watcher cadence; no extra timer or retry is needed | An agreed requirement to reattach automatically without rebinding |
| New screenshot-evidence store or settings preference | No | App chrome only projects existing authorities and transient input state | A later change that requires durable user state |
| New palette, update source or raid clock view | No | They have separate milestone changes and would alter approved scope | The corresponding change being applied |

## Risks / Trade-offs

- Changing width or text scale moves real keyboard targets. The layout tests assert bounds, focus traversal and pointer hit testing, not only the absence of overflow.
- A Map bubble can fit vertically but not horizontally, or the reverse. Both dimensions are checked in normal and fallback placement. Tests separately exercise fallback and no-fit cases.
- The existing inspection counter cannot stand in for the cancellation generation. Tests cover new admissions, the same-item case, and the same-mode import path.
- No agent-driven live-game check. The owner checks the frame in play at the milestone close; until then that check is unverified.

## ADRs

- In force: ADR-0066 (the shared frame), ADR-0037 (Ember), ADR-0039 (Map selection), ADR-0031 (raid timers), ADR-0064 (Settings writes), ADR-0065 (map artwork owner) and ADR-0019 (existing scan key).
- No new ADR. This change builds ADR-0066 without changing who owns those contracts.
