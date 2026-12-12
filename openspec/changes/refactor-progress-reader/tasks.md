# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Named source migration preserves existing progress | Upgrade and reopen an existing ledger | `test/data/progress_rank_migration_test.dart` | v12 upgrade preserves history, winners, references and the next sequence | green |
| Named source migration preserves existing progress | Unknown or inconsistent stored rank | `test/data/progress_rank_migration_test.dart` | v12 damaged ranks stay unavailable without blocking a healthy cycle | green |
| Named source migration preserves existing progress | Old rank decodes to a known source | `test/data/progress_rank_migration_test.dart` | v12 accepted text and real ranks keep their winners | green |
| Named source migration preserves existing progress | Interrupted migration | `test/data/progress_rank_migration_test.dart` | interruption before version commit keeps schema 12 and every event | green |
| Database upgrade preserves existing application behavior | Upgrade and reopen | `test/data/migration_test.dart` | schema 7 upgrades to the current schema with empty progress storage | green |
| Database upgrade preserves existing application behavior | Upgrade with recorded progress | `test/data/migration_test.dart` | schema 8 upgrades preserving progress ledger and user records | green |
| Database upgrade preserves existing application behavior | Newer database | `test/data/migration_test.dart` | newer schema refuses without downgrade reset deletion or byte mutation | green |

## 1. Record read and storage ownership

- [x] 1.1 Record the ADR and update the related architecture sections and index. Carry C2 by preserving ADR-0057's raw-advice and joined-quest rule in the new ADR. Verify the index notes the limited supersession of ADR-0046 D1 and leaves ADR-0041's winner order intact.

## 2. Share the progress reader

- [x] 2.1 Write failing reader and controller tests. Hold reads with completers and check mode round trips, wipe changes, repeated revisions, catalog publication during a read, unavailable and empty progress, and disposal. Check one read at a time, raw advice versus joined quest winners, and a Manual-only refresh failure that does not change advice. Prove attach, detach, log refresh, failed refresh, and absolute-edit holds and failure clearing at the controller interface.
- [x] 2.2 Implement `ProgressReader`, with doc comments for C1 and C4. Wire one reader through `AppServices`. Make `ProgressAuthority` a view and keep Manual validation, write scope, pending and feedback rules. Use the same mode-matched catalog bundle in Quests. Run the new tests and existing authority, Manual, quest handoff, AppServices, Scanner decision, Alerts, timers, Map checklist and Settings progress tests affected by the cutover. Use bundled fonts for existing Quests layout checks. No app or game session is required.

## 3. Migrate stored source names

- [x] 3.1 Verify A1 with a fixture from generated schema 12 in a temporary directory, including a connection with foreign keys on and an injected failure after the copy but before the version commit. Write and run the four failing migration tests in the test map. Compare the old and new histories, winner IDs, revisions, wipe and receipt links, and next sequence. Include both real source names, equal-time precedence, device and event ID ties, clear, multiple modes and cycles, unknown and mismatched ranks, accepted legacy text and real values, non-finite REAL and malformed UTF-8. Never open the player profile database.
- [x] 3.2 Implement D3 and preserve C3 in the store and delta spec. Generate the current Drift model and v13 fixture. Use a valid mismatching name in the ledger corruption test. Run the migration and ledger tests, including earlier schemas, newer-schema refusal, reopen, append and scoped Undo. Mark the verified migration rows green.

## 4. Move quest interfaces below the UI

- [x] 4.1 Add failing cases for typed duplicate-ID, unresolved-prerequisite and cycle errors. Assert that the affected IDs and the `FormatException` interface remain available. Existing tree and Progress tests must still show the same recovery text and usable goal and loyalty data.
- [x] 4.2 Move `QuestViewInput` and its data-only helpers, and handle typed graph failures in Quests. Update all callers and tests. Run the focused graph, quest tree and Progress tests, including layout at the specified widths with bundled fonts.

## Workflow follow-up

- Run Claude pre-ship review after the task commits. Before heavy local checks or a map-cache fetch, run the gaming check. If it reports the owner is playing, use the same Windows CI checks at the PR head instead.
- Ship the PR and address review feedback. Archive on the same PR branch and verify the archive head before reporting ready. The owner merges.
