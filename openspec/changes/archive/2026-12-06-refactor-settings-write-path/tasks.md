# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| Settings rows | Toggle by row | `test/ui/settings_page_test.dart` | `settings-page: Toggle by row` | green |
| Settings rows | Wide window | `test/ui/settings_page_test.dart` | `settings-page: Wide window` | green |
| Settings rows | Setting disabled while saving | `test/ui/settings_page_test.dart` | `settings-page: Setting disabled while saving` | green |
| Settings rows | Second switch while saving | `test/ui/settings_page_test.dart` | `settings-page: Second switch while saving` | green |
| Changes save as they are made | Switch saves at once | `test/ui/settings_page_test.dart` | `settings-page: Switch saves at once` | green |
| Changes save as they are made | Second mode change during a save | `test/application/app_services_test.dart` | `second mode change during a save is applied` | green |
| Changes save as they are made | Second tap on the same switch | `test/ui/settings_page_test.dart` | `settings-page: Second tap on the same switch` | green |
| Changes save as they are made | Reverse the pending game mode | `test/ui/settings_page_test.dart` | `settings-page: Reverse the pending game mode` | green |
| Changes save as they are made | Retype the saved folder during a save | `test/ui/settings_page_test.dart` | `settings-page: Retype the saved folder during a save` | green |
| Changes save as they are made | A failed first save does not discard the next edit | `test/application/app_services_test.dart` | `failed first settings save does not discard the next edit` | green |
| Changes save as they are made | Another queued save does not clear a failure | `test/ui/settings_page_test.dart` | `settings-page: Another queued save does not clear a failure` | green |
| Changes save as they are made | Settings could not be read | `test/ui/settings_page_test.dart` | `settings-page: Settings could not be read` | green |
| Every setting stays reachable | All controls present | `test/ui/settings_page_test.dart` | `settings-page: All controls present` | green |
| Every setting stays reachable | Disabled rule kept | `test/ui/settings_page_test.dart` | `settings-page: Disabled rule kept` | green |

## 1. Record Settings ownership

- [x] 1.1 Write ADR 0064 and update the architecture index and ownership notes for C2, C3 and C5. Check that the ADR preserves the existing database and feature contracts and records the Settings-only amendments to 0002 and 0031.

## 2. Queue edits and split the sections

- [x] 2.1 Update the mode refusal regression and write held-save tests for the changed scenarios before changing the writer or the page. Observe the queue and pending-choice regressions fail on the old behavior. Keep C1 and C8 in the Settings spec.
- [x] 2.2 Route preference edits, cooldowns, pin writes and import through one scheduler. Remove whole-snapshot callers, retain the mode and scanner publication rules, and close admission before disposing Settings and its database. Put C4 in `recordScavCooldownStart`'s doc comment. Run the application mode, cooldown, Scanner and import tests, including competing edits and failed writes.
- [x] 2.3 Give each Settings section its own inputs and preserve its order, links, focus, and existing feature operations. Show pending edits in the edited controls and keep failed-edit messages visible. Record C6 and C7 in `SettingsFlushController.flush` and `CommitField`. Run the mapped widget tests, commit-field, raid timer and Settings navigation tests. Mark the changed scenarios green only after they pass.

## Workflow follow-up

- Run Claude pre-ship review before opening the PR.
- Wait for CI and answer review feedback. Archive on the PR branch and verify the archive head without merging it.
