# 0067 - Release checks send no player data

- Status: accepted
- Date: 2026-12-11
- Change: `add-update-check-and-whats-new` (M13)
- Keeps: [ADR-0026](0026-releases-published-by-a-tag-workflow.md), [ADR-0029](0029-release-notes-come-from-each-proposal.md), [ADR-0064](0064-one-settings-writer.md) and [ADR-0066](0066-one-app-frame.md).

## Context and problem

Players need to know whether a new release is available without giving Targrid their GitHub details or permission to update itself. What's New must also show the installed release's notes when offline or when the player leaves update checks off.

## Decision

**Consent and cadence.** Check for updates is off by default. Only a successful save of that preference can turn it on. Before sending, Targrid reserves one attempt per profile per rolling 24 hours in SQLite. An interrupted or failed check still uses its slot. If Targrid cannot read consent or save a slot, it sends nothing. Off stops future admissions, cancels the request owned by that app instance and hides the update hint. Opening What's New never starts a check.

**Request.** Targrid sends `GET https://api.github.com/repos/sh1ny/targrid/releases/latest`, with no query or body. The fixed headers are `Accept: application/vnd.github+json`, `User-Agent: Targrid`, `X-GitHub-Api-Version: 2026-03-10`, `Accept-Encoding: identity` and `Connection: close`. HTTP supplies the destination `Host` header. Ordinary DNS, TLS and connection metadata still apply; GitHub can see the source IP. The request uses no application proxy, authentication, cookies, referrer, ETag, installed version, device or account identifier, or player data. It does not read or change the TarkovTracker token or any credential. It does not follow redirects, consult any other endpoint, or download or install a release.

**Local records.** Settings and its import paths write only `preferences.id = 1`. An edit that does not change consent preserves the value committed in that row, even when another instance's Settings view is stale. Release awareness writes only `preferences.id = 2` and reads row 1 to check consent. Its writes update only the attempt time, verified stable tag or read installed version they own. Other code must not rewrite or delete either row. The release record contains no remote response data other than the verified tag.

**Notes and browser.** The installed release's notes come from the same tagged changelog section that GitHub publishes. The app reads the bundled copy offline. If an enabled check learns of a newer stable release, Open release page lets the player open that release's page in the default browser. It opens only on activation and only at `https://github.com/sh1ny/targrid/releases/tag/v<version>` for the verified stable version. Targrid passes no credentials to the browser. The browser may use its own session. The action never opens an asset URL or starts an installer.

## Alternatives

- Default-on checks or an authenticated release feed would make an outbound request without the player's consent or send credentials the check does not need.
- Loading notes from GitHub would make the installed release's notes depend on the network and could show notes for a version the player hasn't installed.
- Opening the returned URL or fetching release assets would let metadata do more than name a stable version. The browser action constructs its own release page URL instead.

## Consequences

Targrid still needs no account. A connection failure or rate limit waits for the next daily slot; the previously verified tag, if any, stays available while consent is on. The unread dot belongs to locally installed notes, not an available update.
