# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components (new component, or 3+ with directed relationships) | no | Seven test files, one CLI option on `tool/changelog.dart` and the `test` task in `mise.toml`. |
| T2 State (persistent state, caches, 3+ state machine) | no | No stored data. The new option reads proposals and writes nothing. |
| T3 Concurrency (background work, workers/isolates, async, retries) | no | Synchronous file reads; the mise task runs its commands in sequence. |
| T4 Boundaries (data format, migration, shared interface, IPC, external) | no | No shipped file or format changes. `--check-in-flight` is a new local option of a developer tool; `--check <proposal.md>` and the preview are unchanged. |
| T5 Volume (grows without a fixed bound) | no | The check visits `openspec/changes/*/proposal.md`, bounded by the in-flight changes, as the test did. |
| T6 Risk (security, money, data loss, unrecoverable user data) | no | Test and tooling only. Attribution facts stay checked. |

TIER: LIGHT

## Context

- `test/maps/place_label_notice_test.dart:26-38` takes the single line of `THIRD_PARTY_NOTICES.md` containing `Place labels` and matches seven substrings on it, including the phrase `no ownership`. `THIRD_PARTY_NOTICES.md` ships in the release zip and the installer (`test/tool/release/package_test.dart:437`, `:475`). The pack licence `evidence/terms/tarkov-dev-software-LICENSE.txt` starts with `MIT License` and `Copyright (c) 2019 Oskar Risberg`.
- `test/ui/font_notice_test.dart:27-57` checks that some notices line names the font file and holds its SHA-256, and that the squashed OFL text from `brand/fonts/OFL-<family>.txt` appears. These are facts the `interface-theme` spec requires (`openspec/specs/interface-theme/spec.md:73`), not prose.
- `test/data/quest_corrections_test.dart:143-168` decodes `docs/examples/quest-corrections.example.json` and asserts its `local-quest:fixture-*` keys are absent from `assets/quests/corrections.json`, and that the example is not bundled. Every synthetic key in the tests and the example uses the `local-quest:fixture-` prefix.
- `test/tool/app_icon/committed_icon_test.dart:9-74` and `test/tool/app_icon/provenance_test.dart:96-104` read `docs/design/app-icon/candidates/provenance.json`. `buildIcon` (`tool/app_icon/build.dart:76-97`) validates that record and runs `checkSourceAgainstCandidates` on every `icon:build`; `icon:sheet` (`tool/app_icon/sheet.dart:54-85`) validates it and refuses unrecorded files. The committed source record's hashes (`checkHashBinding`) still pin `app_icon.svg`, the small SVG, the `.ico` and the `.vec`.
- `test/tool/release/proposal_release_notes_test.dart:11-17` runs `checkInFlightProposals(Directory('openspec/changes'))` (`tool/release/src/release_notes.dart:623`). `openspec/config.yaml:31` and `openspec/specs/release-versioning/spec.md:104-106` promise the offline gate fails on an invalid in-flight section.
- `packages/targrid_progress/test/task_rules_fixture_test.dart:316-331` matches `Fetch date: 2026-11-12`, two URLs and `## Selection by gate` in `test/fixtures/tarkov_dev/SOURCE.md`, then checks the excerpt sizes and that every edition-table task is in the excerpt.

Other `.md` names in the test tree are fixtures the tests write themselves (CHANGELOG, README, notes and proposal files in temp repos), pack `evidence/terms/*` paths in fixture packs, or paths in skip messages and comments.

## Decisions

### D1: Place label notice checks facts, one copyright line read from the pack

- **Choice:** Split the notices into entries at blank lines, list items (bulleted or numbered) and heading lines, a split covered by a synthetic fixture test; the entry that names the pack licence path `evidence/terms/tarkov-dev-software-LICENSE.txt` must also hold `the-hideout/tarkov-dev`, `src/data/maps.json`, `MIT`, the pack licence's `Copyright` line (read from the active pack's licence file, so the test hard-codes no holder) and `evidence/sources.json`. Line wrapping and wording inside the entry are free; an `MIT` elsewhere in the file cannot satisfy the check.
- **Rejected:** Keeping the single `Place labels` line match; it fails on any rewording or line wrap of that entry. Dropping the check; the credit is a licence obligation for shipped data.
- **Reversal cost:** low
- **Important:** no; test-only.
- **Chosen by:** agent

### D2: Font notice test stays

- **Choice:** No change. It reads the shipped notices for each file name with its hash and the licence text, the facts the spec names.
- **Rejected:** Matching file name and hash anywhere in the file; it would accept two hashes swapped between files.
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### D3: Quest corrections check the shipped asset by the fixture-key prefix

- **Choice:** Decode `assets/quests/corrections.json`; assert no decoded `key` in `corrections` or `retired` starts `local-quest:fixture-`; assert `pubspec.yaml` bundles the asset and no entry under `docs/`, reading both plain and `path:` mapping asset entries, with `.` and `..` segments resolved.
- **Rejected:** Moving the example into `test/fixtures/` and linking it from the docs; the docs would point into the test tree, and the decoder already has synthetic fixtures. The documentation example is no longer validated by the gate (recorded decision).
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### D4: App icon tests stop reading the design record

- **Choice:** The committed-icon test checks the source record's author, tools, picked candidate and pick date, and the hash bindings. Move the cross-check against the candidates record, the matching `concept` and the `app_icon.svg`-equals-candidate byte check to `tool/app_icon/check_pick.dart`, which `mise run test` and `test:all` run after the suites, like `--check-in-flight`: they check data, not wording, and CI keeps running them. Remove the concept-entry attribution test and the "real record has 10 entries" test, which pin the design record's text; the tooling's validation of the record stays covered by fixture tests.
- **Rejected:** Moving the candidates folder out of `docs/`; ADR-0027 fixes its location and a move would need a superseding ADR for a test-input concern. Dropping the pick check with the prose checks; `icon:build` is manual and not in CI, so a hand-edited `app_icon.svg` would pass. Adding the byte check to `icon:build`; its fixtures use sources that differ from the picked candidate, so it would rework the build tests for a guarantee the hash binding already approximates.
- **Reversal cost:** low
- **Important:** no; the protections dropped pin a design record's text, and the pick check still runs in `mise run test`.
- **Chosen by:** agent

### D5: In-flight release notes run as a tool step of `mise run test`

- **Choice:** `dart run tool/changelog.dart --check-in-flight` prints each problem as `<path>: <problem>` and exits 1, or prints `In-flight proposals: release notes valid.` and exits 0; without `openspec/changes` it exits 2. `mise run test` runs it after both test suites, so `pr.validate` and the CI `Test` step keep failing on a bad section, and no test reads a proposal.
- **Rejected:** A separate CI step; it changes the CI step order, its spec and `pr.validate` for the same effect. Dropping the gate; a bad section would only surface at `release:prepare`.
- **Reversal cost:** low
- **Important:** no; same gate, same place.
- **Chosen by:** agent

### D6: Task-rules excerpt test drops the `SOURCE.md` assertions

- **Choice:** Keep the size bound and the edition-table coverage; rename the test to say so.
- **Rejected:** Turning `SOURCE.md` into a JSON manifest; nothing executes it, so the check would still pin a note.
- **Reversal cost:** low
- **Important:** no
- **Chosen by:** agent

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | All prose and `docs/` readers, including `SOURCE.md` | Only the six named tests | low | no | agent |
| D1 | Place label notice | Facts in the entry naming the licence path, copyright from the pack | Entry-line match; no check | low | no | agent |
| D2 | Font notice | Unchanged | Unbound name/hash match | low | no | agent |
| D3 | Quest corrections | Shipped asset, fixture-key prefix, bundling | Example as test fixture | low | no | agent |
| D4 | App icon | Source record and hashes in tests; pick check as a tool step | Move candidates; byte check in build; drop the pick check | low | no | agent |
| D5 | In-flight notes | Tool option run by `mise run test` | Separate CI step; no gate | low | no | agent |
| D6 | Task-rules excerpt | Drop `SOURCE.md` asserts | JSON manifest | low | no | agent |

## Assumptions

None

## Carried constraints

- Tests read only fixtures and shipped or executed files (now a rule in `openspec/config.yaml`); the in-flight proposal gate lives in `tool/changelog.dart --check-in-flight`, run by `mise run test`.
