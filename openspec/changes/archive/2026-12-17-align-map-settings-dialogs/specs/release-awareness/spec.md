# Spec Delta

## MODIFIED Requirements

### Requirement: What's New separates installed notes from an available release

What's New SHALL name the installed release in its title and format only its bundled notes without a network request. A newer stable version known while checks are on SHALL appear as "Version X is available" with Open release page. Only explicit actions open the browser: the verified tag's GitHub page or the fixed Targrid releases index. The runner SHALL NOT accept a URL as input. Targrid SHALL NOT fetch or run release assets.

#### Scenario: Offline installed notes
- **WHEN** the player opens What's New while offline or with update checks off
- **THEN** the app shows the installed version's bundled notes if present without contacting GitHub, and notes for an available or previously installed version do not replace them

#### Scenario: Available release and explicit navigation
- **WHEN** a newer stable release is known and the player opens What's New, then activates Open release page
- **THEN** the dialog shows the newer version separately from its installed notes, opening the dialog does not open a browser, and activating the button opens `https://github.com/sh1ny/targrid/releases/tag/v<version>` only

#### Scenario: The result cannot name a different browser target
- **WHEN** GitHub supplies a valid stable tag and an unrelated or asset URL, or supplies a tag with an embedded path or query
- **THEN** a valid stable tag can open only its canonical Targrid release page, and the invalid tag cannot create a launch action

#### Scenario: Missing installed notes or browser launch failure
- **WHEN** the installed notes cannot be read or the default browser refuses the requested launch
- **THEN** the dialog stays usable and explains the error in place of the unavailable notes or next to the attempted navigation action, respectively, without a network fallback or automatic retry

#### Scenario: Formatted notes and the release index
- **WHEN** installed notes with changelog headings, bullets, bold text, code spans and links are shown
- **THEN** the dialog formats the headings, bullets, bold text and code spans, shows each link as its plain label with no action, keeps Close, and opens `https://github.com/sh1ny/targrid/releases` only if the player activates All release notes
