# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | Yes | Settings needs a read-only folder probe and a folder row; the release dialog needs a notes renderer. |
| T2 State | Yes | Folder checks distinguish pending, found, empty, missing and unreadable without changing saved settings. |
| T3 Concurrency | Yes | A check can finish after a preference changes or Settings closes. |
| T4 Boundaries | Yes | The Settings probe reads filesystem metadata; the runner gains a folder chooser and one fixed browser destination. |
| T5 Volume | Yes | Log and screenshot folder listings can grow. |
| T6 Risk | Yes | The new browser action must not accept arbitrary URLs; the folder check must never write or broaden intake. |

TIER: FULL

## Context

- The shell owns the quest List session and supplies its map inventory (`lib/ui/shell.dart:88`, `lib/ui/shell.dart:142`). The session memoizes the unfiltered plan for the current projection and map index (`lib/application/quest_list_session.dart:118-144`). Each ranked entry exposes the distinct total (`lib/application/quest_list_plan.dart:41-42`).
- Map builds its canvas action stack in `lib/ui/map_workspace.dart:848`; the inspector and canvas share the frame's Map route. Game files currently commits two raw path fields (`lib/ui/settings/game_files_settings.dart:37-57`). Map resolves auto screenshots and logs in `lib/application/map_session_controller.dart:243-245` and `lib/application/map_session_controller.dart:330-333`.
- Item and map data already distinguishes unknown mode, map checks, stale item data and unavailable data (`lib/ui/settings/item_map_data_settings.dart:25-51`). What's New opens a verified tag through an existing method channel which passes version components, not a URL (`lib/ui/whats_new_dialog.dart:33-44`, `lib/data/release_page_port.dart:7-22`).

## Decisions

### D1: Read the existing next-raid publication

- **Choice:** Let the shell supply the current plan to the map picker, which listens for publications while open. Show an en dash unless the current plan's `raidStatus` is `ready` and the map resolves in that plan. Only then does a map absent from `raidMaps` show 0. Do not retain a count across mode changes. Keep the existing action callbacks as entry points move. In overlay mode, a successful Browse markers selection follows the Raid reveal's close-and-focus path (`lib/ui/shell.dart:302-306`); cancellation keeps the overlay open. Remove the actions' top-band reservation. Give the lower-right bar a slot beside the credit and selected-pin controls and place notices clear of that slot.
- **Rejected:** Recompute eligibility inside Map; it would diverge from Quest List rules. Search results and List filters do not feed the counts.
- **Reversal cost:** Low.
- **Important:** No; the owner already chose the shared count contract and the implementation does not change it.
- **Chosen by:** agent.

### D2: Check only the effective folders

- **Choice:** Map session remains the sole effective-path owner. Settings checks the path admitted by each input binding, never running independent discovery. For each input, Map session publishes a binding revision, whether resolution is pending or complete, and the resolved path. It publishes pending as soon as the preference changes, and the path as soon as it resolves, before any folder listing. Pending shows “Checking…” with no dot for that folder. Log path resolution and publication do not wait for an earlier reader bind or scan (`lib/application/map_session_controller.dart:327-350`). Only the latest revision may publish or bind. New paths reach intake through startup and saved-choice rebind; if automatic log discovery found no path and the folder appears later, choose it with Change or restart to rerun discovery. Check on Settings open, effective binding change, and once per minute while Settings is open. Retain the completed result during a same-folder recheck. For screenshots, inspect matching direct image files without following leaf links. For logs, stream direct `log_*` session directories, pick the newest under the reader's ordering, then stat its recognized log files (`lib/data/game_log/session_folders.dart:78-122`). Read only metadata. A fresh binding shows “Checking…” only without a prior result for that binding. When resolution completes without a path, show “Folder not found”, Change and a dot. An empty readable folder says “Found · no logs yet” or “Found · no screenshots yet”; access failure says “Could not read folder”. Use automatic saves the existing empty preference. The sidebar listens to folder results and existing catalog state. For data, stale or failed item data and a current map refresh error earn the dot; a healthy retained snapshot alone does not.
- **Rejected:** Reuse the last processed screenshot as the newest file; it may be absent or old despite newer files. Do not scan unrelated folders, infer health from age alone, or add another path preference.
- **Reversal cost:** Low.
- **Important:** Yes; these states and actions are visible.
- **Chosen by:** user (wording and retention); the probe and result ownership implement that choice.

### D3: Keep release navigation explicit and narrow

- **Choice:** Render shipped `Added:`/`Changed:`/`Fixed:`/`Removed:` labels and their source heading equivalents, `- ` bullets, bold and backtick code spans as local text (`CHANGELOG.md:7-15`, `CHANGELOG.md:34`, `CHANGELOG.md:98`). Only the dedicated All release notes index and existing verified-tag action navigate; render any other link as its plain label. Add a separate no-argument runner action for the hard-coded Targrid releases index. Keep the existing verified-tag action unchanged.
- **Rejected:** A webview, a general Markdown engine with remote content, or a method channel accepting arbitrary URLs.
- **Reversal cost:** Low.
- **Important:** No; it implements the approved browser link without widening the automatic network boundary.
- **Chosen by:** agent.

### D4: Use the runner for folder choice

- **Choice:** Add a folder-only Windows dialog using the runner pattern in `windows/runner/audio_channel.cpp:501-513`, without a new Flutter plugin. A no-argument method returns the selected absolute filesystem path, null on cancellation, or a method error. Admit at most one dialog in the runner; refuse a second while it is open. Change first submits any pending text in that field and waits for the save to finish, then records the preference and opens the dialog. If that save fails, the dialog does not open and the field keeps its text and error. Dart ignores a result after the originating Settings page closes or if the preference changes after that point. No additional preference write occurs on refusal, failure or cancel; keep the text path field available.
- **Rejected:** File picker without folder semantics, or a new Flutter plugin; neither is needed for the Windows-only chooser.
- **Reversal cost:** Low.
- **Important:** No; this is a private runner mechanism for the already chosen Change action.
- **Chosen by:** agent.

### D5: Share the pin origin

- **Choice:** Pins, N and palette Add a pin use one Map action, with the visible viewport center or the artwork center before layout. Without drawable artwork, Pins keeps its current availability and uses the artwork center; N and the palette stay unavailable.
- **Rejected:** Keep two origins depending on how the player runs the action.
- **Reversal cost:** Low.
- **Important:** Yes; changes where a pin starts for the Pins tab.
- **Chosen by:** user.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Map and dialogs scope | Approved Map and dialog decisions | Old map action stack or literal mockup bars and dialog | Low | Yes | User |
| S2 | Branch gate | Reuse dispatched branch | Recreate it in this worktree | Low | No | User |
| D1 | Count ownership | Current next-raid plan | Recompute in Map | Low | No | Agent |
| D2 | Folder check and status | Effective paths, metadata and retained results | Infer status from last processed screenshot | Low | Yes | User |
| D3 | Notes and links | Local renderer and fixed releases action | General URL launcher or webview | Low | No | Agent |
| D4 | Directory selection | Private Windows runner dialog | Flutter plugin or file-only picker | Low | No | Agent |
| D5 | Add pin origin | One visible-center action with artwork fallback | Two origins | Low | Yes | User |

## Assumptions

None.

## Carried constraints

- **C1:** Map and next raid share a count independent of List filters. Kind: invariant. Destination: spec: specs/map-controls/spec.md → Requirement: The map picker shows quests to work on.
- **C2:** Game-folder checks inspect only metadata from current inputs. Kind: invariant. Destination: spec: specs/settings-page/spec.md → Requirement: Game files section.
- **C3:** What's New never starts an update check or browser launch on open. Kind: invariant. Destination: spec: specs/release-awareness/spec.md → Requirement: What's New separates installed notes from an available release.
- **C4:** The runner opens only a verified tag page or the fixed releases index, and accepts no URL. Kind: invariant. Destination: spec: specs/release-awareness/spec.md → Requirement: What's New separates installed notes from an available release.
- **C5:** Map session is the only owner of the effective game folders; Settings never runs its own discovery. Kind: invariant. Destination: doc comment: lib/application/map_session_controller.dart MapSessionController.

## Diagrams (FULL)

```mermaid
flowchart LR
  Session[Quest List session] --> Plan[Current unfiltered plan]
  Plan --> Map[Map picker]
  Paths[Existing path resolution] --> Probe[Folder metadata probe]
  Probe --> Settings[Settings rows and attention dots]
```

```mermaid
stateDiagram-v2
  [*] --> Checking
  Checking --> Found
  Checking --> Empty
  Checking --> Missing
  Checking --> Unreadable
  Found --> Found: recheck until result
  Empty --> Empty: recheck until result
  Missing --> Missing: recheck until result
  Unreadable --> Unreadable: recheck until result
```

```mermaid
sequenceDiagram
  Settings->>Probe: Check saved folder choice
  Settings->>Settings: Saved choice changes
  Probe-->>Settings: Old result
  Settings->>Settings: Discard old choice result
  Settings->>Probe: Check current choice
  Probe-->>Settings: Current result
```

```mermaid
flowchart LR
  Settings[Settings Change] --> FolderChooser[Runner folder chooser]
  FolderChooser -->|Path or cancel| Settings
  Bundle[Bundled notes] --> Dialog[What's New]
  Dialog -->|Player activates All release notes| Runner[Fixed releases index action]
  Runner --> Browser[Default browser]
```

## State & Ownership (FULL)

| State | Owner | Lifetime | Invalidation / rebuild | Authoritative copy |
|---|---|---|---|---|
| Saved folder choice | Settings writer | Profile | Successful commit | Existing settings |
| Effective folder binding | Map session | App session | Saved choice changes or startup discovery | Map session's current revision |
| Folder status and newest timestamp | Settings folder check | Settings page | Recheck and accepted path change | Last completed result for the current saved choice |
| Map totals | Quest List session | Current projection and map index | Plan key changes | Ranked entries |
| Browser action pending and failure | What's New | Open dialog | Completion or close | Dialog state |

## Failure & Visibility (FULL)

| Component | Failure | Recovery | Retry safe? | Who finds out |
|---|---|---|---|---|
| Folder probe | Missing, empty or unreadable are distinct. | Correct the path, restore automatic, or recheck. | Yes, read-only. | Folder row; attention dot for missing or unreadable. |
| Folder save | Previous folder remains in use; typed text remains on failure. | Edit or try again. | Existing settings queue. | Folder row. |
| Folder chooser | Cancel leaves the choice unchanged. Missing or busy runner reports a failure. | Type a path or explicitly open Change again. | Yes; never queues a second native dialog. | Folder row on failure; cancel is silent. |
| Raid count | No current plan or matching identity. | Use the next accepted publication. | No extra request. | Map picker shows an en dash. |
| Notes or browser | Missing notes retain the current fallback; refused launch does not close the dialog. | Explicit action again. | No automatic retry. | Dialog. |

## Resource Bounds (FULL)

| Queue / buffer / cache / transfer | Bound | At the bound | Timeout | At 10x / 100x |
|---|---|---|---|---|
| Folder probes | Per folder kind: one current scan plus at most one retired scan finishing an outstanding filesystem operation; retain one newest pending binding. Stream entries, retaining one winning session folder or file timestamp. | Cancel stale enumeration and ignore late completions; a replacement can start while one retired operation finishes. At capacity admit only the latest pending binding when a slot opens. Skip timer ticks while a current scan is running. | No synthetic result on a filesystem timeout. | Work grows with direct screenshots or direct log session folders plus the recognized files in the newest session. Retained metadata stays constant. |
| Folder chooser | One native dialog per runner | Refuse duplicate activation | Ends on selection or cancellation | No dialog queue. |
| Map counts | Existing prepared map inventory | No extra load or stored cache | None | Same plan publication, no second eligibility pass. |
| Notes and launch | One bundled installed changelog and one launch in flight | No network fallback | Existing runner completion | Render only the shipped document. |

## Flow & State Gaps (FULL)

Keep the previous result during same-binding rechecks. When a new preference is saved, do not report the old binding's result as the new folder's health. Results from older bindings or a closed page cannot publish. Reopening uses the Map session's admitted paths. The chooser also checks page and preference identity before saving. Data refresh failures keep their existing inline feedback and retained snapshots. Closing What's New does not navigate or trigger new network work.

## Mechanism Ledger (FULL)

| Mechanism | Built? | Why | Evidence that would change the call |
|---|---|---|---|
| Probe work coalescing and stale result admission | Yes | Old path health can otherwise overwrite new path health. | None while asynchronous results can arrive late. |
| Duplicate quest ranking or persistent count cache | No | The current plan already ranks all maps with work. | No plan publication available to Map. |
| Recursive arbitrary filesystem walk | No | The app already defines the eligible inputs; scanning other directories enlarges the boundary. | A separate approved intake change. |
| Generic Markdown or URL launcher | No | The notes are local and the destinations can be restricted. | A new supported notes format or destination contract. |

## Risks / Trade-offs

- Credit over map art: put Ink Tertiary on the existing dark overlay treatment; check against both bright and dark artwork.
- Settings compression: preserve X12 section order, centered 720 px column and existing settings/diagnostics; use tabular age and source columns and keep focus and save behavior at 960 px.
- Palette input: remove only its inner focus box, not keyboard focus or the focus indication for other controls.
- Visual comparison: check 960 px dark, 1920 px light and key 1920 px dark captures with the shipped fonts, and recapture any changed surface after a visual fix.

## ADRs

- **In force, constraining this change:** ADR-0007 (Windows runner boundary), ADR-0066 (frame, focus, contrast and controls) and ADR-0067 (local notes, consent and verified-tag action).
- **To record during apply:** None. The fixed, separately activated index link does not change the verified-tag action or the automatic request policy.
