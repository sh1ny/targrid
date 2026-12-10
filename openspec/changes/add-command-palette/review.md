# Review

## Metadata

- **Round:** 2
- **Prior round:** Round 1 (fresh-context subagent) returned APPROVE_WITH_CHANGES with five Moderate findings (M1–M5) and no Critical findings. This round rechecks only M1–M5 and any regressions the fixes introduced.
- **Reviewer:** cross-model CLI (Claude CLI, claude-opus-5-5)
- **Reviewed:** `openspec/changes/add-command-palette/{review.md,proposal.md,design.md}`, the change's deltas for `workspace-shell`, `player-facing-text` and `interface-theme`, the in-force `openspec/specs/{player-facing-text,interface-theme,workspace-shell,settings-page}/spec.md`, DESIGN.md X22 (lines 837 and 852) and the review template.

<!-- This verdict covers only the contents reviewed. Editing proposal, specs or design afterward (other than applying Required Changes, or an edit confined to the proposal's `## Release Notes` section) voids it. -->

## Findings

### Critical (blocking)

None.

### Moderate

None open. Status of each round-1 Required Change:

- **M1. Closed.**
  - `specs/player-facing-text/spec.md:3-12` modifies "Developer wording stays out of the open view". The hint now names items, quests, maps and commands, contains none of the listed terms and is in Geist. A tarkov.dev ID typed into the palette lists that item in Items.
  - `specs/player-facing-text/spec.md:22-27` also modifies "View states name the next step". It uses the exact X22 no-match line from `DESIGN.md:852`.
  - `specs/interface-theme/spec.md:6-8` rewrites "An item title beside controls". The palette query, hint, result names, shortcuts list, Settings rows and key dropdowns use Geist. Literata is limited to the item title and the Shortcuts headings. This matches the in-force Settings rule that section titles use Literata Title (`openspec/specs/settings-page/spec.md:92`).
  - The unchanged scenarios in both requirements match the in-force text (`openspec/specs/player-facing-text/spec.md:38-44,130-136`; `openspec/specs/interface-theme/spec.md:132-150`), so nothing was lost.
  - Both capabilities appear in the proposal's list (`proposal.md:27-28`).
- **M2. Closed.** The scenario "A failed or delayed map write preserves newer navigation" (`specs/workspace-shell/spec.md:113-116`) covers the held write, a failed write and a late commit. A failed write leaves the area and map unchanged and reports the Settings failure. A late commit saves the map, turns log following off and leaves the newer area and layer focus alone. This matches D3 (`design.md:46`) and the Failure table (`design.md:185`).
- **M3. Closed.**
  - The scenario "An existing menu or dialog keeps its keyboard" (`specs/workspace-shell/spec.md:52-55`) covers the mode menu, Stats, Import and the pin editor. With any of them open, Ctrl K and `?` open no X22 float, the open layer keeps its own focus and key handling, and nothing behind it changes.
  - The requirement text keeps Ctrl K working from text fields and the overlay inspector (`specs/workspace-shell/spec.md:50`).
  - D5 calls this a deliberate exception to X22's "from anywhere in Targrid's window" and schedules the X22 edit for apply (`design.md:62`). It cites the owner's choice in Orca `msg_3c285b137378` (`design.md:70`).
  - C8 places the invariant in that requirement (`design.md:110`).
  - The `?` rule in the shortcuts sheet requirement (`specs/workspace-shell/spec.md:133`) does not conflict with it.
- **M4. Closed.**
  - (a) The failed-source scenario (`specs/workspace-shell/spec.md:118-121`) runs at 960 × 720 with the overlay inspector open. Settings opens at Item and map data and that section's heading takes focus.
  - (b) The quest scenario (`specs/workspace-shell/spec.md:123-126`) opens Quests Tree with the quest selected and focused, and the inspector closes. Both match D5 (`design.md:64`).
- **M5. Closed.** The scenario "Browsing results makes no request" (`specs/workspace-shell/spec.md:73-76`) uses a counting icon client and an item with a link but no stored file. While the player types, highlights and scrolls, the row shows the generic icon with no request, lease, last-shown update, or catalog, quest or map load. The answer view's usual lease starts only after the item is confirmed.

No regressions came from these fixes.

### Suggestions

None new. Round-1 S1, S2, S5 and S6 have been applied (`design.md:20,78,197`; `specs/workspace-shell/spec.md:130`). S4 was not taken because the strict validator rejects changed scenario names. S3 is left for the build gate, as the author stated.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

1. **M1.** Rewrite the item-search scenarios in `player-facing-text` and `interface-theme` for the palette. Applied and verified.
2. **M2.** Add the scenario for a failed or delayed map write. Applied and verified.
3. **M3.** Pin Ctrl K and `?` while a menu or dialog is open, and record the exception to X22 in D5. Applied and verified.
4. **M4.** Add the 960 × 720 overlay-inspector scenarios for the failed-source row and the quest row. Applied and verified.
5. **M5.** Add the scenario showing that browsing makes no icon or data request. Applied and verified.

CHANGES_APPLIED: yes

## Rebuttals

- M1: fixed (`specs/player-facing-text/spec.md:3-27`, `specs/interface-theme/spec.md:3-8`, `proposal.md:27-28`).
- M2: fixed (`specs/workspace-shell/spec.md:113-116`).
- M3: fixed (`specs/workspace-shell/spec.md:50-55`, `design.md:62,70,110`).
- M4: fixed (`specs/workspace-shell/spec.md:118-126`).
- M5: fixed (`specs/workspace-shell/spec.md:73-76`).
- S4: not taken, because the installed OpenSpec strict validator refuses changed scenario names. This is a Suggestion, so no reviewer acceptance is needed.