# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| workspace-shell: Answer precedes the workspace | Answer first in both areas | `test/ui/shell_test.dart`, `test/ui/map_answer_card_test.dart` | Area-local inspection; Map opens Scanner without changing the inspection | red |
| workspace-shell: Answer precedes the workspace | No answer in other areas | `test/ui/map_answer_card_test.dart`, `test/ui/shell_test.dart` | Map and Scanner answers stay out of utility dialogs and Settings; Area-local inspection (Quests) | red |
| workspace-shell: Answer precedes the workspace | Missing item and long reason | `test/ui/shell_test.dart` | workspace-shell: Missing item and long reason | red |
| workspace-shell: Answer precedes the workspace | Price and stable normal height | `test/ui/shell_test.dart` | workspace-shell: Price and stable normal height | red |
| workspace-shell: Answer precedes the workspace | Found in raid sits beside the verdict | `test/ui/shell_test.dart` | workspace-shell: Found in raid sits beside the verdict | red |
| workspace-shell: Answer precedes the workspace | Provenance line | `test/ui/shell_test.dart` | workspace-shell: Provenance line | red |
| workspace-shell: Answer precedes the workspace | Provenance age moves on | `test/ui/shell_test.dart` | workspace-shell: Provenance age moves on | red |
| workspace-shell: Answer precedes the workspace | Price block with both prices | `test/ui/shell_test.dart` | workspace-shell: Price block with both prices | red |
| workspace-shell: Answer precedes the workspace | Long reason with Found in raid at 1300px | `test/ui/real_fonts_layout_test.dart` | workspace-shell: Long reason with Found in raid at 1300px | red |
| workspace-shell: Answer precedes the workspace | Price block without a Flea price | `test/ui/shell_test.dart` | workspace-shell: Price block without a Flea price | red |
| workspace-shell: Selection semantics survive the new layout | Selection changes across areas | `test/ui/shell_test.dart` | workspace-shell: Selection changes across areas | red |
| workspace-shell: Selection semantics survive the new layout | History and later rejected scan | `test/ui/shell_test.dart` | workspace-shell: History and later rejected scan | red |
| workspace-shell: Selection semantics survive the new layout | Open in Scanner preserves the inspection | `test/ui/map_answer_card_test.dart` | Map opens Scanner without changing the inspection | red |
| workspace-shell: Selection semantics survive the new layout | Map card dismissal survives a projection change | `test/ui/map_answer_card_test.dart` | dismissal survives FIR, refresh, time and a no-op history close (through import reload) | red |
| workspace-shell: Selection semantics survive the new layout | A new inspection replaces dismissal | `test/application/selection_controller_test.dart`, `test/ui/map_answer_card_test.dart` | only admitted inspections advance the presentation identity; dismissal survives FIR, refresh, time and a no-op history close (then a same-item reinspection) | red |
| workspace-shell: Selection semantics survive the new layout | Closing a history row restores the live item's card | `test/ui/map_answer_card_test.dart` | closing history is a new presentation of the retained manual pick | red |
| workspace-shell: Selection semantics survive the new layout | Closing history opened after a scan | `test/application/selection_controller_test.dart` | only admitted inspections advance the presentation identity | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Wide navigation | `test/ui/shell_test.dart` | workspace-shell: Wide navigation | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Narrow navigation and disabled timers | `test/ui/shell_test.dart` | workspace-shell: Narrow navigation and disabled timers | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Anchored search results and explicit selection | `test/ui/shell_test.dart` | workspace-shell: Anchored search results and explicit selection | green |
| workspace-shell: Top bar keeps navigation and timers reachable | Confirmed item picks lead to a visible answer | `test/ui/app_frame_test.dart` | confirmed item pick from each area, with and without Settings | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Tools reach the right edge on a very wide window | `test/ui/shell_test.dart` | workspace-shell: Tools reach the right edge on a very wide window | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Wide tools alignment | `test/ui/app_frame_test.dart` | header retains usable actions at 640 and 1081 | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Terminal top bar fallback | `test/ui/app_frame_test.dart` | header retains usable actions at 320.0 and 1.5 | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Segmented area switch | `test/ui/app_frame_test.dart` | Quests view controls are in the top bar and follow Ctrl F | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Three segments at 960 pixels | `test/ui/shell_quests_test.dart` | rail shows available areas at 960 pixels | red |
| workspace-shell: Top bar keeps navigation and timers reachable | Areas stay mounted | `test/ui/shell_quests_test.dart` | workspace-shell: Areas stay mounted | green |
| workspace-shell: Inspector preserves the workspace | Docked details | `test/ui/shell_test.dart` | workspace-shell: Docked details | green |
| workspace-shell: Inspector preserves the workspace | Resize with open details | `test/ui/shell_test.dart` | workspace-shell: Resize with open details | red |
| workspace-shell: Inspector preserves the workspace | Scanner history leads the inspector | `test/ui/shell_test.dart` | workspace-shell: Scanner history leads the inspector | green |
| workspace-shell: Inspector preserves the workspace | Initial inspector state follows window width | `test/ui/shell_test.dart` | workspace-shell: Initial inspector state follows window width | green |
| workspace-shell: Inspector preserves the workspace | Map inspector holds working lists | `test/ui/shell_test.dart` | workspace-shell: Map inspector holds working lists | red |
| workspace-shell: Inspector preserves the workspace | Quests without quest data | `test/ui/shell_test.dart` | workspace-shell: Quests without quest data | red |
| workspace-shell: Inspector preserves the workspace | Quests inspector follows the selection | `test/ui/shell_quests_test.dart` | workspace-shell: Quests inspector follows the selection | green |
| workspace-shell: Inspector preserves the workspace | Focus goes to the top layer | `test/ui/app_frame_test.dart` | Escape closes search and then the overlay only | red |
| workspace-shell: Status actions lead to their controls | Settings targets | `test/ui/shell_status_bar_test.dart` | workspace-shell: Settings targets | red |
| workspace-shell: Status actions lead to their controls | Log and map data labels follow their authorities | `test/ui/shell_status_bar_test.dart` | Logs follows its own folder state; Map data names its source without raw failures | red |
| workspace-shell: Status actions lead to their controls | Settings target while the page is open | `test/ui/shell_test.dart` | workspace-shell: Settings target while the page is open | green |
| workspace-shell: Status actions lead to their controls | Progress status words | `test/ui/shell_test.dart` | workspace-shell: Progress status words | green |
| workspace-shell: Status actions lead to their controls | Loading after a mode switch | `test/application/progress_authority_test.dart` | workspace-shell: Loading after a mode switch | green |
| workspace-shell: Status actions lead to their controls | Edit keeps the label | `test/application/progress_authority_test.dart` | workspace-shell: Edit keeps the label | green |
| workspace-shell: Status actions lead to their controls | Progress unavailable | `test/ui/shell_test.dart` | workspace-shell: Progress unavailable | green |
| workspace-shell: Status actions lead to their controls | Failed live scan save | `test/ui/shell_test.dart` | workspace-shell: Failed live scan save | green |
| workspace-shell: Status actions lead to their controls | Status bar presentation and binding | `test/ui/shell_test.dart` | workspace-shell: Status bar presentation and binding | red |
| workspace-shell: Status actions lead to their controls | Status actions do not disappear at enlarged text | `test/ui/shell_status_bar_test.dart` | status actions stay reachable at 1081, 640 and 320 | red |
| workspace-shell: Status actions lead to their controls | Item data age is download age | `test/ui/shell_status_bar_test.dart` | workspace-shell: Item data age is download age | red |
| workspace-shell: The labelled rail switches areas | Active area and keyboard navigation | `test/ui/app_frame_test.dart` | one rail traversal stop, reserved slots and focus after Settings | red |
| workspace-shell: The labelled rail switches areas | Future area and New do not open | `test/ui/app_frame_test.dart` | one rail traversal stop, reserved slots and focus after Settings | red |
| workspace-shell: The labelled rail switches areas | Window and text focus guard single keys | `test/ui/app_frame_test.dart` | frame keys are window-local and leave an editor alone | red |
| workspace-shell: The labelled rail switches areas | Frame keys while Settings is open | `test/ui/app_frame_test.dart` | frame keys are window-local and leave an editor alone | red |
| workspace-shell: The labelled rail switches areas | Dialog and menu own the keys | `test/ui/app_frame_test.dart` | nav-stats, nav-import and top-game-mode own shortcuts until closed | red |
| workspace-shell: Screenshot status names what happened | Watching and reading screenshots | `test/ui/shell_status_bar_test.dart` | workspace-shell: Watching and reading screenshots | red |
| workspace-shell: Screenshot status names what happened | Disabled, missing or not ready | `test/ui/shell_status_bar_test.dart` | workspace-shell: Disabled, missing or not ready | red |
| workspace-shell: Screenshot status names what happened | File and folder failures are distinct | `test/data/screenshot_directory_watcher_test.dart` | oversized file, listing failure, read failure and stat failure report separately | red |
| workspace-shell: Screenshot status names what happened | Watch failure leaves polling without masking status | `test/data/screenshot_directory_watcher_test.dart` | watch failure, missing folder and rebind report separately | red |
| workspace-shell: Screenshot status names what happened | Oversized newest file stays an error across polls | `test/data/screenshot_directory_watcher_test.dart` | oversized newest file does not flash Watching between polls | red |
| workspace-shell: Screenshot status names what happened | A new screenshot folder cannot be resolved | `test/application/map_session_controller_test.dart` | failed folder resolution ends the previous binding and its report | red |
| map-controls: The map takes the main column | Wide and narrow windows | `test/ui/map_workspace_controls_test.dart` | map-controls: Wide and narrow windows | red |
| map-controls: The map takes the main column | Inspector closes over a loaded map | `test/ui/map_workspace_controls_test.dart` | map-controls: Inspector closes over a loaded map | green |
| map-controls: The map takes the main column | Card, notice and map controls share the top band | `test/ui/map_answer_card_test.dart` | answer, notice and Map tools fit at 960, 1081, 1920 and 320 | red |
| map-controls: The map takes the main column | Card beside selected pin actions | `test/ui/map_answer_card_test.dart` | answer, notice and Map tools fit (pin Edit, Remove and Close at 960, 1081 and 1920) | red |
| map-controls: The floor rail exposes floors and stays clear of marker bubbles | More floors than fit | `test/ui/map_floor_rail_test.dart` | a scrolled rail counts both clipped edges | green |
| map-controls: The floor rail exposes floors and stays clear of marker bubbles | All floors fit | `test/ui/map_floor_rail_test.dart` | growing the viewport clears both overflow cues | green |
| map-controls: The floor rail exposes floors and stays clear of marker bubbles | Collapse and expand | `test/ui/map_floor_rail_test.dart` | the compact line retains current floor and Auto | green |
| map-controls: The floor rail exposes floors and stays clear of marker bubbles | The rail disappears and returns | `test/ui/map_workspace_controls_test.dart` | collapse survives switching areas and maps | red |
| map-controls: The floor rail exposes floors and stays clear of marker bubbles | A marker bubble never overlaps the rail | `test/ui/map_answer_card_test.dart` | a marker bubble never overlaps the rail and Escape leaves the rail first | red |
| map-marker-popups: Marker selection opens one bubble | Select a marker | `test/maps/marker_popup_test.dart` | selection by badge browser and accessibility preserves view | green |
| map-marker-popups: Marker selection opens one bubble | Overlapping badges | `test/maps/marker_popup_test.dart` | map-marker-popups: Overlapping badges | red |
| map-marker-popups: Marker selection opens one bubble | Replace selection | `test/maps/marker_popup_test.dart` | selecting another marker replaces the bubble | green |
| map-marker-popups: Marker selection opens one bubble | Stale browser result | `test/maps/marker_popup_test.dart` | stale browser result after content replacement is rejected | green |
| map-marker-popups: Marker selection opens one bubble | No room for even the compact bubble | `test/ui/map_answer_card_test.dart` | no-fit marker uses its read-only summary and stays clearable | red |
| map-marker-popups: Bubble tracks the badge within the viewport | Pan and zoom | `test/maps/marker_popup_test.dart` | pan and zoom track the projected anchor at fixed text size | green |
| map-marker-popups: Bubble tracks the badge within the viewport | Edge or small viewport | `test/maps/marker_popup_test.dart` | edge placements clamp prefer below and tether to anchor | green |
| map-marker-popups: Bubble tracks the badge within the viewport | Long content | `test/maps/marker_popup_quest_test.dart` | long summary content scrolls within viewport | green |
| map-marker-popups: Bubble tracks the badge within the viewport | Free region beside Map floats | `test/ui/map_answer_card_test.dart` | answer, notice and Map tools fit; a marker bubble never overlaps the rail and Escape leaves the rail first | red |
| map-marker-popups: Bubble tracks the badge within the viewport | Bubble uses the top and bottom stack fallback | `test/ui/map_answer_card_test.dart` | fallback bubble suspends displaced controls until Close or Escape | red |
| scan-correction: An unaccepted scan with a title offers a correction | Ambiguous scan with item A shown | `test/ui/scan_correction_card_test.dart` | rejected scan leaves the earlier Scanner answer and history unchanged | red |
| scan-correction: An unaccepted scan with a title offers a correction | Below-similarity scan with nothing shown | `test/ui/scan_correction_card_test.dart` | the offer shows in place of the hint when nothing is selected | green |
| scan-correction: An unaccepted scan with a title offers a correction | Rejections that offer nothing | `test/application/scan_correction_test.dart` | other rejection reasons offer nothing | green |
| scan-correction: An unaccepted scan with a title offers a correction | Failed scan | `test/application/scan_correction_test.dart` | failed scan offers nothing | green |
| scan-correction: An unaccepted scan with a title offers a correction | Empty OCR text | `test/application/scan_correction_test.dart` | empty OCR text offers nothing | green |
| scan-correction: An unaccepted scan with a title offers a correction | Mode changed before publication | `test/application/scan_correction_test.dart` | scan from an older mode offers nothing | green |
| scan-correction: The offer searches the catalog from the scan's text | Words in another order | `test/application/scan_correction_test.dart` | editing the offer text searches without changing the selection | green |
| scan-correction: The offer searches the catalog from the scan's text | Edited text | `test/application/scan_correction_test.dart` | editing the offer text searches without changing the selection | green |
| scan-correction: The offer searches the catalog from the scan's text | No results | `test/ui/scan_correction_card_test.dart` | search results are capped at 8 and an empty search says so | green |
| scan-correction: Picking a correction makes it the current selection | Pick the runner-up | `test/application/scan_correction_test.dart` | picking the runner-up selects it as a correction | green |
| scan-correction: Picking a correction makes it the current selection | Pick from search | `test/application/scan_correction_test.dart` | picking a search result selects it as a correction | green |
| scan-correction: Picking a correction makes it the current selection | FIR from the earlier item | `test/application/scan_correction_test.dart` | correcting to the scanned item resets FIR | green |
| scan-correction: Picking a correction makes it the current selection | History view open | `test/application/scan_correction_test.dart` | a pick closes an open history view | green |
| scan-correction: Picking a correction makes it the current selection | History write fails | `test/ui/scan_correction_card_test.dart` | failed correction history write keeps Scanner advice and reports the error | red |
| scan-correction: A correction stops being current on a mode or session change | Session change after a correction | `test/application/scan_correction_test.dart` | session change retires a correction | green |
| scan-correction: A correction stops being current on a mode or session change | Prices go stale after a correction | `test/application/scan_correction_test.dart` | stale Flea quote downgrades a correction to Check | green |
| scan-correction: A correction is never a new accepted scan | Correction after an accepted scan | `test/application/scan_correction_test.dart` | a correction is never an accepted scan | green |
| scan-correction: A correction is never a new accepted scan | Refresh after a correction | `test/application/scan_correction_test.dart` | refresh after a correction records nothing new | green |
| scan-correction: Only the newest offer is current | Newer offer | `test/application/scan_correction_test.dart` | a newer offer replaces the older one | green |
| scan-correction: Only the newest offer is current | Accepted scan clears the offer | `test/application/scan_correction_test.dart` | an accepted scan clears the offer | green |
| scan-correction: Only the newest offer is current | Failure keeps the offer | `test/application/scan_correction_test.dart` | a later failure keeps the offer | green |
| scan-correction: Only the newest offer is current | Manual selection clears the offer | `test/application/scan_correction_test.dart` | manual selection clears the offer | green |
| scan-correction: Only the newest offer is current | Closing a history view keeps the offer | `test/application/scan_correction_test.dart` | closing a history view keeps the offer | green |
| scan-correction: Only the newest offer is current | Dismiss | `test/application/scan_correction_test.dart` | dismiss clears only the offer | green |
| scan-correction: Only the newest offer is current | Session change | `test/application/scan_correction_test.dart` | session change clears the offer | green |
| scan-correction: Only the newest offer is current | Re-notification | `test/application/scan_correction_test.dart` | a dismissed offer is not offered again | green |
| scan-correction: A stale pick changes nothing | Offer replaced before the pick | `test/application/scan_correction_test.dart` | a pick from a replaced offer changes nothing | green |
| scan-correction: A stale pick changes nothing | Item removed by a catalog refresh | `test/application/scan_correction_test.dart` | a pick of an item no longer in the catalog changes nothing | green |
| scan-correction: A stale pick changes nothing | Mode changed before the pick | `test/application/scan_correction_test.dart` | a pick after a mode change changes nothing | green |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | Offer on Map with no current item | `test/ui/map_answer_card_test.dart` | notice alone resolves to a new inspection | red |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | Offer on Map | `test/ui/map_answer_card_test.dart` | pending review is independent and Escape dismisses the newest visible float | red |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | Navigation keeps the offer | `test/ui/map_answer_card_test.dart` | pending review is independent and Escape dismisses the newest visible float (then Open in Scanner) | red |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | Notice dismissal belongs to one scan | `test/ui/map_answer_visibility_test.dart` | dismissal is per inspection and per offer, never per item | red |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | Escape dismisses one Map float at a time | `test/ui/map_answer_card_test.dart` | pending review is independent and Escape dismisses the newest visible float | red |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | Dismissing a focused float returns focus to the Map | `test/ui/map_answer_card_test.dart` | Tab enters the card after floors and Escape prefers the focused card | red |
| scan-correction: Scanner shows the correction offer and Map shows a review notice | An offer resolves to a new inspection | `test/ui/map_answer_card_test.dart` | notice alone resolves to a new inspection | red |
| scan-correction: The offer uses the Scanner answer block scroll bar | Full offer on a 1080p window | `test/ui/scan_correction_card_test.dart` | scan-correction: Full offer on a 1080p window | red |
| scan-correction: The offer uses the Scanner answer block scroll bar | Results wrap as buttons | `test/ui/scan_correction_card_test.dart` | scan-correction: Results wrap as buttons | green |
| scan-correction: The offer uses the Scanner answer block scroll bar | No results still says so | `test/ui/scan_correction_card_test.dart` | scan-correction: No results still says so | green |
| scan-correction: The offer uses the Scanner answer block scroll bar | Short window keeps the strip limit | `test/ui/scan_correction_card_test.dart` | scan-correction: Short window keeps the strip limit | red |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | Return after a manual selection | `test/ui/latest_scan_card_test.dart` | latest-accepted-scan: Return after a manual selection | red |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | Return closes history | `test/ui/latest_scan_card_test.dart` | Back to latest scan closes history only on Scanner | red |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | Return resets FIR | `test/application/selection_controller_test.dart` | showScan restores detected FIR and drops previous overrides | green |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | Return restores unknown evidence | `test/application/selection_controller_test.dart` | showScan restores immutable unreadable evidence | green |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | No action while the latest scan is shown | `test/ui/latest_scan_card_test.dart` | no Back action while the latest scan is shown | red |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | No action without a latest scan | `test/ui/latest_scan_card_test.dart` | no Back action without or after clearing a latest scan | red |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | Stale return is refused | `test/application/selection_controller_test.dart` | showScan refuses a stale epoch, mode or missing item | green |
| latest-accepted-scan: The Scanner answer block can return to the latest scan | Map does not offer a return action | `test/ui/latest_scan_card_test.dart` | latest-accepted-scan: Map does not offer a return action | red |
| latest-accepted-scan: Map shows accepted scans in its answer card | No separate panel | `test/ui/latest_scan_card_test.dart` | latest-accepted-scan: No separate panel | red |
| latest-accepted-scan: Map shows accepted scans in its answer card | Scan accepted with Map open | `test/ui/latest_scan_card_test.dart` | latest-accepted-scan: Scan accepted with Map open | red |
| latest-accepted-scan: Map shows accepted scans in its answer card | Scan fenced with Map open | `test/ui/latest_scan_card_test.dart` | a fenced scan with Map open changes nothing | red |
| scan-decisions: An accepted scan becomes the current selection | Accepted scan replaces a manual selection | `test/ui/latest_scan_card_test.dart` | latest-accepted-scan: Scan accepted with Map open | red |
| scan-decisions: An accepted scan becomes the current selection | Manual selection after a scan | `test/application/selection_controller_test.dart` | manual selection after a scan stays after refresh | green |
| scan-decisions: An accepted scan becomes the current selection | Accepted scan while a history row is open | `test/application/selection_controller_test.dart` | accepted scan closes an open history row into the live mode | green |
| scan-decisions: An accepted scan becomes the current selection | Accepted scan after a correction | `test/application/scan_correction_test.dart` | accepted scan after a correction replaces it | green |
| scan-decisions: Unaccepted scans never change the selection | Rejected scan with a candidate | `test/application/scan_decision_feed_test.dart` | rejected scan with a candidate changes nothing | green |
| scan-decisions: Unaccepted scans never change the selection | Failed scan after an accepted one | `test/application/scan_decision_feed_test.dart` | failed scan keeps the scanned item and its FIR | green |
| scan-decisions: Each accepted scan is consumed once | Refresh after an accepted scan | `test/application/scan_decision_feed_test.dart` | refresh after an accepted scan records nothing new | green |
| scan-decisions: Each accepted scan is consumed once | Unrelated notification | `test/application/scan_decision_feed_test.dart` | notification without a new accepted scan keeps the manual item | green |
| scan-decisions: Accepted scans are recorded in history as scans | Two scans of the same item | `test/application/selection_controller_test.dart` | new same-item scan drops override and uses new detection | green |
| scan-decisions: Accepted scans are recorded in history as scans | History write fails | `test/application/selection_controller_test.dart` | failed scan history write keeps the decision with an error | green |
| scan-decisions: Scan advice shows its age and stops being current on a mode or session change | Prices go stale after a scan | `test/application/selection_controller_test.dart` | detected-Yes Flea snapshot and history survive price ageing to Check | green |
| scan-decisions: Scan advice shows its age and stops being current on a mode or session change | Mode changes after a scan | `test/application/scan_decision_feed_test.dart` | mode change retires the scan and records nothing | green |
| item-icons: Icons download only for shown items | Showing an uncached item downloads its icon once | `test/ui/item_icon_surfaces_test.dart` | item-icons: Showing an uncached item downloads its icon once | red |
| item-icons: Icons download only for shown items | A catalog refresh downloads nothing | `test/application/app_services_item_icons_test.dart` | committing a catalog with icon links sends no icon request | green |
| item-icons: Icons download only for shown items | An item without a picture sends no request | `test/application/item_icon_cache_test.dart` | an item with no icon link stays generic and sends nothing | green |
| item-icons: Icons download only for shown items | A hidden answer does not request an icon | `test/ui/item_icon_surfaces_test.dart` | hidden areas under Settings or Quests do not lease answer icons | red |
| item-icons: One download per item at a time | The card and a history row share one download | `test/ui/item_icon_surfaces_test.dart` | Scanner answer and visible history share one download | red |
| item-icons: One download per item at a time | Showing the item again during a download starts no second one | `test/application/item_icon_cache_test.dart` | two leases on one item share one request | green |
| item-icons: A download nothing shows any more is cancelled | A newer scan cancels the older scan's download | `test/application/item_icon_cache_test.dart` | releasing the last lease aborts without a wait | green |
| item-icons: A download nothing shows any more is cancelled | A cancelled item downloads when shown again | `test/application/item_icon_cache_test.dart` | a cancelled item sends one new request when acquired again | green |
| item-icons: A download nothing shows any more is cancelled | A download still shown elsewhere is not cancelled | `test/application/item_icon_cache_test.dart` | releasing one of two leases keeps the download | green |
| item-icons: The previous item's icon is never shown for a new item | A new scan shows the generic icon until its own icon is ready | `test/ui/item_icon_test.dart` | switching item shows generic until the new icon is ready | green |
| item-icons: The previous item's icon is never shown for a new item | A late download for the old item does not reach the new one | `test/ui/item_icon_test.dart` | a late completion for the old item never draws on the new one | green |
| item-icons: History rows show the item's icon | A row shows its item's icon | `test/ui/item_icon_surfaces_test.dart` | a history row shows its item's cached icon | green |
| item-icons: History rows show the item's icon | A row from another mode stays generic | `test/ui/item_icon_surfaces_test.dart` | a history row from another mode stays generic and acquires nothing | green |
| item-icons: The Scanner answer and Map card show the item's icon | Scanner shows the icon | `test/ui/item_icon_surfaces_test.dart` | Scanner decision card shows the cached item icon in wide and narrow layouts | red |
| item-icons: The Scanner answer and Map card show the item's icon | Map's compact card shows the icon | `test/ui/item_icon_surfaces_test.dart` | Map compact decision card shows the cached item icon | red |
| item-icons: The Scanner answer and Map card show the item's icon | The generic icon shows while loading or offline | `test/ui/item_icon_test.dart` | shows the generic icon while loading and after a failure | green |
| item-icons: The Scanner answer and Map card show the item's icon | An undecodable icon falls back | `test/ui/item_icon_test.dart` | an undecodable file shows the generic icon without an error | green |
| verdict-presentation: One plate per verdict | Each verdict has its style | `test/ui/verdict_plate_test.dart` | each verdict has its plate style in both rooms | red |
| verdict-presentation: One plate per verdict | Verdicts differ without colour | `test/ui/verdict_plate_test.dart` | Keep, Flea and Price unavailable differ by fill and border | red |
| verdict-presentation: One plate per verdict | No plate is drawn in the accent | `test/ui/verdict_plate_test.dart` | no plate uses accent or accent-text | red |
| verdict-presentation: Price on the Flea and Trader plates | Flea plate with its price | `test/ui/verdict_plate_test.dart` | Flea plate shows its gross price in ink | red |
| verdict-presentation: Price on the Flea and Trader plates | A plate whose verdict has no price | `test/ui/verdict_plate_test.dart` | plates without a price show only the word | green |
| verdict-presentation: Price on the Flea and Trader plates | Map price fallback does not change the verdict | `test/ui/shell_test.dart` | Map price projects ₽21,800, ₽9,400 or No price without a second verdict price | red |
| verdict-presentation: One-line verdict reason | Keep names the need that decided it | `test/domain/verdict_reason_test.dart` | Keep names the first actionable need with its count | green |
| verdict-presentation: One-line verdict reason | Keep shows a large count | `test/domain/verdict_reason_test.dart` | Keep groups a large remaining quantity | green |
| verdict-presentation: One-line verdict reason | Keep with an unknown count | `test/domain/verdict_reason_test.dart` | Keep with an unknown count has no number | green |
| verdict-presentation: One-line verdict reason | Keep for later names the future need | `test/domain/verdict_reason_test.dart` | Keep for later names the first future need | green |
| verdict-presentation: One-line verdict reason | Check names the first open question | `test/domain/verdict_reason_test.dart` | Check with only found in raid open names it | green |
| verdict-presentation: One-line verdict reason | Check picks questions in a fixed order | `test/domain/verdict_reason_test.dart` | Check names the first open input in the fixed order | green |
| verdict-presentation: One-line verdict reason | Check wording for each open input | `test/domain/verdict_reason_test.dart` | Check wording for each open input | green |
| verdict-presentation: One-line verdict reason | Found in raid unknown outranks the needs it leaves open | `test/domain/verdict_reason_test.dart` | found in raid outranks an unresolved found-in-raid need | green |
| verdict-presentation: One-line verdict reason | Found in raid unknown names the first need that requires it | `test/domain/verdict_reason_test.dart` | Found in raid unknown names the first need that requires it | green |
| verdict-presentation: One-line verdict reason | Needs that do not apply are skipped | `test/domain/verdict_reason_test.dart` | Needs that do not apply are skipped | green |
| verdict-presentation: One-line verdict reason | Found in raid unknown with no need that requires it | `test/domain/verdict_reason_test.dart` | Check with only found in raid open names it | green |
| verdict-presentation: One-line verdict reason | Flea and Trader compare the prices | `test/domain/verdict_reason_test.dart` | Flea compares gross prices with the best trader | green |
| verdict-presentation: One-line verdict reason | Trader for each way the engine reaches it | `test/domain/verdict_reason_test.dart` | Trader wording for each engine path | green |
| verdict-presentation: One-line verdict reason | Flea with no trader offer | `test/domain/verdict_reason_test.dart` | Flea with no trader offer | green |
| verdict-presentation: One-line verdict reason | Price unavailable | `test/domain/verdict_reason_test.dart` | Price unavailable wording | green |
| verdict-presentation: One-line verdict reason | A long reason at the narrowest card | `test/ui/real_fonts_layout_test.dart` | Scanner reason wraps at its narrowest answer width | red |
| verdict-presentation: One-line verdict reason | Compact Map plate has no reason line | `test/ui/map_answer_card_test.dart` | compact Map plate carries no reason; Scanner still shows it | red |
| verdict-presentation: Price freshness tag | Current prices | `test/ui/freshness_tag_test.dart` | fresh tag reads Prices and time | red |
| verdict-presentation: Price freshness tag | Stale prices | `test/ui/freshness_tag_test.dart` | stale tag uses warning style | red |
| verdict-presentation: Price freshness tag | Unknown or future price time | `test/ui/freshness_tag_test.dart` | missing or future price time reads price time unknown | red |
| verdict-presentation: Price freshness tag | The tag turns stale while shown | `test/ui/freshness_tag_test.dart` | tag turns stale on the age notify with a fake clock | red |
| verdict-presentation: Price freshness tag | No tag when the Flea price cannot matter | `test/ui/freshness_tag_test.dart` | no tag on the price row | red |
| verdict-presentation: Price freshness tag | Trader price has no quote age on Map | `test/ui/map_answer_card_test.dart` | trader quote on Map has no age even if a Flea price exists | red |
| scanner-workspace: Scanner main column sections | Wide window places Why beside Prices | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Wide window places Why beside Prices | red |
| scanner-workspace: Scanner main column sections | Narrow window stacks the sections | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Narrow window stacks the sections | red |
| scanner-workspace: Scanner main column sections | No bordered card | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No bordered card | green |
| scanner-workspace: Why lists the item's needs | Needs for a selected item | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Needs for a selected item | green |
| scanner-workspace: Why lists the item's needs | A large still-needed total | `test/ui/scanner_workspace_test.dart` | scanner-workspace: A large still-needed total | green |
| scanner-workspace: Why lists the item's needs | No item or unavailable item data | `test/ui/scanner_workspace_test.dart` | scanner-workspace: No item or unavailable item data | green |
| scanner-workspace: Why lists the item's needs | Warning that repeats the found-in-raid question | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Warning that repeats the found-in-raid question | green |
| scanner-workspace: Why lists the item's needs | Recording stopped | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Recording stopped | red |
| scanner-workspace: Why lists the item's needs | Needs unknown | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Needs unknown | green |
| scanner-evidence: Scan evidence panel is visible without scrolling | Desktop window | `test/ui/shell_test.dart` | scan evidence panel is fully on screen at 1660x870 | red |
| scanner-evidence: Scan evidence panel is visible without scrolling | Short desktop window | `test/ui/shell_test.dart` | short Scanner details share one scroll below the answer | red |
| scanner-evidence: Scan evidence panel is visible without scrolling | Narrow window | `test/ui/shell_test.dart` | narrow Scanner keeps evidence after the answer, Why and Prices | red |
| scanner-evidence: Unaccepted scan evidence never produces a recommendation | Accepted scan drives the decision card | `test/ui/scanner_workspace_test.dart` | scanner-workspace: Accepted scan | green |
| scanner-evidence: Unaccepted scan evidence never produces a recommendation | Rejected scan with a best candidate | `test/application/scan_decision_feed_test.dart` | rejected scan with a candidate changes nothing | green |
| scanner-evidence: Scanner workspace omits configuration rail | Scanner functions remain reachable without the old rail | `test/ui/shell_test.dart` | scanner-evidence: Scanner functions remain reachable without the old rail | red |
| settings-page: Settings opens as a page | Open and go back | `test/ui/settings_page_shell_test.dart` | settings-page: Open and go back | red |
| settings-page: Settings opens as a page | Inspector hidden while open | `test/ui/settings_page_shell_test.dart` | settings-page: Inspector hidden while open | red |
| settings-page: Settings opens as a page | Switch area from Settings | `test/ui/settings_page_shell_test.dart` | settings-page: Switch area from Settings | red |
| settings-page: Settings opens as a page | Choose the area Settings was opened from | `test/ui/settings_page_shell_test.dart` | settings-page: Choose the area Settings was opened from | red |
| settings-page: Settings opens as a page | Item search from Settings | `test/ui/settings_page_shell_test.dart` | settings-page: Item search from Settings | red |
| settings-page: Settings opens as a page | Escape with an unsaved invalid edit | `test/ui/settings_page_shell_test.dart` | settings-page: Escape with an unsaved invalid edit | green |
| settings-page: Settings opens as a page | Map keys while Settings is open | `test/ui/settings_page_shell_test.dart` | settings-page: Map keys while Settings is open | red |
| settings-page: Settings opens as a page | Escape with a valid edit | `test/ui/settings_page_shell_test.dart` | settings-page: Escape with a valid edit | green |
| settings-page: Settings opens as a page | Scan while Settings is open | `test/ui/settings_page_shell_test.dart` | settings-page: Scan while Settings is open | red |
| settings-page: Settings opens as a page | Settings action while open | `test/ui/settings_page_shell_test.dart` | settings-page: Settings action while open | red |
| settings-page: Settings opens as a page | Back to Quests | `test/ui/settings_page_shell_test.dart` | settings-page: Back to Quests | green |
| settings-page: Settings opens as a page | Settings Back and Escape return focus | `test/ui/settings_page_shell_test.dart` | settings-page: Settings Back and Escape return focus | red |
| settings-page: General, Live scan and Map sections | Game mode | `test/ui/settings_page_test.dart` | settings-page: Game mode | red |
| settings-page: General, Live scan and Map sections | Scan key refused | `test/ui/settings_page_test.dart` | settings-page: Scan key refused | green |
| settings-page: General, Live scan and Map sections | Live scan unavailable | `test/ui/settings_page_test.dart` | settings-page: Live scan unavailable | green |
| settings-diagnostics: Main windows keep diagnostic detail out of normal use | Accepted scan on the Scanner | `test/ui/shell_test.dart` | main windows show no diagnostic detail for an accepted scan | red |
| settings-diagnostics: Main windows keep diagnostic detail out of normal use | Rejected scan with a correction offer | `test/ui/shell_test.dart` | main windows show no diagnostic detail beside a correction offer | red |
| settings-diagnostics: Main windows keep diagnostic detail out of normal use | Corrected scan subtitle | `test/ui/scan_correction_card_test.dart` | a picked correction is titled and aged as not accepted | green |
| local-stats: The Stats dialog shows the current mode's stats | Stats for the current mode | `test/ui/shell_test.dart` | rail Stats opens the current mode's dialog | red |
| local-stats: The Stats dialog shows the current mode's stats | Empty stats | `test/ui/stats_dialog_test.dart` | empty mode shows no raids or flea sales message | green |
| local-stats: The Stats dialog shows the current mode's stats | Mode not known yet | `test/ui/stats_dialog_test.dart` | an unknown mode says stats show once the mode is known | green |
| local-stats: The Stats dialog shows the current mode's stats | Mode changes while open | `test/ui/stats_dialog_test.dart` | a mode change while open shows the other mode | green |
| local-stats: The Stats dialog shows the current mode's stats | New sale while open | `test/ui/stats_dialog_test.dart` | a new sale while open raises the shown count | green |
| raid-timers: Timers show in one chip in Targrid's window only | All timers on in a raid | `test/ui/raid_timer_strip_test.dart` | chip shows all three entries on Map and Scanner | red |
| raid-timers: Timers show in one chip in Targrid's window only | Counting run-through warns in ink | `test/ui/raid_timer_strip_test.dart` | counting run-through is warning ink in both rooms | red |
| raid-timers: Timers show in one chip in Targrid's window only | Long raid | `test/domain/raid_timers_test.dart` | durations from an hour use h:mm:ss | green |
| raid-timers: Timers show in one chip in Targrid's window only | Timers off | `test/ui/raid_timer_strip_test.dart` | timers off takes no slot | red |
| raid-timers: Timers show in one chip in Targrid's window only | Only the scav cooldown chosen | `test/ui/raid_timer_strip_test.dart` | only the chosen entry shows | red |
| raid-timers: Timers show in one chip in Targrid's window only | Last raid and unknown scav values | `test/ui/raid_timer_strip_test.dart` | Last raid and unknown scav values keep their label and reason | red |
| raid-timers: Timers show in one chip in Targrid's window only | All three entries survive compaction | `test/ui/real_fonts_layout_test.dart` | all three enabled timers fit in one chip at 960 pixels | red |
| raid-timers: Timers show in one chip in Targrid's window only | The interim chip opens settings | `test/ui/raid_timer_strip_test.dart` | activating the interim clock opens Raid timers | red |
| quest-tree: Search finds quests and reward items | Quest result in another trader | `test/application/quest_tree_controller_test.dart` | quest-tree: Quest result in another trader | green |
| quest-tree: Search finds quests and reward items | Item result | `test/application/quest_tree_controller_test.dart` | quest-tree: Item result | green |
| quest-tree: Search finds quests and reward items | No match | `test/application/quest_tree_controller_test.dart` | quest-tree: No match | green |
| quest-tree: Search finds quests and reward items | Item that no quest rewards | `test/application/quest_tree_controller_test.dart` | quest-tree: Item that no quest rewards | green |
| quest-tree: An invalid graph is an error only in Quests | Cycle in the data | `test/ui/shell_quests_test.dart` | quest-tree: Cycle in the data | red |
| quest-tree: An invalid graph is an error only in Quests | Data fixed by a refresh | `test/ui/shell_quests_test.dart` | quest-tree: Data fixed by a refresh | red |
| quest-tree: Quests has a Progress view | Switch views and return | `test/ui/quests/quest_progress_test.dart` | Progress shows goals and loyalty and preserves the Tree selection and scroll | red |
| quest-tree: Quests has a Progress view | Missing catalog | `test/ui/quests/quest_progress_test.dart` | Progress does not show facts from an earlier mode or wipe | green |
| quest-tree: Quests has a Progress view | Unreadable progress with catalog data | `test/ui/quests/quest_progress_test.dart` | read failure leaves catalog counts and names the failure (false) | green |
| quest-tree: Quests has a Progress view | The graph cannot be drawn | `test/ui/quests/quest_progress_test.dart` | invalid Tree does not hide Progress | green |
| quest-tree: Quests has a Progress view | Graph error and unreadable progress | `test/ui/quests/quest_progress_test.dart` | read failure leaves catalog counts and names the failure (true) | green |
| player-facing-text: Times are shown in local time | History row time | `test/ui/history_panel_test.dart` | scanner-workspace: Relative ages | green |
| player-facing-text: Times are shown in local time | Earlier day | `test/ui/history_panel_test.dart` | player-facing-text: Earlier day | green |
| player-facing-text: Times are shown in local time | Missing flea quote time | `test/ui/freshness_tag_test.dart` | missing or future price time reads price time unknown | red |
| player-facing-text: Times are shown in local time | No UTC time in the inspector | `test/ui/shell_test.dart` | the Scanner inspector shows no UTC time | green |

## 1. Frame, navigation and focus

- [x] 1.1 Add failing shell checks for the labelled rail, short and wide top bars, the Quests view tabs, confirmed pick destinations, the mode and timer chips, Settings entry points and focus, and the inspector. Test the window focus guard with focused and unfocused view events from the widget binding. Verify A1 with the shipped-font measurement at 960 × 720 before relying on a one-line full-timer layout. Run the corresponding workspace-shell, raid-timers, settings-page, quest-tree and local-stats rows.
- [x] 1.2 Build the measured frame and one set of window-local actions. Keep area state mounted, move Tree and Progress to the top bar, move Stats and Import to the rail, and put the existing Map lists in interim inspector tabs backed by session state. Verify tab retention across inspector close and area changes. Keep existing search and timer calculations. Confirm C1, C2, C4 and C6 against ADR-0066 and run the group 1 red and carried tests to green.

## 2. Screenshot watcher and status bar

- [x] 2.1 Add failing watcher and widget tests for readable, missing and inaccessible directories, stream failure, stale rebinding, each file error, the read age and the destination of each status action. Use fixture files, a watched stream controlled by the test and one injected clock per case. Cover a persistent file error across polls and replacement of a previous binding on resolution failure. Prove the failure is about status publication or layout, not test timing.
- [x] 2.2 Publish typed screenshot status and polling from the watcher and project it in the new status bar. Keep catalog age independent of Flea freshness, and keep the mode refresh, local progress and scan pipeline on their existing authorities. Record C11 in workspace-shell and confirm C9 and C12 in the current text and theme specs. Run watcher, session, scoped shell, status and Settings tests.

## 3. Scanner answer and Map floats

- [x] 3.1 Add failing selection, Scanner answer and Map card tests. Cover every inspection admission, no new inspection for FIR, refresh or no-op history close after import, an actual history close from a manual item or an accepted scan, same-item reinspection, Scanner-only correction and return actions, both Map floats and their Escape order, price projection, icon leases, the read-only no-fit marker summary and the Map geometry cases. Test float visibility and dismissal permutations in `map_answer_visibility_test.dart`, and test control focus and geometry at widget level. Use fixture-fed Map states without live game activity. Run the named red tests before changing those behaviors.
- [x] 3.2 Put the answer block first on Scanner and remove the global strip. Expose the inspection counter with C7 documented. Give Map the answer card and independent pending-review notice, C3 and C5 in ADR-0066 and C8 in scan-correction. Share existing verdict, provenance, freshness and icon logic without moving the decision or history writers. Run selection, correction, accepted-scan, Scanner, verdict, freshness and icon tests.
- [x] 3.3 Place Map floats and marker bubbles from the same measured geometry. Assert both dimensions of the fit check, control and keyboard reachability, Tab from the floor deck to the item card then the notice, floor-first Escape, focused or latest-float Escape, selected-pin actions, fallback and no-fit cases. Publish the no-fit summary outside layout or build, and notify only when it changes. Run the Map layout, marker popup and floor rail tests against small fixtures and the approved real-font sizes.

## 4. Integration verification

- [x] 4.1 Run the applicable shell, Map, Scanner, Quests and status test files together on the pinned Flutter version. Run the project analyze and offline gates only after the gaming check, or use CI for those heavy checks when the runner executes the same gates on the same head. Validate the OpenSpec change and release notes. Confirm C10 against ADR-0066 and record that the in-play verification belongs to the owner at M13 close.

The offline gate passed on Flutter 3.50.2: no analyzer issues, 4,079 app tests and 165 progress package tests. Strict OpenSpec validation and the release-notes check passed. The shell opens its sheets, menus and dialogs in Targrid's own window (ADR-0066 C10). In-play comparison with the mockups remains unverified; the owner checks it at M13 close.

## Workflow follow-up

- Pass Claude pre-ship review; ship and watch the PR as KintsugiBot, with the configured sh1ny review requests. After fix pushes, request the additional review from sh1ny as required by the assignment.
- Archive and sync on the PR branch after reviewer and CI gates. Verify the archive head's CI and report it ready without merging.
