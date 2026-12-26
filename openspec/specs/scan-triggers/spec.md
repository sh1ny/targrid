# scan-triggers Specification

## Purpose

Keep global hooks and hotkeys out of item scanning. Only saved screenshot arrivals initiate automatic scans.

## Requirements

### Requirement: No global scan input
Targrid SHALL contain no global mouse or keyboard hook, raw input listener for scans, key polling or global scan hotkey registration. Only new stable screenshot files may initiate automatic item scans.

#### Scenario: Screenshot input only
- **WHEN** the application sources and Windows targets are checked offline
- **THEN** the screenshot reader is present and no global scan input implementation is present

#### Scenario: A hook returns
- **WHEN** a source file contains a mouse hook installation or global hotkey registration, even in an unused target
- **THEN** the offline audit fails and names the offending source
