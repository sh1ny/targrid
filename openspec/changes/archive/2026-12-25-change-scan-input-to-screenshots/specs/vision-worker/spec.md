# Spec Delta

## ADDED Requirements

### Requirement: The first decodable screenshot starts the vision worker
Starting the application SHALL NOT start the vision service or its worker at startup. Only the scan pipeline SHALL start it in the application, and only on the first decodable screenshot; tests, explicit test harnesses and the self-check may also start it. No other startup or UI source SHALL import or start the vision service.

#### Scenario: No startup path starts the worker
- **WHEN** the application's startup and UI sources are audited
- **THEN** none of them import or start the vision service, except the scan pipeline's source

#### Scenario: Normal launch loads no vision library
- **WHEN** the application starts without the self-check argument
- **THEN** no vision library is loaded in the process

#### Scenario: First usable picture
- **WHEN** two decodable screenshots arrive in succession
- **THEN** exactly one vision service is started, by the screenshot pipeline

#### Scenario: Decode fails
- **WHEN** the first arrival cannot be decoded
- **THEN** no job, worker or runtime is opened for it

## REMOVED Requirements

### Requirement: Normal launch does not start the vision worker

**Reason**: Worker startup no longer follows the live scan switch.
**Migration**: Start one vision service on the first decodable screenshot, not at launch.
