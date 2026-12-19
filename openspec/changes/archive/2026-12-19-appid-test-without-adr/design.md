# Design

## Triage

| Trigger | Applies? | Evidence |
|---|---|---|
| T1 Components (new component, or 3+ with directed relationships) | no | Only `test/tool/release/installer_script_test.dart` changes. |
| T2 State (persistent state, caches, 3+ state machine) | no | No code or stored data changes. |
| T3 Concurrency (background work, workers/isolates, async, retries) | no | Synchronous file read of `targrid.iss`, unchanged. |
| T4 Boundaries (data format, migration, shared interface, IPC, external) | no | The installer script and its `AppId` stay as they are; the test stops reading ADRs. |
| T5 Volume (grows without a fixed bound) | no | Nothing grows. |
| T6 Risk (security, money, data loss, unrecoverable user data) | no | Test-only. The pinned ID guards against an accidental `AppId` change at least as strictly as before. |

TIER: LIGHT

## Context

- The test derives both IDs from ADR text: `_adrPath` and `_oldAdrPath` (`test/tool/release/installer_script_test.dart:6-7`), the regex and reads at lines 160-173, and the comparison with the script at line 195.
- The script's value is `AppId={{364E4006-9FA2-44A3-81FC-D7ADCF833EF2}` (`windows/installer/targrid.iss:32`); `{{` is Inno Setup's escape for a literal `{`.
- The reviewed values: Targrid's ID is recorded in ADR-0054 line 14, Blackgrid's in ADR-0025 line 14. The test may cite them in a comment but must not open them.
- `openspec/specs/release-packaging/spec.md:70` requires one fixed AppId distinct from Blackgrid's; it does not name the ADRs.

### Other test reads of `docs/` or `.md` files (out of scope, reported)

- `test/maps/place_label_notice_test.dart:27` and `test/ui/font_notice_test.dart:64` read `THIRD_PARTY_NOTICES.md` and match its wording. The file ships in the release zip (`test/tool/release/package_test.dart:437`) but is prose written for people.
- `test/data/quest_corrections_test.dart:145` reads `docs/examples/quest-corrections.example.json`, a JSON example under `docs/` that the decoder parses.
- `test/tool/app_icon/committed_icon_test.dart:9` and `test/tool/app_icon/provenance_test.dart:97` read `docs/design/app-icon/candidates/provenance.json` and the candidate files it lists (machine-read JSON and images under `docs/`).
- `test/tool/release/proposal_release_notes_test.dart:13` reads in-flight `openspec/changes/*/proposal.md` files for their `## Release Notes` section, which the release tooling parses (required by `openspec/config.yaml` rules).

Other `.md` names in the test tree are fixtures the tests write themselves (CHANGELOG, README, notes and proposal files in temp repos) or paths in skip messages and comments.

## Decisions

### D1: Pin the IDs as constants in the test file

- **Choice:** Two top-level constants in `installer_script_test.dart`, each with a doc comment naming the ADR that records it; assert the parsed `AppId` equals `{{<Targrid ID>}` and that the two constants differ.
- **Rejected:** A JSON fixture under `test/`; one more file for two strings, with no reader besides this test.
- **Reversal cost:** low
- **Important:** no; test-only.
- **Chosen by:** agent

### Decision summary

| # | Decision | Choice | Rejected | Reversal cost | Important | Chosen by |
|---|---|---|---|---|---|---|
| S1 | Scope | Only the ADR reads in #281; list other readers | Rewrite every `docs/` reader now | low | no | agent |
| D1 | Where to pin the IDs | Constants in the test file | JSON fixture | low | no | agent |

## Assumptions

None

## Carried constraints

None
