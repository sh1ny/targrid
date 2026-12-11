# Review

## Metadata

- **Round:** 2
- **Prior round:** Round 1 returned APPROVE_WITH_CHANGES with six required changes. M1 covered the shutdown order and scenarios for an interrupted check and an early close. M2 covered consent preservation across instances. M3 covered row ownership as carried constraint C6. It also made four suggestions, S1–S4.
- **Reviewer:** cross-model CLI (claude, Opus 5.5, fresh context, read-only)
- **Reviewed:**
  - **Artifacts:** `review.md` (round 1), `design.md`, `specs/release-awareness/spec.md`, `specs/settings-page/spec.md`, `openspec/schemas/specwright/templates/review.md`.
  - **Source checked against the applied text:** `lib/application/settings_controller.dart:153-284`, `lib/data/database.dart:625-655,798-832`, `lib/domain/import_preview.dart:16-49`, and a search of every `preferences` writer under `lib/`.
  - **Skills:** The applied text did not need any of the round-1 Dart/Flutter skills.

<!-- This verdict covers only the contents reviewed. Editing proposal, specs or design afterward (other than applying Required Changes, or an edit confined to the proposal's `## Release Notes` section) voids it. -->

## Findings

### Critical (blocking)

None.

### Moderate

None. All six required changes are applied, and applying them introduced no blocking problem.

- **RC1 (M1, shutdown order):** Done at `design.md:32`.
  - `AppServices.dispose()` closes the release controller before `settings.dispose()` and `database.close()`.
  - Closing detaches the Settings listener, cancels the timer, aborts the request and refuses new admissions. It waits for any reservation, result or read-marker write that has already started.
  - No result write starts for a response that completes during or after close. This matches the intent of "discarded unsaved". It also stays consistent with the line "app shutdown drains that write" (`design.md:175`) and with the Read marker row of the failure table (`design.md:158`).
- **RC2 (M1, closing during a check):** Done at `specs/release-awareness/spec.md:33-35`.
  - The scenario now separates two cases. A committed reservation is kept. A write that is still running is allowed to finish before the database closes.
  - No request starts once close begins. So a reservation that commits while close is running still cannot lead to a request.
  - This is a stronger statement than the round-1 wording "no database write runs after the database closes".
- **RC3 (M1, early close or failed save):** Done at `specs/release-awareness/spec.md:93-95`. The dot stays after a restart until a later display saves the read version. This matches D3 (`design.md:50`).
- **RC4 (M2, consent preservation):** Done at `design.md:30`.
  - The design now names a dedicated consent edit as the only path that can change consent.
  - Every other row-1 save keeps the consent value read from row 1 in the same transaction, and `SettingsController` publishes the value actually written.
  - The code supports this. `saveSettings` already runs inside a `transaction` (`lib/data/database.dart:648-655`). Settings import already merges into the stored row through `readSettings` and `applyTo`, keeping every field it doesn't import (`lib/data/database.dart:817-824`, `lib/domain/import_preview.dart:42-48`). So import cannot turn consent back on either.
- **RC5 (M2, second instance):** Done word for word at `specs/settings-page/spec.md:20-22`.
- **RC6 (M3, C6):** Done at `design.md:87`, with one deliberate rewording.
  - The round-1 text said the adapter "reads and writes only `preferences.id = 2`". That contradicted D1, which rechecks stored consent in row 1 at admission and at result save.
  - The applied text fixes this. It keeps ownership of writes ("writes only `preferences.id = 2`") separate from the consent read the adapter needs ("may read row 1 to check consent").
  - It also brings in S1's field-only rule ("State changes update only their own field").
  - It keeps the consent-preservation rule and the ADR 0067 destination. One clause was dropped; see the note under Suggestions.

The four round-1 suggestions are also applied, with no regressions:
- **S1:** Each row-2 update changes only its own field, within one statement or transaction (`design.md:33`, C6).
- **S2:**
  - Only three integers cross the channel. The runner accepts exactly three nonnegative integers and builds the fixed URL itself.
  - A Dart channel test proves the outgoing values, and the Windows build compiles the native guard (`design.md:59`).
  - A hostile-target scenario covers an embedded path or query and an unrelated or asset URL (`specs/release-awareness/spec.md:73-75`).
- **S3:** A stored attempt more than 24 hours ahead is atomically rebased to now, and no request is sent for the full 24 hours (`design.md:31`). The scenario is at `specs/release-awareness/spec.md:37-39`. Rebasing never refunds a slot, and the rebase write follows the field-only rule.
- **S4:** Context records that an unauthenticated GET with the exact D2 headers returned stable `v0.12.0` on 2026-12-10 (`design.md:23`).

### Suggestions

- **S5 (non-blocking, about the RC6 wording):** The applied C6 dropped round 1's "No code path deletes or replaces the other row."
  - Today the only `preferences` writers are `saveSettings` and `commitImport` (`lib/data/database.dart:648-655,817-824`), and legacy import only reads ID 1 (`lib/data/legacy_import.dart:45`). So nothing can erase row 2 now.
  - M3 was about a *future* reset or "all preferences" path. When ADR 0067 records C6, consider adding back: "No other code path deletes or rewrites either row." This changes no decision.

## Verdict

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

Round 1's six required changes, rechecked in round 2. All are applied.

1. **`design.md` D1, shutdown order (M1).** Applied at `design.md:32`.
2. **`specs/release-awareness/spec.md`, "The app closes during a check" (M1).** Applied at `:33-35`. It separates committed reservations from writes still in progress.
3. **`specs/release-awareness/spec.md`, "Notes close early or the read version cannot be saved" (M1).** Applied at `:93-95`.
4. **`design.md` D1, consent preservation (M2).** Applied at `design.md:30`. It names the dedicated consent edit and the in-transaction read of stored consent.
5. **`specs/settings-page/spec.md`, "Another instance saves an unrelated setting" (M2).** Applied word for word at `:20-22`.
6. **`design.md` `## Carried constraints`, C6 (M3).** Applied at `design.md:87`. It is reworded to separate row ownership from the release store's consent read, and adds the field-only write rule.

Tasks are created after this gate.

CHANGES_APPLIED: yes

## Rebuttals

None.