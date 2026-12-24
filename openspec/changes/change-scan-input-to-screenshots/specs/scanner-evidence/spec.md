# Spec Delta

## Purpose

Show what the latest screenshot contained and distinguish an earlier accepted item from a new miss.

## MODIFIED Requirements

### Requirement: Scanner shows the latest scan's evidence
Scanner SHALL show the result of the most recent accepted scan or, before any scan is accepted, of the latest completed scan, in plain words: the accepted item's name, or a plain-language rejection or failure reason with a candidate only as specified below. Scanner SHALL NOT have a Details section; the scan's codes, scores, title crop, OCR text, candidates and item ID SHALL be shown only in Settings under Diagnostics. The result SHALL survive switching to Map and back.

#### Scenario: Accepted scan
- **WHEN** a scan is accepted for item ID `5449016a4bdc2d6f028b456f` from one screenshot
- **THEN** Scanner shows that item's name, and shows no item ID, pass, marker score, title crop or OCR text

#### Scenario: Rejected scan
- **WHEN** no scan has been accepted and a scan ends rejected `belowSimilarity` with best candidate X at .41
- **THEN** Scanner says the name did not match any item closely enough and shows X labelled not accepted, with no accepted item, no `belowSimilarity` and no `0.41`

#### Scenario: Failed scan
- **WHEN** no scan has been accepted and a scan ends failed with `visionTimeout`
- **THEN** Scanner says reading the item took too long, suggests trying the scan again, and shows no candidate and no `visionTimeout`

#### Scenario: No scan yet
- **WHEN** no scan has completed and none is running
- **THEN** Scanner says "No scans yet" and shows the current folder instruction

#### Scenario: First scan in progress
- **WHEN** the first scan is running
- **THEN** Scanner describes the reading phase and does not also say "No scans yet"

#### Scenario: Navigation keeps evidence
- **WHEN** the user switches from Scanner to Map and back after a scan was published
- **THEN** Scanner shows the same scan's result

#### Scenario: Newer accepted scan replaces the shown one
- **WHEN** scan 1 is accepted for item A and later scan 2 is accepted for item B
- **THEN** Scanner shows item B's name and no longer shows item A's

### Requirement: A later unaccepted scan is shown as a note
When the latest published scan is rejected or failed and an earlier scan was accepted, Scanner SHALL keep showing the accepted scan's result and SHALL show, above it, a note that the last scan was not accepted. The note SHALL give that scan's plain-language rejection or failure reason and recovery text, with a candidate only where allowed. Its OCR text, marker score and code SHALL be shown only in Settings under Diagnostics.

#### Scenario: Rejection after an accepted item
- **WHEN** scan 1 is accepted for item A and scan 2 then ends rejected `belowSimilarity` with OCR text `FILTERBYITEM` and best candidate C
- **THEN** Scanner still shows item A's name, and a note gives the plain reason and C labelled not accepted, and no evidence text contains `belowSimilarity` or `FILTERBYITEM`

#### Scenario: Crop and timings after a rejection
- **WHEN** scan 1 is accepted for item A and scan 2 then ends rejected
- **THEN** Scanner shows no title crop and no stage timing, and Settings' Diagnostics, once expanded, shows item A's title crop and scan 2's timings labelled with scan 2's number

#### Scenario: Failure after an accepted item
- **WHEN** scan 1 is accepted for item A and scan 2 then fails with `imageDecodeFailed`
- **THEN** Scanner still shows item A's name, and the note gives the unusable-image headline and next step followed by `The item below is from an earlier screenshot.`, with no candidate or code

#### Scenario: Accepted again
- **WHEN** a note is shown for a rejected scan and a newer scan is accepted
- **THEN** the note is gone and the newer scan's name is shown

### Requirement: Scan evidence panel is visible without scrolling
On the Scanner, scan evidence SHALL be a section of the main column that follows Why and Prices, as the scanner-workspace capability places it, and SHALL scroll with the column rather than inside a frame of its own. On a desktop window (at least 1100 logical pixels wide) of 870 logical pixels or more in height, with an item selected and ordinary single-line needs, its title SHALL be on screen with the column unscrolled. On every width the section SHALL follow the shared answer Scanner answer block, with screenshot folder selection under Game files.

#### Scenario: Desktop window
- **WHEN** Scanner is shown in a 1660 by 870 logical pixel window with an item that has up to three requirement rows
- **THEN** the Scan evidence title is on screen with the main column unscrolled, below Why and Prices

#### Scenario: Short desktop window
- **WHEN** Scanner is shown in a 1100 by 720 logical pixel window with a scan phase, a note and an accepted scan, at a text scale large enough that the column's content is taller than the window
- **THEN** the detail sections share one scroll, every Scan evidence line can be scrolled into view, and nothing overflows

#### Scenario: Narrow window
- **WHEN** Scanner is shown in a 900 logical pixel wide window
- **THEN** Scan evidence comes after the Scanner answer block, Why and Prices, with no configuration controls above the answer

### Requirement: Scanner workspace omits configuration rail
Scanner SHALL present its working evidence without the legacy manual/configuration rail. Top search SHALL provide item selection and the top bar SHALL provide the game mode choice. Data refresh, local progress and screenshot folder controls SHALL remain reachable from the status bar or Settings.

#### Scenario: Scanner functions remain reachable without the old rail
- **WHEN** Scanner is shown with the legacy left panel removed
- **THEN** no duplicated mode/status/manual-search instructions occupy its workspace, and top search, mode chip, status bar and Settings retain item selection, mode authority, refresh, local progress and screenshot folder controls

#### Scenario: No folder selected
- **WHEN** the screenshot folder is unset
- **THEN** the empty evidence points to Game files, and no folder picker or scan switch appears above the answer

## ADDED Requirements

### Requirement: One instruction and one reading phase

The binding reference for changed regions is Mastermind `designs/targrid-m15-scan-ui/mockup.html` and `decisions.md` §§1–8 at `d6b168e830d8c8ff6e809bf0b642186f257d1c2f`. Use existing theme roles in both rooms. Scan evidence SHALL show the subtitle `Latest screenshots · shows what was read, never a keep/sell call`. Use the 1240 × 230 and 560 × 230 reference crops, not a fixed content height. In dark mode use canvas #0c0c0e, 16 px insets, Geist 13/1.45 regular, heading and outcome headline weight 600, ink #e8e6e1, subtitle 11.5 weight 500 secondary #aaa69f, then a 1 px #ffffff12 divider with 8 px above and below. Let text wrap in the shared scroll. While anything waits or runs show `Checking the screenshot…` once, with no wider phase. Otherwise before the first result show `No scans yet` and the following ordinary accessible text, updated as status changes:

| Screenshot status | Second line |
|---|---|
| `disabled` | `Choose your screenshot folder in Settings, under Game files.` |
| `missing` | `Targrid can't find your screenshot folder. Check it in Settings, under Game files.` |
| `error` with failure `folder` or none | `Targrid can't open your screenshot folder. Check it in Settings, under Game files.` |
| Everything else | `Open an item's inspect window in Tarkov, then take a screenshot.` |

#### Scenario: First check
- **WHEN** the first eligible screenshot is being read
- **THEN** only the phase appears below the divider, not empty instructions

#### Scenario: Folder changes before first result
- **WHEN** status moves from disabled through missing and folder error to watching
- **THEN** the second line immediately follows the table each time without navigation; a file error is not a folder error

### Requirement: Screenshot outcomes and next steps

Scanner SHALL use these exact rows for both a standalone result and a note above an earlier item. Where allowed, show the existing candidate line (best name followed by ` (not accepted)`, otherwise `No candidate`). Where none is allowed omit the whole line. Do not name a possible item from a multi-window picture. Only a genuine eligible catalog match refusal can create a correction or Map notice. The first four rows use ordinary ink, never warning or error colour.

| Outcome | Headline | Next step | Candidate line | Short label in `labels.dart` |
|---|---|---|---|---|
| No inspect window | `No item in the latest screenshot` | `Open an item's inspect window, then take a screenshot.` | none | `no item in the screenshot` |
| Several inspect windows | `More than one inspect window is open` | `Close the others, then take another screenshot.` | none | `more than one inspect window` |
| Name covered or cut off | `The item's name is covered or cut off` | `Show the whole name, then take another screenshot.` | none | `item name covered or cut off` |
| Unusable image | `The latest screenshot couldn't be opened` | `Take another screenshot.` | none | `screenshot couldn't be opened` |
| `belowSimilarity`, `ambiguous`, `titleTooShort`, `uiChrome` | `Latest screenshot not recognised: {short label}` | `Take another screenshot or pick the item by name.` | as today | unchanged |
| `emptyCatalog`, `catalogUnavailable` | `Latest screenshot not recognised: {short label}` | `Refresh item data in Settings, then take another screenshot.` | none | unchanged |
| Any other failure | `Latest screenshot not recognised: {short label}` | `Take another screenshot. If this keeps happening, restart Targrid.` | none | unchanged |

For `scaleOutOfRange` use `screenshot size not supported`; for `markerPeaksOverflow` use `too many possible item windows`. Both take the last row, never the first, without a candidate or offer. After the next step, only if retaining an earlier accepted item, add `The item below is from an earlier screenshot.` then the divider and its name.

#### Scenario: No item after success
- **WHEN** a map screenshot follows Sample component
- **THEN** the first row is followed by the earlier-item sentence, rule and Sample component, with no candidate

#### Scenario: Unsupported picture or peak overflow
- **WHEN** either specific job refusal has a generic no-marker wrapper
- **THEN** its own last-row headline and restart advice appear, never the no-item text

#### Scenario: Several inspections first
- **WHEN** two windows are detected with no earlier success
- **THEN** only the second row headline and next step appear below the divider, without any item name or earlier-item sentence

## REMOVED Requirements

### Requirement: Scanner shows the live scan switch and status

**Reason**: No live switch, key, trigger pass or capture state exists in the application.
**Migration**: Use Screenshots to reach Game files and Scan evidence to see the result.

### Requirement: Scan phase is visible, including fallback

**Reason**: No live switch, key, trigger pass or capture state exists in the application.
**Migration**: Use Screenshots to reach Game files and Scan evidence to see the result.

### Requirement: Footer shows the live scan state

**Reason**: No live switch, key, trigger pass or capture state exists in the application.
**Migration**: Use Screenshots to reach Game files and Scan evidence to see the result.

### Requirement: Scanner shows the scan hotkey and lets the user rebind it

**Reason**: No live switch, key, trigger pass or capture state exists in the application.
**Migration**: Use Screenshots to reach Game files and Scan evidence to see the result.
