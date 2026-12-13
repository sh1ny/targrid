# Item icons and catalog picture cache delta

## ADDED Requirements

### Requirement: Only accepted catalog pictures can start a request

Trader portraits and quest pictures SHALL come from the corresponding catalog record. All three picture kinds SHALL admit only HTTPS links to `assets.tarkov.dev` without explicit ports, user info, queries or fragments. The unknown-item placeholder SHALL NOT start a request. Picture GETs SHALL use `Targrid/0.1.0`, send no player data, and follow no redirect.

#### Scenario: The asset host is allowed for each picture kind

- **WHEN** a shown item, trader or quest has a valid picture link from its catalog record
- **THEN** an uncached picture is requested at that exact link using Targrid's User-Agent

#### Scenario: Unapproved links send no request for any picture kind

- **WHEN** a shown record has a malformed link, the placeholder, or a link with another scheme or host, an explicit port, user info, a query or a fragment
- **THEN** it has no picture and starts no HTTP request

#### Scenario: A picture redirect is not followed

- **WHEN** an approved asset URL responds with a redirect
- **THEN** Targrid sends no GET to the redirect target and stores nothing for that response

### Requirement: Portraits and quest pictures are fetched only while shown

A portrait or quest picture SHALL have a pending or active download only while held by at least one visible consumer. Requests and cached results SHALL be distinct by picture kind and record ID and SHALL match the link held by the consumer. Releasing the last hold before download completes SHALL cancel the download without storing bytes or starting the failure wait.

#### Scenario: Two shown copies share one download

- **WHEN** two visible consumers hold the same uncached portrait or quest picture
- **THEN** only one GET is sent and both consumers get the result

#### Scenario: Refresh and hidden pictures send nothing

- **WHEN** a catalog supplies picture links and none of the records are shown
- **THEN** the catalog refresh sends no picture requests

#### Scenario: Releasing the last hold cancels a download

- **WHEN** one of two consumers releases a picture and then the second releases it before the download completes
- **THEN** the first release does not abort the GET, the second release does, and showing it again starts a new GET

#### Scenario: Identical IDs and changed links do not mix pictures

- **WHEN** an item, trader and quest share an ID, or a visible consumer changes from a picture's old link to a new one
- **THEN** each consumer gets only a file for its own picture kind, ID and current link, or no file while it waits

### Requirement: All pictures use the same download limits

The icon download limits SHALL apply to trader portraits and quest pictures: 256 KiB per body by declared and streamed length, 15 seconds per GET, a complete WebP, PNG or JPEG body, and at most four requests in flight across all three kinds.

#### Scenario: Each kind can use the full size allowance

- **WHEN** an item icon, trader portrait or quest picture has an accepted image body exactly 256 KiB long
- **THEN** the client accepts its body

#### Scenario: Each kind rejects large or incomplete responses

- **WHEN** a picture's declared length or streamed body exceeds 256 KiB, a response body is incomplete, or a request times out
- **THEN** the client rejects the response and Targrid stores no file from it

#### Scenario: Pictures share the request limit

- **WHEN** more than four pictures of mixed kinds need a download at once
- **THEN** at most four GETs are in flight, and eligible queued requests start in arrival order as slots free

### Requirement: Pictures share a connection backoff

A connection error or timeout before headers SHALL pause all new picture GETs for 60 seconds from the first failure, overriding every other request rule here. Sent GETs can finish. A skipped GET SHALL set no per-link wait and SHALL need a new show before it can be attempted. The pause SHALL NOT survive restart.

#### Scenario: New and queued requests respect one pause

- **WHEN** a picture of any kind fails to connect while other picture requests are queued, and different pictures are shown before and at the end of the pause
- **THEN** queued and newly shown pictures send no GET during the pause, and an eligible picture shown at the end can start a GET

#### Scenario: The pause ending does not retry a skipped GET

- **WHEN** a picture held by two consumers skips its GET during the pause, then the pause ends and one consumer hides it
- **THEN** no GET starts until a consumer shows the picture again

#### Scenario: A cached file stays usable during the pause

- **WHEN** a matching cached picture is shown during the pause and revalidation is due
- **THEN** the cached file is available, no revalidation GET is sent, and no per-link wait is recorded for the skipped GET

#### Scenario: Cancellation, response failures and storage errors do not pause unrelated pictures

- **WHEN** a GET is cancelled, a response fails after headers, or the cache cannot store the bytes
- **THEN** other eligible pictures can still start a GET

#### Scenario: A restart clears only the shared pause

- **WHEN** Targrid restarts during a picture connection pause and the failed picture and a different eligible picture are shown
- **THEN** the failed picture still observes its 24-hour wait, and the other picture can start a GET

### Requirement: Portraits and quest pictures retain cached data under the item icon rules

Matching portraits and quest picture files SHALL have no time-based expiry. The item icon rules for 30-day revalidation, ETags, 24-hour per-link failures, replacement after a link change, and complete writes with startup cleanup SHALL also apply to both kinds. A missing or unreadable file SHALL NOT be shown.

#### Scenario: An unchanged picture reuses its file

- **WHEN** a cached portrait or quest picture is shown after 30 days and the conditional GET returns 304
- **THEN** the same file stays available and showing it again just afterwards does not start another GET

#### Scenario: A cached portrait or quest picture survives restart

- **WHEN** Targrid restarts and shows a cached portrait or quest picture not due for revalidation
- **THEN** the same file is available at its existing path and no GET starts

#### Scenario: A bad response leaves a good file usable

- **WHEN** revalidating a matching cached portrait or quest picture fails after receiving headers
- **THEN** the old file stays available and the same link is not requested again for 24 hours, including after a restart

### Requirement: The cache upgrade preserves installed item icons

A profile upgraded from the item-only cache SHALL keep matching item files and their links, ETags, validation and show times, and per-link failure waits. New kinds SHALL NOT reuse an item icon's storage identity. Existing item screens SHALL continue to use the same item icons and fallbacks.

#### Scenario: A profile reuses its existing cached icon

- **WHEN** an item-only profile is upgraded and shows an item whose cached icon is usable and not due for revalidation
- **THEN** Targrid uses the same file at its existing path and sends no GET

#### Scenario: Migration retains revalidation and failure state

- **WHEN** an upgraded profile has an item with a due cached icon and another item still in a per-link failure wait
- **THEN** the first uses its original ETag and keeps the file while revalidating, and the second sends no request

#### Scenario: An interrupted upgrade leaves the old cache intact

- **WHEN** the schema upgrade fails before committing the new picture rows
- **THEN** the old schema version, item icon records and files are unchanged, and the next successful open reuses them

## MODIFIED Requirements

### Requirement: A failed icon request is not retried for 24 hours

After an icon download or revalidation for an item and icon link fails, Blackgrid SHALL send no request for that item and link for 24 hours, including after a restart. A different icon link for the item SHALL clear the wait. A failure is a timeout, transport error, non-`200`/`304` status, redirect, oversized body or a body that is not an image. Other items SHALL be unaffected except by the shared connection backoff.

#### Scenario: Showing a failed item again sends nothing

- **WHEN** an item's download got a `404`, and the item is shown 50 times in the next 23 hours
- **THEN** no further request is sent for it, and the generic icon is shown each time

#### Scenario: The wait survives a restart

- **WHEN** an item's download failed and Blackgrid restarts within 24 hours and shows the item
- **THEN** no request is sent for it

#### Scenario: After 24 hours one new attempt is made

- **WHEN** an item whose download failed 24 hours ago is shown
- **THEN** exactly one GET is sent for it

#### Scenario: A new icon link clears the wait

- **WHEN** an item's download for link A failed, the shared pause is inactive, and within 24 hours the catalog gives link B and the item is shown
- **THEN** exactly one GET is sent to B

#### Scenario: A failure for one item does not block another

- **WHEN** one item's download got a `404` and a different uncached item is shown
- **THEN** one GET is sent for the different item

### Requirement: The icon cache stays within 64 MB

The cache SHALL keep at most 64 MiB of recorded files across all kinds. Item icon writes SHALL evict non-item pictures first. Within each group, eviction SHALL prefer unheld then least recently shown pictures. Non-item writes SHALL NOT evict item icons or held non-item pictures. If a non-item picture cannot fit, no stored file SHALL change and the link SHALL get the 24-hour wait, not the shared pause.

#### Scenario: Below the budget nothing is evicted

- **WHEN** the cache holds 63 MiB of pictures and a new picture is stored without crossing 64 MiB
- **THEN** no cached picture is removed

#### Scenario: Above the budget the least recently shown icons go first

- **WHEN** the cache holds only item icons and storing a new item icon brings it above 64 MiB
- **THEN** the oldest unheld icons are removed first until the total is at or below 64 MiB, and the icon just stored stays

#### Scenario: An item icon evicts non-item pictures first

- **WHEN** a new item icon needs space and the cache contains unheld item icons and held non-item pictures
- **THEN** it evicts non-item pictures first, keeping the same item icons that an item-only cache would keep

#### Scenario: A non-item picture can reclaim unheld non-item space

- **WHEN** a new portrait or quest picture fits only if unheld non-item pictures are evicted
- **THEN** it is stored after evicting the oldest unheld non-item pictures needed to make room, and no held picture or item icon is evicted

#### Scenario: A non-item picture that cannot fit does not redownload

- **WHEN** a portrait's or quest picture's GET returns a body that cannot fit without displacing an item icon or held non-item picture
- **THEN** the cache discards that body without changing stored files and sends no other GET for that link for 24 hours, even while the hold stays live or the picture is shown again

#### Scenario: A picture shown during another picture's write is not lost

- **WHEN** an unheld portrait or quest picture is shown while a different non-item picture that needs space is being stored
- **THEN** the shown picture either keeps its file for as long as it is held, or is treated as uncached from the moment it is shown and can start its own GET under the normal request rules

#### Scenario: Eviction keeps a non-item picture's failure wait

- **WHEN** a portrait or quest picture with a cached file and an active 24-hour wait is evicted, and the same link is shown again before the wait ends, including after a restart
- **THEN** it has no picture and no GET is sent for that link until the wait ends

#### Scenario: A larger replacement that cannot fit leaves the old file

- **WHEN** revalidating a portrait or quest picture returns a replacement too large to fit under the disk budget
- **THEN** the matching cached file stays available and Targrid sends no GET for that link for 24 hours
