# Spec Delta

## ADDED Requirements

### Requirement: The Windows release includes its own notes

A stamped Windows Release bundle SHALL carry the same nonempty, version-matched changelog section that its GitHub Release uses, including for a prerelease. The offline bundle check SHALL reject absent or mismatched notes. Release publication SHALL keep using the existing changelog source.

#### Scenario: Release notes match the tag
- **WHEN** a release or beta is built with its version's notes alongside notes for other versions in the source
- **THEN** its Windows bundle contains the exact section for that version, not a neighbouring version or a fresh copy from GitHub

#### Scenario: Missing, empty or changed notes
- **WHEN** the current version's source section is missing or empty, or the bundled notes no longer match that section
- **THEN** the release build or bundle check refuses it and packaging does not accept that bundle
