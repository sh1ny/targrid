# Spec Delta

## MODIFIED Requirements

### Requirement: Normal app launch does not load the vision runtime
Starting the application SHALL NOT open any vision library or read the OCR model. The runtime SHALL be loaded only by the vision self-check mode, by tests, and by the scan pipeline's vision worker on demand for a decodable arrival.

#### Scenario: Normal launch
- **WHEN** the application starts without the self-check argument
- **THEN** the UI starts, and no vision library is loaded in the process

#### Scenario: Unknown argument
- **WHEN** the application starts with an unrecognised argument
- **THEN** the UI starts normally, and no vision library is loaded

#### Scenario: Old preference ignored
- **WHEN** the application starts with live scanning saved on and the player later takes a usable screenshot
- **THEN** the vision runtime is not loaded at startup and later loaded only inside the scan pipeline's vision worker, never on the UI isolate
