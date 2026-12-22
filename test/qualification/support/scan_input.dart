/// Local fixture adapter delivering manifest entries through [ScanInput].
library;

import 'dart:async';
import 'dart:io';

import 'package:targrid/application/scan_input.dart';
import 'package:targrid/data/vision/scan_image.dart';

/// One entry in a local fixture manifest delivered by [FixtureScanInput].
final class FixtureScanEntry {
  /// Creates a manifest entry for [path] with explicit UTC [modifiedAtUtc].
  FixtureScanEntry({required this.path, required DateTime modifiedAtUtc})
    : modifiedAtUtc = modifiedAtUtc.toUtc();

  /// Absolute path to the encoded PNG or JPEG fixture file.
  final String path;

  /// Explicit file modification timestamp normalized to UTC.
  final DateTime modifiedAtUtc;
}

/// Delivers local fixture files sequentially through the [ScanInput] contract
/// with explicit timestamps and scoped read-hold callbacks.
///
/// Never publish private fixtures: real game screenshots, crops, paths, OCR
/// text, and reports stay local and uncommitted. Committed test pictures must
/// be generated.
final class FixtureScanInput implements ScanInput {
  /// Creates a fixture adapter over [entries].
  FixtureScanInput({
    required List<FixtureScanEntry> entries,
    this._decode = decodeScanImageOffUi,
    this._onRetain,
    this._onRelease,
  }) : _entries = List.unmodifiable(entries);

  final List<FixtureScanEntry> _entries;
  final ScanImageDecoder _decode;
  final void Function(String path)? _onRetain;
  final void Function(String path)? _onRelease;

  bool _closed = false;
  Future<void>? _activeRun;

  @override
  Future<void> start<R>({
    required Future<R> Function(ScanFrame frame) consume,
    void Function(ScanFrame frame, R result)? onResult,
    void Function(ScanFrame frame, Object error, StackTrace stackTrace)?
    onError,
  }) {
    final run = _run(consume: consume, onResult: onResult, onError: onError);
    _activeRun = run;
    return run.whenComplete(() {
      if (identical(_activeRun, run)) _activeRun = null;
    });
  }

  Future<void> _run<R>({
    required Future<R> Function(ScanFrame frame) consume,
    void Function(ScanFrame frame, R result)? onResult,
    void Function(ScanFrame frame, Object error, StackTrace stackTrace)?
    onError,
  }) async {
    var arrivalId = 0;
    for (final entry in _entries) {
      if (_closed) break;
      final id = ++arrivalId;
      _onRetain?.call(entry.path);
      try {
        ScanImageDecodeResult decoded;
        try {
          final bytes = await File(entry.path).readAsBytes();
          decoded = await _decode(bytes);
        } on Object catch (error) {
          decoded = ScanImageDecodeFailed(error.toString());
        }
        if (_closed) break;
        final frame = switch (decoded) {
          ScanImageDecoded(:final image) => ScanImageFrame(
            arrivalId: id,
            modifiedAtUtc: entry.modifiedAtUtc,
            image: image,
          ),
          ScanImageDecodeFailed(:final reason) => ScanDecodeFailedFrame(
            arrivalId: id,
            modifiedAtUtc: entry.modifiedAtUtc,
            reason: reason,
          ),
        };
        try {
          final result = await consume(frame);
          if (!_closed) {
            onResult?.call(frame, result);
          }
        } on Object catch (error, stackTrace) {
          if (!_closed) {
            onError?.call(frame, error, stackTrace);
          }
        }
      } finally {
        _onRelease?.call(entry.path);
      }
    }
  }

  @override
  Future<void> close() async {
    _closed = true;
    final active = _activeRun;
    if (active != null) {
      await active.catchError((Object _) {});
    }
  }
}
