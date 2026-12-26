# Targrid Changelog

## v0.14.0 - 2026-12-26

Targrid now reads items only from screenshots you take in the game. Open an item's inspect window with the full name visible and take a screenshot, and Targrid reads the saved image from your watched screenshot folder with no switch to turn on. Live scan, mouse scanning, the scan key, frame recording, and the old capture library are gone, while any recordings you already made stay on disk.

**Updating over v0.13.0.** New installs no longer include `blackgrid_capture.dll` or `blackgrid_capture.dll.sha256`, but updating over v0.13.0 leaves both files behind unused. Uninstall Targrid from Windows Settings under Apps, Installed apps and reinstall it to remove them, or extract the ZIP into a fresh folder and discard the old program folder. Your settings, pins, item history, and progress in `%LOCALAPPDATA%\Targrid\` stay in place (#295).

**Known limits**

- The item name must be fully visible in the screenshot (#287, #292).
- Keep one inspect window per screenshot. Targrid refuses screenshots with competing inspect windows (#287, #292).
- Items that share an exact name with another item, such as Weapon case and Medicine case, still require you to choose (#288).
- A screenshot with a saved time in the future blocks later scan results until the PC clock passes that time or Targrid restarts (#296).
- New downloads of the Icebreaker map fail because tarkov.dev removed the artwork this version uses. Icebreaker maps you already downloaded keep working, and the other maps still download.

### Changed

- Scanner reads items from new screenshots saved in the folder configured under Settings, Game files, with no switch to turn on (#287, #292).
- When Targrid cannot match an item from a screenshot, Scan evidence explains what to try next (#292).
- Diagnostics in Settings measures scan times from when the screenshot file was saved (#292).
- Screenshot cleanup leaves files alone while Targrid is reading them (#286).

### Fixed

- Screenshot title matching distinguishes clearly printed model numbers and recognizes rifles with an added name. Items with identical names still ask you to choose (#288).

### Removed

- Live scan, mouse scanning, and the scan key are gone, along with their Settings controls and the old Live scan switch (#292).
- Record scan frames is gone. Recordings you already made stay in the `scan-frames` folder inside `%LOCALAPPDATA%\Targrid\`, and you can delete that folder (#289).
- `blackgrid_capture.dll` and `blackgrid_capture.dll.sha256` are no longer shipped in new installs (#295).

**Full Changelog**: [v0.13.0...v0.14.0](https://github.com/sh1ny/targrid/compare/v0.13.0...v0.14.0)

## v0.13.0 - 2026-12-18

Targrid moves to a single app frame with a labelled left navigation rail, a shared top bar, and a bottom status bar. This release adds a command palette, configurable Map shortcuts, offline What's New notes with an optional daily update check, and a redesigned Quests area with List, Tree views, zoom, next-raid map suggestions, trader portraits, and a Collector checklist.

**Before you upgrade.** Opening an existing profile with this version upgrades your local database (`%LOCALAPPDATA%\Targrid\targrid.sqlite`) from schema 12 to 14 without deleting saved settings, pins, item history, or quest progress (#230, #232). After that upgrade, v0.12.0 can no longer open the profile. Earlier versions also cannot read a wipe once you save a Collector found mark in it, even after you undo that mark (#243). If you want the option to go back to v0.12.0, copy `%LOCALAPPDATA%\Targrid\` before launching this version.

**Known issues**

- Pressing Enter on a map result in Search while a Settings save is still running keeps Search open without explaining why. Wait for the save to finish and try again (#225).
- On a narrow window with the inspector docked at 200% Windows text size, trader requirement labels in Quests Progress may clip (#236).

**Highlights**

- **Single app frame.** A labelled left rail gives direct access to Map, Scanner, Quests, Stats, Import, New, and Settings, while the top bar holds area views, search, raid timers, game mode, and the Inspector button (#221, #248).
- **Command palette and Map shortcuts.** Press `Ctrl K` to search items, quests, maps, and commands, press `?` for the shortcuts sheet, and rebind six Map keys in Shortcuts under Settings (#224).
- **Offline What's New and optional update checks.** Open New in the rail to read release notes for your installed version offline. Turn on Check for updates in General under Settings (off by default) to check GitHub once a day without sending player data (#226).
- **Quests List and next-raid suggestions.** Quests opens on List, which groups quests into Available now, Active, Locked, and Done, adds filters, and ranks maps by open quest work under Next raid (#238).
- **Focused Tree views, zoom, and Collector tracking.** Tree adds Around selected and Kappa path views, zoom and fit controls, trader portraits, and a minimap on wide windows (#240, #245), while Progress adds a Kappa breakdown and a per-wipe Collector checklist (#243).

### Added

- **Command palette.** Press `Ctrl K` or click Search in the top bar to search items, quests, maps, and available commands in one place. Item results show price and verdict before you open them. Picking an item on Map keeps you on Map, and picking one elsewhere opens Scanner (#224).
- **Shortcuts sheet and rebindable Map keys.** Press `?` to open the shortcuts sheet, and use Shortcuts in Settings to rebind six Map actions: Jump to player (`C`), Fit map (`Home`), Floor up (`Page Up`), Floor down (`Page Down`), Toggle Auto floor (`A`), and Focus floor rail (`F`). Single-key shortcuts work only while Targrid has focus and no text field is active (#224).
- **Offline What's New.** Select New in the rail to read the installed version's release notes offline. Its unread dot clears after you open the notes (#226).
- **Optional daily update check.** General in Settings shows the full installed version and adds a Check for updates switch (off by default). When turned on, Targrid checks GitHub once a day without sending player data and lets you open a newer stable release page in your browser from What's New. Targrid never downloads or installs updates (#226).
- **Map empty-marker explanations.** When no markers appear on Map, Targrid states whether the floor has no markers, a category is turned off, or a search or quest filter hid them. Show filters opens the Markers tab without clearing your search (#222).
- **Marker group chips.** Group chips in the Markers tab show or hide all categories in a group at once while keeping individual switches available (#223).
- **Quest counts in the map picker.** The map picker shows how many quests have open work on each map before you switch maps (#250).
- **Game folder checks in Settings.** Settings shows which game folders Targrid uses and how old their newest files are, lets you pick folders with a Windows folder picker alongside typing a path or returning to automatic detection, and flags current problems in the Settings sidebar (#250).
- **Quests List and next-raid ranking.** Quests opens on a List view grouped into Available now, Active, Locked, and Done, with filters for trader, map, and Kappa, plus written lock reasons for locked quests. Next raid ranks maps by how many distinct quests have unfinished required objectives there and separates active quests from quests you need to pick up first (#238).
- **Quest pictures and objective progress.** The quest inspector shows the selected quest's picture when available and any objective progress Targrid has on record (#238).
- **Trader portraits and recorded quest states.** Trader badges in Quests and the Map quest checklist show trader initials until a portrait downloads from `assets.tarkov.dev`, and pair recorded quest states with a ring and written label. Quest search in the command palette keeps initials without downloading portraits (#234).
- **Focused Tree views, zoom, and minimap.** Quest Tree adds Around selected and Kappa path views alongside Whole trader (the default), zoom and fit controls, and a minimap on wide windows that does not cover the graph (#240, #245). Open in List in the quest inspector jumps to the quest's row and focuses it in its status group while keeping compatible filters (#245).
- **Kappa breakdown and Collector checklist.** Progress in Quests displays your player level recorded in Settings, breaks down open Kappa quests by status and first lock reason, and adds a Collector checklist for each game mode and wipe with Undo and Redo on the last changed item. Marking an item found does not record a hand-in and does not change Scanner item advice (#243).

### Changed

- **Single app frame and status bar.** Targrid uses a labelled left rail for Map (`1`), Scanner (`2`), Quests (`4`), Stats, Import, New, and Settings (`,`), with Market (`3`), Hideout (`5`), and Loadout (`6`) reserved for later. The top bar holds area views, search, raid timers, game mode, and Inspector (`I`), and the bottom status bar shows screenshot folder, game log, live scan, and item data status. Selecting a status item opens its matching Settings section, and selecting live scan turns it on or off (#221).
- **Scanner and Map item answers.** Scanner shows the current item answer first. Map shows a dismissible item answer card only while an item is selected and shows a separate notice when a scan needs review. Open in Scanner keeps the current item and Found in raid setting (#221).
- **Compact frame controls and line icons.** The frame, tabs, filter chips, pickers, banners, and Tree zoom buttons use Targrid's line icons and take less space, giving Map and Quests the full workspace width and adding picture placeholders while loading rows fetch images (#248).
- **Number formatting and fonts.** Prices and counts use thousands separators and evenly spaced digits. The map picker, text fields, and list rows use Geist, while standalone titles keep Literata (#218).
- **Empty, loading, and error states.** Empty views across Map, Scanner, Quests, Settings, Stats, and Import explain what they are waiting for and what to do next, and loading lists show still placeholders. Item data errors explain what failed, state whether Targrid kept using your last saved data for the current mode, and offer Refresh to try again (#222).
- **Map inspector and compact map controls.** The Map inspector uses four tabs: Raid (matched extracts and started quest objectives for the selected map), Plan (empty until raid planning is added), Markers, and Pins (showing the saved-pin count for the map) (#223). Map puts four compact actions at the lower right, moves Browse markers into Markers, Add pin into Pins, and Map help into the map picker, and keeps map credits readable on bright and dark artwork (#250).
- **Map artwork fallback notice.** If saved map artwork fails a verification check while a map is open, Targrid keeps the open map on screen and Maps in Settings notes that the previous map is still available (#216).
- **Command palette result layout.** Palette rows place kind and trader labels next to the result name and align prices, verdicts, maps, and key hints on the right (#250).
- **Picture download pause on connection failure.** After a connection failure, Targrid pauses new picture downloads for 60 seconds instead of retrying for every uncached item, while already-cached pictures stay usable (#232).
- **Denser Quests views and clearer inspector.** Quest List rows and the trader list are more compact, and an empty filter lists what is active and lets you relax a choice when doing so restores rows. The quest inspector distinguishes recorded, incomplete, and unrecorded objectives instead of showing unrecorded objectives as zero, and groups quest navigation links below the objectives (#249).
- **Redesigned quest Tree.** Quest Tree uses the same quest states and lock reasons as List, shows trader portraits and written states on quest nodes, and uses a single trader picker that keeps reward match counts per trader (#240). The selected prerequisite path stays highlighted while off-path quests remain readable (#240, #249).
- **Restyled Quests Progress.** Progress places Kappa and Lightkeeper in separate cards, uses the full work area, and shows trader loyalty levels and next-level requirements in a read-only table that marks met player-level requirements while leaving trader standing unchecked. Manual Lightkeeper access controls work as before (#237, #249).

### Fixed

- **Overlapping Settings edits.** Editing a second setting while an earlier Settings save is still running keeps both changes in order, while the rest of Targrid keeps using the saved value until the write finishes (#213).
- **Manual game mode override.** Choosing a game mode manually stays active until the game logs a newer mode report, even when an older log reported another mode. Use game log in the top bar or General in Settings clears a manual override, and the mode menu opens below the mode chip with the active mode marked (#247).
- **Raid timer spacing and Settings sidebar highlight.** The raid timer chip has even spacing so the last value no longer crowds the edge, and Settings highlights the current section as you navigate or scroll (#247).
- **Hidden pin selection and overlapping marker edits.** Leaving a map, deleting a selected pin, or turning off Saved pins clears the pin selection, so the first `Escape` press dismisses an open answer card instead of being blocked by the hidden pin. Changing marker switches or group chips during a save queues the edits in order and applies them to the map once each save finishes (#231).
- **Empty rows in quest Tree.** Quest Tree no longer shows empty rows above some quest chains (#245).
- **Crowded menus in Quests List.** Entries in the Other ideas menu and the narrow-window trader picker now put each name on its own line with its details below in a quieter color and extra spacing between entries so items no longer run together (#253).
- **What's New formatting.** What's New displays the installed version, formats bundled release notes, and includes an All release notes link that opens the GitHub release index only when clicked (#250).
- **Map artwork move retries and failure diagnostics.** When Windows temporarily refuses to move a verified map into place, Targrid retries the move briefly without downloading or verifying the map again. Cancelling a map install lets the active file operation finish before removing unfinished files, and Diagnostics in Settings records the last install failure under Map inputs with the map name and error code and no personal file paths (#251).
- **Oversized catalog images and repeated download retries.** A trader portrait, quest picture, or item icon whose image claims oversized dimensions or too many frames falls back to initials or the generic icon instead of using large amounts of memory, including files cached by earlier versions. A server answering an uncached download with "not modified" no longer causes Targrid to retry without a pause (#277).

**Full Changelog**: [v0.12.0...v0.13.0](https://github.com/sh1ny/targrid/compare/v0.12.0...v0.13.0)

## v0.12.0 - 2026-12-05

Targrid no longer ships with map artwork. On first run, click Download maps to get it from tarkov.dev and GitHub, or do it later under Settings → Maps. Targrid checks every map against pinned hashes. Once a map is ready, it opens offline. Map markers load and refresh before you download the artwork. Targrid caps catalog downloads and checks with the server before downloading data again. No known issues block this release.

Added:
- The Maps section in Settings shows download progress for each map, including Labs, Icebreaker and Labyrinth. (#186)

Changed:
- Windows releases carry the map download instructions and verification data, not the artwork itself. (#187)

Fixed:
- Oversized item data downloads no longer prevent Targrid from using the catalog it already has. (#184)
- Targrid loads saved markers and checks for updates without waiting for map pictures. When a map finishes downloading, it uses the markers for your current mode without a restart. (#205)

## v0.11.0 - 2026-12-03

This is the first release under the Targrid name. Targrid installs separately from Blackgrid and starts fresh; your old Blackgrid data stays in %LOCALAPPDATA%\Blackgrid. It adds quest planning: each trader's quests as a graph, search by quest or reward item, quest states you can set and undo, Kappa, Lightkeeper and trader loyalty progress, and quest updates read from the game logs.

Added:
- Quests area: each trader's quests as a prerequisite graph, with the unlock path of the selected quest highlighted and prerequisites from other traders shown in place. (#156)
- Search for a quest by name, or for an item to see every quest that rewards it. (#156)
- Right-click a quest to mark it started, finished or failed, clear it, or undo the last change. The newest change wins, and the game logs can still update it. (#156)
- Quest corrections can fill gaps in the quest catalog. When an official quest replaces one, its recorded states and undo history stay available. (#164)
- In Quests, choose Progress to see finished and required quests for Kappa and Lightkeeper. Quests with unknown goal flags are counted separately. (#163)
- See your recorded trader loyalty and the next level's player-level and standing requirements. Targrid shows standing as unchecked because it cannot read it yet. (#163)
- Check "I have Lightkeeper access" to record your own access. You can undo it, and it doesn't change any quest states. (#165)

Changed:
- Updated the map vector compiler to 1.3.6 and the XML parser to 7.0.1. (#144)
- Toolchain: Flutter 3.50.1 and Dart 3.14.0, `test` 1.32.0 in both workspace packages, `build_runner` 2.17.1 for code generation, Flutter's official standalone Material package in place of the deprecated SDK import (no widget or layout changes), and a workaround for a Dart AOT compiler crash that leaves capture behaviour unchanged. (#146)
- Scroll the floor list or collapse it to a stepper. Page Up and Page Down change floors, A toggles Auto, and F focuses the floor control. The rail marks the floor from your last position screenshot even when Auto is off. (#148)
- Moving from Blackgrid: Targrid installs separately and starts with no settings, pins, item history or progress copied from Blackgrid. Your old data remains untouched in `%LOCALAPPDATA%\Blackgrid`, including any retired credential files it still contains. The executable is now `targrid.exe`, so update scripts and shortcuts that should launch Targrid; the ZIP and setup filenames start with `Targrid-`. Close Blackgrid before starting Targrid. To remove Blackgrid, uninstall it from Windows **Settings > Apps > Installed apps**, or delete the extracted Blackgrid ZIP folder. (#158)

Fixed:
- Alerts no longer play for log events with timestamps ahead of the PC clock. (#150)
- Auto selects the player's floor as soon as the map is ready, without waiting for another position. (#151)
- Clear the quest items waiting note when map data arrives after the queue starts. (#161)
- Quest availability accounts for trader loyalty, unconfirmed trader conversations, and mutually exclusive quest choices, even when a quest has no player-level or prerequisite gate. (#162)
- Fence's level 0 can be set in Settings when the catalog lists it. (#163)
- Kappa counts finished quests from its listed requirements. Trader loyalty, player level and Collector's item hand-ins are separate. (#165)
- When Lightkeeper's quest requirements are missing, Progress says they're unavailable and the quest inspector shows Lightkeeper membership as unknown. (#165)
- Quest starts, failures and finishes from the backend log count live and on replay. A notification written to both logs counts once. (#166)

## v0.10.0 - 2026-11-25

Blackgrid can now speak alerts for raid events and timers, each with its own switch, a test button and a choice of Windows voice or your own sound. An opt-in setting moves a raid's screenshots to the Recycle Bin when it ends. On the Map, Auto follows floors on more maps, including Reserve and Streets, and choosing a floor fades the ground level. Saved screenshots are read under night vision and on Shoreline, and Terminal transit raids no longer count as Unknown map. Known issue: the quest-items reminder can stay on "waits for data" when map data loads late (#123).

Added:
- Spoken alerts for match found, raid starting, run-through over and scav ready, on by default, each with a switch and a test button in the new Alerts section of Settings. Match found speaks once you join the raid's server, so cancelling matching stays silent. Run-through over is for PMC raids, and scav ready stays silent if your cooldown ends mid-raid. (#121)
- Optional reminders: air filter on and off, check your quest items when the map you queue for has item objectives, and restart failed tasks when you are back in the menus. (#121)
- Voice settings: pick any installed Windows voice, preview it, set speed and volume, or play your own WAV or MP3 file for any alert. (#121)
- Opt-in screenshot cleanup: "Delete a raid's screenshots after it ends" in Settings > Game files moves a raid's screenshots to the Recycle Bin, for raids Blackgrid saw start live. It is off by default, and Settings shows the last result and reports when the setting could not be saved. (#126)
- Cleanup skips replay, stale and duplicate raid endings. Only matching screenshots in the configured folder are selected, none are permanently deleted, and Blackgrid reports moves it could not confirm. (#126)

Fixed:
- Transit and reconnect raids on Terminal and Labyrinth count under their map in Stats, not under "Unknown map". Raids counted before this fix keep their "Unknown map" entry. (#132)
- The Map detects Terminal, and an unrecognised scene no longer erases a raid's known map. (#132)
- Choosing Reserve Bunkers, any Streets floor or any other floor now fades the ground level the way Reserve's upper floors already did, and Labs fades its First Level under the other levels. (#133)
- Map Auto follows floors on multi-floor maps such as Reserve and Streets, using each map's floor heights and area bounds, instead of only on Labs and Icebreaker. You can still choose a floor by hand. (#135)
- Map markers without an assigned floor follow the same floor rules as your position; markers with an assigned floor keep it. (#135)
- Climber’s Trail shows on Shoreline’s ground level, and Admin Basement and Transit to Labyrinth stay on the underground floor. (#141)
- Reading extracts from a saved screenshot no longer joins panel rows when a row number's zero reads as a slashed zero, so Shoreline panels are no longer rejected as ambiguous, and a one-letter fragment no longer matches Transit to Terminal. (#136)
- Exfil panels whose header is dimmed by night vision are read from saved screenshots, without mistaking night-vision scenery for a panel. (#142)

## v0.9.0 - 2026-11-20

Blackgrid now tracks your quest and hideout progress itself, on your own PC. It reads quest events from the game logs, catches up on raids you played while it was closed, and lets you enter or fix anything by hand. Keep/sell advice, the scav timer and the quest markers on the Map all use this local progress, so the progress-site token is gone. The Scanner also reads Found in raid from the item picture.

Added:
- Automatic Yes/No/Unknown Found in raid evidence for each inspection, including pictures with a mastery medal, computed from the same captured pixels as its title. (#109)
- Scan startup verifies the marker and found-in-raid templates together; missing, altered or invalid assets stop recognition explicitly. (#109)
- Blackgrid keeps its own history of your quest, hideout, level and trader progress for each game mode, so changes can be replayed safely and undone. (#110)
- Item data now keeps each mode's tasks (prerequisites, alternatives, trader and level requirements, faction, Kappa and Lightkeeper flags, objectives) and hideout station levels, ready for the upcoming tracker. The data comes from the same tarkov.dev downloads, with no new requests. (#111)
- Task availability rules check player level, trader loyalty, prerequisites (including tasks that must be failed or active), alternative tasks, faction, game mode and edition. Gates that local progress cannot check yet, including unknown trader-requirement lists, are flagged rather than guessed. (#112)
- Task started, failed and finished messages from the game logs are recorded in local progress, per game mode and wipe. (#113)
- Missed log folders are read at startup, outside a raid, so progress catches up after time away. (#113)
- A new "Local progress" section in Settings shows each mode's wipe and can replay game logs from a date or start a new wipe. Both are refused during a raid. Interrupted replays show the original retry date; closing Blackgrid stops replay and requires replaying again from the same date. (#113)
- Settings, Local progress: a Your progress part for entering level, faction, edition, trader loyalty, hideout station levels and quest states by hand, per game mode, with undo and redo of the last change. (#114)
- Map inspector: a Quests panel with your started quests, tickable objectives and +/- counters, with undo. (#116)
- Markers: a Show all quests switch; by default quest markers show only the open objectives of your started quests. (#116)

Changed:
- The targeted screen region includes more of the inspection picture. Returning to the latest scan restores its detected Found in raid value and clears the old manual override. (#109)
- Accepted scans use only the winning inspection's Found in raid reading. Refreshing data preserves its detection and any manual override without changing the recorded acceptance verdict. (#109)
- Found in raid controls show scan or manual provenance on Map and Scanner. Activating the selected segment also establishes a manual override, including an explicit Unknown. (#109)
- Item data downloads now also keep each task's extra game conditions and its availability delay, so the availability rules can see every gate. (#112)
- Keep/sell advice, requirement rows and Flea eligibility use your local progress for the current game mode. Anything not recorded counts as not started, and hideout items count in full until the level is built. (#117)
- The scav timer's hideout bonuses use the station levels in your local progress. (#117)
- The status bar shows Progress for the current mode and opens Settings at Local progress. (#117)

Fixed:
- The "Last scan not accepted — pick the item" block on Map and Scanner shows its search results as wrapping buttons and no longer scrolls inside a small box. (#118)
- The map credit at the bottom left of the Map is brighter and reads "Map creator: <name>". (#118)
- On windows wider than 1920 px, the top bar's timers, Stats, Import and Settings line up with its right edge. (#118)

Removed:
- The progress-site token, its Settings section, Refresh progress and the Use Tracker progress switch. Saved tokens are deleted on first launch. (#117)

## v0.8.5 - 2026-11-11

Blackgrid moves to the Ember look, with a System, Dark and Light theme switch. On Map and Scanner, the verdict, its reason, Found in raid and the prices now sit in one strip under the top bar. The Scanner's main column lists why an item is needed, its Flea, per-slot and trader prices, and the scan evidence, and Recent items is a flat list that never cuts off. Settings opens as a full page, and debug detail moves to a collapsed Diagnostics section there.

Added:
- A System, Dark and Light theme switch in Settings. System follows Windows and is the default. (#97)
- A one-line reason under every verdict, and a tag on the price that says when it was taken and warns once it is over an hour old. (#97)

Changed:
- Blackgrid uses the Ember look: near-black and warm paper surfaces, the Geist and Literata fonts, and one warm accent for the thing you are touching. (#97)
- Each verdict has its own plate: solid green Keep, soft green Keep for later, warm Check / May Need, neutral Flea and Trader, and a dashed Price unavailable. (#97)
- Map and Scanner show item advice, Found in raid and the correction controls directly below the top bar. The raid timers and status actions open the Settings controls for live scan, hotkeys and recording. (#98)
- The top search shows its own results, and you can pick one with the keyboard. Typing alone leaves the current item and history unchanged. (#98)
- The details inspector starts open on wide windows and closed on narrow ones, then remembers your choice. (#98)
- Item advice shows the available prices and how fresh they are, and the strip keeps its height when the content fits. The status bar shows the active scan key, and clicking it opens the matching Settings controls. (#98)
- History rows show the item's picture and the verdict recorded at the time, and keep both across restarts and imports. Older records show an unknown marker, and opening one still works out the current advice. (#98)
- The map fills the main column, with the map picker, Read latest screenshot and the floor control on the map itself. (#100)
- The Map inspector lists this raid's extracts, the markers with their icons, counts and switches, and your pins. (#100)
- Amber marks the selected marker, extract or pin. Quest markers are now lime, loot markers teal and Scav extract names rose. (#100)
- Spawn chances show as whole percentages. (#100)
- The Map no longer shows debug information. The saved-file status lines moved to the collapsed Diagnostics section in Settings. (#100)
- The Scanner and its inspector no longer show scan codes, OCR text, title crops, scores, stage timings, the recent scans list, source URLs, UTC times or record counts. They moved to the Diagnostics section of Settings. (#103)
- A corrected scan's subtitle and the correction offer no longer show the scan number, and the offer no longer shows match scores. (#103)
- Settings opens as a page with sections for General, Live scan, Item and map data, Tracker progress, Game files, Raid timers, Map and Diagnostics. Changes save as you make them, and the folder fields save when you press Enter or leave the field. (#104)
- Stats, Import, Map help, the marker list sheet, the pin editor and the confirm dialogs use the Ember look. Import's file fingerprint and per-record lines sit under a Details toggle. (#104)
- The startup screen shows the full Blackgrid logo with its tagline. (#104)
- On the Scanner, Found in raid sits beside the verdict, the strip shows the full price block, and the main column shows Why, Prices and Scan evidence in place of the inspector accordions. (#105)
- The Check reason names the need that requires a found-in-raid item. (#105)
- The top bar has one Map/Scanner switch, a narrower search, and Stats, Import and Settings as plain text buttons. (#105)

Removed:
- The Scanner's data-sources panel and the item size line. Prices and the status bar show how fresh the data is, and the progress refresh moved to Settings. (#105)

## v0.8.0 - 2026-11-08

The map now names its places and extracts, opens a bubble at each marker, and refreshes its marker data from tarkov.dev without a new release; missing Kollontay and Glukhar locations are restored.

Added:
- Extract and transit names on the map, coloured for PMC, Scav, shared and transit exits. (#86)
- A `?` help button on the map: your position comes from screenshots taken with the game's own screenshot key. (#86)
- Marker bubbles follow pan and zoom, stay inside the map view and support pointer and keyboard dismissal. (#88)
- Marker summaries resolve key and required-item names from already loaded item data; unavailable names are stated rather than shown as IDs. (#88)
- Stage fresh artwork with source and calibration checks and a per-map change report; publish the exact staged candidate separately with interrupted-publication recovery diagnostics. (#91)
- Design context for the coming interface redesign (M8.5): the Ember brand kit, a product record, a before-redesign record of the current interface, and a DESIGN.md that applies Ember to Blackgrid in the "Answer strip" layout. (#93)
- Mode-specific map-data refresh at startup and from Settings, with conditional downloads, a local last-good cache and a labelled bundled fallback. (#94)
- Place names on every map that has them in tarkov.dev's data: drawn behind markers, sized by importance, rotated along roads, shown for the floors you pick and thinned when they would overlap. (#95)

Changed:
- Blackgrid loads a map pack when it can decode the pack's vector format, instead of requiring one exact vector_graphics version, so routine library updates (#83) keep maps working. The bundled maps are rebuilt with the current tools and look the same.
- Zone outlines use their category's colour instead of red. Extract and transit outlines show only while you hover over or select the extract. (#86)
- Keep offline map checks, rebuilds and metadata-only renewal tied to the active generation's frozen calibration, source locks and notices while newer artwork configuration is pending. (#91)
- Successful map-data updates replace marker facts immediately while retaining map navigation, floors, filters and saved pins; marker selection closes when content changes. (#94)
- Shared runtime and offline normalization accepts valid upstream additions, removals, edits and empty collections. Historical floor overrides apply only while reviewed identity and placement assumptions match; artwork, calibration and frozen-source integrity remain separately protected. (#94)
- Markers that refer to the same task, objective or location share its facts instead of copying them. (#94)
- Extreme offscreen geometry no longer interrupts rendering. (#94)
- Map-data availability reflects prepared-pack load failures, and malformed exit aliases are rejected before activation. (#94)

Fixed:
- Equally close overlapping map badges select the topmost visible marker, so boss badges open the boss information rather than an underlying generic spawn. (#88)
- Map navigation shortcuts no longer pan or zoom the map while a marker bubble control has keyboard focus. (#88)
- Removing the current session's application log resets raid input even when the folder is deleted afterward. (#88)
- Long marker names remain readable by scrolling, and untranslated spawn-zone identifiers use readable category labels. (#88)
- Selecting a different marker starts its summary at the top, while updates to the current marker retain its scroll position. (#88)
- Refresh boss and non-boss metadata across all 13 supported maps, restoring the reported Kollontay locations on Streets and Glukhar locations on Reserve with independently audited source-to-pack coverage. (#90)
- Reject malformed boss source facts and missing or ambiguous supported-map identities with source and map diagnostics, while preserving repeated positions and explicit empty coverage. (#90)
- Prevent metadata-only renewal from changing prepared artwork, calibration or reviewed marker floor ownership; keep normal rebuilds offline. (#90)

## v0.7.0 - 2026-11-02

Blackgrid now follows your raid from the game's logs: the Map shows the raid phase, a timer strip shows time in raid, the run-through countdown and the scav cooldown, and a new Stats dialog counts your flea sales and raids per map, kept only on your PC.

Added:
- Each change's proposal carries a `## Release Notes` section, and `release:prepare` builds the release's changelog section from them with a summary you give it (#75)
- `mise run release-notes` prints the draft notes for the next release, and `-- --check <proposal.md>` validates one proposal's section (#75)
- The Map's saved-file inputs show the raid phase (in menus, in queue, match found, raid starting, in raid or raid ended), read from the game's application, backend and push-notification logs. (#76)
- A "Raid logs:" line on the Map reports problems with the backend and push-notification logs, such as a notifications log the game has not written yet, without changing the "Logs:" line. (#76)
- A timer strip under the header, on both Map and Scanner, shows time in raid, the run-through countdown (7:10 by default) and the scav cooldown, counted from the game's log times so a restart of Blackgrid mid-raid keeps them right. (#77)
- The scav cooldown starts when a scav raid ends and uses tarkov.dev's base time, your Fence reputation and the hideout bonuses from your Tracker progress. It is kept per game mode and survives a restart. (#77)
- A "Raid timers" section in Settings turns the timers on or off, chooses which show, and sets the run-through length and your Fence reputation. (#77)
- A Stats dialog, opened from the header, shows the current mode's flea sales (sales, items sold, roubles earned) and raids per map, counted from the game's logs and kept across restarts. Nothing leaves your PC. (#79)
- Clear stats empties every mode's stats after a confirmation; a restart of Blackgrid does not bring the cleared raids and sales back. (#79)

Changed:
- The changelog of every earlier release is rewritten in the new format (#75)

Fixed:
- Factory and The Lab are detected from the game logs during event raids (the `factory_event_preset` and `laboratory_event_preset` scenes). (#76)

Removed:
- git-cliff and `cliff.toml`; `CHANGELOG.md` is no longer regenerated from Git history (#75)

## v0.6.0 - 2026-11-01

Blackgrid is now built, packaged and published without a developer's machine: hosted Windows CI runs every offline gate, a release produces a zip and an installer, and a pushed tag publishes the GitHub Release. The app has its own icon and logo, the source is MIT-licensed, and failures now say what failed while keeping your data.

Added:
- Every pull request and push to main runs analyze, tests, a Release build, the bundle check and the qualification tests on hosted Windows CI (#63)
- A release builds a zip and a per-user installer (unsigned, no admin prompt) with a SHA256SUMS file (#67)
- Pushing a `v` tag builds the Release on CI and publishes a GitHub Release with the zip, installer, checksums and that version's changelog section as notes; `-beta.N` tags are prereleases (#68)
- Blackgrid has its own icon on `blackgrid.exe`, the installer and the uninstall entry, replacing the Flutter default (#69)
- The app header and the startup screen show the Blackgrid hex logo (#70)
- The README opens with a plain-language guide for players
- The source is released under the MIT License

Changed:
- Catalog failures say what failed (no connection, download refused, invalid data or local save failed) and whether earlier item data is still in use, and the Data sources panel shows the message too (#73)
- A preference import with "Replace" no longer changes the live scan switch or the scan hotkey, and "already imported" has its own message (#73)

Fixed:
- Unreadable stored settings, pins or history rows no longer stop Blackgrid from starting; they are skipped or reset to defaults without rewriting the stored data, and a database written by a newer version gets its own message (#73)
- A Tracker response that cannot be parsed keeps your last good progress as out of date, and one bad history row no longer hides all history (#73)

## v0.5.0 - 2026-10-30

Blackgrid now talks to players in plain words, with technical details behind a Details section. Items show their pictures, the map draws its own marker icons, and requirement rows say which craft, trade, task or station they mean.

Added:
- The decision card and recent activity show each item's icon, downloaded from tarkov.dev once and kept in a local cache (#51)
- Every map marker category draws its own Blackgrid-authored icon, with a provenance record for each icon file (#53, #54)
- Requirements and uses rows name their source: a craft shows its product, count, station and level, a barter its offered item and trader level, and optional crafts and barters group after the obligations (#57)
- A collapsed Details section holds scores, margins, timings and other technical information (#58)

Changed:
- The Map rail puts the decision card and Marker preferences first and folds the saved-file inputs into a collapsed section at the bottom (#50)
- Marker preferences is a uniform grid of labelled icon tiles instead of chips with raw category keys (#56)
- Status, reason and error text, times and the import dialog use plain language instead of enum names and UTC timestamps (#58)

Fixed:
- Marker preference tile badges and labels are centred whatever the label length (#59)

## v0.4.0 - 2026-10-20

Blackgrid can now read an item from the game. With live scan on, a click on the inspect window or the scan hotkey reads the item name and drives the decision card, with one-click correction for scans it could not accept. Releases also gained version numbers, tags and a changelog.

Added:
- Releases have SemVer versions with `v` tags, the version is shown in Settings, and local tasks prepare, tag and build a release (#15)
- A Windows capture layer reacts to a mouse release while the game window is in front and copies only the screen region it needs (#18)
- A warm background vision worker keeps text recognition ready, answers the newest request and drops stale results (#22)
- Inspection recognition finds the inspect window's magnifier marker, reads the item title with OCR and matches it to a catalog item (#26)
- A Live scan switch and a Scanner evidence panel show the scan phase, OCR text, candidates and timings, with a full-client fallback pass when the targeted pass is not accepted (#27)
- An opt-in "Record scan frames" switch saves scan images for building a test corpus; it is off at every start (#32)
- An accepted scan becomes the current selection, drives the decision card and is recorded in activity history (#39)
- An unaccepted scan offers its best candidates and a search as one-click corrections (#42)
- A global scan hotkey, F9 by default, can be rebound to F1-F24 or turned off (#45)
- The decision card offers "Back to latest scan" (#46)
- A scan latency report reads the timing log and checks it against the latency targets (#47)

Changed:
- The catalog and Tracker progress refresh on launch and on every mode selection (#44)
- The Map rail shows the shared decision card in place of the "Latest accepted scan" stub, and scanning keeps working with Map open (#46)
- A scan whose best match shares its display name with another item is shown as ambiguous and offers a correction, and correction rows tell same-name variants apart (#47)

Fixed:
- A scan waits for the inspect window to open before capturing, the newest click supersedes an older scan, the last accepted item stays shown, and the footer shows the live scan state (#31)
- Title reading trims the blank margin after the item name, so more titles are read (#35)
- The targeted capture covers the area where the inspect window opens and lists every marker in it (#37)
- Catalog freshness is measured from download time, not from source timestamps (#40)

## v0.1.0 - 2026-10-07

The first baseline: a native Windows app for looking up an item and getting a keep-or-sell recommendation, an offline native map workspace, and the bundled image and text recognition runtime that later scanning builds on.

Added:
- Find real items by name or ID and get a keep-or-sell recommendation with its uncertainty; preferences and item activity survive a restart (#3)
- A native, offline Map with real multilevel artwork for Interchange, Labs and Icebreaker, map markers and your saved pins (#4)
- The Map works on its own for every supported map, with marker search, quest filters, saved log and screenshot inputs, player position and raid exits (#7)
- A native vision runtime bundles OpenCV and Tesseract for reading item names (#9)
- Reproducible, rights-gated qualification tooling and evidence for comparing Blackgrid with the reference companion (#1, #2)
- Automated review is configured for the repository (#5)

Changed:
- Development moved from Compound Engineering to OpenSpec and Specwright (#8, #11)
- The README is rewritten from the current code, and the reference companion is named neutrally with its upstream credited (#12, #13)
- Development and map qualification tests run faster (#6)
