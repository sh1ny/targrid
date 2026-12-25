import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/game_paths.dart';
import '../data/screenshot_directory_watcher.dart';
import '../data/screenshot_folder_lister.dart';
import '../domain/map_session.dart';
import 'settings_controller.dart';

/// One input binding: a new revision has a null path until it resolves.
typedef GameFolderBinding = ({int revision, String? path, bool failed});

/// A handle that keeps a screenshot protected from cleanup until released.
///
/// Calling [release] more than once has no additional effect.
final class ScreenshotReadHold {
  /// Creates a hold backed by [onRelease].
  ScreenshotReadHold(void Function() onRelease) : _onRelease = onRelease;

  void Function()? _onRelease;

  /// Releases this hold once.
  void release() {
    final callback = _onRelease;
    if (callback == null) return;
    _onRelease = null;
    callback();
  }
}

/// One stable screenshot delivered synchronously during a watch scan.
final class ScreenshotArrival {
  /// Creates an arrival for [screenshot] with [onRetain] active only during
  /// synchronous delivery.
  ScreenshotArrival(this.screenshot, {this._onRetain});

  /// The stably read screenshot bytes and metadata.
  final SavedScreenshot screenshot;

  ScreenshotReadHold Function()? _onRetain;
  bool _delivering = true;

  /// The absolute path of the saved screenshot.
  String get path => screenshot.path;

  /// The last-modified timestamp captured with the stable read.
  DateTime get modifiedAt => screenshot.modifiedAt;

  /// The shared read-only file bytes.
  Uint8List get bytes => screenshot.bytes;

  /// The SHA-256 content digest of [bytes].
  String get contentId => screenshot.contentId;

  /// Acquires a separately releasable read hold for asynchronous follow-up work.
  ///
  /// Must be called only during the synchronous delivery callback and released
  /// once in `finally` on every outcome, including abandoned work. Throws
  /// [StateError] if called after synchronous delivery ends.
  ScreenshotReadHold retain() {
    if (!_delivering) {
      throw StateError(
        'ScreenshotArrival.retain() may only be called during synchronous delivery.',
      );
    }
    return _onRetain?.call() ?? ScreenshotReadHold(() {});
  }

  /// Marks the end of synchronous delivery so later [retain] calls fail.
  void endDelivery() {
    _delivering = false;
    _onRetain = null;
  }
}

/// Synchronous lifecycle events published by [ScreenshotIntake].
sealed class ScreenshotIntakeEvent {
  const ScreenshotIntakeEvent();
}

/// A new screenshot folder binding started; consumers should reset binding state.
final class ScreenshotIntakeBindingChanged extends ScreenshotIntakeEvent {
  /// Creates a binding-changed event.
  const ScreenshotIntakeBindingChanged();
}

/// The active binding established its silent baseline.
final class ScreenshotIntakeBaseline extends ScreenshotIntakeEvent {
  /// Creates a baseline event with the maximum key present, if any.
  const ScreenshotIntakeBaseline(this.maxKey);

  /// The newest `(modifiedAt, path)` key in the baseline, or `null` if empty.
  final ScreenshotKey? maxKey;
}

/// One stable screenshot arrived during the current watch scan.
final class ScreenshotIntakeArrival extends ScreenshotIntakeEvent {
  /// Creates an arrival event wrapping [arrival].
  const ScreenshotIntakeArrival(this.arrival);

  /// The delivered arrival.
  final ScreenshotArrival arrival;
}

/// The current watch scan finished delivering its arrivals.
final class ScreenshotIntakeScanEnded extends ScreenshotIntakeEvent {
  /// Creates a scan-end boundary event.
  const ScreenshotIntakeScanEnded();
}

/// Sole application owner of the screenshot folder, stable reads, ordered
/// arrivals, and cleanup folder listing.
class ScreenshotIntake extends ChangeNotifier {
  /// Creates an intake bound to [settings].
  ScreenshotIntake({
    required this.settings,
    ScreenshotDirectoryWatcher? watcher,
    ScreenshotFolderLister? lister,
    this._discovery,
    DateTime Function()? clock,
  }) : _watcher = watcher ?? ScreenshotDirectoryWatcher(clock: clock),
       _lister = lister ?? ScreenshotFolderLister() {
    _watcher.attachReadGate(tryEnter: _tryEnterRead, exit: _exitRead);
  }

  static const _moving = -1;

  /// Application settings providing the configured screenshot directory.
  final SettingsController settings;
  final ScreenshotDirectoryWatcher _watcher;
  final ScreenshotFolderLister _lister;
  final GamePathDiscovery? _discovery;

  /// Positive reader counts or [_moving] keyed by case-folded basename on
  /// Windows (exact elsewhere). Never cleared on rebind.
  final Map<String, int> _activeNames = {};

  final _events = StreamController<ScreenshotIntakeEvent>.broadcast(sync: true);
  final _arrivals = StreamController<ScreenshotArrival>.broadcast(sync: true);
  final _statuses = StreamController<ScreenshotInputReport>.broadcast(
    sync: true,
  );

  GameFolderBinding _folder = (revision: 0, path: null, failed: false);
  ScreenshotInputReport _status = disabledScreenshotInput;
  final ValueNotifier<ScreenshotInputReport> _statusNotifier =
      ValueNotifier<ScreenshotInputReport>(disabledScreenshotInput);
  bool _hasBaseline = false;
  ScreenshotKey? _baselineMaxKey;
  String? _configuredDirectory;
  bool _initialized = false;
  bool _closed = false;
  Future<void>? _initializing;
  Future<void>? _closing;
  Future<void> _binding = Future.value();
  StreamSubscription<ScreenshotWatchEvent>? _watchEvents;
  StreamSubscription<ScreenshotInputReport>? _watchStatuses;

  /// The current screenshots folder binding, independent of its first listing.
  GameFolderBinding get folder => _folder;

  /// The latest screenshot input report.
  ScreenshotInputReport get status => _status;

  /// Reactive view of [status] for UI listeners.
  ValueListenable<ScreenshotInputReport> get statusListenable =>
      _statusNotifier;

  /// Whether the current binding has established its silent baseline.
  bool get hasBaseline => _hasBaseline;

  /// The maximum `(modifiedAt, path)` key of the current binding's baseline.
  ScreenshotKey? get baselineMaxKey => _baselineMaxKey;

  /// Completes when the latest folder binding resolution finishes.
  Future<void> get ready => _binding;

  /// Synchronous lifecycle events for consumers that track binding and scan boundaries.
  Stream<ScreenshotIntakeEvent> get events => _events.stream;

  /// Synchronous stable arrivals in scan order, ascending `(modifiedAt, path)`.
  Stream<ScreenshotArrival> get arrivals => _arrivals.stream;

  /// Directory and stable-read status updates.
  Stream<ScreenshotInputReport> get statuses => _statuses.stream;

  /// Whether a paced watch batch is waiting for the scan consumer to finish
  /// its active delivery before reading the next candidate.
  ValueListenable<bool> get hasPendingScanBatch => _watcher.waitingForConsumer;

  /// Attaches or clears one-way producer pacing for automatic watch scans.
  ///
  /// Must be called before [initialize] when pacing a scan consumer. The wait
  /// is strictly one-way: the consumer never awaits the watcher.
  void attachScanConsumerPacing(Future<void>? Function()? activeConsumerDrain) {
    _watcher.attachConsumerPacing(activeConsumerDrain);
  }

  /// Starts observing settings and binds the initial screenshot folder.
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    if (_closed || _initialized) return;
    _initialized = true;
    _watchEvents = _watcher.events.listen(_onWatchEvent);
    _watchStatuses = _watcher.statuses.listen(_onWatchStatus);
    settings.addListener(_onSettingsChanged);
    _onSettingsChanged();
    await _binding;
  }

  static String _holdKey(String pathOrName) {
    final slash = pathOrName.lastIndexOf('/');
    final backslash = pathOrName.lastIndexOf('\\');
    final separator = slash > backslash ? slash : backslash;
    final base = separator < 0
        ? pathOrName
        : pathOrName.substring(separator + 1);
    return Platform.isWindows ? base.toLowerCase() : base;
  }

  bool _tryEnterRead(String path) {
    final key = _holdKey(path);
    final current = _activeNames[key];
    if (current == _moving) return false;
    _activeNames[key] = (current ?? 0) + 1;
    return true;
  }

  void _exitRead(String path) {
    final key = _holdKey(path);
    final current = _activeNames[key];
    if (current == null || current <= 0) return;
    if (current == 1) {
      _activeNames.remove(key);
    } else {
      _activeNames[key] = current - 1;
    }
  }

  ScreenshotReadHold _retainRead(String path) {
    final key = _holdKey(path);
    final current = _activeNames[key];
    if (current == null || current <= 0) {
      throw StateError(
        'Cannot retain a screenshot without an active read hold.',
      );
    }
    _activeNames[key] = current + 1;
    return ScreenshotReadHold(() => _exitRead(path));
  }

  /// Synchronously excludes held names from [names], marks the remaining names
  /// as moving, and returns the submittable list with a one-shot release
  /// callback bound to settlement of the recycle call.
  ({List<String> submit, void Function() release}) beginCleanupBatch(
    List<String> names,
  ) {
    final submit = <String>[];
    final markedKeys = <String>[];
    for (final name in names) {
      final key = _holdKey(name);
      if (_activeNames.containsKey(key)) continue;
      _activeNames[key] = _moving;
      markedKeys.add(key);
      submit.add(name);
    }
    var released = false;
    void release() {
      if (released) return;
      released = true;
      for (final key in markedKeys) {
        if (_activeNames[key] == _moving) _activeNames.remove(key);
      }
    }

    return (submit: submit, release: release);
  }

  void _onWatchEvent(ScreenshotWatchEvent event) {
    if (_closed) return;
    switch (event) {
      case ScreenshotBaselineEstablished(:final maxKey):
        _hasBaseline = true;
        _baselineMaxKey = maxKey;
        _events.add(ScreenshotIntakeBaseline(maxKey));
      case ScreenshotWatchArrival(:final screenshot):
        final revision = _folder.revision;
        final arrival = ScreenshotArrival(
          screenshot,
          onRetain: () => _retainRead(screenshot.path),
        );
        try {
          _arrivals.add(arrival);
          if (!_closed && _folder.revision == revision) {
            _events.add(ScreenshotIntakeArrival(arrival));
          }
        } finally {
          arrival.endDelivery();
        }
      case ScreenshotWatchScanEnded():
        _events.add(const ScreenshotIntakeScanEnded());
    }
  }

  void _onWatchStatus(ScreenshotInputReport report) {
    if (_closed) return;
    _status = report;
    _statusNotifier.value = report;
    _statuses.add(report);
  }

  void _onSettingsChanged() {
    if (_closed) return;
    final configured = settings.settings.screenshotDirectory;
    if (_configuredDirectory != null && _configuredDirectory == configured) {
      return;
    }
    _configuredDirectory = configured;
    final revision = _folder.revision + 1;
    _folder = (revision: revision, path: null, failed: false);
    _hasBaseline = false;
    _baselineMaxKey = null;
    _events.add(const ScreenshotIntakeBindingChanged());
    notifyListeners();
    final resolution = _resolveBinding(configured, revision);
    _binding = _watcher.bindResolved(() async {
      final resolved = await resolution;
      if (_folder.revision != revision) return '';
      if (resolved.failure case final failure?) throw failure;
      return resolved.path;
    });
  }

  Future<({String path, Object? failure})> _resolveBinding(
    String configured,
    int revision,
  ) async {
    var path = '';
    Object? failure;
    try {
      path = await _resolveScreenshotDirectory(configured);
    } catch (error) {
      failure = error;
    }
    if (!_closed && _folder.revision == revision) {
      _folder = (revision: revision, path: path, failed: failure != null);
      notifyListeners();
    }
    return (path: path, failure: failure);
  }

  Future<String> _resolveScreenshotDirectory(String configured) async =>
      configured.isNotEmpty
      ? configured
      : await _discovery?.screenshots() ?? '';

  /// Resolves the saved screenshot folder to an absolute path for cleanup.
  ///
  /// Returns an empty string if the folder cannot be resolved or the saved
  /// folder setting changes during resolution. Does not wait for the watcher
  /// to bind.
  Future<String> resolveCleanupFolder() async {
    if (_closed) return '';
    final configured = settings.settings.screenshotDirectory;
    var changed = false;
    void trackFolder() {
      if (settings.settings.screenshotDirectory != configured) changed = true;
    }

    settings.addListener(trackFolder);
    try {
      final directory = await _resolveScreenshotDirectory(configured);
      if (_closed ||
          changed ||
          settings.settings.screenshotDirectory != configured ||
          directory.isEmpty) {
        return '';
      }
      final path = Platform.isWindows
          ? directory.replaceAll('/', r'\')
          : directory;
      final absolute = Directory(path).absolute;
      return absolute.isAbsolute ? absolute.path : '';
    } catch (_) {
      return '';
    } finally {
      settings.removeListener(trackFolder);
    }
  }

  /// Lists direct regular files in [folder] for cleanup selection.
  Future<ScreenshotFolderListing> listCleanupFolder(String folder) =>
      _lister.list(folder);

  /// Explicitly reads the newest saved screenshot without advancing watch state.
  Future<ScreenshotRead> readLatest() async {
    if (_closed) return const ScreenshotDiscarded();
    await _binding;
    if (_closed) return const ScreenshotDiscarded();
    return _watcher.readLatest();
  }

  /// Runs one deterministic watch reconciliation scan.
  Future<void> rescan() => _watcher.rescan();

  /// Stops watching, cancels timers, and drains outstanding reads and binds.
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    if (_closed) return;
    _closed = true;
    settings.removeListener(_onSettingsChanged);
    final watcherClose = _watcher.close();
    await _watchEvents?.cancel();
    await _watchStatuses?.cancel();
    try {
      await watcherClose;
      await _binding;
      await _arrivals.close();
      await _events.close();
      await _statuses.close();
    } finally {
      _statusNotifier.dispose();
      super.dispose();
    }
  }
}
