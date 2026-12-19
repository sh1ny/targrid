# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| The third-party notices credit the place labels | Credit present | `test/maps/place_label_notice_test.dart` | third-party notices credit the place labels | updated |
| The third-party notices credit the place labels | Licence text missing from the pack | `test/maps/place_label_notice_test.dart` | missing tarkov-dev licence in the pack fails naming the path | unchanged |
| Concept candidates are committed with provenance | Four concepts recorded | none | none | n/a: a fact of the design record under `docs/`, which the gate no longer reads (D4); `icon:sheet` and `icon:build` validate the record when run |
| Concept candidates are committed with provenance | Entry missing its attribution | `test/tool/app_icon/provenance_test.dart` | a missing key names the field; bad method, date, schemaVersion and tools name the field | existing |
| Concept candidates are committed with provenance | Unrecorded candidate | `test/tool/app_icon/sheet_test.dart` | existing sheet tests | existing |
| Proposals carry release notes in a fixed format | In-flight proposal checked offline | `test/tool/changelog_test.dart` | --check-in-flight names each invalid in-flight proposal and exits 1 | new |

## 1. Tests read only fixtures and shipped files

- [x] 1.1 `test/maps/place_label_notice_test.dart`: check the notices file for the facts in D1, the copyright line read from the active pack's licence text. Verify: deleting the place-label entry from the notices makes the check fail on the copyright line (temporary edit, reverted); the test passes.
- [x] 1.2 `test/data/quest_corrections_test.dart`: drop the `docs/examples` reads; assert no `local-quest:fixture-` key in the production asset and no bundled `docs/` entry. Verify: the test passes; `grep -n docs/ test/data/quest_corrections_test.dart` finds only the bundling assertion's prefix.
- [x] 1.3 `test/tool/app_icon/committed_icon_test.dart` and `provenance_test.dart`: remove every read of `docs/design/app-icon/candidates` (D4). Verify: both pass; `grep -rn "docs/" test/tool/app_icon` finds nothing.
- [x] 1.4 `packages/targrid_progress/test/task_rules_fixture_test.dart`: drop the `SOURCE.md` assertions (D6). Verify: `cd packages/targrid_progress && dart test test/task_rules_fixture_test.dart` passes.
- [x] 1.5 `tool/changelog.dart --check-in-flight` (D5), with a fixture test in `test/tool/changelog_test.dart` (one valid, one invalid, one missing, one archived proposal: exit 1 naming the two bad ones; all valid: exit 0). Delete the repository-reading test in `proposal_release_notes_test.dart`, keeping its fixture test. Add the command to the `test` task in `mise.toml` and update the Release Notes rule in `openspec/config.yaml`. Verify: `mise run release-notes -- --check-in-flight` exits 0 on this repository and 1 with a broken section in a temporary proposal (reverted).
- [x] 1.6 Run `dart format`, `mise run analyze`, `mise run test` (after the gaming check; the owner started gaming mid-run, so the full suite ran in CI and the touched test files ran locally), `openspec validate tests-without-docs-text --strict` and `mise run release-notes -- --check openspec/changes/tests-without-docs-text/proposal.md`; all exit 0. A final grep of `test/` and `packages/*/test/` finds no read of README, `docs/`, ADRs, proposals or prose `.md`.

## Workflow follow-up

- Pre-ship review via OMP (`--route omp`, model `openai-codex/gpt-6.3-astra`), then specwright-pr ship and watch.
- After CI is green, archive on the PR branch.
