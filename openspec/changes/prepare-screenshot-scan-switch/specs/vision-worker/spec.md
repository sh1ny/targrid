# Spec Delta

## MODIFIED Requirements

### Requirement: Answers carry monotonic stage timestamps
Every answer that ran a job SHALL include the monotonic timestamps of submission, job start and job end, on the same clock as capture and trigger timestamps, so that queueing and run time can be measured.

#### Scenario: Timestamps of a completed request
- **WHEN** a request completes after waiting behind another
- **THEN** its answer reports submission ≤ job start ≤ job end, and job start is not earlier than the previous request's job end

#### Scenario: Request answered without running
- **WHEN** a request is answered `superseded`
- **THEN** its answer reports its submission time and no job start or end

#### Scenario: Owned images without capture installed
- **WHEN** vision starts with a working runtime and no capture library and processes an owned image
- **THEN** the job completes with positive, ordered submission, start and end stamps on the Windows performance counter, without opening the capture library or requesting a frame registry

#### Scenario: Vision fails on an owned image
- **WHEN** the job reports a failure for an owned image without capture installed
- **THEN** the caller receives the job failure with ordered submission, start and end stamps rather than a capture startup error
