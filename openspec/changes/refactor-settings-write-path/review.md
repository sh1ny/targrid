# Review

## Metadata

- **Round:** 2 (recheck of required changes)
- **Prior round:** Round 2 returned APPROVE_WITH_CHANGES. Round 1's C-1 and M-1 to M-5 were resolved, and S-1 and S-2 were applied. One Moderate remained open: M-6, where a text draft that returns to the saved value while a different value is pending is never submitted. It came with three required edits. Suggestion S-3 was optional.
- **Reviewer:** fresh-context agent (Claude Agent SDK, claude-opus-5-5)
- **Reviewed:**
  - Artifacts: `openspec/changes/refactor-settings-write-path/review.md` (prior round), `design.md` (Flow & State Gaps, Carried constraints), and `specs/settings-page/spec.md`. Also `AGENTS.md` and `openspec/schemas/specwright/templates/review.md`.
  - Skills: `.claude/skills/dart-write-documentation/SKILL.md` and `.claude/skills/flutter-add-widget-test/SKILL.md`.
  - Source: `lib/ui/settings/commit_field.dart:1-204`.
  - Scope: only the three M-6 required edits. Unrelated changes and settled decisions were not reopened.

## Findings

**Prior disposition (round 2)**

- C-1 and M-1 to M-5 were resolved in round 2. S-1 and S-2 were applied in round 2. None of them was rechecked.
- **S-3 (title of the retained scenario "Setting disabled while saving"): not applied, accepted.** This was a suggestion, not a required change. This OpenSpec version rejects a MODIFIED delta that leaves out an existing scenario title, so the title stays as it is (spec.md:16-19).
- **M-6 (a text draft equal to the old saved value is not submitted): resolved.** The required-change recheck follows.

**Required-change recheck**

1. **Flow & State Gaps draft submission rule: applied.**
   - `design.md:171` now ends with the required text, word for word: "A field submits its draft when the draft differs from the field's latest submitted text, or from the published value when nothing is pending, so a draft equal to the old saved value is submitted while a newer value is pending. A previous text result cannot replace a newer draft."
   - The old sentence, which only said to keep such a draft, is gone.
2. **C7 and its doc-comment destination: applied.**
   - `design.md:84` matches the required wording, Kind and Destination word for word.
   - The destination exists: `CommitField` is public at `lib/ui/settings/commit_field.dart:67`, and its `///` block is at `:55-66`, which is a valid place for a dartdoc invariant.
   - During apply, that block must be rewritten. The current sentence "An edit that equals [value], or that is already being committed, is not committed again" (`:62-63`) contradicts C7. It describes the `widget.value` early return at `:161-164` that the change replaces. This is expected apply work, not an outstanding design edit.
3. **"Retype the saved folder during a save" scenario: applied.**
   - The scenario is at `spec.md:48-51`, under "Requirement: Changes save as they are made". Its GIVEN, WHEN and THEN text matches the required change word for word.
   - It can be asserted with a `CommitField` widget test. A hand-written fake `onCommit` would hold the B save on a completer. The test would then use `enterText` and a focus change, as `flutter-add-widget-test` describes. This follows AGENTS.md: no sleeps and no mocking package.

### Critical (blocking)

None.

### Moderate

None open. M-6 is resolved.

### Suggestions

None new. S-3 was not applied, for the reason above.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

1. In `design.md`, Flow & State Gaps (line 171), replace the last sentence with the required draft submission rule. **Applied** (`design.md:171`).
2. In `design.md`, Carried constraints, change C7 and give it the `CommitField` doc-comment destination. **Applied** (`design.md:84`).
3. In `specs/settings-page/spec.md`, add the scenario "Retype the saved folder during a save". **Applied** (`spec.md:48-51`).

CHANGES_APPLIED: yes

## Rebuttals

- **S-3:** rebutted. This OpenSpec version rejects a MODIFIED delta that leaves out an existing scenario title, so "Setting disabled while saving" keeps its title. Accepted by reviewer. It was a suggestion and does not block.