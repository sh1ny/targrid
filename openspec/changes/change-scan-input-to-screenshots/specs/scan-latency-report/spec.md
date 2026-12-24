# Spec Delta

## Purpose

Report screenshot save-to-answer latency separately from the historical trigger figures.

## MODIFIED Requirements

### Requirement: Screenshot timing lines

A screenshot timing line SHALL contain exactly these five top-level fields: integer `v` 4, answer processing end `utc`, `end` (`accepted`, `rejected` or `failed`), boolean `futureSave` and an `ms` object. Include only reached `received`, `vision`, `matching` and `total` values as finite, nonnegative, nondecreasing milliseconds from file save. No path, item ID, OCR text, candidate, error detail, image or trigger data belongs in these lines. The report SHALL count malformed lines without echoing their contents.

#### Scenario: Normal line
- **WHEN** a decision is applied at 201 ms with stages at 84, 190 and 196 ms
- **THEN** a v4 `accepted` line has `futureSave` false and `ms` equal to `{"received":84,"vision":190,"matching":196,"total":201}`

#### Scenario: No usable origin or decision
- **WHEN** a save is in the future or an accepted result has no applied decision
- **THEN** the future save has `futureSave` true and empty `ms`, while an otherwise timed but unapplied acceptance omits `total`; both count by end but give no sample

#### Scenario: Inconsistent timing
- **WHEN** a line claims a future save with any times, lacks receipt for a normal save, includes a negative or reversed stage, includes matching without vision, lacks vision or matching for a timed acceptance, or omits Total for a timed rejection or failure
- **THEN** it counts as malformed and supplies no sample

#### Scenario: Extra data
- **WHEN** a valid v4 line also has an unknown field, a path or a droppedLines count, even null
- **THEN** the reader counts it once as malformed, echoes no payload and takes no sample; historical v2 and v3 treatment is unchanged
