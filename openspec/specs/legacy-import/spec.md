# legacy-import Specification

## Purpose
Defines what an explicit import of the reference companion's settings and history files may change in Blackgrid's stored data, and guarantees that an import either completes as a whole or leaves every stored record unchanged.

## Requirements

### Requirement: A failed import changes nothing, also after a restart
An import SHALL write its settings, pins, history entries and import record in one step. When any write fails, the stored settings, pins, history and import records SHALL be exactly as before the import, also after the database is closed and reopened, and the same files SHALL still be importable.

#### Scenario: Failure on the last write
- **WHEN** an import of settings, two pins and two history entries fails while writing its import record, and the database is closed and reopened
- **THEN** settings, pins and history read back equal to their state before the import, no import record exists, and importing the same files again succeeds

#### Scenario: Successful import survives a restart
- **WHEN** an import of settings, two pins and two history entries succeeds, and the database is closed and reopened
- **THEN** the imported pins and history entries read back and the import record exists

### Requirement: The import dialog says why nothing was imported
When the user commits an import of files that were already imported, the dialog SHALL say "These files were already imported. Nothing was changed." When the commit fails for any other reason, it SHALL say "The import could not be saved. Nothing was changed."

#### Scenario: Files already imported
- **WHEN** the user commits an import whose files another import committed first (after the preview was shown)
- **THEN** the dialog shows "These files were already imported. Nothing was changed."

#### Scenario: Storage failure during commit
- **WHEN** the commit fails because the database write fails
- **THEN** the dialog shows "The import could not be saved. Nothing was changed."

### Requirement: The import preview keeps technical detail under Details
The import preview SHALL show the record, pin and history counts, the settings to import, each pin, what was left out, what is never imported and the Replace choice. The file fingerprint and the per-record lines (kind, input order, key, disposition and reason) SHALL sit under a "Details" toggle that is collapsed each time a preview is read.

#### Scenario: Preview read
- **WHEN** the player reads a preview of a history file with 3 records
- **THEN** the dialog shows "3 records found" and the Replace choice, and shows no fingerprint or per-record line until Details is opened

#### Scenario: Details opened
- **WHEN** the player opens Details
- **THEN** the file fingerprint and one line per record show

#### Scenario: New preview resets Details
- **WHEN** Details is open and the player reads another preview
- **THEN** Details is collapsed

#### Scenario: Already imported
- **WHEN** the preview is of files that were already imported
- **THEN** the dialog says "These files were already imported." and Import now is disabled

### Requirement: Import feedback stays with the current preview
The Import dialog SHALL put loading and failure feedback beside the existing actions. A busy state SHALL name the operation without a moving placeholder. A failed read or save SHALL name the next step without revealing paths, raw errors or opening another modal. A failed commit and a failure to reload an already saved import SHALL keep different messages.

#### Scenario: Reading a preview
- **WHEN** the player asks to preview chosen files
- **THEN** the dialog says it is reading the preview, and Import now cannot run before a valid preview is ready

#### Scenario: An import cannot be saved
- **WHEN** saving a valid preview fails
- **THEN** "The import could not be saved. Nothing was changed." remains visible with the existing next step, without leaking a file path or changing stored data

#### Scenario: Saving a preview
- **WHEN** the player commits a valid preview and the save is still running
- **THEN** the dialog says it is saving the import and does not admit a second import

#### Scenario: Saved import could not be reloaded
- **WHEN** the import was saved but reloading its data failed
- **THEN** the dialog says the import was saved and asks the player to restart Targrid to see it

### Requirement: Imports preserve local folders and log preferences
An import SHALL NOT change the game log folder, screenshot folder or follow-game-logs switch, whether or not "Replace" is chosen. When no settings were stored before the import, those fields SHALL take their defaults. Stored and imported `liveScan` and `scanHotkey` SHALL be ignored silently and omitted from writes. Keep the existing import dialog’s historical list including “hotkey”.

#### Scenario: Replace ignores obsolete keys
- **WHEN** the stored settings have live scan on and scan hotkey F8, and the user imports a settings file with "Replace" chosen
- **THEN** neither setting is saved or applied, and the imported mode, map and marker filters are in use

#### Scenario: Replace keeps input folders
- **WHEN** the stored settings name a game log folder and a screenshot folder and follow game logs is off, and the user imports with "Replace" chosen
- **THEN** both folders and the follow switch are unchanged

#### Scenario: Import with no stored settings
- **WHEN** no settings were stored and the user imports a settings file
- **THEN** follow game logs is on

#### Scenario: Imported Tracker switch is ignored
- **WHEN** the imported settings file has `TrackerProgressEnabled` set to true
- **THEN** the import succeeds, its preview does not mention Tracker progress, and no saved setting holds the Tracker switch

#### Scenario: Malformed old fields
- **WHEN** saved switch and scan key have unexpected types and another preference is edited
- **THEN** the save omits both obsolete fields, preserves unrelated values and creates no reservation or warning
