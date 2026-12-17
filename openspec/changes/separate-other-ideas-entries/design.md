# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components | No | Two existing menus in one file get the same text layout through one private helper (`lib/ui/quests/quest_list_view.dart:756-782,1195-1204`). |
| T2 State | No | No state is added or changed; the menus build from the existing plan. |
| T3 Concurrency | No | No async work. |
| T4 Boundaries | No | The shared menu row, the theme and every public interface stay as they are. |
| T5 Volume | No | The menus keep their current entries: one per suggested map and one per trader. |
| T6 Risk | No | Text layout only. |

TIER: LIGHT

## Context

See `proposal.md`. Specwright's branch check stopped because Orca had already created the branch. The owner approved resuming on it on 2026-12-17, after a fetch confirmed that `bugfix/separate-other-ideas-entries` had no commits of its own (`e8478f2`, even with `origin/main`).

- An Other ideas entry is one `Text` that joins the map name and the summary (`lib/ui/quests/quest_list_view.dart:1198-1201`).
- A trader picker entry is a column of name, loyalty and count. The two detail lines use the label style without a color of their own (`lib/ui/quests/quest_list_view.dart:757-771`), so they take the menu's primary ink (`lib/ui/ember/ember_theme.dart:159-163`).
- The shared menu row sets a height of 30 px and horizontal padding only (`lib/ui/ember/ember_popup_menu_item.dart:16-19`), so an entry taller than that touches the next one.
- The next-raid row draws the same summary in `EmberType.label` with `inkTertiary` (`lib/ui/quests/quest_list_view.dart:1176-1179`).

## Decisions

### D1: Name above quieter details, separated by space

- **Choice:** Put the name on its own line in the menu's control style. Put the details below it in `EmberType.label` with `inkTertiary`. Separate entries by space alone, without lines.
- **Rejected:** Keep one run of text and draw separators between entries. The name would still not stand out, and the owner wants lines only if space is not enough.
- **Reversal cost:** low.
- **Important:** yes, changes what the player sees.
- **Chosen by:** user.

### D2: The entry content owns the space

- **Choice:** One private helper in the List file lays out the name and details with 8 px (`EmberSpace.sm`) above and below. Both menus use it. Two neighbours are then 16 px apart, while lines inside an entry have no extra space between them.
- **Rejected:** Add vertical padding to the shared `EmberPopupMenuItem`. Single-line menus would grow past 30 px, and they must stay as they are. A new option on the shared row would widen a shared interface for two menus in one file.
- **Reversal cost:** low.
- **Important:** no. It is internal, and the resulting look is D1.
- **Chosen by:** agent.

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Trader picker | Same treatment as Other ideas | Fix only Other ideas | low | yes | user |
| D1 | Look | Name above quieter details, space between entries | One run of text with separators | low | yes | user |
| D2 | Where the space lives | Private helper in the List file, 8 px above and below | Padding or an option on the shared menu row | low | no | agent |

## Assumptions

None.

## Carried constraints

- **C1:** The space around an entry with details belongs to the entry's content, not to the shared menu row, so single-line menus keep their height. Kind: rejected alternative. Destination: doc comment: lib/ui/quests/quest_list_view.dart _menuDetails
