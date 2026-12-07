# Review

## Metadata

- **Round:** 3
- **Prior round:** Round 2 returned APPROVE_WITH_CHANGES with one Moderate finding (M1), two Required Changes and one suggestion (S-a). M1: D3's wording "a later successful bind clears this failure" conflicted with the receipt-refusal scenario and with the current Settings copy when a rejected generation falls back to a verified earlier one. S-a: C7's destination was the `open` doc comment, which install-driven offers through `onReady` never reach.
- **Reviewer:** cross-model CLI (Claude Code, `claude-opus-5-5`); independent of the OMP authoring context
- **Reviewed:** `openspec/changes/refactor-map-artwork-ownership/{review.md,design.md,specs/runtime-map-artwork/spec.md}`; `openspec/schemas/specwright/templates/review.md`; `lib/application/runtime_map_artwork_controller.dart:20-259`; `lib/maps/runtime_artwork_store.dart:150-181`; `lib/ui/settings/map_artwork_settings.dart:50-93`. The scope is limited to round 2's Required Changes and its C7 suggestion. I did not re-review the other decisions, and D3's owner choice is not reconsidered. This session had no shell, so I did not run `git ls-files`. I inferred that the cited paths are tracked, as in earlier rounds.

**Round 2 recheck:**
- **Required Change 1 applied.** `design.md:56` now contains the replacement text word for word. A later successful bind clears only the kept-previous-map state. The saved-verification failure follows each resolution's rejection result. A fallback that rejects one generation and binds another keeps that generation's usual label together with "Saved artwork did not pass verification." "Previous map still available" applies to a saved-check failure only while the kept scene has no verified replacement.
- **Required Change 2 applied.** `spec.md:50-52` adds the scenario "A rejected saved generation falls back to an earlier one" under "Requirement: Map and Settings agree on usable artwork", word for word.
- **M1 resolved.** I compared the revised rule with the cited code, and it matches current behavior:
  - The controller sets or clears `_rejectedLocal` on every resolution (`runtime_map_artwork_controller.dart:185-189`).
  - The store sets `rejectedLocal` when a generation fails and still returns a verified earlier one (`runtime_artwork_store.dart:157-176`).
  - In that case Settings shows "Earlier download available" with "Saved artwork did not pass verification." (`map_artwork_settings.dart:58-79`).

  The two states that round 2 found mixed together are now separate. The kept-previous-map state is cleared by a later bind. The saved-verification flag is set per resolution. Each has its own scenario: `spec.md:45-48` covers a failure with no replacement, and `spec.md:50-52` covers a fallback. The receipt-refusal scenario (`spec.md:25-27`) no longer conflicts, and the existing copy that S3 keeps unchanged is preserved.
- **S-a (C7) applied.** `design.md:85` now sends C7 to a single destination, the class doc comment on `RuntimeMapArtworkController`. This comment covers both startup resolution (`open`, `:72`) and install-driven offers (`onReady`, `:153`). It also stays in place when D2 adds the binding seam, so later changes to either path will see the constraint.

## Findings

### Critical (blocking)

None.

### Moderate

None.

### Suggestions

None.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

1. In `design.md` D3 (line 56), replace "A later successful bind clears this failure." with: "A later successful bind clears the kept-previous-map state. The saved-verification failure still follows each resolution's rejection result as it does today. A resolution that rejects one generation and binds another verified generation keeps that generation's usual label (for example "Earlier download available") with "Saved artwork did not pass verification." Show "Previous map still available" for a saved-check failure only while the kept scene has no verified replacement."
2. In `specs/runtime-map-artwork/spec.md`, under "Requirement: Map and Settings agree on usable artwork", add:
   ```
   #### Scenario: A rejected saved generation falls back to an earlier one
   - **WHEN** a saved check rejects one generation for a map and a verified earlier generation binds
   - **THEN** Map draws the earlier generation and Settings shows "Earlier download available" and "Saved artwork did not pass verification"
   ```

CHANGES_APPLIED: yes

## Rebuttals

- **Round 2 M1:** fixed (`design.md:56`; `specs/runtime-map-artwork/spec.md:50-52`). Rechecked and confirmed by the reviewer in round 3.
- **Round 2 S-a:** fixed (`design.md:85`, C7 → doc comment: `RuntimeMapArtworkController`).