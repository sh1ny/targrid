# Review

## Metadata

- **Round:** 3 (recheck of a wording-only amendment)
- **Prior round:** Round 2 rechecked the required changes and recorded VERDICT: APPROVE_WITH_CHANGES with CHANGES_APPLIED: yes. C-1 and M-1 to M-6 were resolved. S-1 and S-2 were applied. S-3 was rebutted and the reviewer accepted the rebuttal, because this OpenSpec version rejects a MODIFIED delta that leaves out an existing scenario title. The three M-6 required edits were applied at `design.md:171`, `design.md:84` and `spec.md:48-51`. This round does not reopen any of those findings. Editing the delta spec after approval voids the earlier verdict for the edited contents, so this round rechecks only the amended paragraph.
- **Reviewer:** fresh-context agent (Claude Agent SDK, claude-opus-5-5)
- **Reviewed:**
  - Artifacts: `openspec/changes/refactor-settings-write-path/review.md` (round 2), `specs/settings-page/spec.md` ("Requirement: Changes save as they are made", `:26-61`), `design.md` (D4 `:51-59`, C7 and C8 `:84-85`, State & Ownership `:141`, Flow & State Gaps `:168` and `:171`), and the canonical `openspec/specs/settings-page/spec.md` ("Requirement: Game files section" `:135-156` and "Requirement: Changes save as they are made" `:158-167`). Also `AGENTS.md` and `openspec/schemas/specwright/templates/review.md`.
  - Skills: `.claude/skills/dart-write-documentation/SKILL.md`. It applies only to the C7 `CommitField` doc comment written during apply. This round reviewed no Dart.
  - Scope: only the distinction between a failed text edit and a failed switch, selector or slider. No source code under development, no game interaction and no runtime checks.

## Findings

**The amended distinction (`spec.md:27`)**

The amendment reads: "When a save fails, the last saved value SHALL remain in use. A switch, selector or slider SHALL return to that value unless it has a newer edit. A text field SHALL keep the typed text."

1. **It preserves the canonical Game files rule.**
   - The delta does not modify "Requirement: Game files section", so that requirement stays in force after archive.
   - That requirement says a failed folder save keeps the typed text and shows that it was not saved, and the folder in use does not change (canonical `:136`, `:146-148`).
   - The amended paragraph now matches that rule on both points: the text field keeps the typed text, and the last saved value stays in use.
   - A version that told every control to return to the saved value would have contradicted Game files. Separating text fields from the other controls removes that conflict.

2. **It is consistent with the approved design.**
   - D4 (`design.md:53`) and its rejected alternative are about pending *choices*: a switch tap, and the mode and theme selection. The Flow & State Gaps entry at `:168` limits the inversion and selection rules to switches and segmented controls.
   - Text fields are handled separately at `:171` and by C7 (`:84`): "an older field result cannot replace a newer draft." Nothing in either says a failed text result rewrites the field.
   - C8 (`:85`) holds: app consumers use committed settings ("the last saved value SHALL remain in use"), and the failure stays visible.
   - "Unless it has a newer edit" matches D4's "unless a newer edit is waiting".

3. **It is consistent with the existing delta scenarios.**
   - "Another queued save does not clear a failure" (`spec.md:58-61`): the Follow logs switch shows its previous value. This is the switch branch.
   - "A failed first save does not discard the next edit" (`:53-56`): "the old game log folder remains in use" describes the value in use, not the field's text, so keeping the typed text does not conflict.
   - "Retype the saved folder during a save" (`:48-51`): if save B fails, the field keeps its newer draft A, which agrees with both "keep the typed text" and C7.

### Critical (blocking)

None.

### Moderate

None.

### Suggestions

- **S-4 (optional, wording):** The State & Ownership row for "Pending control values, text, and focus" (`design.md:141`) says "once it settles, show the published value unless a newer draft exists."
  - Read literally for a text field, a failed save could reset the field to the published value when there is no *newer* draft than the failed one. That reading would conflict with canonical `:136`.
  - The binding spec text and C7 settle the behavior, so this does not block.
  - If the design is touched again, the row could say: "a failed text save keeps its draft; other controls show the published value unless a newer edit exists."
  - Editing `design.md` would void this verdict, so apply it only together with another recheck.

## Verdict

VERDICT: APPROVE

## Required Changes

None.

CHANGES_APPLIED: n/a

## Rebuttals

- **S-3 (round 2):** rebutted, and the reviewer accepted the rebuttal. This round did not reopen it.