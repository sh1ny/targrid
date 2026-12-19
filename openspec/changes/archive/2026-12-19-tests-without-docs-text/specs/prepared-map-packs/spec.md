## MODIFIED Requirements

### Requirement: The third-party notices credit the place labels
`THIRD_PARTY_NOTICES.md` SHALL credit the place labels: their source repository and file (`the-hideout/tarkov-dev`, `src/data/maps.json`), its MIT licence and copyright line, the pack path of that licence text (`evidence/terms/tarkov-dev-software-LICENSE.txt`), that the frozen URL and hash are in the pack's `evidence/sources.json`, and that Blackgrid claims no ownership of the place names. The pack's `NOTICE.txt` SHALL stay unchanged.

#### Scenario: Credit present
- **WHEN** the fast test suite runs
- **THEN** the `THIRD_PARTY_NOTICES.md` entry that names the licence path also names the repository, the file, the MIT licence, the copyright line of the pack's licence text and `evidence/sources.json`, whatever its wording or line breaks

#### Scenario: Licence text missing from the pack
- **WHEN** the active pack lacks `evidence/terms/tarkov-dev-software-LICENSE.txt`
- **THEN** the same test fails naming that path
