## ADDED Requirements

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
