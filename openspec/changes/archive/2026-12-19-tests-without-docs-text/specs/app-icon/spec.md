## MODIFIED Requirements

### Requirement: Concept candidates are committed with provenance
Each concept image the user supplied for comparison SHALL be committed under the design record's candidates folder with a provenance entry: that the user generated it, the tool (ChatGPT), the date, and the prompt when the user supplies it. A candidate without a provenance entry SHALL NOT appear on the comparison sheet.

#### Scenario: Four concepts recorded
- **WHEN** the four ChatGPT concepts are committed
- **THEN** each PNG has a provenance entry naming the user, ChatGPT and 2026-10-31

#### Scenario: Entry missing its attribution
- **WHEN** a candidates record entry lacks its author, method, date or tools
- **THEN** reading the record fails and names the field, so the comparison sheet and the icon build refuse it

#### Scenario: Unrecorded candidate
- **WHEN** a PNG in the candidates folder has no provenance entry
- **THEN** the comparison sheet run exits non-zero, names the file and writes no sheet
