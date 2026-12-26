## REMOVED Requirements

### Requirement: The no-games confirmation is scoped to the hosted runner
**Reason**: The native test and process guard are gone.

**Migration**: Keep the confirmation confined to hosted qualification.

## ADDED Requirements

### Requirement: Only hosted qualification may set the no-games confirmation
Only the shared gates workflow SHALL set `BLACKGRID_NO_GAMES_RUNNING=1`, only on the GitHub-hosted Windows qualification step. No other repository file or step SHALL set it.

#### Scenario: Shared hosted qualification
- **WHEN** CI or release calls the shared workflow
- **THEN** only the hosted qualification step sets the confirmation

#### Scenario: Another step or file sets the confirmation
- **WHEN** a repository file other than the shared gates workflow, including the CI or release workflow, or a step of the gates workflow other than the qualification step, sets `BLACKGRID_NO_GAMES_RUNNING`
- **THEN** an offline test fails and names the file

## MODIFIED Requirements

### Requirement: Qualification skips are audited against a committed allowlist
CI SHALL fail any qualification skip unless the committed allowlist names the test file and exact reason. Only private, uncommitted inputs and host settings unavailable on GitHub-hosted runners qualify. For a host setting, another qualification test SHALL run on CI and cover the same behaviour. The entry's `why` SHALL name that test. A missing environment variable is never a host-platform skip.

#### Scenario: Only allowlisted tests skip
- **WHEN** the qualification tier finishes and the only skipped tests are the full screenshot corpus, shape and FIR tests, the supplied-panel-image test and the in-process Cyrillic-path vision runtime test (on a non-UTF-8 code page), each with its listed reason
- **THEN** the audit passes and lists each accepted skip in the run log

#### Scenario: A host-platform skip is covered on CI
- **WHEN** the allowlist accepts the in-process Cyrillic-path vision runtime test's non-UTF-8 code page skip
- **THEN** its entry names the vision self-check test that opens the bundle under a Cyrillic path through `targrid.exe`, and that test runs on CI and is not reported as skipped

#### Scenario: An unlisted skip
- **WHEN** a qualification test skips with a reason not on the allowlist, for example because an environment variable was not set
- **THEN** the audit fails the run and names the test and its skip reason

#### Scenario: The report is missing or unreadable
- **WHEN** the qualification run produced no machine-readable report, or the report cannot be parsed
- **THEN** the audit fails the run, and a missing report never counts as zero skips

#### Scenario: A test fails
- **WHEN** any qualification test fails
- **THEN** the run fails, whatever the audit reports
