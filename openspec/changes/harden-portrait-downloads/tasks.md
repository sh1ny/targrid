# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| item-icons → Pictures over the decode budget are failures | A real-sized picture is stored | test/data/item_icon_client_test.dart | decode budget: real-sized PNG, WebP and JPEG bodies are fetched | green |
| item-icons → Pictures over the decode budget are failures | A picture at the limit is stored | test/data/item_icon_client_test.dart | decode budget: a picture at each limit is fetched | green |
| item-icons → Pictures over the decode budget are failures | A small file claiming huge dimensions is a failure | test/data/item_icon_client_test.dart | decode budget: a small body claiming 30000 x 30000 is overBudget in every format | green |
| item-icons → Pictures over the decode budget are failures | A small file claiming huge dimensions is a failure | test/application/item_icon_cache_test.dart | an overBudget download keeps initials and waits 24 hours | green (end to end through the real client; its red side is the group 1 client tests) |
| item-icons → Pictures over the decode budget are failures | An animation with too many frames is a failure | test/data/item_icon_client_test.dart | decode budget: too many frames or frame pixels is overBudget | green |
| item-icons → Pictures over the decode budget are failures | Contradictory or unreadable headers are failures | test/data/item_icon_client_test.dart | decode budget: contradictory or unreadable headers are notImage | green |
| item-icons → Pictures over the decode budget are failures | A rejected replacement keeps the good file | test/application/item_icon_cache_test.dart | an overBudget replacement keeps the cached file and waits across restart | green (end to end through the real client; its red side is the group 1 client tests) |
| item-icons → A stored picture over the decode budget is never shown | A stored file within budget is shown without a request | test/application/item_icon_cache_test.dart | a stored file within budget is shown without a request | green (guard: passed before the fix) |
| item-icons → A stored picture over the decode budget is never shown | A stored file over budget is replaced by a download | test/application/item_icon_cache_test.dart | a stored file over budget is not shown and downloads again | green |
| item-icons → A stored picture over the decode budget is never shown | A stored file over budget during a wait sends nothing | test/application/item_icon_cache_test.dart | a stored file over budget during a wait sends nothing | green |
| item-icons → A stored picture over the decode budget is never shown | The command palette never shows or downloads a refused file | test/application/item_icon_cache_test.dart | peek refuses a stored file over budget or over 256 KiB and sends nothing | green |
| item-icons → A stored picture over the decode budget is never shown | A refused file restored after a failed eviction is not shown | test/application/item_icon_cache_test.dart | a refused file restored by an eviction rollback is not shown | green |
| item-icons → A 304 is accepted only for a conditional request | A 304 to a revalidation keeps the file | test/application/item_icon_cache_test.dart | a 30-day-old icon revalidates with If-None-Match and a 304 keeps the file | green |
| item-icons → A 304 is accepted only for a conditional request | A 304 to a first download is a failure | test/data/item_icon_client_test.dart | a 304 to a GET without If-None-Match is a status failure | green |
| item-icons → A 304 is accepted only for a conditional request | A 304 to a first download is a failure | test/application/item_icon_cache_test.dart | a 304 to an unconditional first download is a failure with one GET | green |
| item-icons → A 304 is accepted only for a conditional request | A 304 to a revalidation without an ETag keeps the file and waits | test/application/item_icon_cache_test.dart | a 304 to an ETag-less revalidation keeps the file and waits | green |
| item-icons → A 304 is accepted only for a conditional request | A 304 after the file vanished is followed by one plain GET | test/application/item_icon_cache_test.dart | a 304 after the file vanished allows one plain GET, then waits | green |
| item-icons → A 304 is accepted only for a conditional request | A shared pause holds the plain GET after a vanished file | test/application/item_icon_cache_test.dart | a shared pause holds the plain GET after a vanished-file 304 | green (guard: passed before the fix) |

## 1. Header reader and decode budget in the client

Skills: dart-use-pattern-matching, dart-write-documentation, dart-add-unit-test, dart-run-static-analysis (AGENTS.md "Dart and Flutter code").

- [x] 1.1 Verify A2: confirm the sizes recorded in design.md A2 (128 × 128, 314 × 177, 64 × 64, single frame) are inside every D2 limit; the client tests in 1.2 use those sizes as their real-sized fixtures.
- [x] 1.2 Write the failing client tests for the decode-budget rows of the test map, with small synthetic PNG, WebP (VP8, VP8L, VP8X still and animated) and JPEG bodies, and update the existing `_webp`, `_png` and `_jpeg` fixtures to carry real size headers. Run `flutter test test/data/item_icon_client_test.dart` through mise and record that the new over-budget and contradictory-header tests fail because the bodies are returned as `IconFetched`.
- [x] 1.3 Add the header reader, the D2 limits and `IconFailureKind.overBudget` to `lib/data/picture_client.dart`, and call it in `_read` after the completeness check. Write C2 as the reader's doc comment. Verify the 1.2 tests pass and flip their rows green.

## 2. 304 only for a conditional request

- [x] 2.1 Write the failing client test "a 304 to a GET without If-None-Match is a status failure" and the failing cache tests for the 304 rows of the test map (first download, ETag-less revalidation, vanished file, shared pause). Record that the client test gets `IconNotModified` and the first-download cache test sees a second GET.
- [x] 2.2 Make the client return `IconFailed(IconFailureKind.status)` for a 304 when no etag was sent, and make `PictureCache._onResult` treat `IconNotModified` for an op with a null etag as a failure. Write C3 at `PictureCache._onResult` and C5 at `PictureCache._validated` as doc comments. Verify the 2.1 tests pass, re-run "a 30-day-old icon revalidates with If-None-Match and a 304 keeps the file", and flip the rows green.

## 3. Admission of stored files

- [x] 3.1 Give the cache test helper `webp()` a real VP8L size header so seeded files pass admission, and confirm the existing cache tests still pass. Write the failing cache tests for the stored-file rows of the test map and for "an overBudget download keeps initials and waits 24 hours" and "an overBudget replacement keeps the cached file and waits across restart". Record which fail because an over-budget stored file is shown.
- [x] 3.2 Admit stored files in `PictureCache._viewFor` with a bounded read (length checked against the kind's `maxBytes` before reading), keep the result per file name, drop it when the cache deletes the file, and reset the row in `_checkFile` when admission refuses the file. Write C6 at `PictureCache._viewFor` as a doc comment. Verify the 3.1 tests pass and flip their rows green.

## 4. Docs, carried constraints and full checks

- [ ] 4.1 Carry C1 and C4: confirm both are in `specs/item-icons/spec.md` (Requirements "Pictures over the decode budget are failures" and "A 304 is accepted only for a conditional request"), and add the decode budget to the picture cache row of the resource bounds table in `openspec/architecture.md`. Verify by reading both files.
- [ ] 4.2 Run `dart format` on the changed Dart files, then `mise run analyze` and `mise run test` after the gaming check; both pass.

## Workflow follow-up

- Pre-ship review (OMP, `openai-codex/gpt-6.3-astra`), at most two rounds.
- `specwright-pr` ship and watch; archive on the PR branch before reporting ready. Never merge.
