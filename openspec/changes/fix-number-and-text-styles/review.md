# Review

## Metadata

- **Round:** 2
- **Prior round:** Round 1 returned APPROVE_WITH_CHANGES with six required changes: M1 count-surface inventory, M2 Material body role size, M3 numeric-typography scope, M4 ordering with changes 5 and 8, M5 DESIGN.md hierarchy conflict, and M6 reworded scenario. It also made three suggestions, S1-S3.
- **Reviewer:** fresh-context subagent (Claude Code, claude-opus-5-5)
- **Reviewed:**
  - **Round-1 review:** `.dart_tool/specwright-number-design-round-1.md`.
  - **Change files:** in `openspec/changes/fix-number-and-text-styles/`, the updated `proposal.md`, `design.md` and the deltas for `interface-theme`, `player-facing-text` and `verdict-presentation`.
  - **Main spec:** `openspec/specs/verdict-presentation/spec.md:83`.
  - **Design guidance:** `DESIGN.md:431-451`.
  - **Source, re-read at the cited lines:**
    - `lib/ui/ember/ember_tokens.dart:300-345`
    - `lib/ui/quests/quest_inspector.dart:115-269`
    - `lib/application/quest_tree_controller.dart:65-92`
    - `lib/ui/freshness_tag.dart:10-21, 60-77`
    - `lib/domain/raid_timers.dart:25-72`
    - `lib/ui/raid_timer_strip.dart:47-54`
    - `lib/ui/scan_evidence_panel.dart:360-364, 594-600`
    - `lib/ui/settings/alerts_settings.dart:210-229`
    - `lib/ui/settings/your_progress_panel.dart:230-264`
    - `lib/ui/answer_strip.dart:278-301`
    - `lib/ui/scanner_sections.dart:160-207`
    - `lib/ui/requirement_rows.dart:72-163`
    - `lib/ui/evidence_panels.dart:240-335`
    - `lib/ui/quests/quests_screen.dart:500-513, 603-616, 850-874`
    - `lib/ui/quests/quest_progress_view.dart:146-157`
    - `lib/ui/map_quests_section.dart:190-255`
    - `lib/ui/marker_preferences.dart:586`
    - `lib/ui/map_floor_rail.dart:378-385, 551-558`
    - `lib/ui/map_workspace.dart:583-590`
    - `lib/maps/marker_presentation.dart:74-83`
    - `lib/ui/import_dialog.dart:178-241`
    - `lib/ui/live_scan_text.dart:34-41`
    - `lib/ui/map_diagnostics.dart:168-177`
    - `lib/ui/settings/local_progress_settings.dart:249-259`
    - `lib/ui/settings/screenshot_cleanup_settings.dart:45-69`
    - `lib/ui/pin_editor.dart:36-45`
    - `lib/ui/shell.dart:577-583`
    - `lib/ui/top_item_search.dart:48-53`
    - `lib/ui/stats_dialog.dart:100-130`
  - **Test files:** every test file named in the Display inventory exists under `test/` (checked with Glob).
  - **Skills:** the request named `dart-add-unit-test`, `dart-run-static-analysis`, `dart-write-documentation` and `flutter-add-widget-test`. They were not reopened for this round, which only re-checks the required changes.
  - **Limits:** no commands were run, no files were written, and `git ls-files` was not run. Every newly cited path is an ordinary source file under `lib/` and `test/`.

This round re-checks only the six round-1 required changes and the three round-1 suggestions.

Citation re-check for the new or changed ranges:
- **Ember Body role:** `ember_tokens.dart:321-327` is Geist 400, 13 px, 1.45 with tabular figures. This matches D2.
- **Display inventory rows:** each cited range shows the count or price interpolation it claims:
  - `quest_inspector.dart:219, 225, 235, 268-269`
  - `map_quests_section.dart:207-208, 250-253` (read-only fraction next to the steppers)
  - `marker_presentation.dart:79`
  - `marker_preferences.dart:586`
  - `map_floor_rail.dart:382, 555`
  - `map_workspace.dart:587`
  - `quests_screen.dart:506-511, 605-614, 853, 859-870`
  - `quest_progress_view.dart:152-156`
  - `evidence_panels.dart:245, 332`
  - `import_dialog.dart:185` (count) against `:238` (identifiers)
  - `live_scan_text.dart:38`
  - `map_diagnostics.dart:171, 175`
  - `local_progress_settings.dart:252-257`
  - `screenshot_cleanup_settings.dart:47-67`
  - `stats_dialog.dart:103-128`
  - `answer_strip.dart:286-298`
  - `scanner_sections.dart:169-205`
  - `requirement_rows.dart:82-84, 161`
- **Values quoted in the new scenarios match the current code:**
  - The freshness tag reads `Prices 11:08` (`freshness_tag.dart:10, 18`).
  - The timer value is `m:ss` (`raid_timers.dart:66-71`).
  - `_ms` gives `1234.5 ms` (`scan_evidence_panel.dart:362-364`).
  - The volume label is `'$value%'` (`alerts_settings.dart:226`).
  - The scan identifier is `#${report.id}` (`scan_evidence_panel.dart:600`).
  - The reward accessible label is `'$quantity on ${phase.name}'` (`quest_tree_controller.dart:87-88`).
- **Fixed boxes:** `shell.dart:580-582` and `top_item_search.dart:50-52` are the fixed 39×scale field and the 56 px row, as D2 says.

## Findings

### Critical (blocking)

None.

### Moderate

None open. Status of each round-1 required change:

- **RC1 (M1), applied.**
  - design.md:63-85 adds a Display inventory table. Each row gives the surface with its `path:line`, the formatter or treatment, and the covering test. Every surface the required change named is present.
  - The rows explicitly classify:
    - the stepper fraction, as a read-only label that is grouped while the steppers edit raw counts (design.md:77);
    - the scan milliseconds and the slider percentage, as tabular, ungrouped, format kept (design.md:83);
    - the player level, as an ordinal with no grouping (design.md:84).
  - D1 no longer uses the uncited "Map presenters" phrase. The Map rows are cited at design.md:77-79.
  - One leftover: the phrase "the Map presenters" still appears in Risks (design.md:149). The Map rows it summarises are now cited in the inventory, so the M1 consequence (an implementer cannot find the surfaces) is resolved. See S-a.
- **RC2 (M2), applied.**
  - D2 states the role that Material `bodyLarge` takes: Ember Body, Geist 400, 13 px, 1.45, citing `ember_tokens.dart:321-327` (design.md:36).
  - D2 names the fixed boxes that must stay valid: `shell.dart:580-582` and `top_item_search.dart:50-52, 189-203`.
  - "Keep the existing sizes" is now qualified to "Leave other deliberate sizes".
  - Assumption A1 (design.md:53) records the `material_ui` default as unverified. It says how to check it and names what depends on it: the D2 style and the font-test group.
- **RC3 (M3), applied, in the form the owner chose.**
  - The `interface-theme` requirement now lists "prices, counts, times, durations and percentages" (`specs/interface-theme/spec.md:6`).
  - It has one scenario for each added kind:
    - times: "Times keep their time format", covering the quote time and the countdown, at :20-22;
    - durations: "Diagnostic durations keep their precision", at :24-26;
    - percentages: "A volume percentage keeps its unit", at :28-30.
  - The matching inventory row is design.md:83.
  - Grouping is still limited to prices and counts (`specs/player-facing-text/spec.md:6`), and the duration scenario says explicitly that it has no separator.
- **RC4 (M4), applied.**
  - A Risks entry (design.md:150) names the three shared blocks. It says changes 5 and 8 must draft from main after change 4 is archived, or refresh earlier drafts, and must keep the grouping and tabular rules.
  - Carried constraint C5 (design.md:61) has a single destination: the `player-facing-text` requirement. That requirement now names the answer, verdict plate and reason (spec.md:6) and has the scenario "The answer and verdict agree on formatting" (spec.md:24-26).
  - The ordering is recorded in the design rather than the roadmap. The required change allowed that.
- **RC5 (M5), applied.**
  - D2 chooses a Targrid override "next to the shared hierarchy". It updates Fields, X13 and `.impeccable/design.json` to refer to it.
  - It explains why this is consistent with leaving the kit unchanged: the hierarchy's role values and the generated Ember kit keep their values, and the Targrid rule decides where the app uses them (design.md:36).
  - That override covers the conflicts at `DESIGN.md:435, 439, 442, 446, 449`. All are role-usage statements, not role values.
  - Carried constraint C2 (design.md:58) has its destination in the `interface-theme` requirement.
- **RC6 (M6), applied.** `specs/verdict-presentation/spec.md:70` now reads "…as its first open input and no need that requires a found-in-raid item". This is word for word the main spec at `openspec/specs/verdict-presentation/spec.md:83`.

Status of the round-1 suggestions:

- **S1, addressed.** C3 and C4 now say "already recorded at … ; no edit" with the ADR line ranges (design.md:59-60). No ADR-writing task is implied.
- **S2, addressed.**
  - "Numbers that are not amounts" now has concrete values: `#1234` and an input that keeps `1234` (`specs/player-facing-text/spec.md:16-18`).
  - The new scenario "An accessible quest reward quantity" (spec.md:20-22) checks both `×1,234` and `1,234 on start`. These match the label built at `quest_tree_controller.dart:85-90`.
- **S3, addressed.** D2 no longer says "painter text". The inventory row at design.md:85 says the painted place and marker names are not numeric data and stay unchanged.

### Suggestions

- **S-a. Wording left over from RC1.** design.md:149 still says "the Map presenters". Consider "the Map rows in the Display inventory" so every count reference in the design points to a cited row.
- **S-b. Make the DESIGN.md override line by line in tasks.** D2's override is stated as one rule. When tasks are written, the DESIGN.md task should say how the override applies to each conflicting line:
  - `:435` and `:449`: user material in controls is Geist;
  - `:439` and `:442`: title and description fields are Geist;
  - `:446`: counts are tabular.

  This makes it clear the override covers all five lines, not only the picker.
- **S-c. Timer scenario wording.** `RaidTimerEntry.text` renders as `'$label $value'`, for example `In raid 31:42` (`raid_timers.dart:42-43`). The THEN "the timer shows `31:42`" therefore needs a contains or value-level assertion, not an exact match on the whole text. Saying "the timer value shows `31:42`" would make that explicit.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

1. **(M1)** Add a table to design.md listing every player-facing price and count surface. Give each surface its `path:line`, whether it is in or out of scope, which formatter it calls, and the test that covers it. At minimum it must include `quest_inspector.dart:219, 268-269`, `map_quests_section.dart:250-253`, `marker_presentation.dart:79`, `quest_progress_view.dart:150-156`, `quests_screen.dart:506-511, 853`, `evidence_panels.dart:245, 332`, `map_floor_rail.dart:382, 555` and `stats_dialog.dart:103-128`. Classify explicitly the stepper objective count, the scan milliseconds, the slider percentages and the player level. Replace the uncited phrase "Map presenters" with the cited rows. **Applied** (design.md:63-85, D1). The one Risks mention left is covered by S-a.
2. **(M2)** In D2, name the exact role and size that the remapped Material body role takes. Say which existing fixed boxes have to stay valid. Remove or qualify "Keep the existing sizes". Add an `## Assumptions` entry, with what depends on it, for the claim that Material text fields and `ListTile` titles take their style from `bodyLarge`. **Applied** (design.md:36, 53).
3. **(M3)** Narrow the `interface-theme` sentence. If times, durations or percentages are meant to be included, list them in the requirement and in the M1 table, and add a scenario for each. **Applied** with times, durations and percentages included (`specs/interface-theme/spec.md:6, 20-30`; design.md:83).
4. **(M4)** Add a Risks entry and a carried constraint for the requirement blocks shared with changes 5 and 8, give it one valid destination, and record the archive ordering. **Applied** (design.md:61, 150; `specs/player-facing-text/spec.md:6, 24-26`).
5. **(M5)** Extend D2's DESIGN.md update to cover `DESIGN.md:435, 439, 442, 446, 449`, state the approach and why it is consistent with leaving the kit unchanged, and add a carried constraint. **Applied** (design.md:36, 58).
6. **(M6)** Restore the scenario text in the `verdict-presentation` delta to match the current spec. **Applied** (`specs/verdict-presentation/spec.md:70`).

CHANGES_APPLIED: yes

## Rebuttals

None needed. Each round-1 Moderate finding was fixed, with the citations listed above.