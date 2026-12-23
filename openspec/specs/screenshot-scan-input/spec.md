# screenshot-scan-input Specification

## Purpose

Read one inspected item from a complete saved screenshot without switching the player's scanner to a new source.

## Requirements

### Requirement: Ordered held input

The adapter SHALL subscribe before binding and consume every stable arrival once in intake order without replay, retaining each read synchronously until completion or abandonment. Each delivery SHALL have a distinct ID and the original file modification time. Closed bindings SHALL NOT publish late results.

#### Scenario: Equal saves and late completion
- **WHEN** two paths with equal time and content arrive in path order and a later scan supplies an older file while the first consumer is blocked
- **THEN** all three remain protected and complete in that delivery order with distinct IDs and unchanged times, without waiting for scan end or replaying at resubscription

#### Scenario: Failure and rebind
- **WHEN** one consumer fails, the next blocks and the folder changes with a third queued
- **THEN** the first releases its hold, the queued read releases without decoding and the active read remains protected until it finishes without publishing, independent of other readers

### Requirement: Shared owned image path

Fixture and intake adapters SHALL supply identical owned full-resolution images to the same vision port for the same encoded input. The offline path SHALL NOT change live controls, publish player decisions or start capture.

#### Scenario: Matching sources
- **WHEN** both adapters consume the same PNG or JPEG with an off-center window
- **THEN** each submits one full-frame request with identical pixels and dimensions and returns the same result, while a simulated live hotkey still uses its existing targeted and fallback passes

#### Scenario: Invalid image
- **WHEN** a corrupt or unsupported image or one beyond the vision dimensions precedes a valid image
- **THEN** the first returns an image decode failure without a vision call and the next proceeds normally

### Requirement: Single inspect window

Screenshot recognition SHALL consider the whole frame and return an item only for one intact inspect header whose title passes the catalog gates, including the screenshot rules for a corroborated model digit or repeated model. It SHALL distinguish multiple windows, an incomplete name and a catalog tie. Refusals and failures SHALL carry no accepted ID. A scan needs an unobstructed item window; a partly covered title that leaves the checked header edges intact may be misread.

#### Scenario: Intact header away from center
- **WHEN** one complete inspect window with an unambiguous title appears near any corner at either supported sample resolution
- **THEN** the result identifies that item and uses only that window's evidence

#### Scenario: Inspection among containers
- **WHEN** one intact inspect window is open with one or more container windows whose title bars also show markers
- **THEN** the result identifies the inspected item and does not refuse multiple windows

#### Scenario: Competing headers
- **WHEN** two inspect windows are separated or overlap with both markers visible, even if one title is partly hidden or both items match
- **THEN** the result refuses multiple windows regardless of peak order or relative scores

#### Scenario: Incomplete title or match tie
- **WHEN** one inspect header has a cut-off title or a title whose header border or strip is visibly broken, or an intact title still ties between catalog items after the screenshot rules
- **THEN** the first case returns incomplete name and the second returns ambiguous, without selecting a previous item

#### Scenario: No inspection
- **WHEN** the frame shows a container grid, ordinary inventory names, a trader or the flea market without an inspect window
- **THEN** the result reports no inspect window even if a magnifier and close button are present

#### Scenario: Insufficient evidence
- **WHEN** text is unreadable, peaks overflow, scale is invalid or the worker fails
- **THEN** no item is selected and worker failure remains distinguishable from a recognition refusal

#### Scenario: Same evidence on different paths
- **WHEN** a single inspection qualifies only under a screenshot rule
- **THEN** only screenshot processing accepts it, preserving the original inspection and its found-in-raid reading; live targeted and full-client scans still refuse it

### Requirement: Independent offline comparison

Qualification SHALL compare labeled full-frame outcomes by case ID against a frozen baseline and keep provisional observations separate. A failed job or matcher failure SHALL NOT count as a correct rejection. Qualification SHALL check private sample identities individually, not just totals, and SHALL NOT count provisional readings as confirmed coverage. Both checks MUST complete before switching the live input to screenshots.

#### Scenario: Correct gains mask a regression
- **WHEN** an improvement offsets a lost correct result or a newly wrong acceptance
- **THEN** comparison fails and names each affected case ID locally

#### Scenario: Missing evidence
- **WHEN** required baseline rows or declared image dimensions do not match the comparison set
- **THEN** comparison fails before claiming coverage, and a run without local prerequisites reports unverified rather than success

#### Scenario: Provisional identity check
- **WHEN** each private sample returns its independently recorded provisional ID or expected refusal
- **THEN** the run reports agreement separately from confirmed coverage and fails if two accepted IDs are exchanged or a matcher fails on a negative
