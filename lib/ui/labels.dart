import '../application/catalog_controller.dart';
import '../application/live_map_data_controller.dart';
import '../application/progress_reader.dart';
import '../application/scan_result.dart';
import '../application/screenshot_report.dart';
import '../data/vision/inspection_evidence.dart';
import '../domain/decision.dart';
import '../domain/inspection_context.dart';
import '../domain/map_session.dart';
import '../domain/raid_lifecycle.dart';
import '../domain/raid_panel_text_parser.dart';
import '../domain/settings.dart';

// Plain-English wording for the states and reasons the UI shows.
//
// Each label function is an exhaustive `switch` expression with no default,
// so adding an enum value fails analysis until it has wording.

/// Reads as "Item data <label>", using the cause when the status failed.
String catalogStatusLabel(
  CatalogStatus status, {
  required bool downloadFailed,
}) => switch (status) {
  CatalogStatus.missing => 'not downloaded yet',
  CatalogStatus.loading => 'downloading',
  CatalogStatus.current => 'up to date',
  CatalogStatus.stale => 'out of date',
  CatalogStatus.failed =>
    downloadFailed ? 'download failed' : 'could not be opened',
};

/// Names the authority that supplied the displayed map data.
String liveMapDataSourceLabel(LiveMapDataSource source) => switch (source) {
  LiveMapDataSource.bundled => 'bundled',
  LiveMapDataSource.cached => 'cached',
  LiveMapDataSource.refreshed => 'refreshed',
  LiveMapDataSource.unavailable => 'unavailable',
};

/// Reads as "Progress: <label>".
String progressStatusLabel(ProgressAuthorityStatus status) => switch (status) {
  ProgressAuthorityStatus.loading => 'loading',
  ProgressAuthorityStatus.local => 'local',
  ProgressAuthorityStatus.unavailable => 'unavailable',
};

/// Reads as "Logs: <label>" or "Screenshots: <label>".
String mapInputStatusLabel(MapInputStatus status) => switch (status) {
  MapInputStatus.disabled => 'turned off',
  MapInputStatus.missing => 'folder not found',
  MapInputStatus.empty => 'no files yet',
  MapInputStatus.reading => 'reading files',
  MapInputStatus.watching => 'watching folder',
  MapInputStatus.unavailable => 'cannot be read',
  MapInputStatus.error => 'something went wrong',
};

/// Reads as "Raid: <label>".
String raidPhaseLabel(RaidPhase phase) => switch (phase) {
  RaidPhase.unknown => 'unknown',
  RaidPhase.inMenus => 'in menus',
  RaidPhase.inQueue => 'in queue',
  RaidPhase.matchFound => 'match found',
  RaidPhase.raidStarting => 'raid starting',
  RaidPhase.inRaid => 'in raid',
  RaidPhase.raidEnded => 'raid ended',
};

/// Describes how well the raid panel text was read.
String raidPanelStateLabel(RaidPanelState state) => switch (state) {
  RaidPanelState.missing => 'no raid panel found',
  RaidPanelState.unreadable => 'could not be read',
  RaidPanelState.partial => 'partly read',
  RaidPanelState.recognized => 'read',
  RaidPanelState.empty => 'nothing to read',
  RaidPanelState.ambiguous => 'unclear',
  RaidPanelState.unavailable => 'reader not available',
  RaidPanelState.error => 'reading failed',
};

/// Explains why a scan did not produce an item.
String scanRejectReasonLabel(ScanRejectReason reason) => switch (reason) {
  ScanRejectReason.noMarker => 'no item in the screenshot',
  ScanRejectReason.multipleWindows => 'more than one inspect window',
  ScanRejectReason.incompleteName => 'item name covered or cut off',
  ScanRejectReason.matcherFailed => 'item matching failed',
  ScanRejectReason.emptyCatalog => 'no item data to match against',
  ScanRejectReason.titleTooShort => 'item name was too short',
  ScanRejectReason.uiChrome => 'only game menu text was found',
  ScanRejectReason.belowSimilarity =>
    'name did not match any item closely enough',
  ScanRejectReason.ambiguous => 'name matched several items equally well',
  ScanRejectReason.catalogModeMismatch =>
    'item is not in the selected game mode',
  ScanRejectReason.catalogUnavailable => 'item data is not available',
};

/// Explains a job-level recognition refusal.
String inspectionRejectionLabel(InspectionRejection rejection) =>
    switch (rejection) {
      InspectionRejection.multipleWindows => 'more than one inspect window',
      InspectionRejection.incompleteName => 'item name covered or cut off',
      InspectionRejection.scaleOutOfRange => 'screenshot size not supported',
      InspectionRejection.markerPeaksOverflow =>
        'too many possible item windows',
    };

/// Returns the player-facing short label for a rejected screenshot scan,
/// preferring a specific [jobRejection] over its generic wrapper.
String screenshotRejectShortLabel(
  ScanRejectReason reason, {
  InspectionRejection? jobRejection,
}) => switch (jobRejection) {
  final InspectionRejection specific => inspectionRejectionLabel(specific),
  null => scanRejectReasonLabel(reason),
};

/// Explains why a scan could not deliver.
String scanFailureCodeLabel(ScanFailureCode code) => switch (code) {
  ScanFailureCode.visionTimeout => 'reading the item took too long',
  ScanFailureCode.markerTemplateUnavailable ||
  ScanFailureCode.markerTemplateInvalid => 'item marker file problem',
  ScanFailureCode.imageDecodeFailed => "screenshot couldn't be opened",
  ScanFailureCode.visionClosed ||
  ScanFailureCode.visionUnavailable ||
  ScanFailureCode.visionInvalidInput ||
  ScanFailureCode.visionInvalidTemplate ||
  ScanFailureCode.visionJobFailed ||
  ScanFailureCode.visionFailed ||
  ScanFailureCode.visionRuntimeUnavailable ||
  ScanFailureCode.visionStartFailed ||
  ScanFailureCode.targetGone ||
  ScanFailureCode.targetNotForeground ||
  ScanFailureCode.targetMinimised ||
  ScanFailureCode.wrongTarget ||
  ScanFailureCode.roiOutsideClient ||
  ScanFailureCode.captureTooLarge ||
  ScanFailureCode.targetChanged ||
  ScanFailureCode.blankCapture ||
  ScanFailureCode.frameBudgetExceeded ||
  ScanFailureCode.captureFailed ||
  ScanFailureCode.captureBusy ||
  ScanFailureCode.captureTimeout ||
  ScanFailureCode.captureClosed ||
  ScanFailureCode.captureUnavailable ||
  ScanFailureCode.shutdownIncomplete ||
  ScanFailureCode.alreadyStarted ||
  ScanFailureCode.triggerUnavailable ||
  ScanFailureCode.stopTimedOut ||
  ScanFailureCode.visionSuperseded ||
  ScanFailureCode.visionInvalidated => 'item reader error',
};

/// Offline player-facing explanation triple for a non-item screenshot report.
final class ScreenshotExplanation {
  /// Creates a screenshot explanation.
  const ScreenshotExplanation({
    required this.headline,
    required this.nextStep,
    required this.shortLabel,
  });

  /// Primary message shown for the screenshot state.
  final String headline;

  /// Actionable next step for the player.
  final String nextStep;

  /// Short status label for compact views.
  final String shortLabel;

  @override
  bool operator ==(Object other) =>
      other is ScreenshotExplanation &&
      other.headline == headline &&
      other.nextStep == nextStep &&
      other.shortLabel == shortLabel;

  @override
  int get hashCode => Object.hash(headline, nextStep, shortLabel);

  @override
  String toString() =>
      'ScreenshotExplanation($headline | $nextStep | $shortLabel)';
}

/// Returns the approved offline screenshot explanation for [report], or `null`
/// when [report] is not one of the four specified non-item screenshot cases.
///
/// Returns `null` for `scaleOutOfRange` and `markerPeaksOverflow` (which have
/// no approved wording) and for genuine catalog ties (`ambiguous`), without
/// changing the live [scanRejectReasonLabel] wording.
ScreenshotExplanation? screenshotExplanation(ScreenshotReport report) {
  if (report.jobRejection == InspectionRejection.scaleOutOfRange ||
      report.jobRejection == InspectionRejection.markerPeaksOverflow) {
    return null;
  }
  return switch (report.end) {
    ScanRejected(reason: ScanRejectReason.noMarker) =>
      const ScreenshotExplanation(
        headline: 'No item in the latest screenshot',
        nextStep: "Open an item's inspect window, then take a screenshot.",
        shortLabel: 'no item in the screenshot',
      ),
    ScanRejected(reason: ScanRejectReason.multipleWindows) =>
      const ScreenshotExplanation(
        headline: 'More than one inspect window is open',
        nextStep: 'Close the others, then take another screenshot.',
        shortLabel: 'more than one inspect window',
      ),
    ScanRejected(reason: ScanRejectReason.incompleteName) =>
      const ScreenshotExplanation(
        headline: "The item's name is covered or cut off",
        nextStep: 'Show the whole name, then take another screenshot.',
        shortLabel: 'item name covered or cut off',
      ),
    ScanFailed(failure: ScanFailure(code: ScanFailureCode.imageDecodeFailed)) =>
      const ScreenshotExplanation(
        headline: "The latest screenshot couldn't be opened",
        nextStep: 'Take another screenshot.',
        shortLabel: "screenshot couldn't be opened",
      ),
    _ => null,
  };
}

/// Reads as "Found in raid: <label>".
String firLabel(FirState state) => switch (state) {
  FirState.unknown => 'unknown',
  FirState.yes => 'yes',
  FirState.no => 'no',
};

/// Names where an item activity entry came from.
String activitySourceLabel(ActivitySource source) => switch (source) {
  ActivitySource.manual => 'Manual',
  ActivitySource.scan => 'Scan',
  ActivitySource.importedScan => 'Imported scan',
  ActivitySource.importedManual => 'Imported manual',
};

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

enum _AgeUnit {
  recent('', Duration(seconds: 10)),
  seconds('s', Duration(seconds: 1)),
  minutes('min', Duration(minutes: 1)),
  hours('h', Duration(hours: 1)),
  days('d', Duration(days: 1));

  const _AgeUnit(this.label, this.step);
  final String label;
  final Duration step;
}

_AgeUnit _ageUnit(Duration age) {
  if (age < _AgeUnit.recent.step) return _AgeUnit.recent;
  if (age < _AgeUnit.minutes.step) return _AgeUnit.seconds;
  if (age < _AgeUnit.hours.step) return _AgeUnit.minutes;
  if (age < _AgeUnit.days.step) return _AgeUnit.hours;
  return _AgeUnit.days;
}

/// How long ago [observedAt] was, as of [now].
///
/// Reads "just now" under 10 seconds (and for a future time), then "N s",
/// "N min", "N h" or "N d", flooring to the largest whole unit.
String relativeAgeLabel(DateTime observedAt, DateTime now) {
  final age = now.difference(observedAt);
  final unit = _ageUnit(age);
  if (unit == _AgeUnit.recent) return 'just now';
  return '${age.inMicroseconds ~/ unit.step.inMicroseconds} ${unit.label}';
}

/// Time until [relativeAgeLabel] next changes for this observation.
Duration relativeAgeRefreshDelay(DateTime observedAt, DateTime now) {
  final age = now.difference(observedAt);
  final unit = _ageUnit(age);
  if (unit == _AgeUnit.recent) return unit.step - age;
  final step = unit.step.inMicroseconds;
  return Duration(microseconds: step - age.inMicroseconds % step);
}

/// Formats [time] in the local time zone relative to [now].
///
/// Returns `HH:mm` when [time] falls on the same local day as [now],
/// `d MMM HH:mm` (for example `3 Oct 14:32`) for any other day, and
/// `unknown` when [time] is `null`.
String localTimeLabel(DateTime? time, {required DateTime now}) {
  if (time == null) return 'unknown';
  final local = time.toLocal();
  final today = now.toLocal();
  final clock =
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay ? clock : '${local.day} ${_months[local.month - 1]} $clock';
}

/// Formats the time of a completed check as [localTimeLabel] does, with the
/// year appended when it is not the year of [now].
///
/// A check from an earlier year would otherwise read as a recent day.
String checkedTimeLabel(DateTime time, {required DateTime now}) {
  final label = localTimeLabel(time, now: now);
  final year = time.toLocal().year;
  return year == now.toLocal().year ? label : '$label ($year)';
}

/// Formats a short age without reporting negative elapsed time.
String settingsAge(DateTime time, DateTime now) {
  final age = now.difference(time);
  if (age.inDays >= 1) return '${age.inDays} d';
  if (age.inHours >= 1) return '${age.inHours} h';
  if (age.inMinutes >= 1) return '${age.inMinutes} min';
  return 'just now';
}

/// The player-facing name of a game [mode].
String modeLabel(Object mode) => switch (mode.toString().split('.').last) {
  'pvp' => 'PvP',
  'pve' => 'PvE',
  'seasonal' => 'Seasonal',
  _ => 'Unknown',
};

/// The player-facing name of the map with the given [id].
String mapLabel(String id) => switch (id) {
  'thelab' => 'The Lab',
  'streetsoftarkov' => 'Streets',
  'groundzero' => 'Ground Zero',
  _ => id.isEmpty ? id : '${id[0].toUpperCase()}${id.substring(1)}',
};

/// The verdict word shown on a decision card's plate.
String recommendationLabel(Recommendation value) => switch (value) {
  Recommendation.keep => 'Keep',
  Recommendation.keepForLater => 'Keep for later',
  Recommendation.check => 'Check / May Need',
  Recommendation.flea => 'Flea',
  Recommendation.trader => 'Trader',
  Recommendation.priceUnavailable => 'Price unavailable',
};
