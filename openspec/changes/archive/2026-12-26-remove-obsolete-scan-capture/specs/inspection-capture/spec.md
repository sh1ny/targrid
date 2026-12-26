## REMOVED Requirements

### Requirement: Target snapshot
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Target identity is validated before capture
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Targeted region is planned in physical client pixels
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Fallback region is the visible full client
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Clipping is explicit, never padded
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Capture size is bounded
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Capture is coherent with its target
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Blank captures are reported
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Frames have an immutable pixel layout
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Frames carry their provenance
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Frame ownership is single and bounded
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Capture runs off the UI isolate with single admission
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Captures have a deadline that never starts a second native call
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Shutdown drains capture
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: The target process is never touched
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

### Requirement: Native self-test captures only its own window
**Reason**: The product no longer acquires window pixels or hands off native frames.

**Migration**: Use saved screenshot arrivals. No replacement native API is provided.

## ADDED Requirements

### Requirement: No window acquisition
Targrid SHALL NOT inspect the game window, acquire pixels from a screen or window, open the game process, read or write its memory, inject input or load a capture library. No Windows build target SHALL provide this capability.

#### Scenario: Saved images only
- **WHEN** the offline audit examines the product sources and Windows build
- **THEN** it finds the saved image path and no window capture implementation, capture target or library loader

#### Scenario: Acquisition returns outside the application entry graph
- **WHEN** an unused product source contains a desktop pixel copy or a lookup of the retired capture library
- **THEN** the audit fails and identifies the file
