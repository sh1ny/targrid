# Spec Delta

## MODIFIED Requirements

### Requirement: Shared owned image path

Fixture and intake adapters SHALL supply identical owned full-resolution images to the same vision port for the same encoded input. The offline path SHALL NOT change live controls, publish player decisions or start capture.

#### Scenario: Matching sources
- **WHEN** both adapters consume the same PNG or JPEG with an off-center window
- **THEN** each submits one full-frame request with identical pixels and dimensions and returns the same result, without using a capture ticket or a second recognition pass

#### Scenario: Invalid image
- **WHEN** a corrupt or unsupported image or one beyond the vision dimensions precedes a valid image
- **THEN** the first returns an image decode failure without a vision call and the next proceeds normally

### Requirement: Pending encoded byte measurement

Offline qualification with already admitted synthetic arrivals SHALL measure the encoded payload waiting behind the active arrival separately from the active input, without copying, discarding or reordering arrivals. It SHALL distinguish pending bytes from total process memory.

#### Scenario: A burst waits for the reader
- **WHEN** an 8-byte head blocks while two more arrivals of 3 and 5 bytes wait
- **THEN** the measurement shows 8 pending bytes in addition to the 8 active bytes, then 5 pending while the second runs and zero after drain

#### Scenario: A folder change discards pending work
- **WHEN** the folder changes while the same two arrivals wait
- **THEN** the old queue contributes zero pending bytes immediately and the active input stays protected until its consumer settles

### Requirement: Receipt precedes queueing

Each delivery SHALL keep its own ID, UTC file modification time, UTC receipt time, monotonic receipt stamp and scan epoch (mode transition and map session) from admission, before it waits or decodes. Receipt, processing and decision SHALL use one required time source for the run, with an explicit epoch source and no implicit zero or fresh per-stage origin. A change of scan epoch SHALL NOT relabel queued or active work. A folder change or close SHALL still suppress stale results and errors.

#### Scenario: Reader falls behind
- **WHEN** B arrives during A in epoch (2,7) and the session or mode changes before B decodes
- **THEN** B reports epoch (2,7) and its original receipt and save times, even for a failed decode

#### Scenario: Late older file
- **WHEN** an older save arrives after a newer one with identical content
- **THEN** both reports retain their original file times in delivery order with different IDs, so the caller can distinguish newest save from last delivery

#### Scenario: Folder changes mid-read
- **WHEN** a queued and an active screenshot belong to a replaced folder
- **THEN** neither produces a report or timing line, the waiting hold releases without a decode and the active hold releases after its reader returns
