## REMOVED Requirements

### Requirement: Request inputs are owned and released exactly once
**Reason**: Native tickets, releases and finalizers no longer exist.

**Migration**: Submit an owned image.

### Requirement: Worker failure makes the service unavailable
**Reason**: Worker loss no longer requires native frame reclamation.

**Migration**: Fail every outstanding image request and stay unavailable.

## ADDED Requirements

### Requirement: Requests take an owned image snapshot
The service SHALL accept only owned images. It SHALL validate the descriptor before admission and take a private copy at submission. The caller retains its original bytes. The service SHALL drop its input when transferred or discarded, including on failure, supersession, invalidation, timeout and close.

#### Scenario: Caller changes its pixels
- **WHEN** the caller changes its original bytes while a valid image waits behind an active job
- **THEN** the worker sees the pixels as they were at submission

#### Scenario: Malformed owned image
- **WHEN** an owned image whose stride is smaller than width × channels is submitted while another request is pending
- **THEN** the request is answered `invalidInput`, no job or native call runs, and the pending request is kept

### Requirement: Worker loss ends admission
If the worker isolate exits or reports an uncaught error, the service SHALL answer every outstanding request `unavailable`, release their inputs, and stay `unavailable` without respawning.

#### Scenario: Worker dies during a request
- **WHEN** the worker isolate exits while a request is active and another is pending
- **THEN** both are answered `unavailable`, neither publishes a result and later submissions are answered `unavailable`

#### Scenario: Normal completion
- **WHEN** the worker replies successfully to a current request and no work is pending
- **THEN** the result is delivered and the service returns to ready

## MODIFIED Requirements

### Requirement: Answers carry monotonic stage timestamps
Every answer that ran a job SHALL include the monotonic timestamps of submission, job start and job end, on the same Windows performance counter, so that queueing and run time can be measured.

#### Scenario: Timestamps of a completed request
- **WHEN** a request completes after waiting behind another
- **THEN** its answer reports submission ≤ job start ≤ job end, and job start is not earlier than the previous request's job end

#### Scenario: Request answered without running
- **WHEN** a request is answered `superseded`
- **THEN** its answer reports its submission time and no job start or end

#### Scenario: Owned images without capture installed
- **WHEN** vision starts with a working runtime and no capture library and processes an owned image
- **THEN** the job completes with positive, ordered submission, start and end stamps on the Windows performance counter, without opening the capture library

#### Scenario: Vision fails on an owned image
- **WHEN** the job reports a failure for an owned image without capture installed
- **THEN** the caller receives the job failure with ordered submission, start and end stamps rather than a capture startup error
