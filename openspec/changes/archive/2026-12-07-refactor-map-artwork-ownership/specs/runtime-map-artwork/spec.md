# Runtime map artwork delta

## ADDED Requirements

### Requirement: Artwork checks agree on the file inventory

For a compiled map record, runtime preparation and pack validation SHALL expect the same artwork paths and SHA-256 hashes. The inventory SHALL include drawn tiles, empty-tile witnesses, vector outputs and both vector intermediates. Only a tile or witness whose PNG was admitted in canonical form SHALL use its authorized canonical hash. The pack tool SHALL retain its independent PNG pixel check.

#### Scenario: Mixed artwork uses its authorized representations
- **WHEN** a map has vector components, raster floors or dependencies, repeated transparent inputs and a mix of original and admitted canonical PNGs
- **THEN** the expected files include each shared witness once and both vector intermediates, and only outputs from the admitted PNGs use canonical hashes

#### Scenario: Candidate file inventory differs
- **WHEN** a prepared candidate omits an expected file, adds an artwork file outside its record, or has a different hash for an expected path
- **THEN** runtime verification refuses it without replacing installed artwork, and pack validation refuses it without replacing the active pack

#### Scenario: A compatible prior receipt uses older pins
- **WHEN** an earlier generation's receipt and files verify but its scene or artwork differs from the current release
- **THEN** Targrid can still draw it as an earlier download when no current generation is usable

#### Scenario: An existing receipt is reopened
- **WHEN** a generation written by the previous publisher has all its recorded artwork files and verifies against the same release
- **THEN** Targrid accepts it as current without downloading its sources again

#### Scenario: A saved receipt does not match its own map
- **WHEN** a receipt omits an expected output, includes an extra artwork output, or declares an unused canonical substitution
- **THEN** Targrid refuses that generation and Settings reports that the saved artwork did not pass verification

### Requirement: Map and Settings agree on usable artwork

Map and Settings SHALL use the same per-map availability. Pending verification and a failed download SHALL NOT hide a usable generation. A displayed scene SHALL keep its own generation's bytes until its replacement scene is ready. Resolving or replacing artwork SHALL NOT require marker refresh to wait or fail.

#### Scenario: Saved artwork opens without downloading again
- **WHEN** Targrid opens a saved current generation while offline
- **THEN** Map can draw that generation, Settings reports it as available, and no artwork request is sent

#### Scenario: A replacement fails while an earlier map is displayed
- **WHEN** a replacement cannot bind to the selected map
- **THEN** Map continues drawing the earlier generation, Settings reports the failure and that the previous map is still available, and neither scene reads the other generation's files

#### Scenario: Metadata arrives before artwork
- **WHEN** marker data refreshes for a map that is pending verification or has no usable artwork
- **THEN** Targrid publishes the marker data without reporting a marker refresh failure. Map shows that verification is pending, or shows Map unavailable with a link to Maps in Settings if the map has no usable artwork.

#### Scenario: Rechecking saved files fails while a map is drawn
- **WHEN** a later saved check rejects the files for a bound map and finds no verified replacement
- **THEN** Map keeps the bound scene and Settings shows "Previous map still available" and "Saved artwork did not pass verification"
- **AND** a new read of a changed file fails its hash check

#### Scenario: A rejected saved generation falls back to an earlier one
- **WHEN** a saved check rejects one generation for a map and a verified earlier generation binds
- **THEN** Map draws the earlier generation and Settings shows "Earlier download available" and "Saved artwork did not pass verification"
