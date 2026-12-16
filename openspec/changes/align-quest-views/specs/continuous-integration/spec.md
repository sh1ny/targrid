## ADDED Requirements

### Requirement: Bundled UI icons reproduce from source
The repository SHALL keep the source SVGs for bundled UI glyphs outside the app bundle. An offline rebuild SHALL compile them with the pinned compiler. The offline check SHALL compare the glyph catalog, source names, and bundled names and bytes with a fresh compile without modifying the checkout.

#### Scenario: Current assets reproduce
- **WHEN** every bundled glyph matches its source and fresh output
- **THEN** the check passes and writes no files

#### Scenario: An icon is stale, missing, or unexpected
- **WHEN** catalog, source and bundled glyph coverage differs or a compiled icon differs byte for byte
- **THEN** the check fails and names the mismatches without updating the checkout

## MODIFIED Requirements

### Requirement: CI runs the gates in order and stops at the first failure
The CI run SHALL run, in this order: static analysis (`mise run analyze`), the fast test suite (`mise run test`), the UI icon freshness check (`mise run ui-icons:check`), the map pack check (`mise run maps:check`), the Release build with its offline bundle check (`mise run build:release`), the qualification tier against that build, packaging of that build (`mise run package:release`), and the hosted installer probe. A failing step SHALL fail the run, and no later step SHALL run.

#### Scenario: All gates pass
- **WHEN** analysis, the fast tests, the UI icon freshness check, the map pack check, the Release build, the bundle check, the qualification tier, packaging and the installer probe all succeed
- **THEN** the run reports success

#### Scenario: Analysis fails
- **WHEN** `mise run analyze` reports an error or warning that fails it
- **THEN** the run fails at the analysis step, and the tests, the UI icon freshness check, the map pack check, the build, the qualification tier, packaging and the installer probe do not run

#### Scenario: The bundle check fails
- **WHEN** the Release build finishes but `bundle:check` reports a failing step
- **THEN** the run fails at the build step, and the qualification tier, packaging and the installer probe do not run

#### Scenario: Packaging fails
- **WHEN** the qualification tier passes but `mise run package:release` exits non-zero
- **THEN** the run fails at the packaging step and the installer probe does not run

#### Scenario: The installer probe fails
- **WHEN** packaging passes but the installer probe exits non-zero
- **THEN** the run fails at the installer probe and no release package is uploaded
