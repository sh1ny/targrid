## ADDED Requirements

### Requirement: Artwork installation records the failed step

The install result and app log SHALL keep only the first real failure, identifying its step, affected map when known and any OS error code. A later cleanup or lease-close failure SHALL NOT replace it. Log details SHALL contain only admitted map IDs, fixed step labels and numeric codes, never raw exception text or paths. Requested cancellation SHALL record no failure for the cancellation itself. Recording a failure SHALL not change installation, fallback or existing install messages.

#### Scenario: Installation succeeds or another writer has the lock
- **WHEN** an installation succeeds or returns busy because another writer holds the lock
- **THEN** it records no failure for that outcome

#### Scenario: Publishing a map is refused by the operating system
- **WHEN** publication rename still fails with Windows error 5 after retry
- **THEN** the stopped result and app diagnostics identify that map, publishing and code 5, without recording the path or OS message
- **AND** the failed generation is not visible, previously published usable maps remain usable, and an explicit retry makes no requests for sources still present in the verified cache

#### Scenario: One map fails a check without an OS error
- **WHEN** verification rejects a prepared candidate without an OS error and installation continues
- **THEN** the settled result and app diagnostics identify the failed map and verification step without inventing an OS code

#### Scenario: Installation stops before reaching a map
- **WHEN** an OS error prevents writer lease acquisition
- **THEN** the stopped result and app diagnostics identify the lease step and available OS code without assigning the failure to a map

#### Scenario: Closing the writer fails after another failure
- **WHEN** publication is refused and releasing the writer lock then also fails
- **THEN** the stopped result and app diagnostics retain only the publication failure with its map and code

#### Scenario: Cleanup is the first failure
- **WHEN** releasing a lease fails and no earlier operation has failed
- **THEN** the result and log identify the lease step, map when known and any OS code

#### Scenario: Checking retained files fails for a known map
- **WHEN** the installer cannot count retained storage for a map
- **THEN** the result and log name that map, storage preparation and any OS code

#### Scenario: Earlier cleanup stops a later map
- **WHEN** removing one map's old generation fails and that failure stops the next map's publication
- **THEN** the stopped result and app diagnostics identify the first map and the cleanup step, not the next map or publishing

#### Scenario: The player or app cancels installation
- **WHEN** installation stops because cancellation was requested
- **THEN** the result is stopped, keeps its existing message and records no failure for the cancellation

#### Scenario: A stop arrives while the preparation worker owns a file
- **WHEN** cancellation is requested before or during preparation
- **THEN** the worker SHALL stop at a file operation boundary and SHALL let an in-progress operation finish and close before it exits
- **AND** the stage SHALL NOT be removed until the worker has exited
- **AND** an early or repeated request SHALL NOT turn cancellation into a new failure

#### Scenario: Cancellation follows a storage error
- **WHEN** a storage error occurs and cancellation is requested before the run settles
- **THEN** the result and diagnostics retain the storage error's step, map when known and OS code

#### Scenario: The run deadline expires
- **WHEN** the run deadline expires while a map is downloading
- **THEN** the stopped result and app diagnostics identify that map and the downloading step without an OS code

### Requirement: Map inputs shows the last artwork installation failure

Settings > Diagnostics SHALL show the latest artwork install failure as the last plain-text line in Map inputs, with the group's existing styling and no new control. It SHALL use the same safe record as the log, display the map name when known and a short step label, include the Windows error code only when available, and never display exception text, URLs or paths. The record SHALL live only in memory.

#### Scenario: No failure has been recorded this session
- **WHEN** Diagnostics opens before any failure or after an app restart
- **THEN** Map inputs has no failure line or empty gap

#### Scenario: An install fails while Diagnostics is open
- **WHEN** publication of Customs still fails with Windows error 5 after retry while Diagnostics is open
- **THEN** the final Map inputs line updates to “Last map install failure: Customs, moving the folder into place, Windows error 5” in the same style as adjacent plain text, without showing a path, URL or raw error

#### Scenario: A newer failure has no OS code
- **WHEN** a newer failure without an OS code settles after a recorded failure
- **THEN** the single line replaces the old failure and omits the Windows error clause

#### Scenario: Success or requested cancellation follows a failure
- **WHEN** a later install succeeds or is deliberately cancelled without a new failure
- **THEN** the last failure line remains unchanged

#### Scenario: One install records several failures
- **WHEN** publication of Customs exhausts retries with Windows error 5 and releasing the writer lock then also fails
- **THEN** the log and Map inputs line show the Customs publication failure only

### Requirement: Windows artwork publication tolerates a temporary move refusal

The installer SHALL retry only a Windows publication rename refused with OS code 5 or 32. All maps in one writer run SHALL share growing waits totalling at most 2,500 ms. No attempt SHALL follow a stop request or expired deadline, existing destination, or missing or non-directory stage. The profile's writer and applicable publication leases SHALL remain owned across attempts. Verification and other file operations SHALL not be retried.

#### Scenario: An eligible move refusal clears on retry
- **WHEN** Windows temporarily refuses the verified stage rename with code 5 or 32 and a later attempt succeeds
- **THEN** the generation is published once without a new download or a failure record

#### Scenario: The move remains refused through the wait budget
- **WHEN** eligible refusals continue through the final allowed move attempt
- **THEN** the install stops and records the last refusal, without exposing the staged generation

#### Scenario: The move cannot safely be retried
- **WHEN** the move has a different error code, runs outside Windows, finds its destination now exists, or finds its stage gone
- **THEN** it stops without another rename attempt and records the refusal

#### Scenario: Cancellation interrupts a pending move retry
- **WHEN** requested cancellation occurs during an eligible move wait
- **THEN** the wait ends without another rename, the existing cancelled message remains, and the preceding storage refusal is recorded

#### Scenario: A stop arrives outside the wait
- **WHEN** cancellation is requested or the run deadline expires while an eligible move is in progress or during the checks before a retry, and the latest move was refused
- **THEN** no further wait or rename starts, the existing cancelled or timed-out message remains, and the storage refusal is recorded

#### Scenario: Several maps meet temporary refusals
- **WHEN** one map uses part of the wait sequence and a later map in the same run is also refused
- **THEN** the later map uses only the remaining waits, and a refusal after they are spent stops the install
