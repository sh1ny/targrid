## REMOVED Requirements

### Requirement: Bundle inventory is exact
**Reason**: The old inventory required the capture pair.

**Migration**: Check for absence instead of requiring both files.

### Requirement: Each runtime-verified file matches its binding and pin
**Reason**: There is no capture hash to verify.

**Migration**: Keep every remaining runtime binding and third-party pin.

## ADDED Requirements

### Requirement: Release inventory excludes capture files
The bundle SHALL contain `targrid.exe`, the vision files including the inspection marker template and metadata, panel OCR and its binding, Flutter, native assets and the app-local Visual C++ runtime. The check SHALL fail on any missing inventory file or unexpected `.exe`, `.dll` or `.traineddata`. It SHALL reject `blackgrid_capture.dll` and `blackgrid_capture.dll.sha256` anywhere in the bundle, ignoring case.

#### Scenario: Complete bundle passes inventory
- **WHEN** the check runs on a Release bundle produced by this build
- **THEN** the inventory step passes and the report lists every expected file with its SHA-256

#### Scenario: Unexpected DLL
- **WHEN** an extra `.dll` is present in the bundle directory
- **THEN** the check fails, naming that file as unexpected

#### Scenario: Previous executable left in the bundle
- **WHEN** the checked directory contains both `targrid.exe` and `blackgrid.exe`
- **THEN** the check fails and names `blackgrid.exe` as unexpected

#### Scenario: Missing expected file
- **WHEN** the OCR model has been removed from the bundle
- **THEN** the check fails, naming the model as missing

#### Scenario: Either obsolete file remains
- **WHEN** the old capture DLL or its hash sidecar appears alone or together, even under a nested path with different casing
- **THEN** inventory fails and names each unexpected file

#### Scenario: Marker template missing
- **WHEN** the inspection marker template or its metadata has been removed from the bundle
- **THEN** the check fails, naming the removed file as missing

### Requirement: Runtime bindings and third-party pins remain mandatory
For each file the app verifies at runtime (vision files and panel OCR library), the check SHALL confirm that the file matches its build binding. For each third-party file, it SHALL also confirm that the file's SHA-256 equals the lock file's pinned value. The check SHALL record the SHA-256 of build-bound files that are not verified at runtime (Flutter engine, native-asset libraries, Visual C++ runtime) in its report.

#### Scenario: Bindings and pins agree
- **WHEN** every runtime-verified file matches its binding, and every third-party file matches its pin
- **THEN** the hash step passes

#### Scenario: Binding disagrees with file
- **WHEN** a vision file's binding does not match the file's bytes
- **THEN** the check fails, naming the file and both hashes

#### Scenario: Third-party file differs from pin
- **WHEN** the bundled OCR engine library has a valid binding, but its SHA-256 differs from the lock file
- **THEN** the check fails, naming the file as diverging from its pinned source
