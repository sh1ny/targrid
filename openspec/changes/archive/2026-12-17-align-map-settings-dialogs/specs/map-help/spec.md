# Spec Delta

## MODIFIED Requirements

### Requirement: The map toolbar has a help button
The map picker SHALL end with a "Map help" item. It SHALL be enabled whether or not artwork is loaded. Activating it SHALL open a help dialog that closes with its Close button or Escape, and returns keyboard focus to the map.

#### Scenario: Open and close the help
- **WHEN** the user chooses Map help in the map picker and then Close
- **THEN** the help dialog opens and then closes, and the map keeps its view, selection and pins

#### Scenario: Help without artwork
- **WHEN** no map artwork is loaded and the user chooses Map help in the map picker
- **THEN** the help dialog opens with the same content

#### Scenario: Escape closes only the dialog
- **WHEN** the help dialog is open, a marker is selected, and the user presses Escape
- **THEN** the dialog closes and the marker stays selected
