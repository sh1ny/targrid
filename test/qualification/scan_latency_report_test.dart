import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/qualification/scan_latency_report.dart';

// Synthetic timing log lines only; none of them comes from a real session.

const _inWindow = '2026-10-21T18:30:00.000Z';
final _since = DateTime.utc(2026, 10, 21, 18);

/// One timing log line. [fallbackStarted] or [fallbackCapture] makes the scan
/// a fallback-pass scan.
String line({
  int v = 3,
  String trigger = 'mouse',
  String end = 'accepted',
  String? pass = 'targeted',
  bool recording = false,
  String utc = _inWindow,
  num? published = 250,
  num? decided,
  num? targetedStarted,
  num? fallbackStarted,
  num? fallbackCapture,
  num? targetedLast,
}) {
  final targeted = {
    'started': ?targetedStarted,
    'captureRequested': 1,
    'matchFinished': ?targetedLast,
  };
  final fallback = {
    'started': ?fallbackStarted,
    'captureRequested': ?fallbackCapture,
  };
  return jsonEncode({
    'v': v,
    'utc': utc,
    'trigger': trigger,
    'end': end,
    'pass': ?pass,
    'ms': {
      'trigger': 0,
      'published': ?published,
      'decided': ?decided,
      'targeted': targeted,
      if (fallback.isNotEmpty) 'fallback': fallback,
    },
    if (v == 3) 'recording': recording,
    'droppedTriggers': 0,
    'supersededTriggers': 0,
  });
}

/// A targeted accept with a decision at [decided] ms.
String targetedAccept(num decided, {String trigger = 'mouse'}) =>
    line(trigger: trigger, decided: decided, published: decided - 1);

/// A scan that ran the fallback pass: started at [started], total [total].
String fallbackScan(
  num started,
  num total, {
  String trigger = 'mouse',
  String end = 'accepted',
  num? capture,
}) => line(
  trigger: trigger,
  end: end,
  pass: end == 'accepted' ? 'fallback' : null,
  fallbackStarted: started,
  fallbackCapture: capture ?? started + 5,
  decided: end == 'accepted' ? total : null,
  published: total,
);

List<String> series(int n, String Function(int i) make) => [
  for (var i = 1; i <= n; i++) make(i),
];

LatencyReport report(Iterable<String> lines) =>
    summarise(lines, since: _since, until: DateTime.utc(2026, 10, 22));

Map<String, Object?> figure(LatencyReport r, String trigger, String name) {
  final strata = r.toJson()['strata']! as Map<String, Object?>;
  final stratum = strata[trigger]! as Map<String, Object?>;
  return stratum[name]! as Map<String, Object?>;
}

void main() {
  test('two files are read over one window', () {
    final accumulator = LatencyAccumulator(
      since: _since,
      files: ['scan-timings.jsonl', 'scan-timings.1.jsonl'],
    );
    for (final l in series(20, (i) => targetedAccept(100))) {
      accumulator.addLine(l);
    }
    for (final l in series(20, (i) => targetedAccept(100))) {
      accumulator.addLine(l);
    }
    for (var i = 0; i < 900; i++) {
      accumulator.addLine(line(utc: '2026-10-21T17:59:59.999Z'));
    }
    final json = accumulator.build().toJson();
    final counts = json['counts']! as Map<String, Object?>;
    expect(counts['inWindow'], 40);
    expect(counts['outsideWindow'], 900);
    expect(json['files'], ['scan-timings.jsonl', 'scan-timings.1.jsonl']);
  });

  test('the window is inclusive of since and exclusive of until', () {
    final r = summarise(
      [
        line(utc: '2026-10-21T18:00:00.000Z'),
        line(utc: '2026-10-22T00:00:00.000Z'),
      ],
      since: _since,
      until: DateTime.utc(2026, 10, 22),
    );
    final counts = r.toJson()['counts']! as Map<String, Object?>;
    expect(counts['inWindow'], 1);
    expect(counts['outsideWindow'], 1);
  });

  test('malformed and unsupported lines are skipped by reason', () {
    final r = report([
      '{"v":3,"utc":"2026-10-21T18:3',
      jsonEncode({'v': 1, 'utc': _inWindow}),
      jsonEncode({'v': 3, 'utc': 'yesterday', 'trigger': 'mouse'}),
      '[1,2]',
      '',
      ...series(30, (i) => targetedAccept(100)),
    ]);
    final counts = r.toJson()['counts']! as Map<String, Object?>;
    expect(counts['inWindow'], 30);
    expect(counts['skipped'], {
      'malformed': 2,
      'unsupportedVersion': 1,
      'noValidUtc': 1,
    });
  });

  test('a non-integer version is skipped as unsupported', () {
    final asDouble = targetedAccept(100).replaceFirst('"v":3', '"v":3.0');
    expect(asDouble, contains('"v":3.0'));
    final r = report([asDouble, targetedAccept(100)]);
    final counts = r.toJson()['counts']! as Map<String, Object?>;
    expect(counts['inWindow'], 1);
    expect((counts['skipped']! as Map)['unsupportedVersion'], 1);
  });

  test('a v3 line without a recording flag is skipped as malformed', () {
    final withoutFlag = jsonDecode(targetedAccept(100)) as Map<String, Object?>
      ..remove('recording');
    final r = report([jsonEncode(withoutFlag), targetedAccept(100)]);
    final counts = r.toJson()['counts']! as Map<String, Object?>;
    expect(counts['inWindow'], 1);
    expect((counts['skipped']! as Map)['malformed'], 1);
  });

  test('recording-on lines are excluded and counted', () {
    final r = report([
      ...series(50, (i) => targetedAccept(100)),
      ...series(12, (i) => line(recording: true, decided: 900)),
    ]);
    final counts = r.toJson()['counts']! as Map<String, Object?>;
    expect(counts['excludedRecording'], 12);
    final decided = figure(r, 'mouse', 'targetedDecided');
    expect(decided['n'], 50);
    expect(decided['max'], 100);
  });

  test('v2 lines give proxies and indeterminate verdicts', () {
    final r = report([
      ...series(
        3,
        (i) => line(v: 2, published: 120, targetedLast: 100, decided: null),
      ),
      line(v: 2, end: 'rejected', pass: null, published: 700, targetedLast: 90),
    ]);
    final json = r.toJson();
    final mouse = figure(r, 'mouse', 'targetedDecided');
    expect(mouse['verdict'], 'indeterminate');
    expect(mouse['reason'], 'no v3 lines');
    expect(figure(r, 'mouse', 'targetedShare')['verdict'], 'indeterminate');
    final proxy = json['v2Proxy']! as Map<String, Object?>;
    expect(proxy['proxy'], isTrue);
    final mouseProxy = proxy['mouse']! as Map<String, Object?>;
    final decidedProxy = mouseProxy['decided']! as Map<String, Object?>;
    expect(decidedProxy['proxy'], isTrue);
    expect(decidedProxy['n'], 3);
    expect(decidedProxy['p95'], 120);
    expect(decidedProxy.containsKey('verdict'), isFalse);
  });

  test('v2 fallback proxy uses the targeted pass last stage', () {
    final r = report([
      line(
        v: 2,
        end: 'rejected',
        pass: null,
        published: 700,
        targetedLast: 90,
        fallbackCapture: 400,
      ),
    ]);
    final proxy =
        ((r.toJson()['v2Proxy']! as Map<String, Object?>)['mouse']!
                as Map<String, Object?>)['fallbackUnderway']!
            as Map<String, Object?>;
    expect(proxy['n'], 1);
    expect(proxy['max'], 90);
    expect(proxy['proxy'], isTrue);
  });

  test('nearest-rank p50, p95 and max over twenty samples', () {
    final r = report(series(20, (i) => targetedAccept(i * 10)));
    final f = figure(r, 'mouse', 'targetedDecided');
    expect(f['n'], 20);
    expect(f['p50'], 100);
    expect(f['p95'], 190);
    expect(f['max'], 200);
  });

  test('superseded scans are counted, not sampled', () {
    final r = report([
      ...series(30, (i) => targetedAccept(100)),
      ...series(5, (i) => line(end: 'superseded', pass: null, published: null)),
    ]);
    final mouse =
        (r.toJson()['strata']! as Map<String, Object?>)['mouse']!
            as Map<String, Object?>;
    final scans = mouse['scans']! as Map<String, Object?>;
    expect((scans['byEnd']! as Map<String, Object?>)['superseded'], 5);
    expect(figure(r, 'mouse', 'targetedDecided')['n'], 30);
    expect(figure(r, 'mouse', 'targetedShare')['n'], 30);
  });

  test('an empty hotkey stratum is indeterminate', () {
    final r = report(series(25, (i) => targetedAccept(100)));
    for (final name in [
      'targetedShare',
      'targetedDecided',
      'fallbackStarted',
      'total',
    ]) {
      final f = figure(r, 'hotkey', name);
      expect(f['n'], 0, reason: name);
      expect(f['verdict'], 'indeterminate', reason: name);
      expect(f['reason'], 'no samples', reason: name);
    }
  });

  test('targeted share above half passes', () {
    final r = report([
      ...series(24, (i) => targetedAccept(100)),
      ...series(6, (i) => fallbackScan(200, 900)),
    ]);
    final f = figure(r, 'mouse', 'targetedShare');
    expect(f['n'], 30);
    expect(f['percent'], 80);
    expect(f['verdict'], 'pass');
  });

  test('targeted share of exactly half fails', () {
    final r = report([
      ...series(20, (i) => targetedAccept(100)),
      ...series(20, (i) => fallbackScan(200, 900)),
    ]);
    final f = figure(r, 'mouse', 'targetedShare');
    expect(f['percent'], 50);
    expect(f['verdict'], 'fail');
  });

  test('all latency figures pass under target', () {
    final r = report([
      ...series(24, (i) => targetedAccept(i == 24 ? 240 : 100)),
      ...series(
        20,
        (i) => fallbackScan(i == 20 ? 280 : 100, i == 20 ? 900 : 500),
      ),
    ]);
    final decided = figure(r, 'mouse', 'targetedDecided');
    expect(decided['p95'], 100);
    expect(decided['verdict'], 'pass');
    final started = figure(r, 'mouse', 'fallbackStarted');
    expect(started['n'], 20);
    expect(started['verdict'], 'pass');
    final total = figure(r, 'mouse', 'total');
    expect(total['p95'], 500);
    expect(total['target'], 1500);
    expect(total['verdict'], 'pass');
  });

  test('slow targeted decision fails', () {
    final r = report(series(25, (i) => targetedAccept(i <= 20 ? 200 : 340)));
    final f = figure(r, 'mouse', 'targetedDecided');
    expect(f['p95'], 340);
    expect(f['target'], 300);
    expect(f['verdict'], 'fail');
  });

  test('a failed fallback scan is a total sample', () {
    final r = report(series(20, (i) => fallbackScan(100, 1650, end: 'failed')));
    final f = figure(r, 'mouse', 'total');
    expect(f['n'], 20);
    expect(f['max'], 1650);
    expect(f['verdict'], 'fail');
  });

  test('an accept without decided is counted, not sampled', () {
    final r = report([
      ...series(20, (i) => targetedAccept(100)),
      line(published: 300),
    ]);
    final mouse =
        (r.toJson()['strata']! as Map<String, Object?>)['mouse']!
            as Map<String, Object?>;
    expect(mouse['acceptedWithoutDecision'], 1);
    expect(figure(r, 'mouse', 'targetedDecided')['n'], 20);
  });

  test('fewer than twenty samples is indeterminate', () {
    final r = report(series(8, (i) => targetedAccept(210, trigger: 'hotkey')));
    final f = figure(r, 'hotkey', 'targetedDecided');
    expect(f['n'], 8);
    expect(f['p95'], 210);
    expect(f['verdict'], 'indeterminate');
    expect(f['reason'], 'fewer than 20 samples');
  });

  test('exactly twenty samples gives a verdict', () {
    final r = report(series(20, (i) => targetedAccept(250)));
    expect(figure(r, 'mouse', 'targetedDecided')['verdict'], 'pass');
  });

  test('fallback captureRequested p95 is informational per trigger', () {
    final r = report([
      ...series(20, (i) => fallbackScan(100, 500, capture: i * 10)),
      ...series(
        3,
        (i) => fallbackScan(100, 500, trigger: 'hotkey', capture: 700),
      ),
    ]);
    final mouse = figure(r, 'mouse', 'fallbackWorkBegan');
    expect(mouse['n'], 20);
    expect(mouse['p95'], 190);
    expect(mouse['label'], 'real fallback work began');
    expect(mouse.containsKey('verdict'), isFalse);
    final hotkey = figure(r, 'hotkey', 'fallbackWorkBegan');
    expect(hotkey['p95'], 700);
    expect(hotkey['n'], 3);
  });

  test('json carries no text, candidates or item ids', () {
    final r = report([targetedAccept(100)]);
    final text = jsonEncode(r.toJson());
    expect(text, isNot(contains('"item"')));
    expect(text, isNot(contains('candidates')));
    expect(text, isNot(contains('"text"')));
  });

  group('v4 screenshot timing lines', () {
    String v4Line({
      Object? v = 4,
      Object? utc = _inWindow,
      Object? end = 'accepted',
      Object? futureSave = false,
      Object? ms,
    }) => jsonEncode({
      'v': v,
      'utc': utc,
      'end': end,
      'futureSave': futureSave,
      'ms':
          ms ??
          {
            'received': 20,
            if (end != 'failed') 'vision': 60,
            if (end == 'accepted') 'matching': 80,
            'total': 100,
          },
    });

    test('screenshot window is half open', () {
      final asDouble = v4Line().replaceFirst('"v":4', '"v":4.0');
      final r = summarise(
        [
          v4Line(utc: '2026-10-21T18:00:00.000Z'),
          v4Line(utc: '2026-10-22T00:00:00.000Z'),
          v4Line(utc: 'not-a-utc'),
          asDouble,
        ],
        since: _since,
        until: DateTime.utc(2026, 10, 22),
      );
      final json = r.toJson();
      final counts = json['counts']! as Map<String, Object?>;
      expect(counts['inWindow'], 1);
      expect(counts['outsideWindow'], 1);
      expect(counts['v4Lines'], 1);
      expect(counts['skipped'], {
        'malformed': 0,
        'unsupportedVersion': 1,
        'noValidUtc': 1,
      });
    });

    test('v4 never enters either trigger stratum', () {
      final legacyLines = [
        ...series(25, (i) => targetedAccept(100)),
        ...series(5, (i) => line(recording: true, decided: 800)),
        ...series(4, (i) => line(v: 2, published: 150, targetedLast: 90)),
      ];
      final withoutV4 = report(legacyLines).toJson();
      final withV4 = report([
        ...legacyLines,
        ...series(
          20,
          (i) => v4Line(
            ms: {'received': 10, 'vision': 50, 'matching': 70, 'total': 90},
          ),
        ),
      ]).toJson();

      expect(withV4['strata'], equals(withoutV4['strata']));
      expect(withV4['v2Proxy'], equals(withoutV4['v2Proxy']));
      final countsWith = withV4['counts']! as Map<String, Object?>;
      final countsWithout = withoutV4['counts']! as Map<String, Object?>;
      expect(
        countsWith['excludedRecording'],
        countsWithout['excludedRecording'],
      );
      expect(countsWith['v2Lines'], countsWithout['v2Lines']);
      expect(countsWith['v3Lines'], countsWithout['v3Lines']);
      expect(countsWith['v4Lines'], 20);
      expect(countsWith['skipped'], {
        'malformed': 0,
        'unsupportedVersion': 0,
        'noValidUtc': 0,
      });
      expect(withoutV4.containsKey('screenshots'), isFalse);
      final screenshots = withV4['screenshots']! as Map<String, Object?>;
      expect((screenshots['total']! as Map<String, Object?>)['n'], 20);
    });

    test('future and unapplied count without samples', () {
      final r = report([
        v4Line(
          end: 'accepted',
          futureSave: true,
          ms: const <String, Object?>{},
        ),
        v4Line(
          end: 'accepted',
          futureSave: false,
          ms: const {'received': 10, 'vision': 50, 'matching': 70},
        ),
      ]);
      final json = r.toJson();
      final screenshots = json['screenshots']! as Map<String, Object?>;
      expect(screenshots['lines'], 2);
      expect(screenshots['byEnd'], {'accepted': 2});
      expect(screenshots['futureSaves'], 1);
      // Future accepted line counts only as future, not also missing a decision.
      expect(screenshots['acceptedWithoutDecision'], 1);
      final total = screenshots['total']! as Map<String, Object?>;
      expect(total['n'], 0);
      expect(total['verdict'], 'indeterminate');
    });

    test('impossible stages never become fast answers', () {
      const marker = 'SECRET_MALFORMED_MARKER_99';
      final badLines = [
        // Future save with any times.
        v4Line(futureSave: true, ms: {'received': 1}),
        // Normal save lacking received.
        v4Line(end: 'failed', ms: {'total': 50}),
        // Negative stage.
        v4Line(end: 'failed', ms: {'received': -1, 'total': 50}),
        // Reversed stages.
        v4Line(
          end: 'accepted',
          ms: {'received': 50, 'vision': 40, 'matching': 60, 'total': 70},
        ),
        v4Line(
          end: 'accepted',
          ms: {'received': 10, 'vision': 60, 'matching': 50, 'total': 70},
        ),
        v4Line(
          end: 'accepted',
          ms: {'received': 10, 'vision': 20, 'matching': 80, 'total': 70},
        ),
        // Matching without vision.
        v4Line(
          end: 'rejected',
          ms: {'received': 10, 'matching': 20, 'total': 30},
        ),
        // Timed acceptance missing vision or matching.
        v4Line(end: 'accepted', ms: {'received': 10, 'total': 30}),
        v4Line(
          end: 'accepted',
          ms: {'received': 10, 'vision': 20, 'total': 30},
        ),
        // Timed rejection or failure missing total.
        v4Line(end: 'rejected', ms: {'received': 10, 'vision': 20}),
        v4Line(end: 'failed', ms: {'received': 10}),
        // Missing futureSave or wrong type.
        jsonEncode({
          'v': 4,
          'utc': _inWindow,
          'end': 'failed',
          'ms': {'received': 1, 'total': 2},
        }),
        v4Line(
          end: 'failed',
          futureSave: 'no',
          ms: {'received': 1, 'total': 2},
        ),
        // Wrong ms value type (string).
        v4Line(end: 'failed', ms: {'received': '1', 'total': 2}),
        // Non-finite 1e999.
        '{"v":4,"utc":"$_inWindow","end":"failed","futureSave":false,'
            '"ms":{"received":1,"total":1e999},"note":"$marker"}',
        // Unknown end.
        v4Line(end: 'superseded', ms: {'received': 1, 'total': 2}),
        // Extra stage name.
        v4Line(end: 'failed', ms: {'received': 1, 'decode': 2, 'total': 3}),
      ];

      final r = report(badLines);
      final json = r.toJson();
      final counts = json['counts']! as Map<String, Object?>;
      expect(counts['inWindow'], 0);
      expect(counts['skipped'], {
        'malformed': badLines.length,
        'unsupportedVersion': 0,
        'noValidUtc': 0,
      });
      expect(json.containsKey('screenshots'), isFalse);
      expect(jsonEncode(json), isNot(contains(marker)));
      expect(r.toTable(), isNot(contains(marker)));
    });

    test('screenshot p95 needs twenty answers', () {
      String timed(num total, {String end = 'accepted'}) => v4Line(
        end: end,
        ms: {
          'received': 0,
          if (end != 'failed') 'vision': 0,
          if (end == 'accepted') 'matching': 0,
          'total': total,
        },
      );

      // 19th value (rank 19 of 20) at 301 ms fails.
      final overTarget = report([
        ...List.generate(18, (_) => timed(100)),
        timed(301, end: 'rejected'),
        timed(600, end: 'failed'),
      ]);
      final overTotal =
          (overTarget.toJson()['screenshots']!
                  as Map<String, Object?>)['total']!
              as Map<String, Object?>;
      expect(overTotal['n'], 20);
      expect(overTotal['p95'], 301);
      expect(overTotal['target'], 300);
      expect(overTotal['verdict'], 'fail');

      // 19 samples is indeterminate with actual N and measured percentiles.
      final shortSet = report([
        ...List.generate(18, (_) => timed(100)),
        timed(250, end: 'rejected'),
      ]);
      final shortTotal =
          (shortSet.toJson()['screenshots']! as Map<String, Object?>)['total']!
              as Map<String, Object?>;
      expect(shortTotal['n'], 19);
      expect(shortTotal['p50'], 100);
      expect(shortTotal['p95'], 250);
      expect(shortTotal['max'], 250);
      expect(shortTotal['verdict'], 'indeterminate');
    });

    test('v4 rejects every undeclared field even null', () {
      const sentinel = 'PRIVATE_SENTINEL_V4_EXTRA';
      String withExtra(Map<String, Object?> base, String key, Object? value) =>
          jsonEncode({...base, key: value});

      final normalBase = <String, Object?>{
        'v': 4,
        'utc': _inWindow,
        'end': 'accepted',
        'futureSave': false,
        'ms': {'received': 20, 'vision': 60, 'matching': 80, 'total': 100},
      };
      final futureBase = <String, Object?>{
        'v': 4,
        'utc': _inWindow,
        'end': 'rejected',
        'futureSave': true,
        'ms': const <String, Object?>{},
      };

      final bad = <String>[
        withExtra(normalBase, 'path', 'C:/$sentinel.png'),
        withExtra(normalBase, 'extraNull', null),
        withExtra(normalBase, 'error', sentinel),
        withExtra(normalBase, 'droppedLines', 3),
        withExtra(futureBase, 'path', 'C:/$sentinel.png'),
        withExtra(futureBase, 'extraNull', null),
        withExtra(futureBase, 'error', sentinel),
        withExtra(futureBase, 'droppedLines', 1),
      ];

      final r = report([
        targetedAccept(100),
        line(v: 2, published: 120, targetedLast: 90, decided: null),
        jsonEncode(normalBase),
        ...bad,
      ]);
      final json = r.toJson();
      final counts = json['counts']! as Map<String, Object?>;
      expect(counts['v3Lines'], 1);
      expect(counts['v2Lines'], 1);
      expect(counts['v4Lines'], 1);
      expect(
        (counts['skipped']! as Map<String, Object?>)['malformed'],
        bad.length,
      );
      expect(jsonEncode(json), isNot(contains(sentinel)));
      expect(r.toTable(), isNot(contains(sentinel)));
    });
  });
}
