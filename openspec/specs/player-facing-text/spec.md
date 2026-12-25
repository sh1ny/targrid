# player-facing-text Specification

## Purpose
Defines what Blackgrid's screens may say to a player: plain-language labels for every state, reason and category it shows, local times, and developer detail kept in the Diagnostics section of Settings rather than in Details sections on the main windows.

## Requirements

### Requirement: Shown states use plain-language labels
Wherever a screen shows a catalog status, a local progress status, a map input status, a raid panel state, a scan rejection reason, a scan failure code, a found-in-raid state or an activity source, it SHALL show a plain-language label for that value, never the value's internal name. Every application-visible value of each of these SHALL have a label, written as words with spaces, not camelCase.

#### Scenario: Stale catalog in the footer
- **WHEN** the catalog status is stale
- **THEN** the footer says the item data is out of date, and no footer text contains `stale`

#### Scenario: Imported scan in history
- **WHEN** a history row's activity source is an imported scan
- **THEN** the row says "Imported scan", and no row text contains `importedScan`

#### Scenario: Every value has a label
- **WHEN** the label of each value of each listed kind is taken
- **THEN** every label is non-empty, differs from the value's internal name unless that name is one lowercase word, and contains no lowercase letter followed by an uppercase letter

#### Scenario: Unknown found-in-raid state
- **WHEN** the decision card shows an item whose found-in-raid state is unknown
- **THEN** the card says found in raid is unknown in words, and no card text contains `FIR: unknown`

#### Scenario: Reader failures
- **WHEN** reading times out, the reader fails or a marker file fails
- **THEN** use `reading the item took too long`, `item reader error` or `item marker file problem` respectively, never a capture, trigger, supersession, start or stop label

#### Scenario: Specific job refusals
- **WHEN** the screenshot scale or peak limit rejects a frame
- **THEN** the short label is `screenshot size not supported` or `too many possible item windows` respectively, not `no item in the screenshot`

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

### Requirement: Times are shown in local time
History row ages and the Scanner answer block's and Map card's provenance lines SHALL be relative ages (workspace-shell). Other times shown outside the Diagnostics section of Settings SHALL be in the user's local time zone, as a time for today and a date and time for an earlier day, never as a UTC ISO 8601 string. A missing time SHALL be shown as unknown. UTC ISO 8601 times SHALL appear only inside Diagnostics.

#### Scenario: History row time
- **WHEN** a history row was observed 3 minutes ago
- **THEN** the row shows `3 min` and no `T` or `Z` ISO time

#### Scenario: Earlier day
- **WHEN** a history row was observed 2 days ago
- **THEN** the row shows `2 d`

#### Scenario: Missing flea quote time
- **WHEN** the flea quote has no source time
- **THEN** the Scanner answer block and Prices Updated row say (and the Map card says the same when it shows the Flea quote) "price time unknown"

#### Scenario: No UTC time in the inspector
- **WHEN** the Scanner's inspector is open with item data, a price time and progress all known
- **THEN** no text in the inspector contains an ISO 8601 time with `T` and `Z`

### Requirement: Raw enum names are never interpolated into UI text
The offline test suite SHALL include a check over `lib/ui` that fails when UI text interpolates `.name` of a status, state, reason, code, pass or found-in-raid value. The check SHALL name the file and line of each hit.

#### Scenario: Clean sources
- **WHEN** the check runs over the UI sources after this change
- **THEN** it reports no hit

#### Scenario: A regression
- **WHEN** a UI file contains `'Catalog: ${catalog.status.name}'`
- **THEN** the check fails and names that file and line

#### Scenario: A destructured regression
- **WHEN** a UI file contains `'Reason: ${reason.name}'` for a reason taken from a rejected scan
- **THEN** the check fails and names that file and line

#### Scenario: Keys are not text
- **WHEN** a UI file uses `ValueKey('results-${mode.name}')`
- **THEN** the check reports no hit for that line

### Requirement: Current product text uses the Targrid name

The Windows window title, the app's on-screen titles, Settings, About, help and messages SHALL call the product Targrid. The capitalized wordmark SHALL read `TARGRID`. An instruction that distinguishes the previous product or its files MAY name Blackgrid.

#### Scenario: Open the app and Settings
- **WHEN** the user opens the app and views the version in Settings
- **THEN** the Windows title and version explanation say Targrid and the header wordmark says `TARGRID`

#### Scenario: Storage error before the app starts
- **WHEN** the app cannot open local storage because the database has a newer schema
- **THEN** the startup wordmark and message name Targrid, and the old product name does not appear in the message

#### Scenario: Map help without a saved screenshot
- **WHEN** Map help explains why there is no player position without a saved screenshot
- **THEN** it names Targrid as the app reading the screenshot folder and does not tell the user to open or configure Blackgrid

### Requirement: Prices and counts use thousands separators
Prices and counts shown to the player SHALL group the whole part in threes with commas, including in the answer, verdict plate and reason. Keep currency placement, displayed precision and missing-value wording. A count with fewer than four whole digits SHALL not have a separator. Time formats, identifiers, names, and editable values SHALL not acquire grouping from this rule.

#### Scenario: Large prices and counts
- **WHEN** a rouble price of 1234567.5, 1200 items sold, and a quantity of 1250.5 are displayed
- **THEN** the values read `₽1,234,567.50`, `1,200`, and `1,250.5` respectively

#### Scenario: Below the grouping threshold or unavailable
- **WHEN** a total of 999, a zero count, and a missing price are displayed
- **THEN** the counts read `999` and `0`, and the price keeps its unavailable label

#### Scenario: Numbers that are not amounts
- **WHEN** Diagnostics shows scan identifier 1234 or a player enters 1234 in a numeric field
- **THEN** the identifier reads `#1234` and the input retains `1234`, without grouping

#### Scenario: An accessible quest reward quantity
- **WHEN** a quest grants 1234 units of the searched item at the start
- **THEN** its badge reads `×1,234` and its accessible label includes `1,234 on start`

#### Scenario: The answer and verdict agree on formatting
- **WHEN** the current item has an eligible Flea price of 38277 and Therapist pays 7695
- **THEN** the answer and Flea plate show `₽38,277`, and the reason quotes `₽7,695`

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
