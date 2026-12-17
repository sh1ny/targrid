## MODIFIED Requirements

### Requirement: The published bundle passed every offline gate
The run SHALL check out the tagged commit with full history and run, in order and stopping at the first failure, the same gates CI runs: static analysis, the fast tests, the UI icon freshness check when the tagged tree supports it, the map pack check, the Release build with its bundle check, qualification against that build, packaging of that build, and the packaged installer probe. Nothing SHALL be published unless every gate passed.

#### Scenario: All gates pass
- **WHEN** every gate passes for a Targrid tag
- **THEN** the run proceeds to publishing with the zip, the setup and `SHA256SUMS.txt` that packaging wrote

#### Scenario: A gate fails
- **WHEN** the qualification tier fails for a Targrid tag
- **THEN** the run fails at that step, packaging does not run, and no release or draft exists for the tag

#### Scenario: Gates match CI
- **WHEN** the CI workflow's gate steps and the release workflow's gate steps are compared
- **THEN** both come from the same shared definition, so their steps, order and environment are the same

#### Scenario: Installer verification fails
- **WHEN** the installer probe fails on a packaged Targrid build
- **THEN** the run fails before upload and no release or draft is created

#### Scenario: An otherwise eligible tag predates the UI icon check
- **WHEN** a manually selected tag has neither the UI icon check task nor its source and tool directory
- **THEN** the workflow reports that the tag predates the UI icon check and still requires the other existing release gates

#### Scenario: Tag has partial UI icon tooling
- **WHEN** a tag has the UI icon check task or its source and tool directory but lacks the other
- **THEN** the UI icon gate fails rather than treating it as a historical tag
