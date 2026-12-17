import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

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

/// Watch and explicit reads share the same stable-file reader and ordering.
/// Initial files form a baseline, not evidence of a current raid.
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
  final _statuses = StreamController<ScreenshotInputReport>.broadcast(
    sync: true,
  );
  Stream<SavedScreenshot> get screenshots => _screenshots.stream;

  /// Directory and stable-read outcomes, including whether the watch fell back to polling.
  Stream<ScreenshotInputReport> get statuses => _statuses.stream;

  String _directory = '';
  int _generation = 0;
  bool _closed = false;
  bool _watchOnRecovery = false;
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
  final Set<String> _knownContentIds = {};
  final Map<String, _Stamp> _fileStamps = {};
  final Set<String> _dirty = {};
  (DateTime, String)? _watermark;
  final Set<Future<ScreenshotRead>> _reads = {};
  final Set<Future<void>> _bindings = {};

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

  Future<void> _bind(FutureOr<String> Function() resolve) async {
    if (_closed) return;
    final generation = ++_generation;
    _directory = '';
    _timer?.cancel();
    final oldWatch = _watch;
    _watch = null;
    _watchOnRecovery = false;
    _tail = Future.value();
    _seen.clear();
    _knownContentIds.clear();
    _fileStamps.clear();
    _dirty.clear();
    _fileIssue = null;
    _watermark = null;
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
    // Stamp existing files without hashing the entire folder.
    for (final entry in entries) {
      _fileStamps[entry.file.path] = entry.stamp;
      _watermark = (entry.stamp.modified, entry.file.path);
    }
    if (result.status == MapInputStatus.missing) {
      _watchOnRecovery = true;
      _polling = true;
    } else {
      _attachWatch(generation);
    }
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
      _fileStamps[file.path] = _stamp(after);
      _lastReadAt = _clock();
      return (
        ScreenshotFound(
          SavedScreenshot(
            path: file.path,
            modifiedAt: after.modified,
            bytes: bytes,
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
    _active = _queue(() => _scan(generation)).whenComplete(() {
      _active = null;
      if (_pending && !_closed) {
        _pending = false;
        _schedule();
      }
    });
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
    if (result.status != MapInputStatus.watching) {
      _publish(result);
      if (result.status == MapInputStatus.empty) {
        _seen.clear();
        _fileStamps.clear();
      }
      return;
    }
    // Keep only the newest stable and eligible changed file for evidence.
    SavedScreenshot? newest;
    for (final (index, entry) in entries.indexed) {
      final path = entry.file.path;
      if (!_dirty.remove(path) && _fileStamps[path] == entry.stamp) continue;
      final (read, failure) = await _stableRead(entry, generation);
      if (!_current(generation)) return;
      if (read case ScreenshotFound(:final screenshot)) {
        _succeeded(entry);
        if (_seen[path] == screenshot.contentId) continue;
        final duplicate = !_knownContentIds.add(screenshot.contentId);
        _seen[path] = screenshot.contentId;
        if (!duplicate && _eligibleOrder(screenshot)) newest = screenshot;
      } else if (index == entries.length - 1 && failure != null) {
        _failed(entry, failure);
      }
    }
    final paths = {for (final entry in entries) entry.file.path};
    _seen.removeWhere((path, _) => !paths.contains(path));
    _fileStamps.removeWhere((path, _) => !paths.contains(path));
    _publish(_fileIssue?.result ?? result);
    if (newest != null && _current(generation)) {
      _watermark = (newest.modifiedAt, newest.path);
      _screenshots.add(newest);
    }
  }

  bool _eligibleOrder(SavedScreenshot saved) {
    final watermark = _watermark;
    return watermark == null ||
        _compare(saved.modifiedAt, saved.path, watermark.$1, watermark.$2) >= 0;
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
    if (_fileIssue?.result.failure == null) _publish(_reading);
    final (read, failure) = await _stableRead(entry, generation);
    if (!_current(generation)) return const ScreenshotDiscarded();
    if (read case ScreenshotFound(:final screenshot)) {
      _succeeded(entry);
      _seen[screenshot.path] = screenshot.contentId;
      _knownContentIds.add(screenshot.contentId);
      if (_eligibleOrder(screenshot)) {
        _watermark = (screenshot.modifiedAt, screenshot.path);
      }
    } else if (failure != null) {
      _failed(entry, failure);
    }
    _publish(_fileIssue?.result ?? result);
    return read;
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    if (_closed) return;
    _closed = true;
    ++_generation;
    _timer?.cancel();
    await _watch?.cancel();
    await _active;
    await Future.wait(_reads.toList());
    await Future.wait(_bindings.toList());
    await _screenshots.close();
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
