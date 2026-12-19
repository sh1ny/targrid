# Proposal

## Why

Seven tests still read prose or files kept under `docs/`, found while fixing #281 in #283. Rewording or moving those files fails the PR gate (`mise run test`) while the app and its tooling stay the same. The owner rule for test inputs says a test reads only self-contained fixtures and files the project ships and executes, never README, `docs/`, ADRs, proposals or other `.md` written for people.

- `test/maps/place_label_notice_test.dart` finds the one line of `THIRD_PARTY_NOTICES.md` that contains `Place labels` and matches phrases on it, such as `no ownership`.
- `test/ui/font_notice_test.dart` reads `THIRD_PARTY_NOTICES.md` for each font file's name, its SHA-256 and the OFL text.
- `test/data/quest_corrections_test.dart` decodes `docs/examples/quest-corrections.example.json` and takes its keys.
- `test/tool/app_icon/committed_icon_test.dart` and `test/tool/app_icon/provenance_test.dart` read `docs/design/app-icon/candidates/provenance.json` and the candidate files it lists.
- `test/tool/release/proposal_release_notes_test.dart` reads every in-flight `openspec/changes/*/proposal.md`.
- `packages/targrid_progress/test/task_rules_fixture_test.dart` matches sentences and a heading in the fixture folder's `SOURCE.md`, a provenance note written for people.

This is a CI fix, not a roadmap item: it advances no exit criterion of M15 (scanning from screenshots), the current milestone. The branch `bugfix/tests-without-docs-text` existed before the gate ran with no commits of its own at origin/main 1b4427c, so the change resumes on it.

## What Changes

- **Place label notice:** check `THIRD_PARTY_NOTICES.md`, which the release ships, for facts only, inside the entry that names the pack licence path: the repository `the-hideout/tarkov-dev`, the file `src/data/maps.json`, `MIT`, the copyright line read from the pack's own licence text, and `evidence/sources.json`. Drop the one-line `Place labels` match and the `no ownership` phrase.
- **Font notice:** unchanged. It already checks facts only: each font file's name with its SHA-256 on one line, and the full OFL text.
- **Quest corrections:** the production asset decodes, holds no `local-quest:fixture-` key, and is the bundled asset; nothing under `docs/` is bundled. Stop decoding the documentation example.
- **App icon:** the committed-icon checks read only the source record, the sources, the `.ico` and the `.vec` (none under `docs/`). The cross-check against the candidates record and the source-equals-candidate byte check move to `tool/app_icon/check_pick.dart`, which `mise run test` runs after the suites. Drop the concept-entry attribution check and the "real record has 10 entries" test. `icon:build` and `icon:sheet` keep validating the candidates record whenever they run.
- **In-flight release notes:** add `--check-in-flight` to `tool/changelog.dart` (`mise run release-notes -- --check-in-flight`), which runs the existing `checkInFlightProposals` over `openspec/changes`. `mise run test` runs it after the test suites, so the offline gate still fails on a bad in-flight section. The repository-reading test goes; the fixture test of the checker stays, and a fixture test covers the new option.
- **Task-rules excerpt:** keep the size and edition-coverage checks; drop the `SOURCE.md` assertions.
- `openspec/config.yaml`: the Release Notes rule names the new check, and the context states the test-input rule.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `prepared-map-packs`: the place-label notice scenario checks named facts in the notices file, not an entry line.
- `app-icon`: a scenario for the candidates-record validation the tooling runs; the committed entries stay specified but the gate no longer reads them.
- `release-versioning`: an invalid in-flight section fails `mise run test` through the release-notes tool, not a test reading proposals.

## Impact

Tests under `test/` and `packages/targrid_progress/test/`, `tool/changelog.dart`, `mise.toml` (`test` task), `openspec/config.yaml` and three specs. No app code, shipped file, pack, CI workflow or installer change. Attribution facts in the notices are still checked; the wording around them, the documentation example and the design-record entries are no longer pinned by the PR gate.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Scope

- **Choice:** Every test that reads README, `docs/`, ADRs, proposals or a prose `.md`, including `SOURCE.md` in the progress package's fixtures, which the coordinator's list did not name.
- **Rejected:** Only the six named tests; `SOURCE.md` pins sentences in a note for people as much as the others do.
- **Reversal cost:** low
- **Important:** no; test-only.
- **Chosen by:** agent

## Release Notes

Rewording the project's documents no longer breaks the test suite.

### Fixed

- Several tests read documentation, design records or change proposals, so rewording them failed CI. They now check the shipped notices, assets and tool records by their facts, and the release-notes check of open proposals runs as a tool step of the offline gate.
