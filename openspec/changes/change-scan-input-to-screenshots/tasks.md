# Tasks

## Test map

| Requirement | Scenario | Test file | Test name | State |
|---|---|---|---|---|
| screenshot-intake → Wait before reading another picture | Burst during a slow answer | test/application/scan_input_test.dart | watcher waits before the next payload and protects the batch | green |
| screenshot-intake → Wait before reading another picture | Invalidation during a wait | test/application/scan_input_test.dart | folder replacement or removal releases unread names | green |
| screenshot-intake → Wait before reading another picture | File disappears while waiting | test/application/scan_input_test.dart | folder replacement or removal releases unread names | green |
| screenshot-scan-input → Shared owned image path | Matching sources | test/application/scan_input_test.dart | held input and fixture submit only owned pixels | green |
| screenshot-scan-input → Shared owned image path | Invalid image | test/application/scan_input_test.dart | held input and fixture submit only owned pixels | green |
| screenshot-scan-input → Single inspect window | Intact header away from center | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Inspection among containers | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Competing headers | test/data/vision/inspection_job_test.dart | refuses competing or incomplete headers | green |
| screenshot-scan-input → Single inspect window | Incomplete title or match tie | test/data/vision/inspection_job_test.dart | refuses competing or incomplete headers | green |
| screenshot-scan-input → Single inspect window | No inspection | test/data/vision/inspection_job_test.dart | searches beyond the center band | green |
| screenshot-scan-input → Single inspect window | Insufficient evidence | test/application/scan_input_test.dart | preserves job refusals and worker failures | green |
| screenshot-scan-input → Single inspect window | Same evidence on different paths | test/application/scan_input_test.dart | only screenshot matching recovers supported titles | green |
| screenshot-scan-input → Independent offline comparison | Correct gains mask a regression | test/qualification/inspection_corpus_support_test.dart | gains cannot offset new errors | green |
| screenshot-scan-input → Independent offline comparison | Missing evidence | test/qualification/inspection_corpus_support_test.dart | gains cannot offset new errors | green |
| screenshot-scan-input → Independent offline comparison | Provisional identity check | test/qualification/inspection_corpus_support_test.dart | provisional IDs cannot trade places | green |
| screenshot-scan-input → Independent offline comparison | Same count conceals a regression | test/qualification/inspection_corpus_support_test.dart | gains cannot offset new errors | green |
| screenshot-scan-input → Pending encoded byte measurement | A burst waits for the reader | test/application/scan_input_test.dart | pending bytes exclude the active head | green |
| screenshot-scan-input → Pending encoded byte measurement | A folder change discards pending work | test/application/scan_input_test.dart | rebind drops only waiting bytes | green |
| screenshot-scan-input → Receipt precedes queueing | Reader falls behind | test/application/scan_input_test.dart | queued receipts survive mode and session changes | green |
| screenshot-scan-input → Receipt precedes queueing | Late older file | test/application/scan_input_test.dart | delivery order does not rewrite save or receipt | green |
| screenshot-scan-input → Receipt precedes queueing | Folder changes mid-read | test/application/screenshot_report_test.dart | abandoned work never publishes a timing | green |
| screenshot-scan-input → Distinct screenshot explanations | No inspection on a map or trader screenshot | test/ui/labels_test.dart | empty inspection has screenshot wording only offline | green |
| screenshot-scan-input → Distinct screenshot explanations | Several windows | test/ui/labels_test.dart | two windows name neither item | green |
| screenshot-scan-input → Distinct screenshot explanations | Broken title strip | test/ui/labels_test.dart | covered title is not a catalog tie | green |
| screenshot-scan-input → Distinct screenshot explanations | Decoder rejects the file | test/ui/labels_test.dart | unreadable image hides decoder details | green |
| screenshot-scan-input → Distinct screenshot explanations | Genuine catalog tie | test/application/screenshot_report_test.dart | a real tie keeps its own candidates | green |
| screenshot-scan-input → One report per current screenshot | Correct item and evidence | test/application/screenshot_report_test.dart | fixture and intake report the same winner | green |
| screenshot-scan-input → One report per current screenshot | Reader cannot start or finish | test/application/screenshot_report_test.dart | reader faults survive conversion and release | green |
| screenshot-scan-input → One report per current screenshot | Missing catalog or failed matching | test/application/screenshot_scanner_test.dart | matching takes one current index and keeps missing-index evidence | green |
| screenshot-scan-input → One report per current screenshot | Other recognition refusals | test/application/screenshot_report_test.dart | preserves raw refusals without matching | green |
| screenshot-scan-input → One report per current screenshot | Current delivery in the application | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| scan-pipeline → Timing log is bounded and never blocks scanning | Rotation | test/data/scan_timing_log_test.dart | rotates before passing maxBytes | green |
| scan-pipeline → Timing log is bounded and never blocks scanning | Disk stalled | test/data/scan_timing_log_test.dart | v4 overflow never decorates the next line | green |
| scan-pipeline → Timing log is bounded and never blocks scanning | Log folder not writable | test/data/scan_timing_log_test.dart | open failure sets unavailable and later appends retry | green |
| scan-pipeline → Screenshots are the only application input for automatic scans | Upgrade and repeated initialization | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| scan-pipeline → Screenshots are the only application input for automatic scans | Other launch paths | test/data/capture/capture_source_audit_test.dart | every app route excludes trigger and capture activation | red |
| scan-pipeline → Serial delivery and publication | Healthy burst | test/application/screenshot_scanner_test.dart | serial startup loss and close settle once without replay | green |
| scan-pipeline → Serial delivery and publication | Worker lost in a burst | test/application/screenshot_scanner_test.dart | serial startup loss and close settle once without replay | green |
| scan-pipeline → Serial delivery and publication | Shutdown during startup | test/application/screenshot_scanner_test.dart | serial startup loss and close settle once without replay | green |
| scan-pipeline → Matching uses the current catalog index | Catalog loaded | test/application/screenshot_scanner_test.dart | matching takes one current index and keeps missing-index evidence | green |
| scan-pipeline → Matching uses the current catalog index | Catalog replaced mid-scan | test/application/screenshot_scanner_test.dart | matching takes one current index and keeps missing-index evidence | green |
| scan-pipeline → Matching uses the current catalog index | No catalog | test/application/screenshot_scanner_test.dart | matching takes one current index and keeps missing-index evidence | green |
| scan-pipeline → Matching uses the current catalog index | Index build fails | test/application/screenshot_scanner_test.dart | matching takes one current index and keeps missing-index evidence | green |
| scan-decisions → An accepted scan becomes the current selection | Accepted scan replaces a manual selection | test/ui/latest_scan_card_test.dart | latest-accepted-scan: Scan accepted with Map open | green |
| scan-decisions → An accepted scan becomes the current selection | Manual selection after a scan | test/application/selection_controller_test.dart | manual selection after a scan stays after refresh | green |
| scan-decisions → An accepted scan becomes the current selection | Accepted scan while a history row is open | test/application/selection_controller_test.dart | accepted scan closes an open history row into the live mode | green |
| scan-decisions → An accepted scan becomes the current selection | Accepted scan after a correction | test/application/scan_correction_test.dart | accepted scan after a correction replaces it | green |
| scan-decisions → Unaccepted scans never change the selection | Rejected scan with a candidate | test/application/scan_decision_feed_test.dart | rejected scan with a candidate changes nothing | green |
| scan-decisions → Unaccepted scans never change the selection | Failed scan after an accepted one | test/application/scan_correction_test.dart | receipt fences survive mode transitions and decode failure | red |
| scan-decisions → Each accepted scan is consumed once | Refresh after an accepted scan | test/application/scan_decision_feed_test.dart | refresh after an accepted scan records nothing new | green |
| scan-decisions → Each accepted scan is consumed once | Unrelated notification | test/application/scan_decision_feed_test.dart | notification without a new accepted scan keeps the manual item | green |
| scan-decisions → Each accepted scan is consumed once | Older acceptance after a newer refusal | test/application/scan_decision_feed_test.dart | saved time then arrival guards all outcomes across fences | red |
| scan-decisions → Scans from an older mode or session drive no decision | Mode changes mid-scan | test/application/scan_correction_test.dart | receipt fences survive mode transitions and decode failure | red |
| scan-decisions → Scans from an older mode or session drive no decision | Session changes mid-scan | test/application/scan_correction_test.dart | receipt fences survive mode transitions and decode failure | red |
| scan-decisions → Scans from an older mode or session drive no decision | Item missing from the current catalog | test/application/scan_decision_feed_test.dart | scan of an item missing from the current catalog is fenced | green |
| scan-decisions → Newest saved screenshot controls publication | Equal save times | test/application/scan_decision_feed_test.dart | saved time then arrival guards all outcomes across fences | red |
| scan-decisions → Newest saved screenshot controls publication | Late older result | test/application/scan_decision_feed_test.dart | saved time then arrival guards all outcomes across fences | red |
| scan-decisions → Newest saved screenshot controls publication | Stale during a transition | test/application/scan_decision_feed_test.dart | saved time then arrival guards all outcomes across fences | red |
| latest-accepted-scan → The latest scan advances once per scan and never goes back | Newer scan replaces older | test/application/session_scan_state_test.dart | a newer report replaces the latest scan | green |
| latest-accepted-scan → The latest scan advances once per scan and never goes back | Repeated notification | test/application/scan_decision_feed_test.dart | repeated notification keeps the first acceptance time | green |
| latest-accepted-scan → The latest scan advances once per scan and never goes back | Same item scanned again | test/application/selection_controller_test.dart | new same-item scan drops override and uses new detection | green |
| latest-accepted-scan → The latest scan is session-only and clears on a mode or session change | Empty at startup | test/application/app_services_scan_test.dart | latest scan starts empty with scan history present | green |
| latest-accepted-scan → The latest scan is session-only and clears on a mode or session change | Mode change clears it | test/application/scan_decision_feed_test.dart | epochChanged clears the latest scan | green |
| latest-accepted-scan → The latest scan is session-only and clears on a mode or session change | Session change clears it | test/application/app_services_scan_test.dart | session change through AppServices retires the scan | green |
| latest-accepted-scan → The latest scan is session-only and clears on a mode or session change | Clearing cannot revive older files | test/application/scan_decision_feed_test.dart | saved time then arrival guards all outcomes across fences | red |
| scan-correction → An unaccepted scan with a title offers a correction | Ambiguous scan with item A shown | test/application/scan_correction_test.dart | receipt fences survive mode transitions and decode failure | red |
| scan-correction → An unaccepted scan with a title offers a correction | Below-similarity scan with nothing shown | test/ui/scan_correction_card_test.dart | the offer shows in place of the hint when nothing is selected | green |
| scan-correction → An unaccepted scan with a title offers a correction | Rejections that offer nothing | test/application/scan_correction_test.dart | other rejection reasons offer nothing | green |
| scan-correction → An unaccepted scan with a title offers a correction | Failed scan | test/application/scan_correction_test.dart | failed scan offers nothing | green |
| scan-correction → An unaccepted scan with a title offers a correction | Empty OCR text | test/application/scan_correction_test.dart | empty OCR text offers nothing | green |
| scan-correction → An unaccepted scan with a title offers a correction | Mode changed before publication | test/application/scan_correction_test.dart | receipt fences survive mode transitions and decode failure | red |
| scan-correction → The offer lists the scan's best candidates | Close-named variants | test/ui/scan_correction_card_test.dart | the offer lists candidates in rank order without scores | green |
| scan-correction → The offer lists the scan's best candidates | More than five candidates | test/application/scan_correction_test.dart | offer lists at most five candidates | green |
| scan-correction → The offer lists the scan's best candidates | Weak candidates | test/application/scan_correction_test.dart | candidates below .40 are left out | green |
| scan-correction → The offer lists the scan's best candidates | Candidate gone from the catalog | test/application/scan_correction_test.dart | candidate missing from the live catalog is left out | green |
| scan-correction → The offer lists the scan's best candidates | No scan id in the offer | test/ui/scan_correction_card_test.dart | older correction remains without claiming to be latest | red |
| scan-correction → Only the newest offer is current | Newer offer | test/application/scan_correction_test.dart | a newer offer replaces the older one | green |
| scan-correction → Only the newest offer is current | Accepted scan clears the offer | test/application/scan_correction_test.dart | an accepted scan clears the offer | green |
| scan-correction → Only the newest offer is current | Failure keeps the offer | test/application/scan_correction_test.dart | receipt fences survive mode transitions and decode failure | red |
| scan-correction → Only the newest offer is current | Manual selection clears the offer | test/application/scan_correction_test.dart | manual selection clears the offer | green |
| scan-correction → Only the newest offer is current | Closing a history view keeps the offer | test/application/scan_correction_test.dart | closing a history view keeps the offer | green |
| scan-correction → Only the newest offer is current | Dismiss | test/application/scan_correction_test.dart | dismiss clears only the offer | green |
| scan-correction → Only the newest offer is current | Session change | test/application/scan_correction_test.dart | session change clears the offer | green |
| scan-correction → Only the newest offer is current | Re-notification | test/application/scan_correction_test.dart | a dismissed offer is not offered again | green |
| scan-correction → Only the newest offer is current | Late non-current offer | test/application/scan_decision_feed_test.dart | saved time then arrival guards all outcomes across fences | red |
| scan-latency-report → Screenshot timing lines | Normal line | test/application/screenshot_report_test.dart | emitted v4 round trips without private fields | green |
| scan-latency-report → Screenshot timing lines | No usable origin or decision | test/qualification/scan_latency_report_test.dart | future and unapplied count without samples | green |
| scan-latency-report → Screenshot timing lines | Inconsistent timing | test/qualification/scan_latency_report_test.dart | impossible stages never become fast answers | green |
| scan-latency-report → Screenshot timing lines | Extra data | test/qualification/scan_latency_report_test.dart | v4 rejects every undeclared field even null | green |
| scan-frame-recording → No new frame recordings | Scan without a session folder | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| scan-frame-recording → No new frame recordings | Previous session was interrupted | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| scanner-evidence → Scanner shows the latest scan's evidence | Accepted scan | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Scanner shows the latest scan's evidence | Rejected scan | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Scanner shows the latest scan's evidence | Failed scan | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Scanner shows the latest scan's evidence | No scan yet | test/ui/scan_evidence_panel_test.dart | folder instructions react and checking replaces empty text | red |
| scanner-evidence → Scanner shows the latest scan's evidence | First scan in progress | test/ui/scan_evidence_panel_test.dart | folder instructions react and checking replaces empty text | red |
| scanner-evidence → Scanner shows the latest scan's evidence | Navigation keeps evidence | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Scanner shows the latest scan's evidence | Newer accepted scan replaces the shown one | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → A later unaccepted scan is shown as a note | Rejection after an accepted item | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → A later unaccepted scan is shown as a note | Crop and timings after a rejection | test/ui/scan_evidence_panel_test.dart | after a rejection the Scanner shows no crop and no timing | green |
| scanner-evidence → A later unaccepted scan is shown as a note | Failure after an accepted item | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → A later unaccepted scan is shown as a note | Accepted again | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Scan evidence panel is visible without scrolling | Desktop window | test/ui/shell_test.dart | scan evidence panel is fully on screen at 1660x870 | green |
| scanner-evidence → Scan evidence panel is visible without scrolling | Short desktop window | test/ui/shell_test.dart | scan evidence panel is on screen at 1100x720 with enlarged text | green |
| scanner-evidence → Scan evidence panel is visible without scrolling | Narrow window | test/ui/shell_test.dart | compact layout shows evidence without the old Scanner controls | green |
| scanner-evidence → Scanner workspace omits configuration rail | Scanner functions remain reachable without the old rail | test/ui/scanner_workspace_test.dart | recent items fills the inspector without a scan note | red |
| scanner-evidence → One instruction and one reading phase | First check | test/ui/scan_evidence_panel_test.dart | folder instructions react and checking replaces empty text | red |
| scanner-evidence → One instruction and one reading phase | Folder changes before first result | test/ui/scan_evidence_panel_test.dart | folder instructions react and checking replaces empty text | red |
| scanner-evidence → Screenshot outcomes and next steps | No item after success | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Screenshot outcomes and next steps | Unsupported picture or peak overflow | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-evidence → Screenshot outcomes and next steps | Several inspections first | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| scanner-workspace → Recent items fills the Scanner inspector | Recent items without clipping | test/ui/scanner_workspace_test.dart | recent items fills the inspector without a scan note | red |
| scanner-workspace → Recent items fills the Scanner inspector | Relative ages | test/ui/history_panel_test.dart | scanner-workspace: Relative ages | green |
| scanner-workspace → Recent items fills the Scanner inspector | Ages move on while shown | test/ui/history_panel_test.dart | scanner-workspace: Ages move on while shown | green |
| scanner-workspace → Recent items fills the Scanner inspector | Empty history | test/ui/scanner_workspace_test.dart | recent items fills the inspector without a scan note | red |
| scanner-workspace → Recent items fills the Scanner inspector | History still loading | test/ui/history_panel_test.dart | first history read shows static rows and a later error keeps usable entries | green |
| scanner-workspace → Recent items fills the Scanner inspector | History read fails | test/ui/history_panel_test.dart | first history read shows static rows and a later error keeps usable entries | green |
| scanner-workspace → Recent items fills the Scanner inspector | An entry is skipped or a new entry cannot be recorded | test/application/history_controller_test.dart | an unreadable history row is skipped and counted in the error | green |
| settings-page → Settings opens as a page | Open and go back | test/ui/settings_page_shell_test.dart | settings-page: Open and go back | green |
| settings-page → Settings opens as a page | Inspector hidden while open | test/ui/settings_page_shell_test.dart | settings-page: Inspector hidden while open | green |
| settings-page → Settings opens as a page | Switch area from Settings | test/ui/settings_page_shell_test.dart | settings-page: Switch area from Settings | green |
| settings-page → Settings opens as a page | Choose the area Settings was opened from | test/ui/settings_page_shell_test.dart | settings-page: Choose the area Settings was opened from | green |
| settings-page → Settings opens as a page | Item search from Settings | test/ui/app_frame_test.dart | confirmed item pick from $area opens ${fromSettings ? ScannerScreen : answer} (Settings: $fromSettings) | green |
| settings-page → Settings opens as a page | Escape with an unsaved invalid edit | test/ui/settings_page_shell_test.dart | settings-page: Escape with an unsaved invalid edit | green |
| settings-page → Settings opens as a page | Map keys while Settings is open | test/ui/settings_page_shell_test.dart | settings-page: Map keys while Settings is open | green |
| settings-page → Settings opens as a page | Escape with a valid edit | test/ui/settings_page_shell_test.dart | settings-page: Escape with a valid edit | green |
| settings-page → Settings opens as a page | Scan while Settings is open | test/ui/settings_page_test.dart | nine sections and Game files while screenshots continue | red |
| settings-page → Settings opens as a page | Settings action while open | test/ui/settings_page_shell_test.dart | settings-page: Settings action while open | green |
| settings-page → Settings opens as a page | Back to Quests | test/ui/settings_page_shell_test.dart | settings-page: Back to Quests | green |
| settings-page → Settings opens as a page | Settings Back and Escape return focus | test/ui/shortcuts_sheet_test.dart | Settings Back and Escape return to the rail over a covered Map | green |
| settings-page → Settings sections and their order | Sidebar order | test/ui/settings_page_test.dart | nine sections and Game files while screenshots continue | red |
| settings-page → Settings sections and their order | Jump to a section | test/ui/settings_page_test.dart | settings-page: Jump to a section | green |
| settings-page → Settings sections and their order | Jump to Alerts | test/ui/settings_page_test.dart | settings-page: Jump to Alerts | green |
| settings-page → Settings sections and their order | Jump to Shortcuts | test/ui/settings_page_test.dart | Shortcuts sidebar link focuses the section | green |
| settings-page → Settings sections and their order | Jump to Diagnostics | test/ui/settings_page_test.dart | settings-page: Jump to Diagnostics | green |
| settings-page → Settings sections and their order | Old preference present | test/ui/settings_page_test.dart | nine sections and Game files while screenshots continue | red |
| settings-page → Settings row layout and controls | Toggle by row | test/ui/settings_page_test.dart | settings-page: Toggle by row | green |
| settings-page → Settings row layout and controls | Wide window | test/ui/settings_page_test.dart | settings-page: Wide window | green |
| settings-page → Settings row layout and controls | Second switch while saving | test/ui/settings_page_test.dart | Second switch while saving | green |
| settings-page → Settings keeps all current controls reachable | All controls present | test/ui/settings_page_test.dart | nine sections and Game files while screenshots continue | red |
| settings-page → Settings keeps all current controls reachable | Unavailable folder | test/ui/settings_page_test.dart | nine sections and Game files while screenshots continue | red |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | Existing preferences retain today's keys | test/domain/settings_test.dart | Old preferences restore six shortcut defaults and keep other settings | green |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | Future keys are reserved without acting | test/ui/shortcut_settings_test.dart | T and 6 name their future actions but do not run them | green |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | A binding takes effect only after a successful save | test/ui/shortcut_settings_test.dart | Only the edited control previews a pending key; commit and restart use the new key | green |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | A failed shortcut write keeps the committed key | test/ui/shortcut_settings_test.dart | Failed shortcut save keeps the old binding and its row error | green |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | Conflicts name the action on Map | test/ui/shortcut_settings_test.dart | released F9 keeps real conflicts and queued edit order | red |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | Two queued edits cannot claim a single key | test/ui/shortcut_settings_test.dart | released F9 keeps real conflicts and queued edit order | red |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | Corrupt shortcut data does not corrupt other preferences | test/domain/settings_test.dart | obsolete keys never reserve actions or survive saves | red |
| settings-page → Shortcuts saves six Map bindings without a scan key reservation | Old reservation released | test/ui/shortcut_settings_test.dart | released F9 keeps real conflicts and queued edit order | red |
| settings-page → General and Maps sections | Game mode | test/ui/settings_page_test.dart | settings-page: Game mode | green |
| settings-page → General and Maps sections | General shows version and update consent | test/ui/settings_page_test.dart | General shows the stamped version and update consent off by default | green |
| settings-page → General and Maps sections | Saving update consent fails | test/ui/settings_page_test.dart | A failed update preference save keeps the committed choice | green |
| settings-page → General and Maps sections | Another instance saves an unrelated setting | test/data/release_awareness_store_test.dart | A stale theme edit cannot restore withdrawn consent | green |
| settings-diagnostics → Main windows keep diagnostic detail out of normal use | Accepted scan on the Scanner | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Main windows keep diagnostic detail out of normal use | Rejected scan with a correction offer | test/ui/shell_test.dart | main windows show no diagnostic detail beside a correction offer | green |
| settings-diagnostics → Main windows keep diagnostic detail out of normal use | Corrected scan subtitle | test/ui/scan_correction_card_test.dart | a picked correction is titled and aged as not accepted | green |
| settings-diagnostics → Diagnostics shows the latest scans' evidence | Accepted scan | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows the latest scans' evidence | Rejection after an accepted item | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows the latest scans' evidence | Failed scan | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows the latest scans' evidence | No scan yet | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows the latest scans' evidence | A scan arrives while open | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows the latest scans' evidence | Log unavailable | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows screenshot timings from file save | Applied answer | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows screenshot timings from file save | Future file | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics shows screenshot timings from file save | Newer failed decode | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics lists recent screenshot results | Recent list bound | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics lists recent screenshot results | Unapplied acceptance | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics lists recent screenshot results | Rejected entry | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Diagnostics lists recent screenshot results | No scans | test/ui/scan_diagnostics_test.dart | one timing set for newest save and ten completion summaries | red |
| settings-diagnostics → Problems the player must act on stay reachable from the main windows | Rejected scan still explains itself | test/ui/scan_evidence_panel_test.dart | screenshot outcomes identify only the retained earlier item | red |
| settings-diagnostics → Problems the player must act on stay reachable from the main windows | Errors the player must act on stay visible | test/ui/shell_test.dart | Scanner keeps catalog errors reachable without recording | green |
| settings-diagnostics → Problems the player must act on stay reachable from the main windows | Local progress error stays reachable | test/ui/settings_page_shell_test.dart | settings-diagnostics: Local progress error stays reachable | green |
| workspace-shell → Inspector preserves the workspace | Docked details | test/ui/shell_test.dart | workspace-shell: Docked details | green |
| workspace-shell → Inspector preserves the workspace | Resize with open details | test/ui/shell_test.dart | workspace-shell: Resize with open details | green |
| workspace-shell → Inspector preserves the workspace | Scanner history leads the inspector | test/ui/scanner_workspace_test.dart | recent items fills the inspector without a scan note | red |
| workspace-shell → Inspector preserves the workspace | Initial inspector state follows window width | test/ui/shell_test.dart | workspace-shell: Initial inspector state follows window width | green |
| workspace-shell → Inspector preserves the workspace | Map inspector holds working lists | test/ui/shell_test.dart | workspace-shell: Map inspector holds working lists | green |
| workspace-shell → Inspector preserves the workspace | Plan stays empty | test/ui/map_inspector_test.dart | Plan remains selectable without inheriting Raid content | green |
| workspace-shell → Inspector preserves the workspace | Map tab survives changes to the workspace | test/ui/app_frame_test.dart | Pins survives inspector close, Settings and map changes | green |
| workspace-shell → Inspector preserves the workspace | Saved-pin count follows the selected map | test/ui/map_inspector_test.dart | Pins counts saved pins on the selected map, grouped in Geist | green |
| workspace-shell → Inspector preserves the workspace | Overlay focuses the current Map tab | test/ui/app_frame_test.dart and test/ui/map_answer_card_test.dart | the overlay focuses the active Map tab from outside; Show filters opens, focuses and returns from Markers | green |
| workspace-shell → Inspector preserves the workspace | Focus returns to the current Map tab | test/ui/app_frame_test.dart | overlay fallback returns to the selected Map tab | green |
| workspace-shell → Inspector preserves the workspace | Quests without quest data | test/ui/shell_test.dart | workspace-shell: Quests without quest data | green |
| workspace-shell → Inspector preserves the workspace | Quests inspector follows the selection | test/ui/shell_quests_test.dart | workspace-shell: Quests inspector follows the selection | green |
| workspace-shell → Inspector preserves the workspace | Focus goes to the top layer | test/ui/app_frame_test.dart | Escape only closes the top layer and records no item, even on repeat | green |
| workspace-shell → Five status actions lead to Settings | Settings targets | test/ui/shell_status_bar_test.dart | five actions shrink in order and keep the screenshot hint | red |
| workspace-shell → Five status actions lead to Settings | Log and map data labels follow their authorities | test/ui/shell_status_bar_test.dart | Logs follows its own folder state; Map data names its source without raw failures | green |
| workspace-shell → Five status actions lead to Settings | Settings target while the page is open | test/ui/shell_test.dart | workspace-shell: Settings target while the page is open | green |
| workspace-shell → Five status actions lead to Settings | Progress status words | test/ui/shell_test.dart | workspace-shell: Progress status words | green |
| workspace-shell → Five status actions lead to Settings | Loading after a mode switch | test/application/progress_authority_test.dart | workspace-shell: Loading after a mode switch | green |
| workspace-shell → Five status actions lead to Settings | Edit keeps the label | test/application/progress_authority_test.dart | workspace-shell: Edit keeps the label | green |
| workspace-shell → Five status actions lead to Settings | Progress unavailable | test/ui/shell_test.dart | workspace-shell: Progress unavailable | green |
| workspace-shell → Five status actions lead to Settings | Status actions do not disappear at enlarged text | test/ui/shell_status_bar_test.dart | five actions shrink in order and keep the screenshot hint | red |
| workspace-shell → Five status actions lead to Settings | Item data age is download age | test/ui/shell_status_bar_test.dart | workspace-shell: Item data age is download age | green |
| workspace-shell → Screenshots is the readiness display | Wide and compact | test/ui/shell_status_bar_test.dart | five actions shrink in order and keep the screenshot hint | red |
| workspace-shell → Screenshots is the readiness display | Compact folder failure | test/ui/shell_status_bar_test.dart | five actions shrink in order and keep the screenshot hint | red |
| interface-theme → Ember surfaces and labels | A docked panel has no shadow | test/ui/ember_surfaces_test.dart | docked panels use panel colour, hairline and no elevation in both rooms | green |
| interface-theme → Ember surfaces and labels | Section labels are sentence case | test/ui/ember_surfaces_test.dart | sentence case after scan controls leave both rooms | red |
| interface-theme → Ember surfaces and labels | The brand lockup keeps its capitals | test/ui/brand_lockup_test.dart | top bar variant sets a 32x32 logo beside the wordmark and tagline | green |
| interface-theme → Ember surfaces and labels | Missing screenshot folder | test/ui/ember_surfaces_test.dart | sentence case after scan controls leave both rooms | red |
| player-facing-text → Shown states use plain-language labels | Stale catalog in the footer | test/ui/shell_test.dart | footer says item data is out of date when the catalog is stale | green |
| player-facing-text → Shown states use plain-language labels | Imported scan in history | test/ui/history_panel_test.dart | an imported scan row says Imported scan | green |
| player-facing-text → Shown states use plain-language labels | Every value has a label | test/ui/labels_test.dart | screenshot labels prefer specific job refusals | red |
| player-facing-text → Shown states use plain-language labels | Unknown found-in-raid state | test/ui/decision_card_text_test.dart | unknown found in raid is said in words | green |
| player-facing-text → Shown states use plain-language labels | Reader failures | test/ui/labels_test.dart | screenshot labels prefer specific job refusals | red |
| player-facing-text → Shown states use plain-language labels | Specific job refusals | test/ui/labels_test.dart | screenshot labels prefer specific job refusals | red |
| legacy-import → Imports preserve local folders and log preferences | Replace ignores obsolete keys | test/data/legacy_import_test.dart | replace skips old scan values and preserves local inputs | red |
| legacy-import → Imports preserve local folders and log preferences | Replace keeps input folders | test/data/legacy_import_test.dart | a Replace import keeps both input folders and the follow switch | green |
| legacy-import → Imports preserve local folders and log preferences | Import with no stored settings | test/data/legacy_import_test.dart | replace skips old scan values and preserves local inputs | red |
| legacy-import → Imports preserve local folders and log preferences | Imported Tracker switch is ignored | test/data/legacy_import_test.dart | legacy-import: Imported Tracker switch is ignored | green |
| legacy-import → Imports preserve local folders and log preferences | Malformed old fields | test/domain/settings_test.dart | obsolete keys never reserve actions or survive saves | red |
| vision-runtime → The vision runtime loads on demand for screenshots | Normal launch | test/data/capture/capture_source_audit_test.dart | every app route excludes trigger and capture activation | red |
| vision-runtime → The vision runtime loads on demand for screenshots | Unknown argument | test/app/launch_mode_test.dart | unknown argument selects UI mode and never constructs runtime | green |
| vision-runtime → The vision runtime loads on demand for screenshots | Old preference ignored | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| vision-worker → The first decodable screenshot starts the vision worker | No startup path starts the worker | test/data/capture/capture_source_audit_test.dart | every app route excludes trigger and capture activation | red |
| vision-worker → The first decodable screenshot starts the vision worker | Normal launch loads no vision library | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| vision-worker → The first decodable screenshot starts the vision worker | First usable picture | test/application/app_services_scan_test.dart | saved-on and saved-off both start one file reader and no capture | red |
| vision-worker → The first decodable screenshot starts the vision worker | Decode fails | test/application/screenshot_scanner_test.dart | serial startup loss and close settle once without replay | green |
| inspection-recognition → Recognition runs only as a vision-worker job | Job runs against a fake runtime | test/data/vision/inspection_job_test.dart | job runs through VisionService over a fake native without loading a library | green |
| inspection-recognition → Recognition runs only as a vision-worker job | Normal launch | test/data/capture/capture_source_audit_test.dart | every app route excludes trigger and capture activation | red |
| inspection-recognition → Recognition runs only as a vision-worker job | Unreadable image | test/application/screenshot_scanner_test.dart | serial startup loss and close settle once without replay | green |
| inspection-recognition → The check template is bound and reproducible | Intact reproducible template | test/tool/vision/make_fir_template_test.dart + test/data/vision/inspection_templates_test.dart | same screenshot recipe reproduces bytes + both verified templates reach ready | green |
| inspection-recognition → The check template is bound and reproducible | Invalid template bundle | test/data/vision/inspection_templates_test.dart | missing altered and invalid check assets block activation | green |
| scanner-evidence → Scanner workspace omits configuration rail | No folder selected | test/ui/scan_evidence_panel_test.dart | folder instructions react and checking replaces empty text | red |

## Apply boundaries

Read design.md, the named deltas and test-map.md together. Group commits only, no subagents. ID codes below refer to test-map.md. Before and after each group reforecast the entire archived patch including deletions, remaining work, review fixes and synced specs. Stop at the first projected limit in design Size gate (about 36 KB headroom at the refined estimate) or 50% growth, whichever is earlier. Send the split question to the owner. Never bridge the inputs with a flag. Keep the current input working through groups 1 and 2. Group 3 lands as one atomic commit, never a partial main state.

Use the project Dart skills and pinned mise toolchain, format edited Dart files and use the smallest tests for each step. For each changed row demonstrate the specified failure before implementation, then run its mapped test and flip only proven rows green. Keep all inherited assertions with equivalent inputs and re-run every green row in the owning group. Follow the offline, privacy, gaming, testing and temporary-file rules in test-map.md. No live-game test, application launch, visible UI, capture, game access or CI bypass. Never commit private output.

## 1. Qualify unchanged main and harden the offline contract

- [x] 1.1 Verify A1 before any implementation: confirm main revision, gaming clearance, verified local bundle, both scratch corpus copies, labels, dimensions, catalog revisions and before collectors per Q1/Q2. Check the per-ID inventories are complete. If not, stop as unverified. No activation or weakening a gate. (Verified main 9a576e7; gaming-check exit 0; shared Release bundle failed release-notes, so built verified headless Release bundle 0.13.0+639 in worktree, vision DLL SHA-256 d9d34bde35f6902e07bde51bbfd7c48af4231a70b995e1fddbb7366516d2b9b5, manifest SHA-256 e63fcfa2ba34c56244e75b05937e594945b128bd773df75f56e40372f8d5c40a; Q2 50 cases, 35 items/15 rejects, 0 dim mismatches, seasonal catalog 84555bf4; Q1 34 cases, 23 singles/4 pairs/7 negatives, 0 dim mismatches, cached PvP catalog 33aee4aa was replaced on 2026-12-23 by c5010941 — coordinator authorized freezing c5010941 once read-only, SHA-256 a94b8a0070765c4fdb56098d1825e7ec75824961f9627a72f37339b9437eadf5.)
- [x] 1.2 Run Q1 and Q2 on unchanged main, freeze both identity/refusal files and the independent expectations, and verify every case and both count sets. Run the existing 3a and part 1 guards named in test-map.md, including the pending-byte, cleanup, rebind, receipt, report, clock and latency guards. Record only counts and guard results in this task, never private files. Stop on any discrepancy. Then write ADR 0073 and update the architecture index and affected sections per design, carrying C1, C4, C7 and C8. Check the supersedes/amends list and clearly distinguish the still-active input through group 2 from the target state. (Q1 before: 23/23 singles matched, 21/23 accepted including 312/320, 2/2 ties 317/338, 4/4 multipleWindows, 7/7 noMarker, 0 false finds, 34/34 provisional identity match, 0 failed. Q2 before: 32/35 items correct including 0007, 0012/0013 ambiguous, 0051 refused, 15/15 negatives refused, 0 wrong IDs, 0 failed; unmodified Q1/Q2 tests passed; before files frozen read-only outside Git. 3a/part 1 guards: 134/134 passed. ADR-0073 written and architecture index updated.)
- [x] 1.3 Start with the omitted clock case of I3 and L1/L2 red. Require D2’s run context for every adapter and fixture frame, remove the independent stage reader, migrate all callers, preserve epoch and timing semantics, enforce strict v4 reads and stop overflow metadata entering v4. Keep historical reads and live v3 behavior. Verify I3 clock coverage, L1/L2, the screenshot report, image/qualification helper, writer, latency reader and CLI rows, including C5 in the timing delta. Document the required clock at the interface.

## 2. Prepare the bounded reader without switching the application

- [x] 2.1 Demonstrate I1/I2 red at actual watcher admission, then implement D1 with the existing read gate, capacity wait, suffix invalidation and hold release. Keep automatic pacing attachable before binding, with no Scanner wired into production yet. Prove C2 in the intake delta and pass the 10/100 bursts, missing file, close, rebind, cleanup, equal bytes, explicit read and Map scan-end cases. Preserve the separate offline pending-byte and receipt tests. Document the producer/consumer wait direction.
- [x] 2.2 Start with R1, A3 and the owned-only registry case red. Build D3’s offline owner, move only the image binding and shared conversions, separate ticket registration, preserve specific failures and catalog evidence and resolve the catalog at matching entry. Inject the registry explicitly on the still-active prior path. Keep the audits narrow as the owner moves. Verify the remaining I3 cases, R1, A3, ticket ownership, templates, job, index, retirement-independent recognition and current-input startup tests. No production subscription or visible change.

## 3. Change the application input in one commit

- [ ] 3.1 Establish A1/A2, D1–D3, K1–K3 and U1–U8 failures against the old app and record which contracts fail. Then adapt the feed, correction, app composition, lifecycle and test drivers per D2–D3. Remove old startup, real factories, switch, key registration, rebind and waits from every app route as the screenshot subscription goes in. Keep only isolated explicit-port legacy tests. Verify the service and source-audit cases, C3 in the decision delta, history, FIR, manual/return selection, epoch changes, disposal, recent summaries, one strict log per completion and saved-on startup with no capture. No dual-input checkpoint.
- [ ] 3.2 Complete the inventory cuts in preferences, import, Map reservations and the test-zone writer hold. Apply the approved UI deltas and D4, migrate affected callers and only then delete obsolete suites and helpers. Prove K1–K3, D3 and U1–U8, including both rooms, focus, shortcuts, earlier offers, status fitting, all refusal labels, collapsed Diagnostics and recording silence. Run the surviving flow, wait, isolate, report, shortcut, Settings, Map, shell and workspace rows. Check each release of a setting or control against the inventory.
- [ ] 3.3 Update README, PRODUCT, DESIGN and architecture descriptions in this commit. Check upgrade, privacy, folder, key, rollback and old-recording guidance against the actual screens and proposal. Produce all headless V comparisons, list every difference individually and resolve any new ones before asking for review. Verify both source audits and every directly affected test after the last edit. No commit until the complete app has just the screenshot input and the group passes.

## 4. Verify the integrated switch before merge

- [ ] 4.1 Repeat Q1 and Q2 on the final switch against the frozen before files with the same inputs and payload. Compare every identity and refusal, not totals alone. Verify the counts, evidence and blockers in test-map.md. Report sanitized counts and any discrepancy here. No merge on missing or failed evidence; after a correction repeat the affected gates on the final revision. Close all handles and remove private scratch.
- [ ] 4.2 Check the full removal inventory, including native and packaging entries intentionally retained, actual V pairs and difference list, every scenario row, group forecasts and C1–C8 destinations. Run mise run analyze, mise run test, the targeted qualification/CLI checks in test-map.md, the release-note checker and strict OpenSpec validation. Record actual results, unresolved owner-only checks and the durable synthetic comparison location here. Report screenshot sample count and verdict separately from legacy figures. No measured in-play claim from fixtures.

## Workflow follow-up

- Sync the 19 deltas on archive, including purposes. Verify changed and retired requirements against the inventory. No release through part 4. Recount before planning part 3.
- Only the owner performs the in-play checks in design.md at M15 close, when the retired native pieces have gone. They remain unverified until the owner reports them.
- Review receipt: rounds 1 and 2 through Specwright 0.39.1, Claude CLI 2.1.358. Both receipts report actual_model claude-opus-5-6 (process-scoped ANTHROPIC_MODEL, requested model and thinking default, actual thinking unknown), route claude, omp skipped as current runtime, tools Read/Grep/Glob, no feature disables, extra arguments or overlay, Windows job. Round 1 prompt SHA-256 82b82e6588459c466158d9acba49823fed4eb709f30b3e79c6ff8e9a13860a95 included all four owner rule texts and decisions §§1–8. Round 2 confirmed all four corrections, no open findings. The reviewer did not verify external package or SDK claims, Git tracking or the full text of every ADR. See review.md for non-blocking limits.
- 2026-12-24: The owner approved this one form-only exception, compared by Ormy against dd343d8153, with no third design review. Ordinary validation passes. Strict validation still exits 1 on six length warnings, five present before this fix.
