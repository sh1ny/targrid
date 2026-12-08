# Proposal

## Why

M13 ("one frame") gives the whole app one layout: a labelled rail on the left for every area, the area's views as tabs in the top bar, a right-hand inspector with tabs, and an answer card in place of the always-on answer strip. The owner approved this UI pass on 2026-12-01. Changes 4 to 9 of M13 build it, and later milestones (M14 to M18) draw their screens in it. Today DESIGN.md still describes the Direction B shell: X10 keeps the answer strip in every area and X11 puts the Map/Scanner/Quests switch, Stats, Import and Settings in the top bar. The new pieces (rail, data table, answer card, guide card, raid clock, quest spot styles, command palette, empty states) have no entry at all. Each later change would have to guess sizes, states and colour roles from mockups, and two changes could guess differently.

This change is M13 change 3. It records the frame and its components in DESIGN.md and writes the frame decision as an ADR, so changes 4 to 9 can follow one written design. It advances no exit criterion directly. It is what the agent-checked layout, answer-card, number-style and palette criteria are measured against, and what the owner signs the new frame off against at the M13 close (the "(user)" criterion). That sign-off is judged at the close, after changes 4 to 9 have built the frame, so this change has no `[user]` task.

## What Changes

- **DESIGN.md, new entries X16 to X23:** X16 labelled rail, X17 data table, X18 answer card, X19 guide card, X20 raid clock, X21 quest spot styles and the player marker, X22 command palette and shortcuts sheet, X23 empty, loading, error and offline states. Each entry gives sizes, states, spacing, type roles, colour roles, keyboard focus, and behaviour at 960 px and at full width.
- **DESIGN.md, amended entries:** X10 becomes the answer card's placement rule (Scanner keeps the answer first; the Map shows an answer card only while there is a current item, and a separate notice while a scan needs review; no other area shows it). X4's live scan dot turns from Ember to Ink. X11 becomes the top bar, inspector and status bar of the new frame: area tabs, search, raid clock slot, game mode and a labelled inspector toggle in the top bar; Stats, Import and Settings move to the rail; inspector tabs; the screenshot-watching status item. X7 and X12 get one-line pointers where the frame changes them.
- **DESIGN.md frontmatter:** new Targrid component tokens for the new pieces. Ember's shared tokens keep their values; the 64 px rail is a new `rail-labelled` component beside Ember's 52 px `rail`.
- **DESIGN.md, "Owner decisions (2026-12-01)":** the owner's UI pass decisions, recorded the way the 2026-11-06 decisions are.
- **New ADR-0066, "One app frame":** areas in a labelled rail, views as top-bar tabs, a tabbed right-hand inspector, the answer card in place of the strip, dimmed rail items for areas still to come, and amber reserved for selection and the one primary action. Indexed in `openspec/architecture.md`.
- **Open questions** the design could not settle are listed in `design.md` for the owner and are not invented in DESIGN.md.
- No code, test, asset or spec changes. The spec changes the frame needs (`workspace-shell`, `settings-page`, `map-controls` and others) belong to the M13 changes that build it.

## Capabilities

### New Capabilities

None. This change records design decisions only; no system behaviour changes, so it sets `skip_specs: true`.

### Modified Capabilities

None. Each spec requirement the frame changes is written by the M13 change that builds it; design.md D13 names the requirement and the change for each, from `workspace-shell` and `map-controls` in `redesign-app-shell` (change 5) to `settings-page` and the map shortcuts in `add-command-palette` (change 8).

## Impact

- `DESIGN.md`: frontmatter components, X4, X7, X10, X11 and X12 amended, X16 to X23 added, a new owner decisions table.
- `docs/adr/0066-one-app-frame.md` (new) and the in-force ADR index in `openspec/architecture.md`.
- `.impeccable/design.json`, if it mirrors DESIGN.md's components, kept in step.
- No dependency, build, data-format or runtime changes. No file under `lib/`, `test/`, `assets/`, `windows/` or `tool/` changes.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Documents only, no specs

- **Choice:** DESIGN.md entries, the amended X4, X10 and X11, and one ADR. No code and no spec deltas (`skip_specs: true`).
- **Rejected:** Changing `workspace-shell` and `settings-page` here. Requirements describe what the app does; the app does not change until `redesign-app-shell`, and a spec that ran ahead of the code would be wrong for every build in between.
- **Reversal cost:** low
- **Important:** yes, because it binds future changes: changes 4 to 9 follow these entries.
- **Chosen by:** user (the roadmap entry and the dispatched task: "docs only")

### S2: The owner's 2026-12-01 decisions win over the mockups

- **Choice:** Where the approved mockups and the owner's decisions differ, DESIGN.md follows the decisions: the answer card appears only with a current item and stays first on the Scanner; every area has a labelled rail item; views are top-bar tabs; the inspector has tabs; marker group chips and detail switches stay in the inspector; Market is its own area; areas still to come are dimmed in the rail; the player marker is ink; Ember stays. The roadmap's M13 entries count as decisions too (for example, Import moves to the rail and the inspector toggle is labelled, although the mockups show neither).
- **Rejected:** Transcribing the mockups as they are. They are drawings of the decisions and differ from them in places.
- **Reversal cost:** low
- **Important:** yes, because it binds future changes.
- **Chosen by:** user

### S3: Unsettled points become open questions, not entries

- **Choice:** Where neither the decisions nor the roadmap settle a point (for example, whether the map's answer card hides itself after a while), `design.md` lists it as an open question for the owner, and DESIGN.md leaves that point out until the owner answers.
- **Rejected:** Picking an answer and writing it into DESIGN.md as settled.
- **Reversal cost:** low
- **Important:** yes, because it changes what users see.
- **Chosen by:** user (dispatched task)

## Release Notes

Design groundwork for M13's new app frame. The app itself does not change.

### Added
- The design record for the new app frame: a labelled rail for every area, the area's views as tabs in the top bar, a tabbed inspector, and an answer card that appears when there is a current item. It also covers the data table, guide card, raid clock, quest spot styles, command palette and empty states, and adds an architecture decision for the frame.
