# Task catalog picture links delta

## ADDED Requirements

### Requirement: The catalog retains trader and quest picture links

The mode's task catalog SHALL retain a trader's `imageLink` as its portrait and a task's `taskImageLink` as its quest picture, subject to the picture cache's link rules. Unusable or absent values SHALL give no picture without rejecting the entity or the catalog. Retaining links SHALL NOT add a catalog request or download a picture.

#### Scenario: An existing refresh supplies pictures

- **WHEN** the existing trader and task datasets contain approved portrait and quest links
- **THEN** the normalized catalog retains each link on its corresponding record and refresh makes no additional request

#### Scenario: Missing and invalid links do not reject the catalog

- **WHEN** an input link is absent, wrong-typed or not an approved asset URL
- **THEN** the entity and mode catalog still load and that picture link is absent

### Requirement: Stored and corrected catalogs retain only accepted picture links

Valid optional picture links SHALL survive a snapshot round trip without a stored-format version change. Missing or invalid stored links SHALL give no picture without hiding the rest of the catalog. A local quest correction SHALL preserve the upstream picture of a matched quest and SHALL NOT supply a picture for a provisional quest.

#### Scenario: A valid picture survives offline load and a correction

- **WHEN** a catalog with portrait and quest picture links is restored, and a local correction changes a quest fact
- **THEN** the restored trader retains its portrait and the corrected official quest retains its upstream picture

#### Scenario: An older or tampered snapshot still loads

- **WHEN** a stored snapshot has no picture fields or one contains a link not allowed during normalization
- **THEN** its other catalog facts are restored and those pictures are absent

#### Scenario: A provisional quest cannot supply its own picture

- **WHEN** a correction adds a quest without an upstream match
- **THEN** that quest has no picture link
