import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/game_paths.dart';
import '../data/raid_panel_ocr.dart';
import '../data/screenshot_directory_watcher.dart';
import '../data/session_log_reader.dart';
import '../domain/catalog.dart';
import '../domain/map_session.dart';
import '../domain/raid_exfil_matcher.dart';
import '../domain/raid_panel_text_parser.dart';
import '../domain/screenshot_filename.dart';
import '../domain/settings.dart';
import '../maps/prepared_map.dart';
import 'screenshot_intake.dart';
import 'settings_controller.dart';

export 'screenshot_intake.dart' show GameFolderBinding;

/// How an explicit Read Latest ended.
sealed class ReadLatestOutcome {
  const ReadLatestOutcome();
}

/// The newest screenshot was read and applied to the session.
final class ReadLatestApplied extends ReadLatestOutcome {
  const ReadLatestApplied();
}

/// The folder exists and holds no screenshot.
final class ReadLatestNoScreenshot extends ReadLatestOutcome {
  const ReadLatestNoScreenshot();
}

/// The folder or its newest screenshot could not be read.
final class ReadLatestUnavailable extends ReadLatestOutcome {
  const ReadLatestUnavailable(this.reason);

  /// The cause of this read, even if a watch update has since arrived.
  final ScreenshotReadFailure reason;
}

/// The read was overtaken by a newer read, a screenshot, a context change or
/// closing, so nothing was applied and nothing should be reported.
final class ReadLatestSuperseded extends ReadLatestOutcome {
  const ReadLatestSuperseded();
}

final class _ModePick {
  _ModePick(this.at, [this.boundary]);

  final DateTime at;
  final ModeAppendBoundary? boundary;
  bool ended = false;

  void observe(SessionLogState state, ModeReport report) {
    final frontier = boundary;
    ended =
        ended ||
        report.latestTime.isAfter(at) ||
        (frontier != null &&
            frontier.incarnation == state.incarnation &&
            report.recordOffset >= frontier.offset);
  }
}

/// The sole ephemeral selection/evidence authority. No Scanner collaborator.
///
/// Owns the effective log folder and forwards screenshot folder bindings from
/// [ScreenshotIntake] so Settings observes them without running its own
/// discovery.
class MapSessionController extends ChangeNotifier {
  MapSessionController({
    required this.settings,
    RaidPanelOcr? panelOcr,
    DateTime Function()? clock,
    SessionLogReader? logReader,
    ScreenshotIntake? screenshotIntake,
    Future<RaidPanelEvidence> Function(Uint8List)? recognize,
    GamePathDiscovery? discovery,
  }) : _panelOcr = panelOcr,
       _clock = clock ?? DateTime.now,
       _logs = logReader ?? SessionLogReader(),
       _intake =
           screenshotIntake ??
           ScreenshotIntake(
             settings: settings,
             discovery: discovery,
             clock: clock,
           ),
       _ownsIntake = screenshotIntake == null,
       _recognize = recognize ?? panelOcr?.recognize,
       _discovery = discovery;
  final SettingsController settings;
  final RaidPanelOcr? _panelOcr;
  final DateTime Function() _clock;
  final SessionLogReader _logs;
  final ScreenshotIntake _intake;
  final bool _ownsIntake;
  final Future<RaidPanelEvidence> Function(Uint8List)? _recognize;

  /// Locates unconfigured log inputs; null keeps empty settings disabled.
  final GamePathDiscovery? _discovery;
  GameFolderBinding _logFolder = (revision: 0, path: null, failed: false);

  /// The current game log folder, independent of the first reader scan.
  GameFolderBinding get logFolder => _logFolder;

  /// The current screenshots folder, independent of its first listing.
  GameFolderBinding get screenshotFolder => _intake.folder;

  String get _logDirectory => _logFolder.path ?? '';
  SessionLogState _log = const SessionLogState();
  GameMode _reportedMode = GameMode.unknown;
  _ModePick? _modePick;
  final _pendingModePicks = <_ModePick>{};
  ScreenshotInputReport _screenshot = disabledScreenshotInput;
  String? _screenshotEvidenceMessage;
  MapPlayerSample? _sample;
  bool _assumedAssociation = false;
  String? _savedPath;
  DateTime? _savedModifiedAt;
  RaidPanelEvidence? _rawEvidence;
  RaidPanelEvidence? _evidence;
  Set<String> _highlights = const {};
  PreparedMap? _map;
  RaidExfilMatcher? _matcher;
  int _contentGeneration = -1;
  int _epoch = 0;
  int _context = 0;
  int _order = 0;
  DateTime? _contextStarted;
  AppSettings? _preferences;
  bool _initialized = false;
  bool _closed = false;
  bool _readingLatest = false;
  DateTime? _raidMatchedAt;
  StreamSubscription<SessionLogState>? _logSubscription;
  StreamSubscription<ScreenshotIntakeEvent>? _intakeEventsSubscription;
  StreamSubscription<ScreenshotInputReport>? _statusSubscription;
  final Set<String> _knownContentIds = {};
  ScreenshotKey? _watermark;
  SavedScreenshot? _scanCandidate;
  Future<void> _logBinding = Future.value();
  Future<void>? _active;
  Future<void>? _closing;
  Future<void>? _initializing;
  _ScreenshotRequest? _pending;

  /// The saved screenshot time of the panel that set the raid highlights.
  DateTime? get raidMatchedAt => _raidMatchedAt;

  String get effectiveMapId =>
      settings.settings.followGameLogs && _log.detectedMapId != null
      ? _log.detectedMapId!
      : settings.settings.selectedMap;
  bool get _modeFromLog =>
      _reportedMode != GameMode.unknown &&
      (_modePick == null || _modePick!.ended);

  /// The app's mode, independent of the mode used for recorded log events.
  GameMode get effectiveMode =>
      _modeFromLog ? _reportedMode : settings.settings.mode;

  /// Commits a manual choice, or clears it when asked to use the game log.
  Future<bool> chooseMode(GameMode mode) async {
    if (mode == GameMode.unknown) {
      return settings.setMode(mode, onCommitted: () => _modePick = null);
    }
    final pick = _ModePick(_clock().toUtc(), _logs.modeAppendBoundary());
    _pendingModePicks.add(pick);
    try {
      return await settings.setMode(
        mode,
        pickedAt: pick.at,
        onCommitted: () => _modePick = pick,
      );
    } finally {
      _pendingModePicks.remove(pick);
    }
  }

  bool get _disagreement =>
      _log.detectedMapId != null && _log.detectedMapId != effectiveMapId;
  bool get _waitingForLogContext =>
      _log.detectedMapId == null ||
      _log.sessionId == null ||
      _log.status != MapInputStatus.watching;
  MapSessionState get state => MapSessionState(
    effectiveMapId: effectiveMapId,
    effectiveMode: effectiveMode,
    modeFromLog: _modeFromLog,
    followGameLogs: settings.settings.followGameLogs,
    detectedMapId: _log.detectedMapId,
    detectedMode: _log.detectedMode,
    sessionEpoch: _epoch,
    sessionId: _log.sessionId,
    logStatus: _log.status,
    logDirectory: _logDirectory,
    logDirectoryDetected:
        _logDirectory.isNotEmpty && settings.settings.gameLogDirectory.isEmpty,
    screenshotDirectoryDetected:
        _screenshot.directory.isNotEmpty &&
        settings.settings.screenshotDirectory.isEmpty,
    screenshot: _screenshot,
    logMessage: _log.message,
    screenshotMessage: _screenshotDiagnostics,
    raidLogsMessage: _log.raidLogsMessage,
    playerSample: _sample,
    raidEvidence: _evidence,
    raidHighlightIds: _highlights,
    mapDisagreement: _disagreement,
    readingLatest: _readingLatest,
    assumedAssociation: _assumedAssociation,
    savedScreenshotPath: _savedPath,
    savedScreenshotModifiedAt: _savedModifiedAt,
    processingScreenshot: _active != null,
    pendingScreenshotPath: _pending?.saved.path,
  );

  String? get _screenshotDiagnostics {
    final notes = [
      ?_screenshot.message,
      ?_screenshot.watchMessage,
      ?_screenshotEvidenceMessage,
      if (_disagreement) 'Detected map differs from the selected map; watched screenshots are ignored. Read Latest can apply a saved sample to the selected map as assumed evidence.',
    ];
    return notes.isEmpty ? null : notes.join(' ');
  }

  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    if (_closed || _initialized) return;
    _initialized = true;
    _logSubscription = _logs.states.listen(_onLog);
    _screenshot = _intake.status;
    if (_intake.hasBaseline) _watermark = _intake.baselineMaxKey;
    _intakeEventsSubscription = _intake.events.listen(_onIntakeEvent);
    _statusSubscription = _intake.statuses.listen((status) {
      if (_closed) return;
      _screenshot = status;
      notifyListeners();
    });
    _intake.addListener(_onIntakeChanged);
    settings.addListener(_onPreferences);
    _onPreferences();
    await Future.wait([_logBinding, _intake.initialize()]);
  }

  void _onIntakeChanged() {
    if (!_closed) notifyListeners();
  }

  void _resetScreenshotSelection() {
    _knownContentIds.clear();
    _watermark = null;
    _scanCandidate = null;
  }

  bool _eligibleScreenshotOrder(SavedScreenshot saved) {
    final watermark = _watermark;
    return watermark == null ||
        compareScreenshotKeys((
              modifiedAt: saved.modifiedAt,
              path: saved.path,
            ), watermark) >=
            0;
  }

  void _onIntakeEvent(ScreenshotIntakeEvent event) {
    if (_closed) return;
    switch (event) {
      case ScreenshotIntakeBindingChanged():
        _resetScreenshotSelection();
      case ScreenshotIntakeBaseline(:final maxKey):
        _watermark = maxKey;
        _scanCandidate = null;
      case ScreenshotIntakeArrival(:final arrival):
        final saved = arrival.screenshot;
        final novel = _knownContentIds.add(saved.contentId);
        if (novel && _eligibleScreenshotOrder(saved)) {
          _scanCandidate = saved;
        }
      case ScreenshotIntakeScanEnded():
        final candidate = _scanCandidate;
        _scanCandidate = null;
        if (candidate == null) return;
        _watermark = (modifiedAt: candidate.modifiedAt, path: candidate.path);
        // Without log context, watched samples are labeled assumed. A known
        // map disagreement requires the explicit Read Latest association.
        if (_disagreement ||
            (_contextStarted != null &&
                !candidate.modifiedAt.isAfter(_contextStarted!))) {
          return;
        }
        _readingLatest = false;
        _enqueue(
          candidate,
          assumed: _waitingForLogContext,
          order: ++_order,
          context: _context,
        );
    }
  }

  void _invalidate() {
    ++_context;
    ++_order;
    _contextStarted = _clock();
    _readingLatest = false;
    _sample = null;
    _assumedAssociation = false;
    _savedPath = null;
    _savedModifiedAt = null;
    _screenshotEvidenceMessage = null;
    _rawEvidence = null;
    _evidence = null;
    _highlights = const {};
    _raidMatchedAt = null;
    _pending?.complete();
    _pending = null;
  }

  void _onPreferences() {
    if (_closed) return;
    final next = settings.settings;
    final previous = _preferences;
    _preferences = next;
    final modeTime = next.modePickedAt;
    if (_modePick?.at != modeTime) {
      _modePick = modeTime == null ? null : _ModePick(modeTime);
      if (_modePick case final pick?) {
        if (_log.modeReport case final report?) pick.observe(_log, report);
      }
    }
    final logChanged =
        previous == null || previous.gameLogDirectory != next.gameLogDirectory;
    final screenshotsChanged =
        previous == null ||
        previous.screenshotDirectory != next.screenshotDirectory;
    if (previous == null ||
        previous.selectedMap != next.selectedMap ||
        previous.followGameLogs != next.followGameLogs ||
        logChanged ||
        screenshotsChanged) {
      _invalidate();
    }
    if (logChanged) {
      _log = const SessionLogState();
      ++_epoch;
    }
    if (logChanged) {
      final revision = _logFolder.revision + 1;
      _logFolder = (revision: revision, path: null, failed: false);
      _logBinding = _bindLogs(next.gameLogDirectory, revision);
    }
    notifyListeners();
  }

  Future<void> _bindLogs(String configured, int revision) async {
    bool current() => !_closed && _logFolder.revision == revision;
    try {
      final path = configured.isNotEmpty
          ? configured
          : await _discovery?.logs() ?? '';
      if (!current()) return;
      _logFolder = (revision: revision, path: path, failed: false);
      notifyListeners();
      if (current()) await _logs.bind(path);
    } catch (error) {
      if (!current()) return;
      if (_logFolder.path == null) {
        _logFolder = (revision: revision, path: '', failed: true);
      }
      _onLog(
        SessionLogState(
          status: MapInputStatus.error,
          message: 'Log input could not be bound: $error',
        ),
      );
    }
  }

  void _onLog(SessionLogState log) {
    if (_closed) return;
    final oldMap = effectiveMapId;
    final oldDisagreement = _disagreement;
    final sessionChanged =
        log.sessionId != _log.sessionId || log.incarnation != _log.incarnation;
    final detectionChanged = log.detectedMapId != _log.detectedMapId;
    final oldMode = effectiveMode;
    final report = log.modeReport;
    if (report != null && (sessionChanged || report != _log.modeReport)) {
      _reportedMode = report.mode;
      _modePick?.observe(log, report);
      for (final pick in _pendingModePicks) {
        pick.observe(log, report);
      }
    } else if (report == null && log.detectedMode != GameMode.unknown) {
      _reportedMode = log.detectedMode;
    }
    final modeChanged = oldMode != effectiveMode;
    // A backend or push log problem never touches the Map's log state.
    final raidLogsOnly =
        log.status == _log.status &&
        log.message == _log.message &&
        !sessionChanged &&
        !detectionChanged &&
        !modeChanged;
    _log = log;
    if (raidLogsOnly) {
      notifyListeners();
      return;
    }
    if (sessionChanged) ++_epoch;
    // An error with unchanged session, map and mode is transient (sharing
    // violation, rejected record): it stays visible but keeps the evidence.
    if (sessionChanged ||
        detectionChanged ||
        modeChanged ||
        oldMap != effectiveMapId ||
        oldDisagreement != _disagreement ||
        log.status == MapInputStatus.unavailable ||
        log.status == MapInputStatus.missing) {
      _invalidate();
    }
    notifyListeners();
  }

  /// Updates map metadata while preserving unrelated session and player state.
  ///
  /// [activeMarkers] supplies the coherent marker inventory for the content
  /// generation; omitting it retains the prepared map's bundled inventory.
  void updateMapContext(
    PreparedMap? map,
    int contentGeneration, {
    Iterable<PreparedMarker>? activeMarkers,
  }) {
    if (_closed ||
        (identical(_map, map) && _contentGeneration == contentGeneration)) {
      return;
    }
    final mapChanged = !identical(_map, map);
    if (mapChanged) _invalidate();
    final markers = activeMarkers ?? map?.markers ?? const <PreparedMarker>[];
    _matcher = map == null
        ? null
        : RaidExfilMatcher([
            for (final marker in markers)
              if (marker.category == 'extracts' ||
                  marker.category == 'transits')
                RaidExitIdentity(
                  id: marker.id,
                  name: marker.name,
                  transit: marker.category == 'transits',
                  aliases:
                      (marker.details['aliases'] as List?)
                          ?.whereType<String>()
                          .toList() ??
                      const [],
                ),
          ]);
    _map = map;
    _contentGeneration = contentGeneration;
    if (!mapChanged) _refreshEvidenceForMap();
    ++_context;
    ++_order;
    _readingLatest = false;
    _pending?.complete();
    _pending = null;
    notifyListeners();
  }

  void _refreshEvidenceForMap() {
    final evidence = _rawEvidence;
    final map = _map;
    if (evidence == null || map == null || map.id != effectiveMapId) return;
    final result = _matcher!.match(evidence);
    _evidence = RaidPanelEvidence(
      state: result.state,
      extractNames: evidence.extractNames,
      transitNames: evidence.transitNames,
      message: result.message ?? evidence.message,
      panel: evidence.panel,
      rawText: evidence.rawText,
    );
    _highlights = Set.unmodifiable(result.ids);
  }

  Future<ReadLatestOutcome> readLatest() async {
    if (_closed) return const ReadLatestSuperseded();
    final order = ++_order;
    final context = _context;
    _readingLatest = true;
    notifyListeners();
    try {
      await Future.wait([_logBinding, _intake.ready]);
      if (_closed || order != _order || context != _context) {
        return const ReadLatestSuperseded();
      }
      final read = await _intake.readLatest();
      // The order check stays: a watched screenshot advances it without
      // changing the context. Whatever the watcher returned is overridden.
      if (_closed || order != _order || context != _context) {
        return const ReadLatestSuperseded();
      }
      switch (read) {
        case ScreenshotFound(:final screenshot):
          _knownContentIds.add(screenshot.contentId);
          final key = (
            modifiedAt: screenshot.modifiedAt,
            path: screenshot.path,
          );
          if (_watermark == null ||
              compareScreenshotKeys(key, _watermark!) > 0) {
            _watermark = key;
          }
          await _enqueue(
            screenshot,
            assumed: true,
            order: order,
            context: context,
          );
          // A newer read or screenshot can replace this job while it waits.
          return _closed || order != _order || context != _context
              ? const ReadLatestSuperseded()
              : const ReadLatestApplied();
        case ScreenshotEmpty():
          return const ReadLatestNoScreenshot();
        case ScreenshotUnavailable(:final reason):
          return ReadLatestUnavailable(reason);
        case ScreenshotDiscarded():
          return const ReadLatestSuperseded();
      }
    } finally {
      if (!_closed && order == _order) {
        _readingLatest = false;
        notifyListeners();
      }
    }
  }

  Future<void> _enqueue(
    SavedScreenshot saved, {
    required bool assumed,
    required int order,
    required int context,
  }) {
    final request = _ScreenshotRequest(
      saved,
      assumed,
      order,
      context,
      _epoch,
      _contentGeneration,
    );
    if (_active != null) {
      _pending?.complete();
      _pending = request;
      notifyListeners();
    } else {
      _start(request);
    }
    return request.done.future;
  }

  bool _current(_ScreenshotRequest request) =>
      !_closed &&
      request.context == _context &&
      request.order == _order &&
      request.epoch == _epoch &&
      request.contentGeneration == _contentGeneration;

  void _start(_ScreenshotRequest request) {
    _active = _process(request).whenComplete(() {
      request.complete();
      _active = null;
      final next = _pending;
      _pending = null;
      if (next != null && !_closed) {
        _start(next);
      } else {
        next?.complete();
      }
      if (!_closed) notifyListeners();
    });
    if (!_closed) notifyListeners();
  }

  Future<void> _process(_ScreenshotRequest request) async {
    if (!_current(request)) return;
    final metadata = parseScreenshotFilename(request.saved.path);
    _assumedAssociation = request.assumed;
    _savedPath = request.saved.path;
    _savedModifiedAt = request.saved.modifiedAt;
    _sample = metadata == null
        ? null
        : MapPlayerSample(
            metadata: metadata,
            path: request.saved.path,
            modifiedAt: request.saved.modifiedAt,
            observedAt: _clock(),
            assumedAssociation: request.assumed,
            sessionEpoch: _epoch,
          );
    _screenshotEvidenceMessage = metadata == null
        ? 'Saved screenshot has no supported position metadata.'
        : request.assumed
        ? 'Saved sample assumed associated with the selected map; not proof of a live raid.'
        : null;
    await _recognizePanel(request);
  }

  Future<void> _recognizePanel(_ScreenshotRequest request) async {
    if (!_current(request)) return;
    RaidPanelEvidence evidence;
    try {
      evidence = _recognize == null
          ? RaidPanelEvidence(
              state: RaidPanelState.unavailable,
              message: 'Saved-panel OCR is unavailable.',
            )
          : await _recognize(request.saved.bytes);
    } catch (error) {
      evidence = RaidPanelEvidence(
        state: RaidPanelState.error,
        message: 'Saved-panel recognition failed: $error',
      );
    }
    if (!_current(request)) return;
    final map = _map;
    _rawEvidence = evidence;
    _evidence = evidence;
    if (map != null && map.id == effectiveMapId) {
      final result = _matcher!.match(evidence);
      _evidence = RaidPanelEvidence(
        state: result.state,
        extractNames: evidence.extractNames,
        transitNames: evidence.transitNames,
        message: result.message ?? evidence.message,
        panel: evidence.panel,
        rawText: evidence.rawText,
      );
      if (result.state == RaidPanelState.recognized ||
          result.state == RaidPanelState.empty) {
        _highlights = Set.unmodifiable(result.ids);
        _raidMatchedAt = request.saved.modifiedAt;
      }
    }
  }

  /// Stop ingress, fence publications, then drain OCR before freeing its owner.
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    if (_closed) return;
    _closed = true;
    _invalidate();
    settings.removeListener(_onPreferences);
    _intake.removeListener(_onIntakeChanged);
    await _logSubscription?.cancel();
    await _intakeEventsSubscription?.cancel();
    await _statusSubscription?.cancel();
    try {
      await _logBinding;
      await _logs.close();
      if (_ownsIntake) await _intake.close();
      await _active;
      await _panelOcr?.close();
    } finally {
      super.dispose();
    }
  }
}

class _ScreenshotRequest {
  _ScreenshotRequest(
    this.saved,
    this.assumed,
    this.order,
    this.context,
    this.epoch,
    this.contentGeneration,
  );
  final SavedScreenshot saved;
  final bool assumed;
  final int order;
  final int context;
  final int epoch;
  final int contentGeneration;
  final Completer<void> done = Completer<void>();
  void complete() {
    if (!done.isCompleted) done.complete();
  }
}
