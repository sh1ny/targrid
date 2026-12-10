## MODIFIED Requirements

### Requirement: Developer wording stays out of the open view
Text shown outside the Diagnostics section of Settings SHALL NOT contain these terms: `canonical`, `identity`, `durable`, `DPAPI`, `authority`, `authorized`, `normalized`, `M1`, `gross RUB` or `session-only`. Internal category keys and tarkov.dev IDs SHALL NOT be shown when a name resolves. Search SHALL still find an item by its ID.

#### Scenario: Search field hint
- **WHEN** the command palette opens with an empty query
- **THEN** the query input's Geist hint names items, quests, maps and commands and contains none of the listed terms

#### Scenario: Searching by ID still works
- **WHEN** the player types a known item's tarkov.dev ID into the palette query
- **THEN** that item is listed in Items under its displayed name

#### Scenario: Name does not resolve
- **WHEN** a history row's item has no name in the current catalog
- **THEN** the row shows the item's ID instead of dropping the row

#### Scenario: Term check over the UI sources
- **WHEN** the offline source check reads the string literals under `lib/ui`, in the controllers that write player-visible messages, in the decision engine's warnings and reasons, and in the legacy import plan
- **THEN** no string literal other than a widget key contains a listed term, and the check fails naming the file and line when one does

### Requirement: View states name the next step
A user-facing empty, loading, error or offline state SHALL say what is happening and what the player can do or wait for. A failure SHALL say what Targrid kept when data or an earlier result remains usable. Outside Diagnostics, states SHALL NOT show raw exceptions, internal IDs, error codes, or terms such as "published" or "pipeline". Copy SHALL NOT promise a retry that Targrid does not perform. The command palette SHALL use its approved single-line no-match wording when all searchable sources have settled and none matches.

#### Scenario: An empty result has a way forward
- **WHEN** the palette has a nonempty query and no group matches or has a loading or failure row
- **THEN** it displays one line, `Nothing matches “<query>”`, and the player can edit the query without leaving the palette

#### Scenario: A failed map picture does not show file details
- **WHEN** a map picture fails to load and the underlying error contains a file path or decoder detail
- **THEN** the Map names the failed picture and a recovery step without printing the path or decoder detail

#### Scenario: Failure has no automatic retry
- **WHEN** the current mode's automatic item data refresh fails
- **THEN** the banner offers Refresh and does not promise another automatic attempt
