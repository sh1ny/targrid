# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| none (test-only, `skip_specs: true`) | none | `test/tool/release/installer_script_test.dart` | the script requests lowest privileges, the per-user folder and the committed AppId | n/a: no spec scenarios; the existing test keeps its checks with pinned IDs |

## 1. Pin the installer AppIds

- [x] 1.1 In `test/tool/release/installer_script_test.dart`, replace `_adrPath`, `_oldAdrPath` and the ADR regex reads with two documented constants (Targrid `364E4006-9FA2-44A3-81FC-D7ADCF833EF2`, Blackgrid `3DBFACF4-DBDB-4BC3-A5CA-2EC50C0BB82E`); assert they differ and that `setup['appid']` is `{{<Targrid ID>}`. Verify: `grep -n "docs/adr\|readAsStringSync" test/tool/release/installer_script_test.dart` shows only the `targrid.iss` reads; temporarily changing the script's `AppId` makes the test fail; `flutter test test/tool/release/installer_script_test.dart` passes; `dart format` leaves the file unchanged.
- [x] 1.2 Run `mise run analyze`, `mise run test` (after the gaming check), `openspec validate appid-test-without-adr --strict` and `mise run release-notes -- --check openspec/changes/appid-test-without-adr/proposal.md`; all exit 0.

## Workflow follow-up

- Pre-ship review via OMP (`--route omp`, model `openai-codex/gpt-6.3-astra`), then specwright-pr ship and watch.
- After CI is green, archive on the PR branch (archive-only commit, `openspec validate` only).
