import 'catalog.dart';
import 'raid_panel_text_parser.dart';
import 'screenshot_filename.dart';

/// Input availability is separate from retained, timestamped evidence.
enum MapInputStatus {
  disabled,
  missing,
  empty,
  reading,
  watching,
  unavailable,
  error,
}

/// Why a screenshot folder or file could not be read.
enum ScreenshotInputFailure {
  /// The configured folder could not be resolved or opened.
  folder,

  /// The newest file could not be read.
  read,

  /// The newest file exceeded the supported byte limit.
  tooLarge,

  /// A file could not be checked while listing the folder.
  check,
}

/// Why an explicit read could not return a stable saved screenshot.
enum ScreenshotReadFailure {
  /// No folder was resolved for this read.
  noFolder,

  /// The folder is missing or inaccessible.
  folderUnavailable,

  /// The newest file is empty, changing or no longer present.
  notReady,

  /// A file could not be checked or read.
  unreadable,

  /// The newest file exceeds the input size limit.
  tooLarge,
}

/// The watcher's immutable report for one screenshot directory.
///
/// `polling` and `watchMessage` describe the watch, not the input status.
/// `lastReadAt` is set after a stable file read even when no raid evidence
/// is accepted. `directory` is empty before the active folder is resolved.
typedef ScreenshotInputReport = ({
  MapInputStatus status,
  ScreenshotInputFailure? failure,
  String? message,
  bool polling,
  DateTime? lastReadAt,
  String directory,
  String? watchMessage,
});

/// The report before a screenshot folder has been resolved.
const ScreenshotInputReport disabledScreenshotInput = (
  status: MapInputStatus.disabled,
  failure: null,
  message: null,
  polling: false,
  lastReadAt: null,
  directory: '',
  watchMessage: null,
);

/// Ordering evidence for the current recognized application-log mode.
typedef ModeReport = ({GameMode mode, int recordOffset, DateTime latestTime});

class SessionLogState {
  const SessionLogState({
    this.status = MapInputStatus.disabled,
    this.sessionId,
    this.incarnation = 0,
    this.detectedMapId,
    this.detectedMode = GameMode.unknown,
    this.modeReport,
    this.message,
    this.raidLogsMessage,
  });
  final MapInputStatus status;
  final String? sessionId;
  final int incarnation;
  final String? detectedMapId;
  final GameMode detectedMode;

  /// The latest recognized mode in file order and the latest report time.
  final ModeReport? modeReport;
  final String? message;

  /// A problem with the backend or push-notifications log, or `null` when both
  /// read cleanly.
  ///
  /// Separate from [status] and [message], which describe the application log
  /// alone; a raid-log problem never changes the detected map or mode.
  final String? raidLogsMessage;
}

class MapPlayerSample {
  const MapPlayerSample({
    required this.metadata,
    required this.path,
    required this.modifiedAt,
    required this.observedAt,
    required this.assumedAssociation,
    required this.sessionEpoch,
  });
  final ScreenshotFilenameSample metadata;
  final String path;
  final DateTime modifiedAt;
  final DateTime observedAt;
  final bool assumedAssociation;
  final int sessionEpoch;
  Duration ageAt(DateTime now) => now.difference(modifiedAt);
}

class MapSessionState {
  MapSessionState({
    required this.effectiveMapId,
    required this.effectiveMode,
    required this.followGameLogs,
    this.modeFromLog = false,
    this.detectedMapId,
    this.detectedMode = GameMode.unknown,
    this.sessionEpoch = 0,
    this.sessionId,
    this.logStatus = MapInputStatus.disabled,
    this.logDirectory = '',
    this.logDirectoryDetected = false,
    this.screenshotDirectoryDetected = false,
    this.screenshot = disabledScreenshotInput,
    this.logMessage,
    this.screenshotMessage,
    this.raidLogsMessage,
    this.playerSample,
    this.raidEvidence,
    Set<String> raidHighlightIds = const {},
    this.mapDisagreement = false,
    this.readingLatest = false,
    this.assumedAssociation = false,
    this.savedScreenshotPath,
    this.savedScreenshotModifiedAt,
    this.processingScreenshot = false,
    this.pendingScreenshotPath,
  }) : raidHighlightIds = Set.unmodifiable(raidHighlightIds);
  final String effectiveMapId;
  final GameMode effectiveMode;

  /// Whether a report, rather than a saved preference, supplies the app mode.
  final bool modeFromLog;
  final bool followGameLogs;
  final String? detectedMapId;
  final GameMode detectedMode;
  final int sessionEpoch;
  final String? sessionId;
  final MapInputStatus logStatus;

  /// Effective input folders: configured, or auto-detected when unset.
  final String logDirectory;
  final bool logDirectoryDetected;
  final bool screenshotDirectoryDetected;

  /// Screenshot input availability, separate from the OCR phase and evidence.
  final ScreenshotInputReport screenshot;
  final String? logMessage;
  final String? screenshotMessage;

  /// A problem with the backend or push-notifications log, or `null`.
  final String? raidLogsMessage;
  final MapPlayerSample? playerSample;
  final RaidPanelEvidence? raidEvidence;
  final Set<String> raidHighlightIds;
  final bool mapDisagreement;
  final bool readingLatest;
  final bool assumedAssociation;
  final String? savedScreenshotPath;
  final DateTime? savedScreenshotModifiedAt;
  final bool processingScreenshot;
  final String? pendingScreenshotPath;
}
