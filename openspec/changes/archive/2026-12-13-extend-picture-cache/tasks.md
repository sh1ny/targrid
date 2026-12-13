# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Only accepted catalog pictures can start a request | The asset host is allowed for each picture kind | `test/application/item_icon_cache_test.dart` | each picture kind sends only its catalog asset request | green |
| Only accepted catalog pictures can start a request | Unapproved links send no request for any picture kind | `test/application/item_icon_cache_test.dart` | each picture kind rejects unapproved links without a request | green |
| Only accepted catalog pictures can start a request | A picture redirect is not followed | `test/data/item_icon_client_test.dart` | a 302 is IconFailed and not followed | green |
| Portraits and quest pictures are fetched only while shown | Two shown copies share one download | `test/application/item_icon_cache_test.dart` | portrait and quest holds share only their own request | green |
| Portraits and quest pictures are fetched only while shown | Refresh and hidden pictures send nothing | `test/application/app_services_item_icons_test.dart` | refreshing catalogs with picture links downloads no pictures | green |
| Portraits and quest pictures are fetched only while shown | Releasing the last hold cancels a download | `test/application/item_icon_cache_test.dart` | only the last portrait or quest release cancels its request | green |
| Portraits and quest pictures are fetched only while shown | Identical IDs and changed links do not mix pictures | `test/application/item_icon_cache_test.dart` | equal IDs in different kinds and late old links never share files | green |
| All pictures use the same download limits | Each kind can use the full size allowance | `test/application/item_icon_cache_test.dart` | exact-size bodies are admitted for all picture kinds | green |
| All pictures use the same download limits | Each kind rejects large or incomplete responses | `test/application/item_icon_cache_test.dart` | each kind rejects oversized, incomplete and stalled bodies | green |
| All pictures use the same download limits | Pictures share the request limit | `test/application/item_icon_cache_test.dart` | mixed pictures share a FIFO of four slots | green |
| Pictures share a connection backoff | New and queued requests respect one pause | `test/application/item_icon_cache_test.dart` | each kind can pause every kind including already queued pictures | green |
| Pictures share a connection backoff | The pause ending does not retry a skipped GET | `test/application/item_icon_cache_test.dart` | releasing a hold does not retry a skipped picture | green |
| Pictures share a connection backoff | A cached file stays usable during the pause | `test/application/item_icon_cache_test.dart` | cached files survive a skipped revalidation | green |
| Pictures share a connection backoff | Cancellation, response failures and storage errors do not pause unrelated pictures | `test/application/item_icon_cache_test.dart` | only pre-header failures pause unrelated pictures | green |
| Pictures share a connection backoff | A restart clears only the shared pause | `test/application/item_icon_cache_test.dart` | restart clears the shared pause but keeps a failed link's wait | green |
| Portraits and quest pictures retain cached data under the item icon rules | An unchanged picture reuses its file | `test/application/item_icon_cache_test.dart` | a 304 renews each non-item kind without replacing the file | green |
| Portraits and quest pictures retain cached data under the item icon rules | A cached portrait or quest picture survives restart | `test/application/item_icon_cache_test.dart` | cached portraits and quest pictures keep their paths on reopen | green |
| Portraits and quest pictures retain cached data under the item icon rules | A bad response leaves a good file usable | `test/application/item_icon_cache_test.dart` | failed revalidation leaves each non-item file usable after reopen | green |
| The cache upgrade preserves installed item icons | A profile reuses its existing cached icon | `test/application/item_icon_cache_test.dart` | a v13 icon is ready at its original path after upgrade | green |
| The cache upgrade preserves installed item icons | Migration retains revalidation and failure state | `test/application/item_icon_cache_test.dart` | a v13 cache keeps validators and failed-link waits | green |
| The cache upgrade preserves installed item icons | An interrupted upgrade leaves the old cache intact | `test/data/migration_test.dart` | an interrupted picture migration rolls back and can be reopened | green |
| A failed icon request is not retried for 24 hours | Showing a failed item again sends nothing | `test/application/item_icon_cache_test.dart` | a 404 item shown 50 times in 23 hours sends one request | green |
| A failed icon request is not retried for 24 hours | The wait survives a restart | `test/application/item_icon_cache_test.dart` | a reopened cache keeps the failure wait | green |
| A failed icon request is not retried for 24 hours | After 24 hours one new attempt is made | `test/application/item_icon_cache_test.dart` | after 24 hours a failed item gets exactly one new request | green |
| A failed icon request is not retried for 24 hours | A new icon link clears the wait | `test/application/item_icon_cache_test.dart` | a new icon link inside the wait sends one request to the new link | green |
| A failed icon request is not retried for 24 hours | A failure for one item does not block another | `test/application/item_icon_cache_test.dart` | one item's failure wait does not block another | green |
| The icon cache stays within 64 MB | Below the budget nothing is evicted | `test/application/item_icon_cache_test.dart` | storing mixed kinds under the injected budget evicts nothing | green |
| The icon cache stays within 64 MB | Above the budget the least recently shown icons go first | `test/application/item_icon_cache_test.dart` | over budget evicts least recently shown and keeps the new icon | green |
| The icon cache stays within 64 MB | An item icon evicts non-item pictures first | `test/application/item_icon_cache_test.dart` | incoming icons reclaim held non-item space before item files | green |
| The icon cache stays within 64 MB | A non-item picture can reclaim unheld non-item space | `test/application/item_icon_cache_test.dart` | non-item writes replace only the oldest unheld non-item files | green |
| The icon cache stays within 64 MB | A non-item picture that cannot fit does not redownload | `test/application/item_icon_cache_test.dart` | rejected new pictures do not redownload or delete good files | green |
| The icon cache stays within 64 MB | A picture shown during another picture's write is not lost | `test/application/item_icon_cache_test.dart` | acquisition during storage never shows an about-to-be-evicted file | green |
| The icon cache stays within 64 MB | Eviction keeps a non-item picture's failure wait | `test/application/item_icon_cache_test.dart` | an evicted non-item failure survives eviction and reopen | green |
| The icon cache stays within 64 MB | A larger replacement that cannot fit leaves the old file | `test/application/item_icon_cache_test.dart` | rejected replacements keep their old file and wait | green |
| The catalog retains trader and quest picture links | An existing refresh supplies pictures | `test/application/app_services_item_icons_test.dart` | refreshing catalogs with picture links downloads no pictures | green |
| The catalog retains trader and quest picture links | Missing and invalid links do not reject the catalog | `test/data/catalog_normalizer_test.dart` | missing or invalid trader and task pictures do not reject a catalog | green |
| Stored and corrected catalogs retain only accepted picture links | A valid picture survives offline load and a correction | `test/data/quest_corrections_test.dart` | restored catalog pictures survive an official quest correction | green |
| Stored and corrected catalogs retain only accepted picture links | An older or tampered snapshot still loads | `test/data/catalog_normalizer_test.dart` | old and tampered picture fields leave stored catalog facts usable | green |
| Stored and corrected catalogs retain only accepted picture links | A provisional quest cannot supply its own picture | `test/data/quest_corrections_test.dart` | only upstream official quests can contribute picture links | green |

## 1. Amend the picture architecture decision

- [x] 1.1 Write ADR-0069 and update the architecture index and affected cache descriptions. Record C1, C2, C4, C5 and C6. Leave ADR-0022 intact. Preserve C3 in the reviewed delta.

## 2. Retain the optional links

- [x] 2.1 Write the normalization, restore, correction and fake-refresh tests first. Prove the tests fail for missing or unvalidated picture links. Cover a task copied for a shared objective and a correction without an upstream match.
- [x] 2.2 Use the same pure Dart URL check for all three kinds and keep optional fields on the existing trader and task models. Preserve item URL, snapshot format and refresh request behavior. Run the tests from 2.1 and the existing item link cases.

## 3. Distinguish picture connection failures

- [x] 3.1 Write fake-HTTP tests for transport error and timeout before and after headers. Drive deadlines with a fake clock. Prove the existing client cannot distinguish the two stages.
- [x] 3.2 Classify pre-header connection failures without changing redirects, validators, user agent, cancellation or limits. Check declared length, streamed length and exact-boundary acceptance. Run the client test file.

## 4. Extend the picture cache and preserve old files

- [x] 4.1 Write the cache and migration regressions first. Seed version-13 rows and files in temporary storage. Interrupt migration inside its transaction; prove version, rows and files survive and can be reopened. Exercise mixed kinds with fake HTTP and clocks, including virtual deadlines for stalled bodies. Adapt `client failures start the wait` so each attempted failure is independent of the shared pause; retain every existing outcome check.
- [x] 4.2 Add the typed cache identity, schema migration and generated schema snapshot. Keep the existing directory and legacy filenames; restore each new kind's files with its own filename check. Move the current item consumers and test support to the single cache without adding a picture display.
- [x] 4.3 Implement shared request admission, cooldown and disk budgeting. Test a new hold during storage, a failed request for a selected victim while the budget transaction is pending, and the absence of an automatic retry. Keep the existing item revalidation, eviction and UI fallback cases. Run the focused cache, database migration, app wiring and existing item widget/caller tests.
- [x] 4.4 Run pinned formatting, strict OpenSpec validation and the release-note check. Run the gaming check before full local analyze or tests. If the owner is playing, use the matching CI checks instead. No live app, artwork download, or profile access is needed for this change.
