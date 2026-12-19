# Proposal

## Why

`test/tool/release/installer_script_test.dart` reads ADR-0054 and ADR-0025 and takes each installer `AppId` from a regex over their wording ("`AppId` is `{...}`"). The PR gate runs this test (`mise run test` in `.github/workflows/gates.yml`), so rewording either ADR, or changing its Markdown, fails CI while the installer and both IDs stay the same (issue #281). The owner rule for test inputs says a test reads only self-contained fixtures and files the project ships and executes, never ADRs or other prose.

This is a CI fix, not a roadmap item: it advances no exit criterion of M15 (scanning from screenshots), the current milestone. The branch `bugfix/appid-test-without-adr` was created before the gate ran; it had no commits of its own and sat at origin/main 3c7fc1e, so the change resumes on it (owner-approved for Targrid).

## What Changes

- Pin the reviewed IDs as constants in the test: Targrid's `AppId` `364E4006-9FA2-44A3-81FC-D7ADCF833EF2` and Blackgrid's `3DBFACF4-DBDB-4BC3-A5CA-2EC50C0BB82E`.
- Keep the checks: `targrid.iss` uses Targrid's pinned `AppId`, and that ID differs from Blackgrid's.
- Remove both ADR reads. No other test changes, and no app, installer, spec or doc changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The release-packaging requirement (one fixed AppId distinct from Blackgrid's) is unchanged; only how the test pins the expected values changes, so `.openspec.yaml` sets `skip_specs: true`.

## Impact

`test/tool/release/installer_script_test.dart` only. Changing Targrid's `AppId` now needs a deliberate edit of the pinned constant, which is the intent: a changed ID makes the next version a second install. Other tests that read files under `docs/` or prose-like `.md` files are listed in design.md and left out of scope.

## Decision Making

DECISION_MAKING: important
- **Source:** setting

### S1: Scope

- **Choice:** Fix only the ADR reads named in #281; list the other `docs/` and `.md` readers found in the test tree in design.md and the PR, for the owner to decide.
- **Rejected:** Rewriting every such test now; several read shipped or machine-read files (notices, JSON examples, release-notes sections of proposals) where the rule's answer is an owner call.
- **Reversal cost:** low
- **Important:** no; test-only, reversible.
- **Chosen by:** agent

## Release Notes

Editing an architecture decision record no longer breaks the installer test.

### Fixed

- The installer test took the expected installer IDs from the wording of two architecture decision records, so rewording them failed CI. It now pins both reviewed IDs itself and still checks that Targrid's differs from Blackgrid's.
