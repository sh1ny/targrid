# screenshot-intake Specification

## Purpose

Give readers every stable new screenshot while keeping Map evidence newest-only.

## Requirements

### Requirement: Ordered stable arrivals

Intake SHALL baseline existing direct PNG/JPG/JPEG files at bind and deliver each new path or changed content once per observed presence to each active reader. Because baseline content is not read, the first observed size or timestamp change to a baseline file SHALL count as changed content. It SHALL order successful reads by scan, then modification time and path ascending. Watch events and polls SHALL reconcile the same folder. Explicit reads SHALL NOT consume arrivals.

#### Scenario: Folder cannot be listed at bind
- **WHEN** the folder exists but its listing fails at bind and a later scan lists it successfully
- **THEN** the files in that first successful listing produce no arrivals and a file added afterwards arrives once

#### Scenario: Burst with repeated and missing events
- **WHEN** a bind sees an existing file, two new paths with identical bytes and equal times appear, one produces repeated events and the other none, and Read Latest runs before reconciliation
- **THEN** only the two new paths arrive, once each in ascending path order, even after another poll

#### Scenario: Replacement and return
- **WHEN** an emitted path gets a metadata-only update, then different bytes, then disappears for a successful scan and returns with those same bytes
- **THEN** the update produces nothing and the change and return each arrive once

#### Scenario: Unfinished or lost file
- **WHEN** a scan finds an empty, changing, oversize or vanished file beside a stable one
- **THEN** only the stable one arrives and a skipped file that later becomes stable and readable arrives in that later scan even with an older timestamp

#### Scenario: Old binding finishes late
- **WHEN** intake switches folders or closes during a stable read
- **THEN** the old read supplies no arrival or status to the new binding

### Requirement: Map selects newest evidence

Map SHALL consider only the newest eligible stable arrival per scan, suppress previously seen content and older evidence within a binding, and retain explicit Read Latest and raid context rules independently of other readers.

#### Scenario: Two readers see different selections
- **WHEN** a scan supplies two fresh eligible files followed in later scans by a renamed copy and a file older than the selected evidence
- **THEN** Map processes only the newer original and another active reader receives all four arrivals

#### Scenario: Manual selection wins
- **WHEN** Read Latest applies a new file before the watch scan sees it
- **THEN** Map does not apply the same content again and another reader receives it once

### Requirement: Wait before reading another picture

With Scanner attached, the automatic reader SHALL wait before reading the next eligible file into memory until Scanner finishes the previous delivery. It SHALL preserve the order, stable-file rules and per-reader holds, protecting waiting candidates against internal cleanup. It SHALL NOT keep encoded arrivals waiting behind the active scan. Neither an explicit read nor Map panel processing SHALL start a second Scanner read.

#### Scenario: Burst during a slow answer
- **WHEN** the first of 100 distinct stable files blocks in Scanner and cleanup selects the rest
- **THEN** no later payload is read for automatic delivery while blocked, none of those candidates is recycled, all 100 arrive once in order after release, and Map still chooses only its newest eligible evidence per scan

#### Scenario: Invalidation during a wait
- **WHEN** a folder is replaced with an active scan and more eligible files still on disk
- **THEN** no waiting file from the old binding is read, its unused holds release, the active reader keeps its hold to settlement, and the next binding establishes its own baseline

#### Scenario: File disappears while waiting
- **WHEN** the next candidate vanishes externally and a later one is stable
- **THEN** nothing is fabricated for the missing file and the later one still arrives
