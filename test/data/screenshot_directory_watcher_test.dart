import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:targrid/data/screenshot_directory_watcher.dart';
import 'package:targrid/domain/map_session.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late ScreenshotDirectoryWatcher watcher;
  late List<SavedScreenshot> arrivals;
  late List<MapInputStatus> statuses;
  late List<ScreenshotInputReport> reports;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('blackgrid-saved-input-');
    watcher = ScreenshotDirectoryWatcher(
      stabilityDelay: const Duration(milliseconds: 5),
      pollInterval: const Duration(days: 1),
    );
    arrivals = [];
    statuses = [];
    reports = [];
    watcher.screenshots.listen(arrivals.add);
    watcher.statuses.listen((state) {
      reports.add(state);
      statuses.add(state.status);
    });
  });
  tearDown(() async {
    await watcher.close();
    await directory.delete(recursive: true);
  });

  test('initial files are baseline; explicit Read Latest shares deterministic time/path order', () async {
    final a = await File('${directory.path}${Platform.pathSeparator}a.png')
        .writeAsBytes([1]);
    final z = await File('${directory.path}${Platform.pathSeparator}z.png')
        .writeAsBytes([2]);
    final stamp = DateTime(2026, 10, 7);
    await a.setLastModified(stamp);
    await z.setLastModified(stamp);
    await watcher.bind(directory.path);
    await watcher.rescan();
    expect(arrivals, isEmpty);
    final latest = _found(await watcher.readLatest());
    expect(latest.path, z.path);
    expect(latest.bytes, [2]);
    expect(latest.modifiedAt, stamp);
  });

  test('W1 recovery establishes a silent baseline', () async {
    final aFile = await File('${directory.path}${Platform.pathSeparator}a.png')
        .writeAsBytes([1]);
    final bFile = await File('${directory.path}${Platform.pathSeparator}b.png')
        .writeAsBytes([2]);
    final cFile = await File('${directory.path}${Platform.pathSeparator}c.png')
        .writeAsBytes([3]);
    var archiveReads = 0;
    final fake = _FakeDirectory([
      _FakeFile(aFile, () async {
        archiveReads++;
        return aFile.readAsBytes();
      }),
      _FakeFile(bFile, () async {
        archiveReads++;
        return bFile.readAsBytes();
      }),
    ], listFailure: const FileSystemException('transient denied'));
    await IOOverrides.runZoned(() async {
      await watcher.bind(directory.path);
      expect(reports.last.failure, ScreenshotInputFailure.folder);
      fake.listFailure = null;
      await watcher.rescan();
      expect(archiveReads, 0);
      expect(arrivals, isEmpty);

      fake.entries.add(_FakeFile(cFile, cFile.readAsBytes));
      await watcher.rescan();
      expect(arrivals.map((s) => s.path), [cFile.path]);
    }, createDirectory: (_) => fake);

    // Contrast missing at bind: the first new file must arrive.
    arrivals.clear();
    final missingFake = _FakeDirectory([])..accessible = false;
    await IOOverrides.runZoned(() async {
      await watcher.bind('${directory.path}${Platform.pathSeparator}missing');
      expect(reports.last.status, MapInputStatus.missing);
      missingFake.accessible = true;
      missingFake.entries.add(_FakeFile(aFile, aFile.readAsBytes));
      await watcher.rescan();
      expect(arrivals.map((s) => s.path), [aFile.path]);
    }, createDirectory: (_) => missingFake);
  });

  test('W2 poll reconciles every path after Read Latest', () async {
    final t0 = DateTime(2026, 10, 7, 1, 0, 0);
    final t1 = DateTime(2026, 10, 7, 1, 1, 0);
    final t2 = DateTime(2026, 10, 7, 1, 2, 0);
    final t3 = DateTime(2026, 10, 7, 1, 3, 0);
    final x = await File('${directory.path}${Platform.pathSeparator}x.png')
        .writeAsBytes([9]);
    await x.setLastModified(t0);
    final watch = StreamController<FileSystemEvent>(sync: true);
    addTearDown(watch.close);
    final fake = _FakeDirectory([x], watchEvents: watch.stream);

    await IOOverrides.runZoned(() async {
      await watcher.bind(directory.path);
      final z = await File('${directory.path}${Platform.pathSeparator}z.png')
          .writeAsBytes([7]);
      final a = await File('${directory.path}${Platform.pathSeparator}a.png')
          .writeAsBytes([7]);
      await z.setLastModified(t1);
      await a.setLastModified(t1);
      // Reverse order in listing; run Read Latest before watch events or poll.
      fake.entries
        ..clear()
        ..addAll([z, a, x]);

      final latest = _found(await watcher.readLatest());
      expect(latest.path, z.path);
      expect(arrivals, isEmpty);

      // Repeat Z events, omit A events, then poll twice.
      watch.add(FileSystemCreateEvent(z.path, false));
      watch.add(FileSystemModifyEvent(z.path, false, true));

      await watcher.rescan();
      await watcher.rescan();
      expect(arrivals.map((s) => s.path), [a.path, z.path]);

      // Ascending unequal times win over reverse lexical order.
      final b = await File('${directory.path}${Platform.pathSeparator}b.png')
          .writeAsBytes([10]);
      final a2 = await File('${directory.path}${Platform.pathSeparator}a2.png')
          .writeAsBytes([11]);
      await b.setLastModified(t2);
      await a2.setLastModified(t3);
      fake.entries.addAll([a2, b]);
      await watcher.rescan();
      expect(arrivals.skip(2).map((s) => s.path), [b.path, a2.path]);
    }, createDirectory: (_) => fake);
  });

  test('W3 identity lasts one observed presence', () async {
    final t0 = DateTime(2026, 10, 7, 2, 0, 0);
    final x = await File('${directory.path}${Platform.pathSeparator}x.png')
        .writeAsBytes([1]);
    await x.setLastModified(t0);
    await watcher.bind(directory.path);

    // First touch of baseline file counts as changed content.
    await x.setLastModified(t0.add(const Duration(seconds: 1)));
    await watcher.rescan();
    expect(arrivals.map((s) => s.bytes), [
      [1],
    ]);

    // Second metadata-only touch produces nothing.
    await x.setLastModified(t0.add(const Duration(seconds: 2)));
    await watcher.rescan();
    expect(arrivals, hasLength(1));

    // Rewrite bytes arrives once.
    await x.writeAsBytes([2]);
    await x.setLastModified(t0.add(const Duration(seconds: 3)));
    await watcher.rescan();
    expect(arrivals.map((s) => s.bytes), [
      [1],
      [2],
    ]);

    // Disappear for a successful scan, then return with the same bytes.
    await x.delete();
    await watcher.rescan();
    await x.writeAsBytes([2]);
    await x.setLastModified(t0.add(const Duration(seconds: 4)));
    await watcher.rescan();
    expect(arrivals.map((s) => s.bytes), [
      [1],
      [2],
      [2],
    ]);
  });

  test('W4 late stable file follows successful neighbors', () async {
    watcher = await _replace(
      watcher,
      ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(days: 1),
        maxBytes: 2,
      ),
    );
    watcher.screenshots.listen(arrivals.add);
    watcher.statuses.listen((state) {
      reports.add(state);
      statuses.add(state.status);
    });
    final t1 = DateTime(2026, 10, 7, 3, 1, 0);
    final t2 = DateTime(2026, 10, 7, 3, 2, 0);
    final t3 = DateTime(2026, 10, 7, 3, 3, 0);
    final t4 = DateTime(2026, 10, 7, 3, 4, 0);
    final t5 = DateTime(2026, 10, 7, 3, 5, 0);
    final t6 = DateTime(2026, 10, 7, 3, 6, 0);
    final watch = StreamController<FileSystemEvent>(sync: true);
    addTearDown(watch.close);
    final fake = _FakeDirectory([], watchEvents: watch.stream);

    await IOOverrides.runZoned(() async {
      await watcher.bind(directory.path);
      final a = await File('${directory.path}${Platform.pathSeparator}a.png')
          .writeAsBytes([]);
      await a.setLastModified(t1);
      final b = await File('${directory.path}${Platform.pathSeparator}b.png')
          .writeAsBytes([1]);
      await b.setLastModified(t2);
      final c = await File('${directory.path}${Platform.pathSeparator}c.png')
          .writeAsBytes([1, 2, 3]);
      await c.setLastModified(t3);
      final d = await File('${directory.path}${Platform.pathSeparator}d.png')
          .writeAsBytes([4]);
      await d.setLastModified(t4);
      final e = await File('${directory.path}${Platform.pathSeparator}e.png')
          .writeAsBytes([5]);
      await e.setLastModified(t5);

      var bChanging = true;
      fake.entries.addAll([
        a,
        _FakeFile(b, () async {
          if (bChanging) {
            bChanging = false;
            await b.writeAsBytes([1, 2]);
            await b.setLastModified(t2);
          }
          return b.readAsBytes();
        }),
        c,
        _FakeFile(
          d,
          d.readAsBytes,
          onStat: () async {
            if (await d.exists()) await d.delete();
            return d.stat();
          },
        ),
        e,
      ]);

      await watcher.rescan();
      expect(arrivals.map((s) => s.path), [e.path]);

      // Repair older A and B; both arrive once in ascending order.
      await a.writeAsBytes([1]);
      await a.setLastModified(t1);
      await watcher.rescan();
      await watcher.rescan();
      expect(arrivals.map((s) => s.path), [e.path, a.path, b.path]);

      // Dirty same-stamp read failure recovers on next poll without a new hint.
      final f = await File('${directory.path}${Platform.pathSeparator}f.png')
          .writeAsBytes([8]);
      await f.setLastModified(t6);
      var failF = false;
      var fBytes = Uint8List.fromList([8]);
      fake.entries.add(
        _FakeFile(f, () async {
          if (failF) {
            throw const FileSystemException('transient read error');
          }
          return fBytes;
        }),
      );
      await watcher.rescan();
      expect(arrivals.last.path, f.path);
      expect(arrivals.last.bytes, [8]);

      failF = true;
      fBytes = Uint8List.fromList([9]);
      watch.add(FileSystemModifyEvent(f.path, false, true));
      await watcher.rescan();
      expect(arrivals.where((s) => s.path == f.path), hasLength(1));

      // Next poll has no new watch hint and same stamp, yet retries and delivers.
      failF = false;
      await watcher.rescan();
      expect(arrivals.last.path, f.path);
      expect(arrivals.last.bytes, [9]);

      // A same-stamp modify event arriving during a watch read is preserved
      // for the follow-up scan instead of being discarded when the read finishes.
      var emitDuringRead = true;
      fBytes = Uint8List.fromList([10]);
      final g = await File('${directory.path}${Platform.pathSeparator}g.png')
          .writeAsBytes([10]);
      await g.setLastModified(t6.add(const Duration(seconds: 1)));
      fake.entries.add(
        _FakeFile(g, () async {
          final current = fBytes;
          if (emitDuringRead) {
            emitDuringRead = false;
            fBytes = Uint8List.fromList([11]);
            watch.add(FileSystemModifyEvent(g.path, false, true));
          }
          return current;
        }),
      );
      await watcher.rescan();
      expect(arrivals.where((s) => s.path == g.path).map((s) => s.bytes), [
        [10],
        [11],
      ]);
    }, createDirectory: (_) => fake);
  });

  test('W5 invalidation stops a pass between arrivals', () async {
    watcher = await _replace(
      watcher,
      ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        pollInterval: const Duration(days: 1),
      ),
    );
    watcher.screenshots.listen(arrivals.add);
    watcher.statuses.listen((state) {
      reports.add(state);
      statuses.add(state.status);
    });
    final t1 = DateTime(2026, 10, 7, 4, 1, 0);
    final t2 = DateTime(2026, 10, 7, 4, 2, 0);
    final second = await Directory.systemTemp.createTemp('blackgrid-w5-');
    addTearDown(() => second.delete(recursive: true));
    final watch1 = StreamController<FileSystemEvent>.broadcast();
    final watch2 = StreamController<FileSystemEvent>.broadcast();
    addTearDown(watch1.close);
    addTearDown(watch2.close);
    final fake = _FakeDirectory([], watchEvents: watch1.stream);
    final secondFake = _FakeDirectory([], watchEvents: watch2.stream);
    await IOOverrides.runZoned(() async {
      await watcher.bind(directory.path);
      final a = await File('${directory.path}${Platform.pathSeparator}a.png')
          .writeAsBytes([1]);
      final b = await File('${directory.path}${Platform.pathSeparator}b.png')
          .writeAsBytes([2]);
      await a.setLastModified(t1);
      await b.setLastModified(t2);
      fake.entries.addAll([a, b]);
      await watcher.rescan();
      expect(arrivals.map((s) => s.path), [a.path, b.path]);

      // Block B at read, rebind to a second folder, then release B.
      arrivals.clear();
      final bEntered = Completer<void>();
      final bRelease = Completer<void>();
      final a2 = await File('${directory.path}${Platform.pathSeparator}a2.png')
          .writeAsBytes([3]);
      final b2 = await File('${directory.path}${Platform.pathSeparator}b2.png')
          .writeAsBytes([4]);
      await a2.setLastModified(t1.add(const Duration(minutes: 1)));
      await b2.setLastModified(t2.add(const Duration(minutes: 1)));
      fake.entries
        ..clear()
        ..addAll([
          a2,
          _FakeFile(b2, () async {
            bEntered.complete();
            await bRelease.future;
            return b2.readAsBytes();
          }),
        ]);
      final scanning = watcher.rescan();
      await bEntered.future;
      expect(arrivals.map((s) => s.path), [a2.path]);
      await watcher.bind(second.path);
      final reportCount = reports.length;
      bRelease.complete();
      await scanning;
      expect(arrivals.map((s) => s.path), [a2.path]);
      expect(reports.length, reportCount);
      expect(reports.last.directory, second.path);

      // Repeat with close() while B is blocked; await shutdown outside callbacks.
      arrivals.clear();
      fake.entries.clear();
      await watcher.bind(directory.path);
      final b3Entered = Completer<void>();
      final b3Release = Completer<void>();
      final a3 = await File('${directory.path}${Platform.pathSeparator}a3.png')
          .writeAsBytes([5]);
      final b3 = await File('${directory.path}${Platform.pathSeparator}b3.png')
          .writeAsBytes([6]);
      await a3.setLastModified(t1.add(const Duration(minutes: 2)));
      await b3.setLastModified(t2.add(const Duration(minutes: 2)));
      fake.entries.addAll([
        a3,
        _FakeFile(b3, () async {
          b3Entered.complete();
          await b3Release.future;
          return b3.readAsBytes();
        }),
      ]);
      final scanning2 = watcher.rescan();
      await b3Entered.future;
      expect(arrivals.map((s) => s.path), [a3.path]);
      final closing = watcher.close();
      b3Release.complete();
      await Future.wait([scanning2, closing]);
      expect(arrivals.map((s) => s.path), [a3.path]);
    }, createDirectory: (path) => path == directory.path ? fake : secondFake);
  });

  test('write in progress does not publish unstable bytes; subsequent complete file is read', () async {
    final file = await File('${directory.path}${Platform.pathSeparator}a.png')
        .writeAsBytes([1]);
    await watcher.bind(directory.path);
    final read = await IOOverrides.runZoned(
      watcher.readLatest,
      createDirectory: (_) => _FakeDirectory([
        _FakeFile(file, () async {
          await file.writeAsBytes([1, 2, 3]);
          return file.readAsBytes();
        }),
      ]),
    );
    expect(
      read,
      isA<ScreenshotUnavailable>().having(
        (r) => r.reason,
        'reason',
        ScreenshotReadFailure.notReady,
      ),
    );
    expect(statuses.last, MapInputStatus.unavailable);
    await watcher.rescan();
    expect(_found(await watcher.readLatest()).bytes, [1, 2, 3]);
  });

  test('disabled missing empty overlimit and shutdown are honest', () async {
    await watcher.bind('');
    expect(statuses.last, MapInputStatus.disabled);
    expect(
      await watcher.readLatest(),
      isA<ScreenshotUnavailable>().having(
        (r) => r.reason,
        'reason',
        ScreenshotReadFailure.noFolder,
      ),
    );
    await watcher.bind('${directory.path}${Platform.pathSeparator}missing');
    expect(statuses.last, MapInputStatus.missing);
    expect(
      await watcher.readLatest(),
      isA<ScreenshotUnavailable>().having(
        (r) => r.reason,
        'reason',
        ScreenshotReadFailure.folderUnavailable,
      ),
    );
    await watcher.bind(directory.path);
    expect(statuses.last, MapInputStatus.empty);
    expect(await watcher.readLatest(), isA<ScreenshotEmpty>());
    await File('${directory.path}${Platform.pathSeparator}empty.png')
        .writeAsBytes([]);
    expect(
      await watcher.readLatest(),
      isA<ScreenshotUnavailable>().having(
        (r) => r.reason,
        'reason',
        ScreenshotReadFailure.notReady,
      ),
    );
    expect(statuses.last, MapInputStatus.unavailable);
    await watcher.close();
    final count = arrivals.length;
    await File('${directory.path}${Platform.pathSeparator}new.png')
        .writeAsBytes([1]);
    await watcher.rescan();
    expect(arrivals.length, count);
  });

  test(
    'overlimit files report error instead of relabeling as unavailable',
    () async {
      watcher = await _replace(
        watcher,
        ScreenshotDirectoryWatcher(stabilityDelay: Duration.zero, maxBytes: 2),
      );
      watcher.statuses.listen((state) => statuses.add(state.status));
      await watcher.bind(directory.path);
      await File('${directory.path}${Platform.pathSeparator}large.png')
          .writeAsBytes([1, 2, 3]);
      expect(
        await watcher.readLatest(),
        isA<ScreenshotUnavailable>().having(
          (r) => r.reason,
          'reason',
          ScreenshotReadFailure.tooLarge,
        ),
      );
      expect(statuses.last, MapInputStatus.error);
    },
  );

  test('oversized newest file does not flash Watching between polls', () async {
    watcher = await _replace(
      watcher,
      ScreenshotDirectoryWatcher(
        stabilityDelay: Duration.zero,
        maxBytes: 2,
        pollInterval: const Duration(days: 1),
      ),
    );
    watcher.statuses.listen((state) => statuses.add(state.status));
    final file = File('${directory.path}${Platform.pathSeparator}large.png');
    await file.writeAsBytes([1, 2, 3]);
    await watcher.bind(directory.path);
    expect(await watcher.readLatest(), isA<ScreenshotUnavailable>());
    expect(statuses.last, MapInputStatus.error);
    statuses.clear();
    await watcher.rescan();
    await watcher.rescan();
    expect(statuses, isNot(contains(MapInputStatus.watching)));
    await file.delete();
    await watcher.rescan();
    expect(statuses.last, MapInputStatus.empty);
  });

  test('watch failure, missing folder and rebind report separately', () async {
    final watch = StreamController<FileSystemEvent>(sync: true);
    addTearDown(watch.close);
    final fake = _FakeDirectory(const [], watchEvents: watch.stream);
    await IOOverrides.runZoned(() async {
      await watcher.bind(directory.path);
      expect(statuses.last, MapInputStatus.empty);
      statuses.clear();
      watch.addError(const FileSystemException('watch unavailable'));
      await watcher.rescan();
      expect(statuses, isNot(contains(MapInputStatus.error)));
      expect(reports.last.polling, isTrue);
      expect(reports.last.failure, isNull);
      fake.accessible = false;
      await watcher.rescan();
      expect(statuses.last, MapInputStatus.missing);
      await watcher.bind('');
      expect(statuses.last, MapInputStatus.disabled);
      expect(reports.last.polling, isFalse);
    }, createDirectory: (_) => fake);
  });

  test('watch attaches once when a missing folder becomes readable', () async {
    final watch = StreamController<FileSystemEvent>();
    addTearDown(watch.close);
    final fake = _FakeDirectory(const [], watchEvents: watch.stream)
      ..accessible = false;
    await IOOverrides.runZoned(() async {
      await watcher.bind(directory.path);
      expect(fake.watchCalls, 0);
      expect(reports.last.status, MapInputStatus.missing);
      fake.accessible = true;
      await watcher.rescan();
      await watcher.rescan();
      expect(fake.watchCalls, 1);
      expect(reports.last.status, MapInputStatus.empty);
      expect(reports.last.polling, isFalse);
    }, createDirectory: (_) => fake);
  });

  test(
    'stable reread updates read time without publishing evidence twice',
    () async {
      var now = DateTime.utc(2026, 12, 9);
      watcher = await _replace(
        watcher,
        ScreenshotDirectoryWatcher(
          stabilityDelay: Duration.zero,
          pollInterval: const Duration(days: 1),
          clock: () => now,
        ),
      );
      watcher.statuses.listen(reports.add);
      watcher.screenshots.listen(arrivals.add);
      final watch = StreamController<FileSystemEvent>();
      addTearDown(watch.close);
      final file = File('${directory.path}${Platform.pathSeparator}a.png');
      final entries = <File>[];
      final fake = _FakeDirectory(entries, watchEvents: watch.stream);
      await IOOverrides.runZoned(() async {
        await watcher.bind(directory.path);
        entries.add(await file.writeAsBytes([1]));
        await watcher.rescan();
        expect(reports.last.lastReadAt, now);
        expect(arrivals, hasLength(1));
        now = now.add(const Duration(seconds: 12));
        final before = reports.length;
        expect(await watcher.readLatest(), isA<ScreenshotFound>());
        expect(reports.skip(before).map((report) => report.status), [
          MapInputStatus.reading,
          MapInputStatus.watching,
        ]);
        expect(reports.last.lastReadAt, now);
        expect(arrivals, hasLength(1));
      }, createDirectory: (_) => fake);
    },
  );

  test('directory rebind fences a delayed old read', () async {
    await watcher.bind(directory.path);
    await File('${directory.path}${Platform.pathSeparator}a.png')
        .writeAsBytes([1]);
    final pending = watcher.readLatest();
    await watcher.bind('');
    expect(await pending, isA<ScreenshotDiscarded>());
  });

  test('map-controls: Read latest result distinguishes empty from unavailable', () async {
    // A folder that exists but holds no png or jpeg is empty, not unavailable.
    await File('${directory.path}${Platform.pathSeparator}notes.txt')
        .writeAsString('not a screenshot');
    await watcher.bind(directory.path);
    expect(await watcher.readLatest(), isA<ScreenshotEmpty>());
    // No folder was ever bound.
    final unbound = ScreenshotDirectoryWatcher();
    addTearDown(unbound.close);
    expect(await unbound.readLatest(), isA<ScreenshotUnavailable>());
  });

  test('map-controls: A closed watcher discards a read', () async {
    await watcher.bind(directory.path);
    await watcher.close();
    expect(await watcher.readLatest(), isA<ScreenshotDiscarded>());
  });

  test(
    'map-controls: A read in flight when the watcher closes is discarded',
    () async {
      watcher = await _replace(
        watcher,
        ScreenshotDirectoryWatcher(
          stabilityDelay: const Duration(milliseconds: 50),
          pollInterval: const Duration(days: 1),
        ),
      );
      await watcher.bind(directory.path);
      await File('${directory.path}${Platform.pathSeparator}a.png')
          .writeAsBytes([1]);
      final pending = watcher.readLatest();
      await watcher.close();
      expect(await pending, isA<ScreenshotDiscarded>());
    },
  );

  group('paths the real filesystem cannot be made to take', () {
    late File real;
    setUp(() async {
      real = await File('${directory.path}${Platform.pathSeparator}a.png')
          .writeAsBytes([1]);
      await watcher.bind(directory.path);
    });

    Future<ScreenshotRead> readWith(Directory Function() fake) =>
        IOOverrides.runZoned(
          () => watcher.readLatest(),
          createDirectory: (_) => fake(),
        );

    test('a FileSystemException while listing is unavailable', () async {
      final read = await readWith(
        () => _FakeDirectory(
          const [],
          listFailure: const FileSystemException('denied'),
        ),
      );
      expect(
        read,
        isA<ScreenshotUnavailable>().having(
          (r) => r.reason,
          'reason',
          ScreenshotReadFailure.folderUnavailable,
        ),
      );
      expect(reports.last.failure, ScreenshotInputFailure.folder);
    });

    test('a FileSystemException during the read is unavailable', () async {
      final read = await readWith(
        () => _FakeDirectory([
          _FakeFile(real, () async => throw const FileSystemException('gone')),
        ]),
      );
      expect(
        read,
        isA<ScreenshotUnavailable>().having(
          (r) => r.reason,
          'reason',
          ScreenshotReadFailure.unreadable,
        ),
      );
      expect(reports.last.failure, ScreenshotInputFailure.read);
    });

    test('a stat failure is not a folder or read failure', () async {
      final read = await readWith(
        () => _FakeDirectory([
          _FakeFile(
            real,
            real.readAsBytes,
            onStat: () async =>
                throw const FileSystemException('synthetic stat failure'),
          ),
        ]),
      );
      expect(read, isA<ScreenshotUnavailable>());
      expect(reports.last.failure, ScreenshotInputFailure.check);
    });

    test('a file gone at stat is omitted from the listing', () async {
      final read = await readWith(
        () => _FakeDirectory([
          _FakeFile(
            real,
            real.readAsBytes,
            onStat: () async {
              await real.delete();
              return real.stat();
            },
          ),
        ]),
      );
      expect(read, isA<ScreenshotEmpty>());
      expect(reports.last.failure, isNull);
    });

    test(
      'a watcher that closes during the read is discarded, not changing',
      () async {
        final read = await readWith(
          () => _FakeDirectory([
            _FakeFile(real, () async {
              unawaited(watcher.close());
              return Uint8List.fromList([
                1,
                2,
                3,
              ]); // length mismatches the stat
            }),
          ]),
        );
        expect(read, isA<ScreenshotDiscarded>());
      },
    );

    test(
      'a generation that moves during the read is discarded, not changing',
      () async {
        final read = await readWith(
          () => _FakeDirectory([
            _FakeFile(real, () async {
              unawaited(watcher.bind(''));
              return Uint8List.fromList([1, 2, 3]);
            }),
          ]),
        );
        expect(read, isA<ScreenshotDiscarded>());
      },
    );
  });

  group('waiting candidates are busy until read or invalidated', () {
    test('paces next read, keeps holds on failed read, reentrant rebind, and explicit readLatest', () async {
      final holds = <String, int>{};
      Completer<void>? drainGate;
      var waitingSnapshots = <bool>[];
      watcher.waitingForConsumer.addListener(() {
        waitingSnapshots.add(watcher.waitingForConsumer.value);
      });
      watcher.attachReadGate(
        tryEnter: (path) {
          final base = path.split(Platform.pathSeparator).last.toLowerCase();
          holds[base] = (holds[base] ?? 0) + 1;
          return true;
        },
        exit: (path) {
          final base = path.split(Platform.pathSeparator).last.toLowerCase();
          final next = (holds[base] ?? 0) - 1;
          if (next <= 0) {
            holds.remove(base);
          } else {
            holds[base] = next;
          }
        },
        activeConsumerDrain: () => drainGate?.future,
      );

      await watcher.bind(directory.path);
      final stage = await Directory.systemTemp.createTemp('targrid_wstage_');
      addTearDown(() => stage.delete(recursive: true));
      final t0 = DateTime.utc(2026, 12, 24, 12, 0, 0);
      final stA = File('${stage.path}${Platform.pathSeparator}a.png');
      final stB = File('${stage.path}${Platform.pathSeparator}b.png');
      final stC = File('${stage.path}${Platform.pathSeparator}c.png');
      await stA.writeAsBytes([1, 2], flush: true);
      await stA.setLastModified(t0);
      await stB.writeAsBytes([3, 4], flush: true);
      await stB.setLastModified(t0.add(const Duration(seconds: 1)));
      await stC.writeAsBytes([5, 6], flush: true);
      await stC.setLastModified(t0.add(const Duration(seconds: 2)));
      stA.renameSync('${directory.path}${Platform.pathSeparator}a.png');
      final b = stB.renameSync(
        '${directory.path}${Platform.pathSeparator}b.png',
      );
      final c = stC.renameSync(
        '${directory.path}${Platform.pathSeparator}c.png',
      );

      final arrivedA = Completer<void>();
      final seen = <String>[];
      final sub = watcher.screenshots.listen((shot) {
        final base = shot.path.split(Platform.pathSeparator).last;
        seen.add(base);
        if (base == 'a.png') {
          drainGate = Completer<void>();
          arrivedA.complete();
        }
      });

      final scanFuture = watcher.rescan();
      await arrivedA.future;

      // While waiting for A's consumer, B and C remain held in the suffix.
      expect(holds.containsKey('b.png'), isTrue);
      expect(holds.containsKey('c.png'), isTrue);
      expect(seen, ['a.png']);

      // Delete B so its read fails; queue explicit readLatest alongside watch.
      await b.delete();
      final explicitFuture = watcher.readLatest();

      drainGate!.complete();
      drainGate = null;
      await scanFuture;
      final explicitRead = await explicitFuture;

      expect(seen, ['a.png', 'c.png']);
      expect(explicitRead, isA<ScreenshotFound>());
      expect(_found(explicitRead).path, c.path);
      expect(holds, isEmpty);
      expect(watcher.waitingForConsumer.value, isFalse);

      // Reentrant raw listener rebind releases unread suffix immediately.
      final dir2 = await Directory.systemTemp.createTemp('targrid_watch_f2_');
      addTearDown(() => dir2.delete(recursive: true));
      final stD = File('${stage.path}${Platform.pathSeparator}d.png');
      final stE = File('${stage.path}${Platform.pathSeparator}e.png');
      await stD.writeAsBytes([7, 8], flush: true);
      await stD.setLastModified(t0.add(const Duration(seconds: 3)));
      await stE.writeAsBytes([9, 10], flush: true);
      await stE.setLastModified(t0.add(const Duration(seconds: 4)));
      stD.renameSync('${directory.path}${Platform.pathSeparator}d.png');
      stE.renameSync('${directory.path}${Platform.pathSeparator}e.png');

      final rebound = Completer<void>();
      final sub2 = watcher.screenshots.listen((shot) {
        if (shot.path.endsWith('d.png') && !rebound.isCompleted) {
          unawaited(watcher.bind(dir2.path).then((_) => rebound.complete()));
        }
      });
      await watcher.rescan();
      await rebound.future;

      expect(seen, isNot(contains('e.png')));
      expect(holds, isEmpty);

      // Same basename in replacement folder works cleanly.
      final e2 = File('${dir2.path}${Platform.pathSeparator}e.png');
      await e2.writeAsBytes([11, 12], flush: true);
      await e2.setLastModified(t0.add(const Duration(seconds: 5)));
      await watcher.rescan();
      expect(seen.last, 'e.png');
      expect(holds, isEmpty);

      await sub.cancel();
      await sub2.cancel();
    });
  });
}

class _FakeDirectory implements Directory {
  _FakeDirectory(this.entries, {this.listFailure, this.watchEvents});
  final List<FileSystemEntity> entries;
  FileSystemException? listFailure;
  final Stream<FileSystemEvent>? watchEvents;
  bool accessible = true;
  int watchCalls = 0;

  @override
  Future<bool> exists() async => accessible;

  @override
  Stream<FileSystemEvent> watch({
    int events = FileSystemEvent.all,
    bool recursive = false,
  }) {
    ++watchCalls;
    return watchEvents ?? const Stream.empty();
  }

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => listFailure == null
      ? Stream.fromIterable(entries)
      : Stream.error(listFailure!);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stats like [real] but reads through [onRead].
class _FakeFile implements File {
  _FakeFile(this.real, this.onRead, {this.onStat});
  final File real;
  final Future<Uint8List> Function() onRead;
  final Future<FileStat> Function()? onStat;

  @override
  String get path => real.path;

  @override
  Future<FileStat> stat() => onStat?.call() ?? real.stat();

  @override
  Future<Uint8List> readAsBytes() => onRead();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SavedScreenshot _found(ScreenshotRead result) => switch (result) {
  ScreenshotFound(:final screenshot) => screenshot,
  ScreenshotEmpty() ||
  ScreenshotUnavailable() ||
  ScreenshotDiscarded() => fail('Expected a found screenshot, got $result'),
};

Future<ScreenshotDirectoryWatcher> _replace(
  ScreenshotDirectoryWatcher old,
  ScreenshotDirectoryWatcher next,
) async {
  await old.close();
  return next;
}
