# Review

## Metadata

- **Round:** 3 (a recheck of the round-2 Required Changes only)
- **Prior round:** Round 2 returned APPROVE_WITH_CHANGES with 2 Moderate findings: M2-1, where the "live item" restored by closing history was undefined, and M2-2, where the Map inspector tab and no-fit summary had no owner that outlives the inspector widget. It also made 7 Suggestions.
- **Reviewer:** fresh-context Claude agent (Claude Agent SDK, `claude-opus-5-5`), not the authoring context
- **Reviewed:**
  - Change artifacts:
    - `openspec/changes/redesign-app-shell/review.md` (round 2)
    - `design.md` (all of it)
    - `specs/workspace-shell/spec.md` (all of it)
    - I searched the whole change folder for "live item", "interim tab", "no-fit" and "summary". This found `proposal.md:10,31` and `specs/map-marker-popups/spec.md:26`.
  - Template: `openspec/schemas/specwright/templates/review.md`.
  - Source (tracked):
    - `lib/application/selection_controller.dart:60-459`
    - `lib/ui/answer_strip.dart:1-110`
    - `lib/ui/shell.dart:460-569`
    - `lib/ui/map_screen.dart`
    - I also searched `lib/` for "Back to latest scan" and `lastAccepted`.
  - Execution: I edited and ran nothing. I did not use any app or game, and did not consult another model.

## Findings

### Required Change 1: define the live item. **Holds.**

- **D4 (`design.md:63`)** now says that closing an open history row "restores the manual pick that opening history preserves (`selection_controller.dart:91-92,401-409`)".
  - An accepted scan or correction is not restored, and the selection can be empty.
  - Scanner still offers Back to latest scan when there is one.
  - Only a real history close advances the counter. A close with no row open does nothing, and that includes the import call.
  - The wording differs from the text the review prescribed, but the meaning is the same and it adds correct citations. So it counts as applied.
- **The code agrees:**
  - `openHistory` clears the scan and the correction but leaves `_manualId` set (`:401-409`).
  - `selectScan`, `showScan` and `selectCorrection` set `_manualId` to null (`:207`, `:267`, `:367`). The cited ranges `:202-207,265-268,358-368` match.
  - `selectedId` falls back only to `_manualId` (`:91-92`).
- **`specs/workspace-shell/spec.md`:**
  - Line 80 now reads "a manually picked live item preceded the open history row".
  - The new scenario "Closing history opened after a scan" (`:84-86`) is present, word for word.
  - Its claim that Scanner offers Back to latest scan is achievable today. `answer_strip.dart:58-65` shows the button whenever `scans.latest` is non-null and `selection.scan?.reportId` differs. After `closeHistory` clears `_scan`, that condition is true.
- **The surrounding text is consistent with this definition:**
  - C7 (`:115`)
  - the T2 diagram (`:148`)
  - the State table (`:198`)
  - Flow (`:231`)
  - Rejected (`:66`)
- **No new problem:** the counter still advances on a real close that leaves the selection empty. That matches C7, and the empty case shows no Map card because there is no decision.

### Required Change 2: one owner for the Map tab and the summary. **Holds.**

- **D1 (`design.md:31`)** says the shell holds one Map inspector state object for the session and passes it to `MapScreen` and `MapInspector`.
  - It gives the reason, citing `shell.dart:533-561`: the inspector subtree is rebuilt on open, close and area switch.
  - Only tab activation in the Map inspector changes the tab.
  - The citation is accurate: the shell builds `MapInspector` only when the inspector is open and Map is the current area, and otherwise builds `SizedBox.shrink()`.
- **D6 (`:83`)** says the summary is published into that shell-held state.
  - "Only Map layout writes the summary"; `MapInspector` only reads it.
  - The summary is cleared on any other placement outcome and when the Map workspace is disposed.
  - It is not copied into `MapController`.
- **State table:**
  - Row `:196` makes Map inspector tab activation the writer of the tab, stored in the shell-held state.
  - Row `:201` makes Map layout the sole writer of the summary, with `MapInspector` only reading it.
- **No new lifetime problem:**
  - `MapScreen` sits in the shell's `IndexedStack` under `PageStorageKey('map')` (`shell.dart:475-480`).
  - `MapWorkspace` is its direct child (`map_screen.dart:34`), so "clear on dispose" happens only when the shell itself is torn down.
  - The scenario "Markers is still current" (`spec.md:151-153`) is now achievable.

### Critical (blocking)

None.

### Moderate

None. Both Required Changes hold, and I found no concrete problem introduced by the edits.

### Suggestions

These are not required for this gate.

- **S3-1. The decision summary row for D1 (`design.md:96`) still says "area-owned views".**
  - The interim Map tab is now held by the shell.
  - Consider "area-owned views, with the Map inspector tab in shell-held state".
- **S3-2. Publish the summary outside the build or layout phase where the implementation needs it.**
  - Writing into a listenable during Map's layout and immediately rebuilding `MapInspector` can trip Flutter's "setState during build" checks.
  - A post-frame publish, or a write that only notifies when the value has changed, avoids this. It also avoids rebuild churn while `IndexedStack` keeps laying out the hidden Map.
  - This is an implementation detail and does not change the design contract.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

1. **Define the live item in D4 and the M-1 scenario.** Applied at `design.md:63` and `specs/workspace-shell/spec.md:80,84-86`. Rechecked against the code.
2. **Give the interim Map tab and the no-fit summary one owner that outlives the inspector widget.** Applied at `design.md:31`, `:83`, `:196` and `:201`. Rechecked against the code.

CHANGES_APPLIED: yes

## Rebuttals

- **M2-1:** fixed (`design.md:63`; `specs/workspace-shell/spec.md:80,84-86`).
- **M2-2:** fixed (`design.md:31,83,196,201`).