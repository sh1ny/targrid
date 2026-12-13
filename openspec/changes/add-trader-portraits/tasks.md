# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Trader identity has a stable badge | Catalog portrait is displayed | `test/ui/trader_badge_test.dart` | portrait replaces initials at the same size | green |
| Trader identity has a stable badge | Portrait cannot be shown | `test/ui/trader_badge_test.dart` | missing and undecodable portraits leave initials | green |
| Trader identity has a stable badge | No specific trader | `test/ui/marker_preferences_test.dart` | All trader filters have no trader badge; named chips do | green |
| Portraits follow picture-cache policy | Trader becomes visible | `test/ui/trader_badge_test.dart`, `test/ui/map_inspector_test.dart` | entering the viewport acquires the catalog trader; the animated inspector admits every visible trader portrait without scrolling | green |
| Portraits follow picture-cache policy | Palette lists a trader whose portrait is not cached | `test/ui/command_palette_test.dart` | named quest results show initials without acquiring a portrait | green |
| Portraits follow picture-cache policy | Palette lists a quest without a trader | `test/ui/command_palette_test.dart` | Other is not a trader badge | green |
| Portraits follow picture-cache policy | Trader is outside the shown surface | `test/ui/trader_badge_test.dart`, `test/ui/quests/quests_screen_test.dart` | clipped badges acquire nothing; Progress hides Tree leases and Tree uses the current mode link | green |
| Portraits follow picture-cache policy | Layout moves a badge without scrolling | `test/ui/trader_badge_test.dart` | relayout acquires and releases without scrolling | green |
| Portraits follow picture-cache policy | The shown trader changes during a download | `test/ui/trader_badge_test.dart` | hide and rebind release old work without serving late results | green |
| A badge ring describes a known quest state | The quest has a recorded state | `test/ui/trader_badge_test.dart`, `test/ui/quests/quests_screen_test.dart`, `test/ui/map_quests_section_test.dart` | recorded ring shapes and colors; recorded quest rings keep written state labels; the Map checklist names the Started state and requests its trader portrait | green |
| A badge ring describes a known quest state | The badge has no known quest state | `test/ui/quests/quests_screen_test.dart` | recorded quest rings keep written state labels; Progress hides Tree leases and Tree uses the current mode link | green |

## 1. Badge and visible picture work

- [x] 1.1 Add the component tests and extend the hand-written picture fake for catalog trader leases; observe test failures before production changes. Include whitespace/grapheme initials, both rooms with the real font, corner geometry, delayed completion, clipping and layout changes.
- [x] 1.2 Implement `TraderBadge` and visibility-bound lease use, retaining initials on missing or bad files; verify `trader_badge_test.dart` passes and mark its component rows green.

## 2. Integrate the quest surfaces

- [x] 2.1 Write failing surface tests for current-mode identity, ambiguous Map filter names, Tree visibility behind Progress, recorded labels and palette behavior; exercise 960 px, docked threshold and full-width layouts with the real bundled fonts. Use existing surface fixtures and extend caller tests where appropriate.
- [x] 2.2 Integrate the shared badge in the placements in D2; leave canvas glyphs and name space, navigation, edits and focus unchanged. Run the new surface tests and existing affected tests, then mark the remaining test map rows green.
- [x] 2.3 Carry C1–C4 in the delta contract and update the M14 change 3, 5 and 7 handoffs in the roadmap. Add X24 and reconcile its cross-references; update the picture consumer in `openspec/architecture.md` and portrait rights in `THIRD_PARTY_NOTICES.md`. Verify strict OpenSpec and release-note checks.

## 3. App-path verification

- [x] 3.1 [evidence] Check A1 once through the real app and normal picture path with a temporary profile, only after the gaming check. Record unique traders shown, loaded count and byte sizes, and refused count and observed reasons. No retries, extra host requests, header changes or real profile access. Exit the app. If a body exceeds the cap, stop before changing it and ask the owner → evidence/portrait-download.md
- [x] 3.2 Run pinned analyze and affected offline tests; CI runs the full offline and qualification gates. Record which checks ran locally and which ran in CI.

## Workflow follow-up

- Run Claude pre-ship review, open the PR, address review feedback, and archive on the PR branch. Do not merge.
