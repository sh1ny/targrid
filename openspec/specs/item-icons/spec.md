# item-icons Specification

## Purpose
Shows each item's own icon from tarkov.dev on the decision card and on history rows. Icons are downloaded only when an item is shown, kept in a bounded local cache and revalidated rarely, so tarkov.dev sees about one request per item.

## Requirements

### Requirement: Icon links come only from the catalog and only from assets.tarkov.dev

The catalog SHALL keep an item's `iconLink` only when it is an HTTPS URL on host `assets.tarkov.dev` with no query, fragment, port or user info. tarkov.dev's shared `unknown-item-icon` placeholder SHALL count as no picture. Any other link SHALL be dropped without rejecting the item or the catalog.

#### Scenario: A valid asset link is kept

- **WHEN** a catalog item has `iconLink` `https://assets.tarkov.dev/5447a9cd4bdc2dbd208b4567-icon.webp`
- **THEN** the normalized item's icon link is that URL

#### Scenario: A link on another host, scheme or with a query is dropped

- **WHEN** a catalog item's `iconLink` is `http://assets.tarkov.dev/x-icon.webp`, `https://example.com/x-icon.webp` or `https://assets.tarkov.dev/x-icon.webp?v=2`
- **THEN** the normalized item has no icon link, and the item and the catalog still load

#### Scenario: The unknown-item placeholder means no picture

- **WHEN** a catalog item's `iconLink` is `https://assets.tarkov.dev/unknown-item-icon.jpg`
- **THEN** the normalized item has no icon link

#### Scenario: An item id that is unsafe in a file name writes nothing outside the cache folder

- **WHEN** a shown item's id is `../../x` or contains a backslash or `:`, and its icon link is valid
- **THEN** its icon is cached under a name that does not contain the id, and no file outside the icon folder is created, renamed or deleted

#### Scenario: A malformed link value is dropped

- **WHEN** a catalog item's `iconLink` is a number, an empty string or not a parseable URL
- **THEN** the normalized item has no icon link, and the catalog still loads

### Requirement: Stored catalogs from before icon links still load

A stored catalog projection written before icon links existed SHALL still load, with no icon link on any item. Its catalog schema and normalizer versions SHALL stay unchanged.

#### Scenario: An older projection loads without icons

- **WHEN** Blackgrid opens a stored catalog projection whose items have no `iconLink` key
- **THEN** the catalog loads with its items, and every item has no icon link

#### Scenario: The next refresh adds icon links

- **WHEN** a catalog refresh commits after an older projection was loaded
- **THEN** the active projection's items carry their accepted icon links

### Requirement: Icons download only for shown items

Blackgrid SHALL request an item's icon only while the visible Scanner answer block or Map card, a visible history row, or a visible row of the open Collector checklist shows that item and the item has an icon link. It SHALL NOT prefetch icons in bulk, for catalog items not shown, or for an item with no icon link.

#### Scenario: Showing an uncached item downloads its icon once

- **WHEN** the visible Scanner answer block or Map card shows an item with an icon link and no cached icon
- **THEN** exactly one GET is sent to that icon link, and the icon is shown after it completes

#### Scenario: A catalog refresh downloads nothing

- **WHEN** a catalog with 5,000 items that have icon links is committed and no item is shown
- **THEN** no icon request is sent

#### Scenario: An item without a picture sends no request

- **WHEN** the visible Scanner answer block or Map card shows an item with no icon link
- **THEN** no icon request is sent, and the generic icon is shown

#### Scenario: A hidden answer does not request an icon
- **WHEN** the current item changes while Quests or Settings is open
- **THEN** the hidden answer requests no icon; only a visible answer, a visible history row or a visible Collector checklist row can request one

#### Scenario: Only visible Collector rows request icons
- **WHEN** the Collector checklist is open with some rows scrolled fully out of view, or is collapsed
- **THEN** only rows that intersect the visible area request icons, and a collapsed list requests none

### Requirement: One download per item at a time

At most one icon request SHALL be in flight for an item at a time, however many places show it. Every place that shows the item SHALL receive the result of that one request.

#### Scenario: The card and a history row share one download

- **WHEN** the visible Scanner answer block and a visible history row show the same uncached item at the same time
- **THEN** exactly one GET is sent, and both show the icon after it completes

#### Scenario: Showing the item again during a download starts no second one

- **WHEN** an item is hidden and shown again while its download is still in flight and still requested elsewhere
- **THEN** no second GET is sent for that item

### Requirement: Cached icons have no time-based expiry

A cached icon SHALL stay usable until the item's icon link changes, until it is evicted for the size budget, or until its file is missing or unreadable. It SHALL NOT expire by age. When the icon link changes, Blackgrid SHALL download the new link the next time the item is shown and SHALL stop using the old file.

#### Scenario: An old icon is used without a download

- **WHEN** an item's icon was cached 400 days ago, was revalidated 10 days ago and is shown again with the same icon link
- **THEN** the cached icon is shown and no request is sent

#### Scenario: A changed icon link replaces the cached icon

- **WHEN** an item's cached icon came from link A and the current catalog gives link B
- **THEN** one GET is sent to B, the old icon is not shown for this item, and the cached file for A is removed after B is stored, unless B's stored file is the same file

#### Scenario: A missing icon file is downloaded again

- **WHEN** the cache's record for an item exists but its file was deleted
- **THEN** the generic icon is shown and one GET is sent to download it again

### Requirement: Shown icons are revalidated at most every 30 days

When a cached icon is shown and its last successful validation is 30 days old or older, Blackgrid SHALL send one conditional GET with the stored ETag. A `304` SHALL only refresh the validation time. A `200` SHALL replace the icon. The cached icon SHALL stay shown during revalidation and after a failed one.

#### Scenario: Revalidation inside 30 days sends nothing

- **WHEN** a cached icon validated 29 days ago is shown
- **THEN** no request is sent

#### Scenario: An unchanged icon costs a 304

- **WHEN** a cached icon validated 30 days ago is shown and the server answers `304 Not Modified` to `If-None-Match`
- **THEN** the cached icon stays shown, its validation time becomes now, and the icon file is not rewritten

#### Scenario: A changed icon replaces the cached one

- **WHEN** revalidation of a cached icon gets a `200` with a valid image
- **THEN** the new image replaces the cached icon, and its new ETag and validation time are stored

#### Scenario: A 200 with identical bytes keeps the cached file

- **WHEN** revalidation of a cached icon gets a `200` whose body is byte-identical to the cached icon
- **THEN** the icon stays shown, its file is still present, its ETag and validation time are updated, and the next show sends no request

#### Scenario: A failed revalidation keeps the cached icon

- **WHEN** revalidation of a cached icon times out or gets a `500`
- **THEN** the cached icon stays shown and stays cached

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

### Requirement: Icon downloads are bounded

Each icon request SHALL follow no redirect, time out after 15 seconds, and stop reading at 256 KiB. At most 4 icon requests SHALL be in flight at once. A body SHALL be stored only when it is a complete WebP, PNG or JPEG image.

#### Scenario: A redirect is a failure

- **WHEN** an icon request gets a `302` with a `Location` header
- **THEN** the redirect is not followed, nothing is cached, and the item's 24-hour wait starts

#### Scenario: An oversized body is a failure

- **WHEN** an icon response body exceeds 256 KiB
- **THEN** the request is aborted, nothing is cached, and the item's 24-hour wait starts

#### Scenario: A body that is not an image is a failure

- **WHEN** an icon response is `200` with an HTML body
- **THEN** nothing is cached, and the item's 24-hour wait starts

#### Scenario: A hung request times out

- **WHEN** an icon request sends no response for 15 seconds
- **THEN** the request is aborted, nothing is cached, and the item's 24-hour wait starts

#### Scenario: More than four shown items wait their turn

- **WHEN** six uncached items are shown at once
- **THEN** at most four icon requests are in flight at any time, and all six are downloaded once

### Requirement: A download nothing shows any more is cancelled

When every place that requested an item's icon stops showing that item before its download completes, Blackgrid SHALL cancel that download. A cancelled download SHALL store nothing and SHALL NOT start the 24-hour wait.

#### Scenario: A newer scan cancels the older scan's download

- **WHEN** a scan shows item A, A's download is in flight, and a newer scan shows item B before it completes
- **THEN** A's request is aborted, nothing is cached for A, and B's icon is requested

#### Scenario: A cancelled item downloads when shown again

- **WHEN** item A's download was cancelled and A is shown again later
- **THEN** one new GET is sent for A

#### Scenario: A download still shown elsewhere is not cancelled

- **WHEN** the shown answer moves from item A to item B while a visible history row still shows A
- **THEN** A's download continues and its icon is shown in the history row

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

### Requirement: An interrupted icon write leaves no partial icon

Blackgrid SHALL show only complete, stored icon files. A file left by an interrupted download or write, or a file the cache does not record, SHALL be removed the next time the cache starts. It SHALL never be shown.

#### Scenario: A crash mid-write leaves nothing shown

- **WHEN** Blackgrid stops after writing part of an icon and restarts
- **THEN** the partial file is removed, the item shows the generic icon, and one GET is sent when it is shown

#### Scenario: Stray files are removed at start

- **WHEN** the icon folder holds a file the cache has no record for
- **THEN** the file is removed when the cache starts

### Requirement: The Scanner answer and Map card show the item's icon

The Scanner answer block and the Map card, in wide and narrow layouts, SHALL show the shown item's icon. It SHALL show the generic item icon while the icon loads, when it failed, when the item has no picture, or when the icon cannot be decoded. Neither SHALL show the `Identity only • no artwork` label.

#### Scenario: Scanner shows the icon

- **WHEN** the Scanner answer block shows an item whose icon is cached
- **THEN** the Scanner answer block shows that icon in place of the generic item icon

#### Scenario: Map's compact card shows the icon

- **WHEN** the Map card shows an item whose icon is cached
- **THEN** the Map card shows that icon next to the item's name

#### Scenario: The generic icon shows while loading or offline

- **WHEN** either answer presentation shows an item whose icon is still downloading or whose download failed
- **THEN** either answer presentation shows the generic item icon

#### Scenario: An undecodable icon falls back

- **WHEN** a cached icon file cannot be decoded as an image
- **THEN** either answer presentation shows the generic item icon and no error

### Requirement: The previous item's icon is never shown for a new item

The icon shown with an item SHALL always be that item's own icon or the generic icon. When the shown item changes, the previous item's icon SHALL NOT be drawn for the new item, even for one frame, including when the previous item's download completes after the change.

#### Scenario: A new scan shows the generic icon until its own icon is ready

- **WHEN** the shown answer showed item A's icon and a newer scan shows uncached item B
- **THEN** the shown answer shows the generic icon until B's icon is ready, then B's icon

#### Scenario: A late download for the old item does not reach the new one

- **WHEN** the shown answer moves from item A to item B and A's download completes afterwards
- **THEN** the shown answer keeps showing B's icon or the generic icon, never A's

### Requirement: History rows show the item's icon

Each Recent item activity row whose item is in the current catalog SHALL show that item's icon, with the same generic fallback as the shown answer. A row whose item is not in the current catalog SHALL show the generic icon and request nothing.

#### Scenario: A row shows its item's icon

- **WHEN** a history row's item is in the current catalog and its icon is cached
- **THEN** the row's leading icon is the item's icon

#### Scenario: A row from another mode stays generic

- **WHEN** a history row's mode differs from the current catalog's mode
- **THEN** the row shows the generic icon and no icon request is sent for it

### Requirement: Item icon requests identify Targrid
Item icon GET requests from the app SHALL use `Targrid/0.1.0` as their `User-Agent`. The product token changes without changing the icon URL, conditional request headers or cache behavior.

#### Scenario: An item icon GET identifies Targrid
- **WHEN** the installed app requests an item icon from tarkov.dev
- **THEN** the request carries `User-Agent: Targrid/0.1.0`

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

### Requirement: Pictures over the decode budget are failures

Before a downloaded picture is stored, and before a stored file is first shown, Targrid SHALL read its width, height and frame count from the image header. It is within budget only when each side is 1 to 2048 pixels, it has 1 to 64 frames, width × height × frames is at most 4,194,304, and its header records agree. Any other picture SHALL be a failed request: nothing is stored and its 24-hour wait starts. This SHALL hold for every picture kind and surface, including ones added later.

#### Scenario: A real-sized picture is stored

- **WHEN** a trader portrait response is a complete 128 × 128 WebP
- **THEN** the picture is stored and shown

#### Scenario: A picture at the limit is stored

- **WHEN** a picture's header claims 2048 × 2048 pixels and one frame
- **THEN** the picture is stored

#### Scenario: A small file claiming huge dimensions is a failure

- **WHEN** an uncached picture's 200 response is a PNG, WebP or JPEG of a few hundred bytes whose header claims 30000 × 30000 pixels
- **THEN** nothing is stored, the portrait keeps its initials or the item its generic icon, and no request for that picture and link is sent for 24 hours

#### Scenario: An animation with too many frames is a failure

- **WHEN** a 200 response is an animated PNG or WebP of 64 × 64 pixels that declares 65 frames, or one whose frames together exceed 4,194,304 pixels
- **THEN** nothing is stored and the picture's 24-hour wait starts

#### Scenario: Contradictory or unreadable headers are failures

- **WHEN** a 200 response has a PNG, WebP or JPEG signature and end marker, but its size header is missing or truncated, a chunk or segment length runs past the body, a frame lies outside the declared canvas, its frame records disagree with its declared frame count, or an extended WebP's image size differs from its canvas
- **THEN** nothing is stored and the picture's 24-hour wait starts

#### Scenario: A rejected replacement keeps the good file

- **WHEN** a cached picture due for revalidation gets a 200 whose new body is over budget
- **THEN** the cached file stays shown and cached, and no request for that picture and link is sent for 24 hours, including after a restart

### Requirement: A stored picture over the decode budget is never shown

Before Targrid shows a stored picture file for the first time while the file is recorded, it SHALL apply the decode budget to the file, reading no more than the picture kind's body limit. A file over budget, larger than that limit, or whose header cannot be read SHALL NOT be shown on any surface, and a held picture SHALL be treated as missing under the download rules.

#### Scenario: A stored file within budget is shown without a request

- **WHEN** Targrid starts and shows a cached portrait whose file is within budget and not due for revalidation
- **THEN** the file is shown and no request is sent

#### Scenario: A stored file over budget is replaced by a download

- **WHEN** Targrid starts with a cached picture file whose header claims 30000 × 30000 pixels, the picture is shown and stays shown, its link is unchanged, it has no active wait and no shared pause is active
- **THEN** the file is not shown, one GET without `If-None-Match` is sent, and if that response is also over budget the picture's 24-hour wait starts

#### Scenario: A stored file over budget during a wait sends nothing

- **WHEN** a cached picture file over budget is shown while that picture and link have an active 24-hour wait
- **THEN** the file is not shown, no request is sent, and the wait is unchanged

#### Scenario: The command palette never shows or downloads a refused file

- **WHEN** the command palette shows an item whose cached icon file is over budget, or larger than 256 KiB
- **THEN** the palette shows the generic icon and no request is sent

#### Scenario: A refused file restored after a failed eviction is not shown

- **WHEN** a held portrait's unchecked file over budget is selected for eviction, the eviction's database write fails, and its record is restored
- **THEN** the portrait keeps its initials

### Requirement: A 304 is accepted only for a conditional request

Targrid SHALL accept a `304 Not Modified` only as the answer to a picture GET that sent `If-None-Match`; a `304` to any other GET SHALL be a failed request with the 24-hour wait. A failed request for a cached picture, over budget or an unsolicited `304`, SHALL keep the matching cached file shown and cached. After a conditional GET's `304` finds its file gone, Targrid SHALL send at most one GET without a validator.

#### Scenario: A 304 to a revalidation keeps the file

- **WHEN** a cached portrait with a stored ETag is due for revalidation and the server answers its conditional GET with `304`
- **THEN** the file stays shown, its validation time becomes now, and no further request is sent

#### Scenario: A 304 to a first download is a failure

- **WHEN** an uncached picture is shown and the server answers its GET, sent without `If-None-Match`, with `304`
- **THEN** nothing is stored, the portrait keeps its initials or the item its generic icon, exactly one GET was sent, and no request for that picture and link is sent for 24 hours

#### Scenario: A 304 to a revalidation without an ETag keeps the file and waits

- **WHEN** a cached picture stored without an ETag is due for revalidation and the server answers its GET, sent without `If-None-Match`, with `304`
- **THEN** the cached file stays shown, exactly one GET was sent, and no request for that picture and link is sent for 24 hours

#### Scenario: A 304 after the file vanished is followed by one plain GET

- **WHEN** a cached picture's file is deleted while its conditional GET is in flight, the picture stays shown with an unchanged link and no shared pause, the server answers `304`, and then answers the following GET without `If-None-Match` with `304` as well
- **THEN** exactly two GETs were sent, and the picture's 24-hour wait starts

#### Scenario: A shared pause holds the plain GET after a vanished file

- **WHEN** a cached picture's file is deleted while its conditional GET is in flight, the server answers `304`, and a shared connection pause is active when the cache would send the plain GET
- **THEN** no plain GET is sent until the pause has ended and the picture is shown again
