import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;

import '../domain/map_session.dart';

final _screenshotExtension = RegExp(r'\.(png|jpe?g)$', caseSensitive: false);

/// Whether the file name uses an extension handled by screenshot intake.
bool hasScreenshotExtension(String path) => _screenshotExtension.hasMatch(path);

class SavedScreenshot {
  const SavedScreenshot({
    required this.path,
    required this.modifiedAt,
    required this.bytes,
    required this.contentId,
  });
  final String path;
  final DateTime modifiedAt;
  final Uint8List bytes;
  final String contentId;
}

/// What an explicit read of the newest saved screenshot found.
sealed class ScreenshotRead {
  const ScreenshotRead();
}

/// The newest screenshot was read stably.
final class ScreenshotFound extends ScreenshotRead {
  const ScreenshotFound(this.screenshot);

  /// The stable bytes and metadata of the newest screenshot.
  final SavedScreenshot screenshot;
}

/// The folder exists and holds no png or jpeg.
final class ScreenshotEmpty extends ScreenshotRead {
  const ScreenshotEmpty();
}

/// No screenshot could be read: no folder is bound, the folder is missing or
/// inaccessible, or the newest file is unreadable, oversized or still changing.
final class ScreenshotUnavailable extends ScreenshotRead {
  const ScreenshotUnavailable(this.reason);

  /// The cause captured by this read rather than the newest watch report.
  final ScreenshotReadFailure reason;
}

/// The watcher closed or moved to another folder before the read finished.
final class ScreenshotDiscarded extends ScreenshotRead {
  const ScreenshotDiscarded();
}

/// Sort key for ordering saved screenshots by modification time then path.
typedef ScreenshotKey = ({DateTime modifiedAt, String path});

/// Compares two screenshot keys by modification time then path ascending.
int compareScreenshotKeys(ScreenshotKey a, ScreenshotKey b) {
  final order = a.modifiedAt.compareTo(b.modifiedAt);
  return order == 0 ? a.path.compareTo(b.path) : order;
}

/// Synchronous lifecycle events published by [ScreenshotDirectoryWatcher].
sealed class ScreenshotWatchEvent {
  const ScreenshotWatchEvent();
}

/// The current binding established its silent baseline.
final class ScreenshotBaselineEstablished extends ScreenshotWatchEvent {
  /// Creates a baseline event with the maximum key present, if any.
  const ScreenshotBaselineEstablished(this.maxKey);

  /// The newest `(modifiedAt, path)` key in the baseline, or `null` if empty.
  final ScreenshotKey? maxKey;
}

/// One stable screenshot arrival observed during a watch scan.
final class ScreenshotWatchArrival extends ScreenshotWatchEvent {
  /// Creates an arrival event for [screenshot].
  const ScreenshotWatchArrival(this.screenshot);

  /// The stably read screenshot.
  final SavedScreenshot screenshot;
}

/// A watch scan finished delivering its arrivals.
final class ScreenshotWatchScanEnded extends ScreenshotWatchEvent {
  /// Creates a scan-end boundary event.
  const ScreenshotWatchScanEnded();
}

/// Watch and explicit reads share the same stable-file reader and ordering.
/// Initial files form a silent baseline; subsequent watch scans deliver every
/// stable arrival once per observed presence in ascending `(modifiedAt, path)`
/// order.
class ScreenshotDirectoryWatcher {
  /// Uses [clock] to timestamp successful reads, not listing or OCR.
  ScreenshotDirectoryWatcher({
    this.stabilityDelay = const Duration(milliseconds: 80),
    this.pollInterval = const Duration(seconds: 1),
    this.maxBytes = 64 * 1024 * 1024,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration stabilityDelay;
  final Duration pollInterval;
  final int maxBytes;
  final DateTime Function() _clock;
  final _screenshots = StreamController<SavedScreenshot>.broadcast(sync: true);
  final _events = StreamController<ScreenshotWatchEvent>.broadcast(sync: true);
  final _statuses = StreamController<ScreenshotInputReport>.broadcast(
    sync: true,
  );

  /// Stable arrivals in scan order, ascending `(modifiedAt, path)` within a scan.
  Stream<SavedScreenshot> get screenshots => _screenshots.stream;

  /// Synchronous baseline, arrival, and scan-end events for the active binding.
  Stream<ScreenshotWatchEvent> get events => _events.stream;

  /// Directory and stable-read outcomes, including whether the watch fell back to polling.
  Stream<ScreenshotInputReport> get statuses => _statuses.stream;

  String _directory = '';
  int _generation = 0;
  bool _closed = false;
  bool _watchOnRecovery = false;
  bool _baselineEstablished = false;
  ScreenshotInputReport _report = disabledScreenshotInput;
  DateTime? _lastReadAt;
  bool _polling = false;
  String? _watchMessage;
  _InputResult _input = (
    status: MapInputStatus.disabled,
    failure: null,
    message: null,
  );
  _FileIssue? _fileIssue;
  Timer? _timer;
  StreamSubscription<FileSystemEvent>? _watch;
  Future<void>? _active;
  Future<void>? _closing;
  Future<void> _tail = Future.value();
  bool _pending = false;
  final Map<String, String> _seen = {};
  final Map<String, _Stamp> _fileStamps = {};
  final Set<String> _dirty = {};
  final Set<Future<void>> _scans = {};
  final Set<Future<ScreenshotRead>> _reads = {};
  final Set<Future<void>> _bindings = {};
  bool Function(String path)? _tryEnterRead;
  void Function(String path)? _exitRead;
  Future<void>? Function()? _activeConsumerDrain;
  List<String>? _activeSuffix;
  Completer<void>? _waitCancel;
  final ValueNotifier<bool> _waitingForConsumer = ValueNotifier<bool>(false);

  /// Whether a paced watch scan is currently waiting for the attached scan
  /// consumer to finish its active delivery before reading the next candidate.
  ///
  /// Never turns `true` merely because the folder was listed.
  ValueListenable<bool> get waitingForConsumer => _waitingForConsumer;

  /// Attaches an in-process read coordination gate used before stability waits
  /// and released after synchronous delivery or read exit.
  ///
  /// Optional [activeConsumerDrain] enables one-way producer pacing: the
  /// watcher awaits a non-null drain future before reading the next eligible
  /// candidate into memory. The consumer must never await a watch scan,
  /// explicit read, Map, cleanup, history, or log flush.
  void attachReadGate({
    required bool Function(String path) tryEnter,
    required void Function(String path) exit,
    Future<void>? Function()? activeConsumerDrain,
  }) {
    _tryEnterRead = tryEnter;
    _exitRead = exit;
    if (activeConsumerDrain != null) {
      _activeConsumerDrain = activeConsumerDrain;
    }
  }

  /// Attaches or clears one-way producer pacing for automatic watch scans.
  ///
  /// When non-null, [_scan] awaits the returned active consumer drain future
  /// before reading each eligible candidate into memory while holding unread
  /// candidate names against internal cleanup. The wait is strictly one-way:
  /// the consumer never awaits the watcher.
  void attachConsumerPacing(Future<void>? Function()? activeConsumerDrain) {
    _activeConsumerDrain = activeConsumerDrain;
  }

  void _setWaitingForConsumer(bool value) {
    if (_waitingForConsumer.value != value) {
      _waitingForConsumer.value = value;
    }
  }

  void _releaseSuffix(List<String>? suffix) {
    if (suffix == null || suffix.isEmpty) return;
    final exit = _exitRead;
    if (exit != null) {
      for (final path in suffix) {
        exit(path);
      }
    }
    suffix.clear();
  }

  void _releaseActiveSuffix() {
    _releaseSuffix(_activeSuffix);
    _activeSuffix = null;
    final cancel = _waitCancel;
    _waitCancel = null;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  /// Binds an already resolved folder.
  Future<void> bind(String directory) => bindResolved(() => directory);

  /// Discards the old binding before calling [resolve]. Resolution failures
  /// become folder failures for the new binding.
  Future<void> bindResolved(FutureOr<String> Function() resolve) {
    late Future<void> operation;
    operation = _bind(resolve).whenComplete(() => _bindings.remove(operation));
    _bindings.add(operation);
    return operation;
  }

  bool _current(int generation) => !_closed && generation == _generation;

  void _emitBaseline(ScreenshotKey? maxKey, int generation) {
    if (!_current(generation)) return;
    _events.add(ScreenshotBaselineEstablished(maxKey));
  }

  Future<void> _bind(FutureOr<String> Function() resolve) async {
    if (_closed) return;
    final generation = ++_generation;
    _releaseActiveSuffix();
    _setWaitingForConsumer(false);
    _directory = '';
    _timer?.cancel();
    final oldWatch = _watch;
    _watch = null;
    _watchOnRecovery = false;
    _baselineEstablished = false;
    _active = null;
    _pending = false;
    _tail = Future.value();
    _seen.clear();
    _fileStamps.clear();
    _dirty.clear();
    _fileIssue = null;
    _lastReadAt = null;
    _polling = false;
    _watchMessage = null;
    _input = (status: MapInputStatus.disabled, failure: null, message: null);
    // While resolution is pending, the previous folder's report is invalid.
    if (_report != disabledScreenshotInput) _publish(_input);
    await oldWatch?.cancel();
    if (!_current(generation)) return;
    final String directory;
    try {
      directory = await resolve();
    } catch (error) {
      if (_current(generation)) _publish(_folderError(error));
      return;
    }
    if (!_current(generation)) return;
    if (directory.isEmpty) {
      _publish((
        status: MapInputStatus.disabled,
        failure: null,
        message: 'No screenshot directory configured.',
      ));
      return;
    }
    _directory = directory;
    final (entries, result) = await _list();
    if (!_current(generation)) return;
    if (result.status == MapInputStatus.missing) {
      _baselineEstablished = true;
      _watchOnRecovery = true;
      _polling = true;
      _emitBaseline(null, generation);
    } else if (result.status
        case MapInputStatus.empty || MapInputStatus.watching) {
      _baselineEstablished = true;
      // Stamp existing files without hashing the entire folder.
      for (final entry in entries) {
        _fileStamps[entry.file.path] = entry.stamp;
      }
      _attachWatch(generation);
      _emitBaseline(
        entries.isEmpty
            ? null
            : (
                modifiedAt: entries.last.stamp.modified,
                path: entries.last.file.path,
              ),
        generation,
      );
    } else {
      // Listing failed for another reason: the first successful listing
      // becomes the silent baseline.
      _baselineEstablished = false;
      _attachWatch(generation);
    }
    if (!_current(generation)) return;
    _publish(result);
    _timer = Timer.periodic(pollInterval, (_) => _schedule());
  }

  void _attachWatch(int generation) {
    _watchOnRecovery = false;
    try {
      _watch = Directory(_directory).watch().listen(
        (event) {
          if (!_current(generation)) return;
          _dirty.add(event.path);
          if (event case FileSystemMoveEvent(destination: final destination?)) {
            _dirty.add(destination);
          }
          _schedule();
        },
        onError: (Object error) =>
            _watchStopped(generation, 'Screenshot watcher failed: $error'),
        onDone: () => _watchStopped(generation, 'Screenshot watcher closed.'),
        cancelOnError: true,
      );
      _polling = false;
      _watchMessage = null;
    } on FileSystemException catch (error) {
      _polling = true;
      _watchMessage = 'Screenshot watcher could not start: $error';
    }
  }

  void _watchStopped(int generation, String message) {
    if (!_current(generation)) return;
    _watch = null;
    _polling = true;
    _watchMessage = message;
    _publish(_input);
    _schedule();
  }

  void _publish(_InputResult input) {
    _input = input;
    final report = (
      status: input.status,
      failure: input.failure,
      message: input.message,
      polling: _polling,
      lastReadAt: _lastReadAt,
      directory: _directory,
      watchMessage: _watchMessage,
    );
    if (_closed || report == _report) return;
    _report = report;
    _statuses.add(report);
  }

  static _InputResult _folderError(Object error) => (
    status: MapInputStatus.error,
    failure: ScreenshotInputFailure.folder,
    message: 'Screenshot input is inaccessible: $error',
  );

  static const _watching = (
    status: MapInputStatus.watching,
    failure: null,
    message: null,
  );
  static const _reading = (
    status: MapInputStatus.reading,
    failure: null,
    message: null,
  );
  static const _notReady = (
    status: MapInputStatus.unavailable,
    failure: null,
    message: 'Latest screenshot is still being written or unavailable.',
  );

  Future<(List<_Entry>, _InputResult)> _list() async {
    final entries = <_Entry>[];
    try {
      final directory = Directory(_directory);
      if (!await directory.exists()) {
        return (
          const <_Entry>[],
          (
            status: MapInputStatus.missing,
            failure: null,
            message: 'Screenshot directory is missing.',
          ),
        );
      }
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File || !hasScreenshotExtension(entity.path)) continue;
        final FileStat stat;
        try {
          stat = await entity.stat();
        } on FileSystemException catch (error) {
          // stat reports a file that disappeared as notFound. Other failures
          // describe checking the file, not accessing the directory.
          return (
            const <_Entry>[],
            (
              status: MapInputStatus.error,
              failure: ScreenshotInputFailure.check,
              message: 'Could not check a saved screenshot: $error',
            ),
          );
        }
        if (stat.type == FileSystemEntityType.file) {
          entries.add((file: entity, stamp: _stamp(stat)));
        }
      }
    } on FileSystemException catch (error) {
      return (const <_Entry>[], _folderError(error));
    }
    entries.sort(
      (a, b) => _compare(
        a.stamp.modified,
        a.file.path,
        b.stamp.modified,
        b.file.path,
      ),
    );
    return (
      entries,
      entries.isEmpty
          ? (
              status: MapInputStatus.empty,
              failure: null,
              message: 'No saved screenshots found.',
            )
          : _watching,
    );
  }

  static _Stamp _stamp(FileStat stat) =>
      (size: stat.size, modified: stat.modified, changed: stat.changed);

  static int _compare(
    DateTime time,
    String path,
    DateTime otherTime,
    String otherPath,
  ) {
    final order = time.compareTo(otherTime);
    return order == 0 ? path.compareTo(otherPath) : order;
  }

  void _handleListing(
    int generation,
    List<_Entry> entries,
    _InputResult result,
  ) {
    if (result.status == MapInputStatus.missing && _watch == null) {
      _watchOnRecovery = true;
      _polling = true;
    }
    if (result.status case MapInputStatus.empty || MapInputStatus.watching) {
      if (_watchOnRecovery && _watch == null) _attachWatch(generation);
      final issue = _fileIssue;
      if (issue != null &&
          !entries.any((entry) => _sameEntry(entry, issue.entry))) {
        _fileIssue = null;
      }
    }
  }

  static bool _sameEntry(_Entry a, _Entry b) =>
      a.file.path == b.file.path && a.stamp == b.stamp;

  Future<(ScreenshotRead, _InputResult?)> _stableRead(
    _Entry entry,
    int generation,
  ) async {
    final file = entry.file;
    final before = entry.stamp;
    try {
      if (before.size == 0) {
        return (
          const ScreenshotUnavailable(ScreenshotReadFailure.notReady),
          _notReady,
        );
      }
      if (before.size > maxBytes) {
        return (
          const ScreenshotUnavailable(ScreenshotReadFailure.tooLarge),
          (
            status: MapInputStatus.error,
            failure: ScreenshotInputFailure.tooLarge,
            message: 'Saved screenshot exceeds the supported input size.',
          ),
        );
      }
      if (stabilityDelay != Duration.zero) {
        await Future<void>.delayed(stabilityDelay);
      }
      if (!_current(generation)) return (const ScreenshotDiscarded(), null);
      final middle = await file.stat();
      if (!_current(generation)) return (const ScreenshotDiscarded(), null);
      if (middle.type != FileSystemEntityType.file ||
          before != _stamp(middle)) {
        return (
          const ScreenshotUnavailable(ScreenshotReadFailure.notReady),
          _notReady,
        );
      }
      final bytes = await file.readAsBytes();
      if (!_current(generation)) return (const ScreenshotDiscarded(), null);
      final after = await file.stat();
      if (!_current(generation)) return (const ScreenshotDiscarded(), null);
      if (after.type != FileSystemEntityType.file ||
          bytes.length != after.size ||
          before != _stamp(after)) {
        return (
          const ScreenshotUnavailable(ScreenshotReadFailure.notReady),
          _notReady,
        );
      }
      _lastReadAt = _clock();
      return (
        ScreenshotFound(
          SavedScreenshot(
            path: file.path,
            modifiedAt: after.modified,
            bytes: bytes.asUnmodifiableView(),
            contentId: sha256.convert(bytes).toString(),
          ),
        ),
        null,
      );
    } on FileSystemException catch (error) {
      return (
        const ScreenshotUnavailable(ScreenshotReadFailure.unreadable),
        (
          status: MapInputStatus.error,
          failure: ScreenshotInputFailure.read,
          message: 'Saved screenshot could not be read: $error',
        ),
      );
    }
  }

  void _succeeded(_Entry entry) {
    final issue = _fileIssue;
    if (issue == null) return;
    if (entry.file.path == issue.entry.file.path ||
        _compare(
              entry.stamp.modified,
              entry.file.path,
              issue.entry.stamp.modified,
              issue.entry.file.path,
            ) >
            0) {
      _fileIssue = null;
    }
  }

  void _failed(_Entry entry, _InputResult failure) {
    if (failure.failure != null || _fileIssue?.result.failure == null) {
      _fileIssue = (entry: entry, result: failure);
    }
  }

  Future<T> _queue<T>(Future<T> Function() task) {
    final next = _tail.then((_) => task());
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  void _schedule() {
    if (_closed || _directory.isEmpty) return;
    if (_active != null) {
      _pending = true;
      return;
    }
    final generation = _generation;
    late Future<void> run;
    run = _queue(() => _scan(generation)).whenComplete(() {
      _scans.remove(run);
      if (identical(_active, run)) {
        _active = null;
        if (_pending && _current(generation)) {
          _pending = false;
          _schedule();
        }
      }
    });
    _scans.add(run);
    _active = run;
  }

  /// Explicit deterministic rescan also makes filesystem race tests timer-free.
  Future<void> rescan() async {
    _schedule();
    while (_active != null) {
      await _active;
    }
  }

  Future<void> _scan(int generation) async {
    if (!_current(generation)) return;
    final (entries, result) = await _list();
    if (!_current(generation)) return;
    _handleListing(generation, entries, result);
    if (!_baselineEstablished) {
      if (result.status case MapInputStatus.empty || MapInputStatus.watching) {
        _baselineEstablished = true;
        for (final entry in entries) {
          _fileStamps[entry.file.path] = entry.stamp;
        }
        _dirty.clear();
        _emitBaseline(
          entries.isEmpty
              ? null
              : (
                  modifiedAt: entries.last.stamp.modified,
                  path: entries.last.file.path,
                ),
          generation,
        );
        if (!_current(generation)) return;
      }
      _publish(result);
      return;
    }
    if (result.status != MapInputStatus.watching) {
      _publish(result);
      if (result.status == MapInputStatus.empty) {
        _seen.clear();
        _fileStamps.clear();
        _dirty.clear();
      }
      return;
    }
    final listedDirty = Set<String>.of(_dirty);
    final candidates = <({int index, _Entry entry, bool wasDirty})>[];
    for (final (index, entry) in entries.indexed) {
      final path = entry.file.path;
      final stampMatches = _fileStamps[path] == entry.stamp;
      final isDirty = _dirty.contains(path);
      if (stampMatches) {
        if (!isDirty) continue;
        // Ignore dirty-only repeats of an unchanged baseline stamp.
        if (!_seen.containsKey(path)) {
          _dirty.remove(path);
          continue;
        }
      }
      if (_tryEnterRead != null && !_tryEnterRead!(path)) continue;
      final wasDirty = _dirty.remove(path);
      candidates.add((index: index, entry: entry, wasDirty: wasDirty));
    }

    final suffix = <String>[for (final c in candidates) c.entry.file.path];
    _activeSuffix = suffix;
    try {
      for (final candidate in candidates) {
        while (true) {
          if (!_current(generation)) return;
          final drain = _activeConsumerDrain?.call();
          if (drain == null) break;
          _setWaitingForConsumer(true);
          final cancel = Completer<void>();
          _waitCancel = cancel;
          try {
            await Future.any<void>([
              drain.then<void>((_) {}, onError: (Object _) {}),
              cancel.future,
            ]);
          } finally {
            if (identical(_waitCancel, cancel)) _waitCancel = null;
          }
          if (!_current(generation)) return;
        }
        if (!_current(generation)) return;

        final entry = candidate.entry;
        final path = entry.file.path;
        // Transfer this candidate's hold from the unread suffix to the active
        // read before awaiting, so rebind/close releases only unread names.
        final removed = suffix.remove(path);
        if (!removed) return;
        try {
          final (read, failure) = await _stableRead(entry, generation);
          if (!_current(generation)) return;
          if (read case ScreenshotFound(:final screenshot)) {
            _succeeded(entry);
            _fileStamps[path] = entry.stamp;
            if (_seen[path] != screenshot.contentId) {
              _seen[path] = screenshot.contentId;
              _screenshots.add(screenshot);
              if (!_current(generation)) return;
              _events.add(ScreenshotWatchArrival(screenshot));
              if (!_current(generation)) return;
            }
          } else {
            if (candidate.wasDirty) _dirty.add(path);
            if (candidate.index == entries.length - 1 && failure != null) {
              _failed(entry, failure);
            }
          }
        } finally {
          _exitRead?.call(path);
        }
      }
    } finally {
      _releaseSuffix(suffix);
      if (identical(_activeSuffix, suffix)) _activeSuffix = null;
      if (_current(generation)) _setWaitingForConsumer(false);
    }
    if (!_current(generation)) return;
    final paths = {for (final entry in entries) entry.file.path};
    _seen.removeWhere((path, _) => !paths.contains(path));
    _fileStamps.removeWhere((path, _) => !paths.contains(path));
    _dirty.removeWhere(
      (path) => listedDirty.contains(path) && !paths.contains(path),
    );
    _publish(_fileIssue?.result ?? result);
    if (!_current(generation)) return;
    _events.add(const ScreenshotWatchScanEnded());
  }

  /// Reads the newest saved screenshot and reports why none was read.
  Future<ScreenshotRead> readLatest() {
    if (_closed) return Future.value(const ScreenshotDiscarded());
    final generation = _generation;
    late Future<ScreenshotRead> operation;
    operation = _queue(() => _readLatest(generation))
        .whenComplete(() => _reads.remove(operation));
    _reads.add(operation);
    return operation;
  }

  Future<ScreenshotRead> _readLatest(int generation) async {
    if (!_current(generation)) return const ScreenshotDiscarded();
    if (_directory.isEmpty) {
      return const ScreenshotUnavailable(ScreenshotReadFailure.noFolder);
    }
    final (entries, result) = await _list();
    if (!_current(generation)) return const ScreenshotDiscarded();
    _handleListing(generation, entries, result);
    if (entries.isEmpty) {
      _publish(result);
      return result.status == MapInputStatus.empty
          ? const ScreenshotEmpty()
          : ScreenshotUnavailable(
              result.failure == ScreenshotInputFailure.check
                  ? ScreenshotReadFailure.unreadable
                  : ScreenshotReadFailure.folderUnavailable,
            );
    }
    final entry = entries.last;
    final path = entry.file.path;
    if (_tryEnterRead != null && !_tryEnterRead!(path)) {
      // A moving name yields not-ready to the caller without changing status
      // or recording a newest-file issue.
      return const ScreenshotUnavailable(ScreenshotReadFailure.notReady);
    }
    try {
      if (_fileIssue?.result.failure == null) _publish(_reading);
      final (read, failure) = await _stableRead(entry, generation);
      if (!_current(generation)) return const ScreenshotDiscarded();
      if (read is ScreenshotFound) {
        _succeeded(entry);
      } else if (failure != null) {
        _failed(entry, failure);
      }
      _publish(_fileIssue?.result ?? result);
      return read;
    } finally {
      _exitRead?.call(path);
    }
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    if (_closed) return;
    _closed = true;
    ++_generation;
    _releaseActiveSuffix();
    _setWaitingForConsumer(false);
    _timer?.cancel();
    await _watch?.cancel();
    await Future.wait(_scans.toList());
    await Future.wait(_reads.toList());
    await Future.wait(_bindings.toList());
    await _screenshots.close();
    await _events.close();
    await _statuses.close();
  }
}

typedef _InputResult = ({
  MapInputStatus status,
  ScreenshotInputFailure? failure,
  String? message,
});
typedef _Stamp = ({int size, DateTime modified, DateTime changed});
typedef _Entry = ({File file, _Stamp stamp});
typedef _FileIssue = ({_Entry entry, _InputResult result});
