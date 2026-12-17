# release-awareness Specification

## Purpose

Lets players read the notes for their installed release offline and optionally learn whether a newer stable release is available without giving Targrid the ability to update itself.

## Requirements

### Requirement: Release checks require consent and a daily slot

The app SHALL check only after the update preference is saved on and only for a valid stamped build. It SHALL reserve one attempt per local profile per rolling 24 hours before sending, including across restart, app instances and switch changes. A failed or interrupted attempt SHALL still use its slot. If a slot cannot be saved, the app SHALL make no request.

#### Scenario: Opt in and reach the next eligible time
- **WHEN** a stamped build has no recent attempt, the player saves Check for updates on, and the app stays open for the next eligible day
- **THEN** it sends one request after the first save, none before 24 hours have elapsed and one at the next eligible time

#### Scenario: No consent or no release identity
- **WHEN** the feature is not configured, its switch is saved off, a save to enable it fails, or the build has no valid app version
- **THEN** the app sends no update request, including when opening Settings or What's New

#### Scenario: Concurrent attempts and restart
- **WHEN** more than one eligible instance starts against the same profile or the app restarts or cycles the switch after reserving a slot
- **THEN** at most one sends before that slot's next eligible time, even if its owner quit before receiving a response

#### Scenario: The reservation cannot be saved
- **WHEN** the profile cannot read or save the daily reservation
- **THEN** the app does not contact the release source

#### Scenario: Consent is withdrawn
- **WHEN** the off preference commits in the instance that has a pending request
- **THEN** the app cancels its pending check, drops a late result, hides the update hint and starts no further request while off; turning it on does not refund the daily slot

#### Scenario: The app closes during a check
- **WHEN** the app shuts down while a reservation write or an admitted request is pending
- **THEN** it starts no request after close begins, aborts any admitted request, discards late results, keeps any committed reservation and completes already-started writes before the database closes

#### Scenario: The clock was set far ahead
- **WHEN** the app finds a stored attempt more than 24 hours ahead of the current UTC clock
- **THEN** it starts no request until 24 hours after observing and rebasing that reservation

### Requirement: The check reads stable metadata only

The app SHALL make a credential-free HTTPS GET to GitHub's Latest release endpoint for `sh1ny/targrid`, without a body, user information, installed version, identifiers, redirect or asset request. It SHALL accept only a published stable version tag and compare SemVer precedence with the installed version, ignoring build metadata. Failed checks SHALL NOT replace a previously verified result.

#### Scenario: A newer stable release
- **WHEN** a check in `0.12.0-beta.2+500` receives the stable `v0.12.0` release
- **THEN** it records `0.12.0` as newer without treating the beta or build number as the stable version

#### Scenario: No newer stable release
- **WHEN** the source returns a valid stable release whose version is equal to or older than the installed release
- **THEN** no newer-version hint or release-page action is shown, regardless of build number

#### Scenario: Source is unavailable or untrusted
- **WHEN** the request times out, is offline, rate-limited or redirected, returns an HTTP failure, or its response is oversized, malformed, draft or prerelease
- **THEN** it triggers no retry before the next daily slot, fetches nothing else, and neither replaces a previously verified result nor creates a newer-version hint without one

#### Scenario: The exact request
- **WHEN** a check is admitted
- **THEN** its only HTTP request is `GET https://api.github.com/repos/sh1ny/targrid/releases/latest`, with no authentication, cookies, body, query parameters, installed version or unique identifier, and with redirect following disabled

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

### Requirement: Unread notes belong to an installed release

The rail SHALL mark unread installed notes only when a release newer than the profile's read version is installed and its notes are available. The first readable release in a profile SHALL establish the baseline without a dot. Showing its successor's actual notes SHALL clear the dot and save that acknowledgement across restart. A check result SHALL NOT control this dot.

#### Scenario: Read a newly installed release
- **WHEN** a later release with readable notes is installed over a profile with a baseline and the player opens those notes
- **THEN** the dot appears before the notes are read, clears after the notes are shown and stays clear after restart at that release

#### Scenario: No new installed notes
- **WHEN** the app first establishes its baseline, runs at or below the read version, changes only build metadata, has no readable installed notes, or only learns of an available release
- **THEN** that event does not make the rail show a new unread dot

#### Scenario: Notes close early or the read version cannot be saved
- **WHEN** What's New closes before the installed notes render, or saving the read version fails
- **THEN** the dot stays, including after a restart at that release, until a later display saves the read version
