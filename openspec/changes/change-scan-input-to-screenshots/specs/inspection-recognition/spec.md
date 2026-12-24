# Spec Delta

## Purpose

Find and read inspections in owned screenshots inside the vision worker. Retain targeted and full-client fixture coverage during retirement.

## MODIFIED Requirements

### Requirement: Recognition runs only as a vision-worker job
Recognition SHALL run only inside the vision worker as a job: no native recognition step SHALL run on the UI isolate. The application SHALL start recognition only through the scan pipeline for a decoded screenshot; normal launch SHALL NOT start recognition.

#### Scenario: Job runs against a fake runtime
- **WHEN** the recognition job runs in a test against a fake job context
- **THEN** it completes without loading any native library

#### Scenario: Normal launch
- **WHEN** the application starts normally with any old switch value
- **THEN** no recognition job is constructed, and the offline source audit finds the job referenced only by the screenshot pipeline among reachable application sources

#### Scenario: Unreadable image
- **WHEN** the new file fails to decode
- **THEN** no recognition job runs

### Requirement: The check template is bound and reproducible
The bundle SHALL bind a small grayscale check-icon template and its metadata by hash. Metadata SHALL identify the source screenshot hash, physical client size, source crop and recipe. The source screenshot SHALL remain private. Equal source bytes and recipe SHALL reproduce identical assets. A missing, altered or invalid template SHALL report a scan-start failure, not manufacture negative FIR evidence.

#### Scenario: Intact reproducible template
- **WHEN** the template tool runs twice on the annotated owner screenshot and the resulting intact bundle reads its first usable screenshot
- **THEN** both generated assets are byte-identical and the worker receives a validated template

#### Scenario: Invalid template bundle
- **WHEN** either check-template file is missing, its hash differs, or its metadata disagrees with its pixels
- **THEN** Scanner reports an explicit template-unavailable or invalid-template failure before recognition starts
