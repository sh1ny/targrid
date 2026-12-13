# Review

## Metadata

- **Round:** 2 (recheck of the Required Changes only, not a new full review)
- **Prior round:** Round 1 approved the direction with six Required Changes (M1 to M6) and no Critical findings
- **Reviewer:** Claude (claude-opus-5-5), read-only
- **Reviewed:**
  - **Change files:** `review.md` (round 1), updated `proposal.md`, updated `design.md`
  - **Source, to check the amended claims:** `lib/ui/shell_top_bar.dart`, the first 560 lines of `lib/ui/quests/quests_screen.dart`, parts of `lib/ui/shell_palette.dart` and `lib/domain/map_shortcuts.dart`, and the `part` and import lines under `lib/ui`
  - **Not done:** no tests or analysis were run, the listed skill files were not opened, and the manual branch-gate claim was not checked

## Findings

### Critical (blocking)

None.

### Moderate

No round 1 finding remains open.

| # | Status | Evidence |
|---|---|---|
| M1: one writer for the Quests view | **Resolved** | `design.md:97` names `_BlackgridShellState` as sole writer and exposes the notifier to Quests as a `ValueListenable`. D2 (`design.md:35`) gives `QuestsScreen` a read-only listenable and a synchronous request callback for search and quest opening. This replaces the direct write at `quests_screen.dart:186`. |
| M2: file and dependency direction | **Resolved** | D1 (`design.md:27`) puts workspace descriptions in `shell_area_descriptions.dart`, a part of the shell library, and says the shell imports the Quests UI library, not the reverse. D2 puts `QuestView` in the Quests UI library. Its Tree builder is a same-library function that calls the private renderer on the supplied `QuestsScreenState`, which Dart's library privacy allows. The view constraint, now C1, points to `quests_screen.dart QuestView` (`design.md:56`). `proposal.md:9` now separates frame and Quests ownership. |
| M3: identity checks across the frame | **Resolved** | D1 says "No frame consumer derives identity from display text or numeric position", which covers the top bar's `'Quests'` comparisons. Every workspace must supply top-bar context (name or view control) and menu state, including an explicit no-menu. That covers the Map and Quests-only check at `shell_palette.dart:6-9`. |
| M4: view completeness | **Resolved** | D2 uses an enhanced enum whose values are both the IDs and the ordered descriptions, so no separate list can omit one. Each value supplies a label, icon, test key, mount policy and builder. `design.md:105` adds the matching Failure & Visibility row. |
| M5: numeric key reservation | **Resolved** | C2 (`design.md:57`) keeps keys 1 to 6 reserved even for areas that cannot open yet, and gives the saved-binding reason. Its single destination is the doc comment on `AreaKey` in `lib/domain/area_keys.dart`. This matches the current rule at `map_shortcuts.dart:94-101,147-151`. |
| M6: safety net | **Resolved** | `design.md:128` lists all four required behaviors to test before code moves: the compact menu, the sheet's area rows, conflict and restore for keys 1 to 6, and the full ordered rail tooltips. It also adds remembering Progress across area and Settings changes. `design.md:129` adapts `quest_widget_harness.dart` without changing what its tests assert. |

The decision summary (`design.md:47-48`) matches the amended D1 and D2.

### Suggestions

The three round 1 suggestions were also applied:
- **S-1:** The impossible ADR write is gone, and C11 is cited under ADRs (`design.md:134`).
- **S-2:** The state diagram shows all six workspace transitions (`design.md:74-79`).
- **S-3:** The shortcuts sheet citation is now `103-106` (`design.md:18`).

One new, non-blocking suggestion:

**S-4. Make the view builder field private.** D2 says the frame cannot call the Tree renderer. However, the shell already holds a `GlobalKey<QuestsScreenState>` (`lib/ui/shell.dart:79`), so a public builder field on `QuestView` would let it render Tree indirectly. A library-private field enforces the stated boundary. This can be settled during apply without amending the design.

## Verdict

All six Required Changes are applied in the design and proposal. The amendments fit the current code and don't change the approach or either user decision (S1, S2).

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All six round 1 items are resolved, and this recheck adds none.

1. **M1:** applied
2. **M2:** applied
3. **M3:** applied
4. **M4:** applied
5. **M5:** applied
6. **M6:** applied

CHANGES_APPLIED: yes

## Rebuttals

None. The author applied every Required Change and disputed no finding.