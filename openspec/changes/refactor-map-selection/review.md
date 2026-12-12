# Review

## Metadata

- **Round:** 3
- **Prior round:** 2 (APPROVE_WITH_CHANGES, CHANGES_APPLIED: yes, no Required Changes outstanding)
- **Reviewer:** documentation-only recheck after the pre-ship review (Claude, Opus 5.5)
- **Scope:** pre-ship findings F1-F3, which asked to remove C4-C6 from `## Carried constraints` if those facts are already normative elsewhere. This round changes no production code, spec or owner decision.
- **Reviewed:**
  - **Change artifacts:** `design.md`, `tasks.md`, `review.md` (round 2), `proposal.md` and both delta specs.
  - **Destinations:** `docs/adr/0066-one-app-frame.md`, `docs/adr/0064-one-settings-writer.md` and `openspec/specs/map-marker-popups/spec.md`.
  - **Supporting checks:** the picker requirement in `openspec/specs/map-controls/spec.md`, and the selection code in `lib/application/map_controller.dart`, only to confirm C2's destination and the retained Escape scope.
- **Not run:** no tests, analyzer, `git` or OpenSpec validation. The green states in the test map are the author's report.
- **Limits:**
  - The removed C4-C6 wording is no longer in the working tree, and I had no `git` access to compare it. I checked the rules the revised design keeps against the three destinations you named, not the deleted text word for word.
  - I took F1-F3 from the review request. I did not see the findings file.
- **Citations:** source line references in `design.md` describe the code before the change. Differences from the rewritten source are not findings.

## Findings

### Critical (blocking)

None.

### Moderate

None.

### Suggestions

None.

### Destinations checked

All three files are existing project documents outside this change, and each already states its rule.

| Destination | Rule already stated there | Still in the design |
|---|---|---|
| ADR 0066 (accepted), **Focus**, C1 and C11 | Escape acts on the top layer only, and layers are ordered. One rule restores focus. Group chips and detail switches stay in the Map inspector. | D2 keeps the modal, overlay and floor-rail priority, focus restoration and repeat handling. `## ADRs` cites ADR 0066 for focus order and inspector controls. |
| ADR 0064 (accepted), **Decision** | One writer admits preference edits in order, applies each to the last saved settings and publishes after success. Pin actions keep their busy rules. The edited control shows its pending choice, and feature controllers use committed preferences. | D3 uses the existing writer and leaves the queue and busy gates unchanged. `## ADRs` cites ADR 0064 for the writer and pin busy rules. |
| `map-marker-popups`, "Offscreen and ineligible selections differ" | An eligible marker stays selected while offscreen. Floor, category or quest filtering, or replaced content, clears it permanently. Search only dims. | D1 keeps the marker admission rules. `## Flow & state gaps` names this requirement and restates the rule. |

- **Floor-rail Escape:** `map-marker-popups` "Marker selection is cleared consistently" also covers the rail handoff and key repeats.
- **Map picker:** ADR 0064 covers pin actions, not the picker. The picker's busy rule is separately normative in `map-controls` "Map picker switches the map by hand", scenario "Picker while saving" (`openspec/specs/map-controls/spec.md:50-52`). D3 keeps it, so nothing is lost.

### Pre-ship findings

| Finding | Disposition | Evidence |
|---|---|---|
| F1-F3 | Satisfied | C4-C6 are gone, and no reference to them remains in the change. Their destinations already hold the rules, so this change has nothing to write there. Listing them as carried constraints would ask the diff to show facts that were already recorded. |

### Rules, scope and decisions

- **Remaining constraints:** C1-C3 cover what this change adds, and each has a valid destination.
  - C1 is in the `map-controls` delta.
  - C2 is in the doc comment on `MapController.selection` (`lib/application/map_controller.dart:186-190`).
  - C3 is in the `marker-preferences` delta.
- **Tasks:** task 1.2 cites C1 and C2, and task 2.2 cites C3. All three resolve. The focus order, marker behavior, failed writes and existing writer remain in the task text.
- **Decisions:** S1 and D1-D3 still agree with the decision summary, the proposal and both deltas. The scope is still Map selection and Markers edits, with no guide, storage, writer or frame change.

### Retained Escape scope

The Escape correction remains pin-only. A pin that is hidden, removed or left behind on another map clears, and can no longer consume Escape.

Round 2's accepted disposition of M2 stands: an eligible marker that stays selected while its artwork is unavailable can still consume Escape. That behavior predates this change and is out of scope. D2 says "Keep the existing marker Escape behavior", and neither delta promises otherwise. Changing it needs a separate owner decision.

## Verdict

The correction removes duplicate tracking without removing a rule. The design and tasks keep the approved rules, scope and decisions, and no further edit is needed.

VERDICT: APPROVE

## Required Changes

None.

CHANGES_APPLIED: n/a

## Rebuttals

- **M2 (rounds 1 and 2):** the accepted rebuttal is retained and not reopened.
- **Round 3:** none.