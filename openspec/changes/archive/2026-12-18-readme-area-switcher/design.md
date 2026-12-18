# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components (new component, or 3+ with directed relationships) | no | Only `README.md` changes. |
| T2 State (persistent state, caches, 3+ state machine) | no | No code or stored data changes. |
| T3 Concurrency (background work, workers/isolates, async, retries) | no | No code changes. |
| T4 Boundaries (data format, migration, shared interface, IPC, external) | no | No format or interface changes; tests do not read README prose. |
| T5 Volume (grows without a fixed bound) | no | Nothing grows. |
| T6 Risk (security, money, data loss, unrecoverable user data) | no | Docs wording only. |

TIER: LIGHT

## Context

The README text must describe what the shell does at release candidate f96573b (see proposal.md for why):

- The mounted areas are Map, Scanner and Quests (`lib/ui/shell_area_descriptions.dart:59-83`).
- Targrid opens on Map: the shell's area starts as `_Workspace.map` (`lib/ui/shell.dart:194`).
- The area switcher is the rail at the left of the window body: a `Row` whose first child is `_ShellRail` (`lib/ui/shell.dart:693-704`).
- The rail also lists Market, Hideout and Loadout, which are marked coming later (`lib/ui/shell_area_descriptions.dart:6,8-9`) and cannot be selected (`lib/ui/shell_rail.dart:253-261`).
- Number keys switch areas outside text fields: each area has a key (`lib/domain/area_keys.dart:6-11`), handled when no editor has focus (`lib/ui/shell.dart:608-612`); Map is 1, Scanner 2, Quests 4.
- The top bar shows view tabs only when the current area has views (`lib/ui/shell.dart:680`), and only Quests has views (`lib/ui/shell_area_descriptions.dart:66,74,82`).
- All three areas stay mounted in an `IndexedStack` (`lib/ui/shell.dart:783-796`).
- The wrong text is `README.md:13` ("two areas ... at the top of the window") and the UI row at `README.md:178` ("The window with two areas. Both areas stay mounted when you switch").

## Decisions

### D1: Name the switching keys in the intro

- **Choice:** After naming the left rail, add that keys 1, 2 and 4 also switch areas, in one short clause.
- **Rejected:** Rail only, leaving the keys to the shortcuts sheet, because the keys are the faster path and the gap between 2 and 4 would otherwise puzzle a player who finds them.
- **Reversal cost:** low
- **Important:** no; docs wording, nothing a user setting depends on.
- **Chosen by:** agent

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope of the README fix | Intro plus the UI table row; rest as issues | Quests workflow section now; line 13 only | low | no | agent |
| S2 | Coming-later rail entries | Leave them out of the intro | List Market, Hideout, Loadout | low | no | agent |
| D1 | Switching keys in the intro | Mention 1, 2 and 4 after the rail | Rail only | low | no | agent |

## Assumptions

None

## Carried constraints

None
