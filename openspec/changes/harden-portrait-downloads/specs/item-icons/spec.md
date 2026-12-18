# Spec Delta

## ADDED Requirements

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
