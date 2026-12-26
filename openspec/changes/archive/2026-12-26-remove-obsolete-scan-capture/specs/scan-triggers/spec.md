## REMOVED Requirements

### Requirement: Mouse-release trigger records cheap target facts
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Hook callback never does capture, recognition or UI work
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Trigger queue is bounded
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Hook lifecycle is explicit
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Hotkey trigger records the same target facts
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Holding the hotkey does not repeat
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Hotkey triggers share the bounded queue
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Hotkey registration is explicit and reports conflicts
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Rebinding keeps the previous key on failure
**Reason**: There is no global trigger source or key registration.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

## ADDED Requirements

### Requirement: No global scan input
Targrid SHALL contain no global mouse or keyboard hook, raw input listener for scans, key polling or global scan hotkey registration. Only new stable screenshot files may initiate automatic item scans.

#### Scenario: Screenshot input only
- **WHEN** the application sources and Windows targets are checked offline
- **THEN** the screenshot reader is present and no global scan input implementation is present

#### Scenario: A hook returns
- **WHEN** a source file contains a mouse hook installation or global hotkey registration, even in an unused target
- **THEN** the offline audit fails and names the offending source
