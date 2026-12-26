# M2 inspection corpus runner

## Scope

`test/qualification/inspection_corpus_test.dart` (tag `qualification`) runs two full-screenshot qualification checks over user-supplied screenshots:

1. **Labeled corpus comparison (`full screenshots preserve labeled outcomes`):** runs `FixtureScanInput` and `processScreenshotFrame` through a real `VisionService` over the built Release bundle, compares every case strictly against a required `baseline.json`, and fails on any regression, new false positive, failed decode or job, dimension mismatch, missing baseline case, or unbaselined case.
2. **Local shape set (`local shape set distinguishes inspection counts`):** runs a local shape manifest (`BLACKGRID_SHAPE_MANIFEST`) of single-inspection, multi-inspection, and negative screenshots through the same full-screenshot pipeline and checks exact shape counts plus optional provisional per-case IDs.

The corpus and shape screenshots are never committed: they are game screenshots with unresolved redistribution status. Both runs read saved image files only and never touch the game, a game process, or a live window.

The pure parts (corpus and baseline parsing, output-path checks, and strict full-screenshot and provisional comparisons) live in `test/qualification/support/inspection_corpus.dart`. They are unit-tested offline in `test/qualification/inspection_corpus_support_test.dart`, which needs no bundle and runs in `mise run test`.

## Running

Set the required variables for the run you want, then run the tagged test:

| Variable | Meaning |
| --- | --- |
| `BLACKGRID_RELEASE_BUNDLE` | A built Release bundle, for example `build/windows/x64/runner/Release`. |
| `BLACKGRID_CORPUS_DIR` | The labeled corpus directory described below (for the corpus comparison). |
| `BLACKGRID_SHAPE_MANIFEST` | Path to a local shape manifest JSON file outside the repo (for the shape run). |

```powershell
$env:BLACKGRID_RELEASE_BUNDLE = 'build\windows\x64\runner\Release'
$env:BLACKGRID_CORPUS_DIR = 'D:\corpus\inspection'
mise exec -- flutter test --tags qualification test/qualification/inspection_corpus_test.dart
```

With a required variable absent, the corresponding test skips and prints its allowlisted reason before any library is loaded.

Run it only while Escape from Tarkov is not running: the vision worker loads the bundle's native libraries.

## Corpus layout

```text
<BLACKGRID_CORPUS_DIR>/
  corpus.json      required: the cases
  catalog.json     required: the catalog snapshot to match against
  baseline.json    required: reference per-case outcomes
  <images>         PNG files named by the cases, relative to this directory
```

The runner refuses before starting if any input lies inside `out/` or passes through a symbolic link or junction.

### `corpus.json`

```json
{
  "cases": [
    {
      "id": "kit-1080p",
      "image": "kit-1080p.png",
      "client": { "width": 1920, "height": 1080 },
      "kind": "targeted",
      "cursor": { "x": 500, "y": 300 },
      "expected": "5755356824597772cb798962"
    },
    {
      "id": "empty-4k",
      "image": "empty-4k.png",
      "client": { "width": 3840, "height": 2160 },
      "kind": "fullClient",
      "expected": "reject"
    }
  ]
}
```

- `id`: case name, unique without regard to case; uses only letters, digits, `.`, `_` and `-`, starts with a letter or digit, does not end with `.`, and is not a Windows device name such as `CON` or `AUX`.
- `image`: a PNG of the whole game client area, `client.width` by `client.height`.
- `kind`: `targeted` or `fullClient` (legacy manifest field retained for compatibility; the runner processes every case as a full screenshot).
- `cursor`: required in the schema when `kind` is `targeted` and must lie inside `client` (retained for manifest compatibility; not used for cropping).
- `expected`: the catalog item ID that must be accepted, or `reject` when nothing may be accepted.

A malformed corpus (duplicate IDs, an unknown kind, a missing cursor, a cursor outside the client) fails the run with a `FormatException` naming the case.

### `catalog.json`

A `CatalogSnapshot` in the app's own cache format (`CatalogSnapshot.toJson`, schema version 1), read with `CatalogSnapshot.fromJson`. Its `mode` is the game mode the run matches in. Use a snapshot from the app's catalog cache so the item IDs in `expected` are the ones the app would see.

### `baseline.json`

```json
{ "cases": { "kit-1080p": "5755356824597772cb798962", "empty-4k": "reject" } }
```

Reference per-case outcomes: an item ID, or `reject`. Every case in `corpus.json` must appear in `baseline.json`, and every baseline row must appear in the run.

## Pass rules

- **Corpus comparison:** strict per-case comparison. Any lost correct case, new false positive, decode or vision failure (including on a `reject` case), dimension mismatch, missing baseline case, or unbaselined case fails the test, even if aggregate totals improve.
- **Shape run:** verifies exact single, multi-window refusal, and negative counts with zero false finds. When the manifest includes complete provisional labels, every case must match its provisional item ID or exact refusal reason with no duplicates, missing cases, unexpected cases, or failures.

## Existing recordings (retired producer)

Frame recording has been removed from Targrid. The format notes below remain for reading and converting existing session folders already on disk.

- Existing session folders live under `%LOCALAPPDATA%\Targrid\scan-frames\<yyyyMMdd-HHmmss>[-N]\` (or `%LOCALAPPDATA%\Blackgrid\scan-frames\...` from earlier builds).
- Each folder holds `<id>-full.png`, `<id>-targeted.png` and `frames.jsonl`. The id is `<session folder name>-NNNN`, where `NNNN` is the scan number.

### `frames.jsonl`

One JSON object per published scan, appended after its PNGs exist. Version 1 (`v: 1`) has these fields:

- Corpus fields: `id`, `image` (the `<id>-full.png` file name, or null when no whole-client frame exists), `client` (`{width, height}`), `kind` and `cursor` (`{x, y}`, omitted for `fullClient`).
- `captured` (`{left, top, width, height}`): the client-pixel rectangle the full PNG covers; null with `image`.
- Hint fields: `clipped`, `strip` (the `<id>-targeted.png` file name, or null), `outcome` (`accepted`, `rejected` or `failed`), `acceptedId`, `rejectReason`, `failure`, `fullFailure` (why no whole-client frame exists), `text` (the OCR text), `targetedMarkerScore`, `fallbackMarkerScore`, `stripCapturedAtUtc` and `fullCapturedAtUtc`.
- There is no `expected`. Labelling is the user's.

### Mapping to `corpus.json`

1. Keep the lines whose `image` is not null and whose `clipped` is `false`.
2. Copy `id`, `image`, `client`, `kind` and `cursor` into a case, unchanged.
3. Add `expected` from the user's own label: the catalog item ID, or `reject`.
4. Put the PNGs named by `image` beside `corpus.json`. Ids carry the session folder name, so several sessions can be merged into one corpus directory without renaming.

The hint fields are never labels. `outcome`, `acceptedId`, `rejectReason`, `text` and the scores are what the app saw at record time. Copying `acceptedId` into `expected` would make the corpus agree with the app by construction, not independently of it.

### Clipped lines

A line with `clipped: true` is not a valid case as recorded. The runner requires the image size to equal `client`, and the capture is clip-not-pad (ADR-0010), so a clipped image is smaller than the client. `captured` gives the offset of the image inside the client, which a later tool could use to place the cursor; until then, drop those lines or take that screenshot by hand.

### Reading the file

Readers skip an unparseable final line: a crash during an append can leave a partial one. Every other line names PNGs that exist.

### Timings

Timings and timing-log lines from older recording sessions included the pixel copy and the extra whole-client capture after a targeted acceptance, and a click made during that capture could wait up to 500 ms. The latency report still excludes those old `"recording":true` lines, while all new lines write `"recording":false`.
