import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:targrid/data/scan_timing_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/qualification/scan_latency_report.dart';

/// In-memory sink whose operations can be held or failed by the test.
class _FakeSink implements ScanTimingFileSink {
  final List<String> written = <String>[];
  int size = 0;
  int rotations = 0;

  /// When non-null, the next [append] waits for this completer.
  Completer<void>? hold;

  /// Signalled each time an append starts.
  Completer<void> appendStarted = Completer<void>();

  /// When non-null, [append] throws this instead of writing.
  Object? failWith;

  @override
  Future<int> length() async => size;

  @override
  Future<void> append(List<int> bytes) async {
    if (!appendStarted.isCompleted) appendStarted.complete();
    final gate = hold;
    if (gate != null) await gate.future;
    final error = failWith;
    if (error != null) throw error;
    written.add(utf8.decode(bytes));
    size += bytes.length;
  }

  @override
  Future<void> rotate() async {
    rotations++;
    size = 0;
  }
}

Map<String, Object?> _decode(String line) =>
    jsonDecode(line) as Map<String, Object?>;

Map<String, Object?> _v4Entry(int totalMs) => {
  'v': 4,
  'utc': '2026-12-24T10:00:00.000Z',
  'end': 'accepted',
  'futureSave': false,
  'ms': {'received': 10, 'vision': 40, 'matching': 50, 'total': totalMs},
};

void main() {
  group('ScanTimingLog', () {
    test('defaults are 1 MiB and 32 queued lines', () {
      expect(ScanTimingLog.defaultMaxBytes, 1024 * 1024);
      expect(ScanTimingLog.defaultMaxQueued, 32);
    });

    test('writes lines in order, one JSON object per line', () async {
      final sink = _FakeSink();
      final log = ScanTimingLog(Directory.systemTemp, sink: sink);
      for (var i = 0; i < 5; i++) {
        log.append(_v4Entry(100 + i));
      }
      await log.close();

      expect(sink.written, everyElement(endsWith('\n')));
      expect(sink.written.map((l) => (_decode(l)['ms'] as Map)['total']), [
        100,
        101,
        102,
        103,
        104,
      ]);
      expect(log.status.value, isA<ScanTimingAvailable>());
    });

    test('rotates before passing maxBytes', () async {
      final sink = _FakeSink();
      final log = ScanTimingLog(
        Directory.systemTemp,
        maxBytes: 200,
        sink: sink,
      );
      log.append(_v4Entry(101));
      log.append(_v4Entry(102));
      await log.close();

      expect(sink.written, hasLength(2));
      expect(sink.rotations, 1);
      expect(sink.size, utf8.encode(sink.written.last).length);
    });

    test('does not rotate while the line still fits', () async {
      final sink = _FakeSink();
      final log = ScanTimingLog(
        Directory.systemTemp,
        maxBytes: 1000,
        sink: sink,
      );
      log.append(_v4Entry(101));
      log.append(_v4Entry(102));
      await log.close();

      expect(sink.rotations, 0);
    });

    test(
      'rotation on disk keeps the old file as scan-timings.1.jsonl',
      () async {
        final dir = await Directory.systemTemp.createTemp('scan_timing_log_');
        addTearDown(() => dir.delete(recursive: true));
        final current = File('${dir.path}/scan-timings.jsonl');
        final previous = File('${dir.path}/scan-timings.1.jsonl');
        await current.writeAsString('x' * 90);
        await previous.writeAsString('older');

        final log = ScanTimingLog(dir, maxBytes: 200);
        log.append(_v4Entry(123));
        await log.close();

        expect(await previous.readAsString(), 'x' * 90);
        final lines = await current.readAsLines();
        expect(lines, hasLength(1));
        expect((_decode(lines.single)['ms'] as Map)['total'], 123);
      },
    );

    test('stalled write queues 32 and counts drops', () async {
      final sink = _FakeSink()..hold = Completer<void>();
      final log = ScanTimingLog(Directory.systemTemp, sink: sink);

      log.append(_v4Entry(99));
      await sink.appendStarted.future;
      for (var i = 0; i < 40; i++) {
        log.append(_v4Entry(100 + i));
      }

      sink.hold!.complete();
      sink.hold = null;
      await log.close();

      // The held line, then 32 queued; the 8 overflow lines are gone.
      final lines = sink.written.map(_decode).toList();
      expect(lines, hasLength(1 + 32));
      expect(
        lines.map((l) => (l['ms'] as Map)['total']).skip(1),
        List<int>.generate(32, (i) => 100 + i),
      );
      expect(lines.every((l) => !l.containsKey('droppedLines')), isTrue);
      expect(log.droppedCount, 8);
    });

    test('a line larger than maxBytes is dropped and counted', () async {
      for (final existing in [0, 10]) {
        final sink = _FakeSink()..size = existing;
        final log = ScanTimingLog(
          Directory.systemTemp,
          maxBytes: 200,
          sink: sink,
        );

        log.append({..._v4Entry(1), 'utc': 'x' * 250});
        log.append(_v4Entry(2));
        await log.close();

        expect(sink.rotations, 0, reason: 'existing $existing: no rotation');
        expect(sink.written, hasLength(1), reason: 'existing $existing');
        final line = _decode(sink.written.single);
        expect((line['ms'] as Map)['total'], 2);
        expect(line.containsKey('droppedLines'), isFalse);
        expect(log.droppedCount, 1);
      }
    });

    test('a line JSON cannot encode is dropped and counted', () async {
      final sink = _FakeSink();
      final log = ScanTimingLog(Directory.systemTemp, sink: sink);

      log.append({
        'v': 4,
        'utc': '2026-12-24T10:00:00.000Z',
        'end': 'accepted',
        'futureSave': false,
        'ms': {
          'received': 10,
          'vision': 40,
          'matching': 50,
          'total': double.nan,
        },
      });
      log.append(_v4Entry(2));
      await log.close();

      expect(sink.written, hasLength(1));
      final line = _decode(sink.written.single);
      expect((line['ms'] as Map)['total'], 2);
      expect(line.containsKey('droppedLines'), isFalse);
      expect(log.droppedCount, 1);
      expect(log.status.value, isA<ScanTimingAvailable>());
    });

    test('a logs path that is a file is unavailable, not thrown', () async {
      final data = Directory.systemTemp.createTempSync('blackgrid-log-');
      addTearDown(() => data.deleteSync(recursive: true));
      final logs = Directory('${data.path}${Platform.pathSeparator}logs');
      File(logs.path).writeAsStringSync('x');
      final log = ScanTimingLog(logs);

      log.append(_v4Entry(1));
      await log.close();

      expect(log.status.value, isA<ScanTimingUnavailable>());
    });

    test('open failure sets unavailable and later appends retry', () async {
      final sink = _FakeSink()..failWith = const FileSystemException('denied');
      final log = ScanTimingLog(Directory.systemTemp, sink: sink);
      var notified = 0;
      log.status.addListener(() => notified++);

      log.append(_v4Entry(1));
      await _settle(log);
      expect(
        log.status.value,
        isA<ScanTimingUnavailable>().having(
          (s) => s.error,
          'error',
          isA<FileSystemException>(),
        ),
      );
      expect(notified, 1);

      sink.failWith = null;
      log.append(_v4Entry(2));
      await log.close();

      expect(log.status.value, isA<ScanTimingAvailable>());
      expect(sink.written.map((l) => (_decode(l)['ms'] as Map)['total']), [2]);
    });

    test('close flushes what is queued', () async {
      final sink = _FakeSink();
      final log = ScanTimingLog(Directory.systemTemp, sink: sink);
      log.append(_v4Entry(1));
      log.append(_v4Entry(2));
      await log.close();

      expect(sink.written, hasLength(2));
    });

    test(
      'close gives up on a stalled write and ignores later appends',
      () async {
        final sink = _FakeSink()..hold = Completer<void>();
        final log = ScanTimingLog(
          Directory.systemTemp,
          sink: sink,
          closeTimeout: const Duration(milliseconds: 1),
        );
        log.append(_v4Entry(1));
        await sink.appendStarted.future;
        log.append(_v4Entry(2));

        await log.close();
        log.append(_v4Entry(3));
        sink.hold!.complete();
        sink.hold = null;
        await log.idle;

        expect(sink.written.map((l) => (_decode(l)['ms'] as Map)['total']), [
          1,
        ]);
      },
    );

    test('v4 overflow never decorates the next line', () async {
      final sink = _FakeSink()..hold = Completer<void>();
      final log = ScanTimingLog(Directory.systemTemp, sink: sink);

      log.append(_v4Entry(100));
      await sink.appendStarted.future;
      for (var i = 0; i < 40; i++) {
        log.append(_v4Entry(101 + i));
      }

      sink.hold!.complete();
      sink.hold = null;
      await _settle(log);

      // Append one more after recovery.
      log.append(_v4Entry(200));
      await log.close();

      // 1 held + 32 queued + 1 after recovery = 34 written, 8 dropped.
      expect(sink.written, hasLength(34));
      for (final raw in sink.written) {
        final decoded = _decode(raw);
        expect(decoded.keys.toSet(), const {
          'v',
          'utc',
          'end',
          'futureSave',
          'ms',
        }, reason: 'v4 line must never carry droppedLines or extra keys');
        expect(parseLine(raw), isA<ScreenshotScanLine>());
      }
      expect(log.droppedCount, 8);
      expect(log.status.value, isA<ScanTimingAvailable>());
    });
  });
}

/// Waits for the write loop to go idle without closing the log.
Future<void> _settle(ScanTimingLog log) => log.idle;
