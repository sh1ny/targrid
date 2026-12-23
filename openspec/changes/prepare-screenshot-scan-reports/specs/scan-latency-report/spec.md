## MODIFIED Requirements

### Requirement: The report reads timing log files over a UTC window
The report SHALL read one or more timing log files given on the command line, such as `scan-timings.jsonl` and `scan-timings.1.jsonl`, and SHALL count only lines whose `utc` lies in the requested window: at or after `--since` and before `--until`, either bound optional. A line that is not a JSON object, has no integer `v` of 2, 3 or 4, or has no valid `utc` SHALL be skipped and counted by reason. A file that cannot be read SHALL stop the report with an error naming it.

#### Scenario: Two files, one window
- **WHEN** the report reads both log files with `--since 2026-10-21T18:00:00Z` and the files hold 40 lines in that window and 900 before it
- **THEN** the report counts 40 lines and reports 900 outside the window

#### Scenario: Malformed and unknown lines
- **WHEN** the window holds a truncated line, a line with `"v":1` and 30 valid v3 lines
- **THEN** the report counts 30 lines and reports one skipped as malformed and one as an unsupported version

#### Scenario: Missing file
- **WHEN** a named log file does not exist
- **THEN** the report exits non-zero with an error naming that file and writes no report

#### Scenario: Screenshot window edges
- **WHEN** one valid v4 line ends at the lower bound and another at the upper bound
- **THEN** only the first contributes and the second counts as outside the window

### Requirement: Only v3 lines with recording off drive verdicts
Mouse and hotkey verdicts SHALL be computed only from v3 lines whose `recording` is false. Lines with `recording` true SHALL be excluded and counted. v2 lines SHALL be summarised in a separate section using proxies, the targeted pass's last stage for fallback underway and `published` for decided, each figure marked as a proxy, and SHALL never change a verdict. The separate screenshot verdict SHALL use only v4 lines.

#### Scenario: Recording-on lines excluded
- **WHEN** the window holds 50 v3 lines with recording off and 12 with recording on
- **THEN** the trigger verdicts use the 50 lines, and the report states 12 lines excluded for recording

#### Scenario: Only v2 lines
- **WHEN** the window holds only v2 lines
- **THEN** every trigger verdict is `indeterminate` with reason "no v3 lines", and the v2 section shows its proxy figures marked as proxies

#### Scenario: Mixed generations
- **WHEN** a window of v2 and v3 logs also contains v4 samples
- **THEN** the mouse and hotkey figures, verdicts, proxies and recording exclusions match those for the same window without v4, and none enters the screenshot sample

## ADDED Requirements

### Requirement: Screenshot timing lines

A screenshot timing line SHALL contain integer `v` 4, answer processing end `utc`, `end` (`accepted`, `rejected` or `failed`), boolean `futureSave` and an `ms` object. Include only reached `received`, `vision`, `matching` and `total` values as finite, nonnegative, nondecreasing milliseconds from file save. No path, item ID, OCR text, candidate, error detail, image or trigger data belongs in these lines. The report SHALL count malformed lines without echoing their contents.

#### Scenario: Normal line
- **WHEN** a decision is applied at 201 ms with stages at 84, 190 and 196 ms
- **THEN** a v4 `accepted` line has `futureSave` false and `ms` equal to `{"received":84,"vision":190,"matching":196,"total":201}`

#### Scenario: No usable origin or decision
- **WHEN** a save is in the future or an accepted result has no applied decision
- **THEN** the future save has `futureSave` true and empty `ms`, while an otherwise timed but unapplied acceptance omits `total`; both count by end but give no sample

#### Scenario: Inconsistent timing
- **WHEN** a line claims a future save with any times, lacks receipt for a normal save, includes a negative or reversed stage, includes matching without vision, lacks vision or matching for a timed acceptance, or omits Total for a timed rejection or failure
- **THEN** it counts as malformed and supplies no sample

### Requirement: Separate screenshot latency figure

For in-window v4 lines the report SHALL show counts by end, future saves and timed acceptances without decisions. Sample every present Total once across accepts, refusals and failures. Both JSON and table SHALL show N, nearest-rank p50 and p95, max, the 300 ms target and verdict. Below 20 samples give `indeterminate`; otherwise pass at or below 300 ms and fail above. This measures file save to answer, not trigger latency.

#### Scenario: Boundary with a slow outlier
- **WHEN** 18 answers take 100 ms, a refusal takes 300 ms and a failure takes 600 ms
- **THEN** N is 20, p50 is 100, p95 is 300, max is 600 and the verdict is `pass`

#### Scenario: Over target or short of evidence
- **WHEN** the nineteenth value rises to 301 ms, or the set instead has only 19 samples
- **THEN** the first set fails and the second is indeterminate with its actual N and measured percentiles
