## ADDED Requirements

### Requirement: View states name the next step
A user-facing empty, loading, error or offline state SHALL say what is happening and what the player can do or wait for. A failure SHALL say what Targrid kept when data or an earlier result remains usable. Outside Diagnostics, states SHALL NOT show raw exceptions, internal IDs, error codes, or terms such as "published" or "pipeline". Copy SHALL NOT promise a retry that Targrid does not perform.

#### Scenario: An empty result has a way forward
- **WHEN** item search finds no matching item
- **THEN** the result says no items match and asks for a different name rather than leaving an empty list

#### Scenario: A failed map picture does not show file details
- **WHEN** a map picture fails to load and the underlying error contains a file path or decoder detail
- **THEN** the Map names the failed picture and a recovery step without printing the path or decoder detail

#### Scenario: Failure has no automatic retry
- **WHEN** the current mode's automatic item data refresh fails
- **THEN** the banner offers Refresh and does not promise another automatic attempt
