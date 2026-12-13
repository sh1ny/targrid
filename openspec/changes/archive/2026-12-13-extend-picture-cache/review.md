# Review

## Metadata

- **Round:** 3
- **Prior round:** APPROVE_WITH_CHANGES (round 2: no Critical; three Moderate; one Suggestion; five Required Changes)
- **Reviewer:** cross-model CLI (Claude CLI)
- **Reviewed:**
  - **Scope:** a re-check of the five round 2 Required Changes and the rights notice suggestion only. This was not a new full review.
  - **Change artifacts:** `review.md` (round 2), `design.md`, `specs/item-icons/spec.md`.
  - **Schema:** `openspec/schemas/specwright/templates/review.md`; a pattern search of `openspec/schemas/specwright/schema.yaml` for the review and tasks gates.
  - **App source:** `lib/application/item_icon_cache.dart` (170-619).
  - **Skills:** the four named Dart skills were not opened in this round, because the re-check covers artifact text only.
  - **Not done:** no workspace edits, tests, app launch, profile read or network request.

## Findings

### Required Changes from round 2

| # | Required edit | Status | Evidence |
|---|---|---|---|
| 1 | D4 Choice: choose victims and hide them in one synchronous step | Applied, with equivalent wording | D4 chooses victims from the current holds after the file write and hides their file fields before awaiting the transaction. It also covers later acquisition, a body that no longer fits, a failed transaction, and victims with an active wait. |
| 2 | Scenario: a picture shown during another picture's write is not lost | Applied verbatim | `specs/item-icons/spec.md:194-197` |
| 3 | Scenario: eviction keeps a non-item picture's failure wait | Applied verbatim | `specs/item-icons/spec.md:199-202` |
| 4 | Carried constraint C6 on request-slot retention | Applied verbatim | `design.md:81` |
| 5 | ADR-0069 scope | Applied verbatim | `design.md:191` names "request-slot retention, and combined budget with its eviction order". |

Edit 1 differs from the requested text in one way. It hides a victim's file fields instead of removing its whole index entry. This meets the same requirement and is slightly safer, because an active per-link wait stays visible to `_waiting` while the transaction runs (`lib/application/item_icon_cache.dart:229-233,275-278`). With no file name, a later acquisition is a cache miss and takes the plain GET path.

### Critical (blocking)

None.

### Moderate

None. Edits 1-3 close round 2 Moderate findings 1 and 2. Edits 4 and 5 close Moderate 3.

### Suggestions

1. **Rights notice (round 2 Suggestion 1): addressed.** C4 now says to update the picture credits and rights notice when the first new kinds are displayed, and sends that to ADR-0069.
2. **Cover a wait recorded during the eviction transaction in `tasks.md`.** This is optional and needs no design edit. A hidden victim can be shown again and fail its GET before the transaction finishes. Cleanup after commit, or restoring after a failed transaction, should keep that new wait. D4's rule that a victim with an active wait keeps its row already requires this, so a unit test is enough.

## Verdict

All five required edits are in place, and the rights notice suggestion is addressed. `tasks.md` does not exist yet. That is the correct order, because the schema writes it only after this gate passes. The deferred round 1 item, changing the existing `client failures start the wait` test, still belongs there.

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

No edits are outstanding. The round 2 edits, re-checked by the reviewer:

1. `design.md`, D4 Choice: applied with equivalent wording.
2. `specs/item-icons/spec.md`, scenario "A picture shown during another picture's write is not lost": applied.
3. `specs/item-icons/spec.md`, scenario "Eviction keeps a non-item picture's failure wait": applied.
4. `design.md`, carried constraint C6: applied.
5. `design.md`, ADR-0069 scope: applied.

CHANGES_APPLIED: yes

## Rebuttals

None.