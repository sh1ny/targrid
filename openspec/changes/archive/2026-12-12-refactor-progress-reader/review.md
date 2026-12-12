# Review

## Metadata

- **Round:** 2 (recheck of required edits)
- **Prior round:** Round 1 was APPROVE_WITH_CHANGES with four edits, all applied. Round 2 was APPROVE_WITH_CHANGES with one Moderate finding and three edits to D3, rechecked here.
- **Reviewer:** cross-model CLI (Claude CLI)
- **Reviewed:**
  - **Change artifacts:** `design.md`, `specs/local-progress/spec.md`, round 2 `review.md`
  - **Source read in full:** `lib/data/database_progress.dart`
  - **Source read in part:** `lib/data/database.dart` (event tables and migration), `lib/domain/local_progress.dart` (comparator), `test/data/local_progress_store_test.dart` (corruption test), `pubspec.lock` (Drift and sqlite3 entries)

**Limits:** This read-only recheck covers only the changed D3 details. The rest of the round 2 review stands. No tests were run. `pubspec.lock` pins Drift 2.35.4, but its source is outside the readable workspace. The `DriftSqlType.int` mapping is therefore taken from the author's quotation, not read independently. A1 still covers the table rebuild.

## Findings

### Critical (blocking)

None.

### Moderate

None open. The round 2 finding, that one undecodable text rank could stop the database from opening, is resolved:

| Round 2 edit | Result |
|---|---|
| 1. Byte-safe rank read | Applied with one justified correction. Text ranks are fetched as bytes and decoded as strict UTF-8 before parsing, so a bad value cannot fail the page query. Invalid UTF-8, failed conversions, BLOBs and other ordinals are unrecognized. SQL failures still abort. |
| 2. Damage marker | Applied. It has an invalid prefix, the old SQLite type and the value, with hex for text and BLOB to keep every byte, including NULs. |
| 3. Damage fixtures | Applied. Malformed UTF-8 joins the unknown and mismatched ranks. The upgrade must complete, and a healthy cycle must keep its winners. |

**REAL ranks:** The correction is right, and the round 2 wording was wrong.
- With the quoted mapping, v12 reads `1.5` as `1`. That passes the check at `database_progress.dart:306` when the payload source is log.
- Marking every REAL as unrecognized would make a readable cycle unavailable. That would break the scenario "Old rank decodes to a known source".
- REAL values have no text to decode, so reading them through `read<int>` does not reopen the original failure.

**Text conversion:** `int.tryParse` accepts the same strings as the `int.parse` call in the quoted mapping. Replacing the `read<int>` call for text therefore keeps v12's accepted values without throwing.

### Suggestions

1. **Cover a REAL that cannot convert.** SQLite can store infinity, and Dart's `double.toInt` throws `UnsupportedError` for it, not `FormatException`. D3 already classes this as an unsuccessful conversion, so the rule needs no edit. During apply, catch that error around the value conversion only, and add an infinite REAL to the damaged fixtures.

2. **Keep REAL evidence exact.** Plain text conversion in SQLite can round a REAL. Use a format that round-trips when writing the damage marker.

**Round 2 suggestions:** both are applied.
- D3 now says manual ranks below log, so log wins an equal-time tie. This matches `local_progress.dart:498-505`.
- The existing mismatch test will use `log`, so it still covers a valid name that disagrees with the payload. The migration fixtures cover the unknown rank.

**Checked with no finding:**
- **Lookup:** it holds only values that convert to `0` or `1`, is keyed by sequence, and is dropped in the transaction. Every other non-integer rank falls through to the damage marker.
- **No repair:** the payload is never used to choose a rank, so a mismatch remains a mismatch.
- **Spec:** the unknown, inconsistent and unusual rank scenarios agree with the revised D3 and need no edit.

## Verdict

The required edits are in place and meet their intent. The REAL handling departs from the exact round 2 wording, but it is needed to preserve cycles that v12 can read. No blocking issue remains, and both suggestions can be handled during apply.

VERDICT: APPROVE_WITH_CHANGES

## Required Changes

All three are applied in `design.md`, D3 Choice, and rechecked. None are outstanding.

1. Select non-integer ranks by SQLite type in bounded pages. Fetch text as bytes and decode it as strict UTF-8 before integer conversion. Treat invalid UTF-8, failed conversions and BLOBs as unrecognized. As corrected, convert REAL ranks with schema 12's `QueryRow.read<int>`.
2. Encode each unrecognized rank with an invalid prefix, its old SQLite type and its value, using hex for text and BLOB.
3. Test accepted text and REAL ranks, an unknown rank, malformed UTF-8 and a rank/payload mismatch. In the damaged cases, prove that the upgrade completes and a healthy cycle keeps its winners.

CHANGES_APPLIED: yes

## Rebuttals

- **Moderate 1, undecodable text rank:** fixed in `design.md`, D3 Choice.
- **Required edit 1, the clause making REAL ranks unrecognized:** rebutted. The author quoted Drift 2.35.4's `double() => sqlValue.toInt()` mapping, which makes some REAL ranks readable in v12. **Accepted by reviewer**, based on that quotation and the v12 check at `lib/data/database_progress.dart:306`. The clause is withdrawn.
- **Suggestions 1 and 2, tie rule and mismatch test:** fixed in `design.md`, D3 Choice.