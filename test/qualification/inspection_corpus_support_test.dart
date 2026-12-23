import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/data/capture/capture_snapshot.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/inspection_corpus.dart';

/// Offline tests of the corpus runner's pure parts. No bundle is needed.

CatalogItem _item(String id, String name) => CatalogItem(
  id: id,
  name: name,
  normalizedName: name.toLowerCase().replaceAll(RegExp(r'\s+'), '-'),
);

CatalogSnapshot _snapshot() => CatalogSnapshot(
  mode: GameMode.pvp,
  revision: 'r1',
  observedAt: DateTime.utc(2026, 1, 1),
  items: {
    for (final i in [
      _item('kit', 'Salewa First Aid Kit'),
      _item('bolts', 'Steel Hex Bolts'),
    ])
      i.id: i,
  },
  traders: const {},
  requirements: const [],
);

InspectionEvidence _evidence(String text, {double score = 0.9}) =>
    InspectionEvidence(
      fir: const InspectionFirReading(
        reason: InspectionFirReason.cornerUnreadable,
      ),
      markerScore: score,
      markerX: 1,
      markerY: 2,
      titleRect: const TitleRegion(x: 0, y: 0, width: 4, height: 2),
      titleStatus: InspectionTitleStatus.read,
      text: text,
      crop: Uint8List.fromList([0, 255, 0, 255, 255, 0, 255, 0]),
      cropWidth: 4,
      cropHeight: 2,
      cropDownscaled: false,
      qpcMarker: 0,
      qpcTitle: 0,
      qpcPreprocess: 0,
      qpcOcr: 0,
    );

InspectionRecognised _read(
  InspectionFrameKind kind,
  String text, {
  double best = 0.9,
}) => InspectionRecognised(
  kind: kind,
  scale: 1,
  bestMarkerScore: best,
  evidence: [_evidence(text, score: best)],
);

String _corpusJson({List<Map<String, Object?>>? cases}) => jsonEncode({
  'cases':
      cases ??
      [
        {
          'id': 'a',
          'image': 'a.png',
          'client': {'width': 1920, 'height': 1080},
          'kind': 'targeted',
          'cursor': {'x': 500, 'y': 300},
          'expected': 'kit',
        },
        {
          'id': 'b',
          'image': 'b.png',
          'client': {'width': 2560, 'height': 1440},
          'kind': 'fullClient',
          'expected': 'reject',
        },
      ],
});

CaseReport _report(String id, String expected, String outcome) => CaseReport(
  caseId: id,
  family: '1920x1080',
  kind: InspectionFrameKind.targeted,
  expected: expected,
  outcome: outcome,
  usedFallback: false,
);

void main() {
  group('parseCorpus', () {
    test('reads targeted and full-client cases', () {
      final cases = parseCorpus(_corpusJson());
      expect(cases, hasLength(2));
      expect(cases[0].kind, InspectionFrameKind.targeted);
      expect((cases[0].cursorX, cases[0].cursorY), (500, 300));
      expect(cases[0].family, '1920x1080');
      expect(cases[1].kind, InspectionFrameKind.fullClient);
      expect(cases[1].cursorX, isNull);
      expect(cases[1].expected, rejectOutcome);
    });

    test('rejects malformed corpora', () {
      Map<String, Object?> base() => {
        'id': 'a',
        'image': 'a.png',
        'client': {'width': 1920, 'height': 1080},
        'kind': 'targeted',
        'cursor': {'x': 5, 'y': 5},
        'expected': 'kit',
      };
      final bad = <String, List<Map<String, Object?>>>{
        'duplicate id': [base(), base()],
        'id colliding without case': [base(), base()..['id'] = 'A'],
        'reserved device id': [base()..['id'] = 'CON'],
        'reserved device id with extension': [base()..['id'] = 'aux.1'],
        'id with a colon': [base()..['id'] = 'bad:name'],
        'id with a separator': [base()..['id'] = 'a/b'],
        'id ending with a dot': [base()..['id'] = 'a.'],
        'empty id': [base()..['id'] = ''],
        'unknown kind': [base()..['kind'] = 'wide'],
        'missing cursor': [base()..remove('cursor')],
        'cursor outside': [
          base()..['cursor'] = {'x': 1920, 'y': 5},
        ],
        'empty client': [
          base()..['client'] = {'width': 0, 'height': 1080},
        ],
        'no expected': [base()..remove('expected')],
      };
      for (final MapEntry(:key, :value) in bad.entries) {
        expect(
          () => parseCorpus(_corpusJson(cases: value)),
          throwsFormatException,
          reason: key,
        );
      }
      expect(() => parseCorpus('[]'), throwsFormatException);
      expect(() => parseCorpus('{}'), throwsFormatException);
    });
  });

  group('targetedRegion', () {
    test(
      'is the centred band (cx - f(440), 0, f(440) + f(700), cy + f(400))',
      () {
        expect(
          targetedRegion(
            clientWidth: 1920,
            clientHeight: 1080,
            cursorX: 500,
            cursorY: 300,
          ),
          const CaptureRect(520, 0, 1140, 940),
        );
      },
    );

    test('does not move with the cursor', () {
      for (final (x, y) in const [(0, 0), (1919, 1079), (960, 540)]) {
        expect(
          targetedRegion(
            clientWidth: 1920,
            clientHeight: 1080,
            cursorX: x,
            cursorY: y,
          ),
          const CaptureRect(520, 0, 1140, 940),
          reason: '($x, $y)',
        );
      }
    });

    test('scales with the smaller axis', () {
      expect(
        targetedRegion(
          clientWidth: 3840,
          clientHeight: 2160,
          cursorX: 10,
          cursorY: 10,
        ),
        const CaptureRect(1040, 0, 2280, 1880),
      );
      expect(
        targetedRegion(
          clientWidth: 3440,
          clientHeight: 1440,
          cursorX: 10,
          cursorY: 10,
        ),
        const CaptureRect(1134, 0, 1519, 1253),
      );
    });

    test('is null when the cursor lies outside the client', () {
      expect(
        targetedRegion(
          clientWidth: 1920,
          clientHeight: 1080,
          cursorX: 1920,
          cursorY: 10,
        ),
        isNull,
      );
    });
  });

  group('image helpers', () {
    test('crop copies the rows of a BGRX sub-rectangle', () {
      final bytes = Uint8List.fromList([for (var i = 0; i < 3 * 2 * 4; i++) i]);
      final cropped = BgrxImage(
        bytes,
        3,
        2,
      ).crop(const CaptureRect(1, 1, 2, 1));
      expect(cropped.width, 2);
      expect(cropped.height, 1);
      expect(cropped.bytes, bytes.sublist(16, 24));
    });

    test('cropToPng produces a grayscale PNG that decodes to BGRX', () {
      final png = cropToPng(Uint8List.fromList([0, 255, 10, 200]), 2, 2);
      final back = decodePngBgrx(png);
      expect((back.width, back.height), (2, 2));
      expect(back.bytes.sublist(0, 8), [0, 0, 0, 255, 255, 255, 255, 255]);
      expect(back.bytes.sublist(8, 12), [10, 10, 10, 255]);
    });

    test('an image matching the declared client size is accepted', () {
      final c = parseCorpus(_corpusJson()).first;
      final image = BgrxImage(Uint8List(0), c.clientWidth, c.clientHeight);
      expect(clientSizeMismatch(c, image), isNull);
    });

    test('an image whose size contradicts the declared client is named', () {
      final c = parseCorpus(_corpusJson()).first;
      for (final (w, h) in [
        (c.clientWidth + 1, c.clientHeight),
        (c.clientWidth, c.clientHeight - 1),
      ]) {
        final message = clientSizeMismatch(c, BgrxImage(Uint8List(0), w, h));
        expect(message, allOf(contains(c.id), contains('${w}x$h')));
      }
    });

    test('decodePngBgrx rejects bytes that are not a PNG', () {
      expect(
        () => decodePngBgrx(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('baseline', () {
    test('parses and rejects a malformed baseline', () {
      final baseline = parseBaseline('{"cases": {"a": "kit", "b": "reject"}}');
      expect(baseline.outcomes, {'a': 'kit', 'b': 'reject'});
      expect(() => parseBaseline('{"cases": {"a": 1}}'), throwsFormatException);
      expect(() => parseBaseline('{}'), throwsFormatException);
    });

    test('tally counts coverage and false positives', () {
      final tally = tallyOutcomes(
        {'a': 'kit', 'b': 'bolts', 'c': rejectOutcome, 'd': rejectOutcome},
        {'a': 'kit', 'b': 'kit', 'c': 'bolts', 'd': rejectOutcome},
      );
      expect(tally.expectedItemCases, 2);
      expect(tally.correct, 1);
      expect(tally.coverage, 0.5);
      expect(tally.falsePositives, 2);
    });

    test('lower coverage fails and names the regression', () {
      final comparison = compareWithBaseline([
        _report('a', 'kit', rejectOutcome),
        _report('b', 'bolts', 'bolts'),
      ], const Baseline({'a': 'kit', 'b': 'bolts'}));
      expect(comparison.passed, isFalse);
      expect(comparison.regressions, ['a']);
    });

    test('more false positives fails and names the case', () {
      final comparison = compareWithBaseline([
        _report('a', 'kit', 'kit'),
        _report('b', rejectOutcome, 'bolts'),
      ], const Baseline({'a': 'kit', 'b': rejectOutcome}));
      expect(comparison.passed, isFalse);
      expect(comparison.newFalsePositives, ['b']);
    });

    test('equal results pass, improvements are listed and unknown cases '
        'are ignored', () {
      final comparison = compareWithBaseline([
        _report('a', 'kit', 'kit'),
        _report('b', 'bolts', 'bolts'),
        _report('extra', 'kit', rejectOutcome),
      ], const Baseline({'a': 'kit', 'b': rejectOutcome}));
      expect(comparison.passed, isTrue);
      expect(comparison.improvements, ['b']);
      expect(comparison.current.expectedItemCases, 2);
    });

    test('gains cannot offset new errors', () {
      ScreenshotCaseReport shotReport(
        String id,
        String expected,
        String outcome, {
        bool failed = false,
        int clientWidth = 1920,
        int clientHeight = 1080,
        int? imageWidth,
        int? imageHeight,
      }) => ScreenshotCaseReport(
        caseId: id,
        expected: expected,
        outcome: outcome,
        failed: failed,
        clientWidth: clientWidth,
        clientHeight: clientHeight,
        imageWidth: imageWidth ?? clientWidth,
        imageHeight: imageHeight ?? clientHeight,
      );

      // 1. Swapping one old false positive for a new one while improving
      // another case keeps aggregate counts equal or better, yet must fail.
      final swapped = compareScreenshotWithBaseline(
        [
          shotReport('c1', 'kit', 'kit'), // improved from reject
          shotReport('c2', rejectOutcome, rejectOutcome), // fixed old FP
          shotReport('c3', rejectOutcome, 'bolts'), // NEW FP
          shotReport('c4', 'bolts', rejectOutcome), // lost correct case
        ],
        const Baseline({
          'c1': rejectOutcome,
          'c2': 'kit',
          'c3': rejectOutcome,
          'c4': 'bolts',
        }),
      );
      expect(swapped.passed, isFalse);
      expect(swapped.improvements, ['c1']);
      expect(swapped.newFalsePositives, ['c3']);
      expect(swapped.regressions, ['c4']);

      // 2. Omitting a run case or omitting a baseline row both fail.
      final missingRunCase = compareScreenshotWithBaseline([
        shotReport('c1', 'kit', 'kit'),
      ], const Baseline({'c1': 'kit', 'c2': 'bolts'}));
      expect(missingRunCase.passed, isFalse);
      expect(missingRunCase.missingBaselineCases, ['c2']);

      final missingBaselineRow = compareScreenshotWithBaseline([
        shotReport('c1', 'kit', 'kit'),
        shotReport('c2', rejectOutcome, 'bolts'),
      ], const Baseline({'c1': 'kit'}));
      expect(missingBaselineRow.passed, isFalse);
      expect(missingBaselineRow.unbaselinedCases, ['c2']);

      // 3. Mismatched image dimensions fail.
      final badDim = compareScreenshotWithBaseline([
        shotReport(
          'c1',
          'kit',
          'kit',
          clientWidth: 1920,
          clientHeight: 1080,
          imageWidth: 1922,
          imageHeight: 1082,
        ),
      ], const Baseline({'c1': 'kit'}));
      expect(badDim.passed, isFalse);
      expect(badDim.dimensionMismatches, ['c1']);

      // 4. A failed job on a negative (reject) case never counts as a valid
      // rejection and fails the comparison.
      final failedNeg = compareScreenshotWithBaseline([
        shotReport('neg1', rejectOutcome, failedOutcome, failed: true),
      ], const Baseline({'neg1': rejectOutcome}));
      expect(failedNeg.passed, isFalse);
      expect(failedNeg.failedCases, ['neg1']);

      // 5. Overlapping output directory is rejected by inputInsideOutput.
      expect(
        inputInsideOutput(r'C:\fake-corpus', ['$corpusOutputDir/shot.png']),
        '$corpusOutputDir/shot.png',
      );
    });

    test('matcher failure is not a negative', () {
      const negCase = CorpusCase(
        id: 'neg-matcher-fail',
        image: 'neg.png',
        clientWidth: 1920,
        clientHeight: 1080,
        kind: InspectionFrameKind.fullClient,
        expected: rejectOutcome,
      );
      final fixedTime = DateTime.utc(2026, 12, 22);
      final scanOutcome = ScreenshotScanMatchRejected(
        receipt: ScanReceipt(
          arrivalId: 1,
          modifiedAtUtc: fixedTime,
          receivedAtUtc: fixedTime,
          receivedElapsedMicros: 0,
          epoch: const ScanEpoch(0, 0),
        ),
        outcome: const OutcomeRejected<InspectionEvidence>(
          OutcomeRejectReason.matcherFailed,
        ),
        recognition: const InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          bestMarkerScore: 0.9,
          evidence: [],
        ),
      );
      final report = screenshotCaseReportFromOutcome(
        negCase,
        scanOutcome,
        imageWidth: 1920,
        imageHeight: 1080,
      );
      expect(report.failed, isTrue);
      expect(report.outcome, failedOutcome);
      expect(report.rejection, OutcomeRejectReason.matcherFailed.name);

      final comparison = compareScreenshotWithBaseline([
        report,
      ], const Baseline({'neg-matcher-fail': rejectOutcome}));
      expect(comparison.passed, isFalse);
      expect(comparison.failedCases, ['neg-matcher-fail']);
    });

    test('provisional IDs cannot trade places', () {
      ProvisionalShapeCase pc(String id, String exp) =>
          ProvisionalShapeCase(id: id, expected: exp);
      ProvisionalShapeOutcome po(
        String id,
        String out, {
        bool failed = false,
      }) => ProvisionalShapeOutcome(caseId: id, outcome: out, failed: failed);

      // Matching IDs and exact refusal reasons pass.
      final clean = compareProvisionalOutcomes(
        [
          pc('s1', 'item-a'),
          pc('s2', 'item-b'),
          pc('t1', 'ambiguous'),
          pc('p1', 'multipleWindows'),
          pc('n1', 'noMarker'),
        ],
        [
          po('s1', 'item-a'),
          po('s2', 'item-b'),
          po('t1', 'ambiguous'),
          po('p1', 'multipleWindows'),
          po('n1', 'noMarker'),
        ],
      );
      expect(clean.passed, isTrue);
      expect(clean.matchedCount, 5);

      // Two singles exchanging IDs must fail both cases.
      final exchanged = compareProvisionalOutcomes(
        [pc('s1', 'item-a'), pc('s2', 'item-b')],
        [po('s1', 'item-b'), po('s2', 'item-a')],
      );
      expect(exchanged.passed, isFalse);
      expect(exchanged.mismatches, containsAll(['s1', 's2']));

      // Missing ID and duplicate ID both fail.
      final missing = compareProvisionalOutcomes(
        [pc('s1', 'item-a'), pc('s2', 'item-b')],
        [po('s1', 'item-a')],
      );
      expect(missing.passed, isFalse);
      expect(missing.missingCases, ['s2']);

      final duplicate = compareProvisionalOutcomes(
        [pc('s1', 'item-a')],
        [po('s1', 'item-a'), po('s1', 'item-a')],
      );
      expect(duplicate.passed, isFalse);
      expect(duplicate.duplicateCases, ['s1']);

      // Tied case accepted and accepted case refused both fail.
      final tieAndRefused = compareProvisionalOutcomes(
        [pc('t1', 'ambiguous'), pc('s1', 'item-a')],
        [po('t1', 'item-x'), po('s1', 'ambiguous')],
      );
      expect(tieAndRefused.passed, isFalse);
      expect(tieAndRefused.mismatches, containsAll(['t1', 's1']));

      // Matcher failure on a negative is a failed case, not a pass.
      final negTime = DateTime.utc(2026, 12, 22);
      final matcherFail = provisionalOutcomeFromScan(
        'n1',
        ScreenshotScanMatchRejected(
          receipt: ScanReceipt(
            arrivalId: 1,
            modifiedAtUtc: negTime,
            receivedAtUtc: negTime,
            receivedElapsedMicros: 0,
            epoch: const ScanEpoch(0, 0),
          ),
          outcome: const OutcomeRejected<InspectionEvidence>(
            OutcomeRejectReason.matcherFailed,
          ),
          recognition: const InspectionRecognised(
            kind: InspectionFrameKind.fullClient,
            scale: 1,
            bestMarkerScore: 0.9,
            evidence: [],
          ),
        ),
      );
      final withFailure = compareProvisionalOutcomes(
        [pc('n1', 'noMarker')],
        [matcherFail],
      );
      expect(withFailure.passed, isFalse);
      expect(withFailure.failedCases, ['n1']);
    });
  });

  group('two-case synthetic corpus', () {
    test('a fake recogniser produces a complete report', () async {
      final cases = parseCorpus(
        _corpusJson(
          cases: [
            {
              'id': 'hit',
              'image': 'hit.png',
              'client': {'width': 1920, 'height': 1080},
              'kind': 'targeted',
              'cursor': {'x': 500, 'y': 300},
              'expected': 'kit',
            },
            {
              'id': 'miss',
              'image': 'miss.png',
              'client': {'width': 1920, 'height': 1080},
              'kind': 'targeted',
              'cursor': {'x': 700, 'y': 400},
              'expected': rejectOutcome,
            },
          ],
        ),
      );
      final index = await buildTitleMatchIndexOffUi(_snapshot());
      final calls = <String>[];
      final written = <String>[];

      Future<TimedRecognition> recognise(
        CorpusCase c,
        InspectionFrameKind kind,
      ) async {
        calls.add('${c.id}:${kind.name}');
        final text = c.id == 'hit' ? 'Salewa First Aid Kit' : 'zzzz qqqq';
        return (
          result: _read(kind, text, best: 0.93),
          elapsed: const Duration(milliseconds: 420),
        );
      }

      final reports = [
        for (final c in cases)
          await evaluateCase(
            c,
            recognise: recognise,
            match: ({required targeted, fullClient}) => matchRecognitionOffUi(
              index,
              targeted: targeted,
              fullClient: fullClient,
              mode: GameMode.pvp,
            ),
            writeCrop: (id, evidence) async {
              written.add(id);
              return 'crops/$id.png';
            },
          ),
      ];

      expect(calls, ['hit:targeted', 'miss:targeted', 'miss:fullClient']);
      expect(written, ['hit', 'miss']);
      final hit = reports[0];
      expect(hit.outcome, 'kit');
      expect(hit.correct, isTrue);
      expect(hit.usedFallback, isFalse);
      expect(hit.text, 'Salewa First Aid Kit');
      expect(hit.cropPath, 'crops/hit.png');
      expect(hit.targetedMarkerScore, 0.93);
      expect(hit.fullClientMs, isNull);
      final miss = reports[1];
      expect(miss.outcome, rejectOutcome);
      expect(miss.rejectReason, isNotNull);
      expect(miss.usedFallback, isTrue);
      expect(miss.fallbackMarkerScore, 0.93);
      expect(miss.fullClientMs, 420);
      expect(miss.falsePositive, isFalse);

      final report = buildReport(
        reports,
        baseline: const Baseline({'hit': 'kit', 'miss': rejectOutcome}),
      );
      final summary = report['summary']! as Map<String, Object?>;
      expect(summary['coverage'], 1.0);
      expect(summary['falsePositives'], 0);
      final families = report['families']! as List;
      expect(families.single, {
        'client': '1920x1080',
        'fullClientRuns': 1,
        'fullClientMs': [420],
        'maxMs': 420,
        'deadlineMs': fullClientDeadlineMs,
        'withinDeadline': true,
      });
      expect((report['cases']! as List), hasLength(2));
      expect((report['baseline']! as Map)['passed'], isTrue);
      expect(() => jsonEncode(report), returnsNormally);
    });

    test('a full-client case ranks every peak, not the first', () async {
      final c = parseCorpus(
        _corpusJson(
          cases: [
            {
              'id': 'full',
              'image': 'full.png',
              'client': {'width': 1920, 'height': 1080},
              'kind': 'fullClient',
              'expected': 'kit',
            },
          ],
        ),
      ).single;
      final index = await buildTitleMatchIndexOffUi(_snapshot());
      final calls = <String>[];
      final report = await evaluateCase(
        c,
        recognise: (c, kind) async {
          calls.add(kind.name);
          return (
            result: InspectionRecognised(
              kind: kind,
              scale: 1,
              bestMarkerScore: 0.95,
              evidence: [
                _evidence('Steel Hex Boltz', score: 0.95),
                _evidence('Salewa First Aid Kit', score: 0.85),
              ],
            ),
            elapsed: const Duration(milliseconds: 300),
          );
        },
        match: ({required targeted, fullClient}) => matchRecognitionOffUi(
          index,
          targeted: targeted,
          fullClient: fullClient,
          mode: GameMode.pvp,
        ),
        writeCrop: (id, evidence) async => null,
      );
      expect(calls, ['fullClient']);
      expect(report.outcome, 'kit');
      expect(report.text, 'Salewa First Aid Kit');
      expect(report.correct, isTrue);
      expect(report.usedFallback, isFalse);
      expect(report.fullClientMs, 300);
    });
  });

  group('inputInsideOutput', () {
    late Directory corpus;
    setUp(() => corpus = Directory.systemTemp.createTempSync('bg_corpus_io'));
    tearDown(() => corpus.deleteSync(recursive: true));

    test('inputs outside out/ are accepted', () {
      expect(
        inputInsideOutput(corpus.path, [
          'corpus.json',
          'frames/a.png',
          'output/b.png',
        ]),
        isNull,
      );
    });

    test('an input inside out/ is named, whatever the separator or case', () {
      String? inside(String input) => inputInsideOutput(corpus.path, [input]);
      expect(
        inputInsideOutput(corpus.path, ['a.png', 'out/b.png']),
        'out/b.png',
      );
      expect(inside(r'OUT\crops\c.png'), r'OUT\crops\c.png');
      expect(inside('./out/d.png'), './out/d.png');
      expect(inside('frames/../out/e.png'), 'frames/../out/e.png');
    });

    test('out itself counts as inside', () {
      expect(inputInsideOutput(corpus.path, ['out']), 'out');
    });

    test('an input reached through a link into out/ is named', () {
      final out = Directory('${corpus.path}/out')..createSync();
      File('${out.path}/a.png').writeAsBytesSync([1]);
      // Dart creates a junction or a symbolic link; either is rejected.
      Link('${corpus.path}/frames').createSync(out.path);
      expect(inputInsideOutput(corpus.path, ['frames/a.png']), 'frames/a.png');
    });
  });

  group('missing catalog index', () {
    test('missing index fails both comparisons', () {
      final fixedTime = DateTime.utc(2026, 12, 23);
      final missingOutcome = ScreenshotScanCatalogUnavailable(
        receipt: ScanReceipt(
          arrivalId: 1,
          modifiedAtUtc: fixedTime,
          receivedAtUtc: fixedTime,
          receivedElapsedMicros: 0,
          epoch: const ScanEpoch(0, 0),
        ),
        recognition: const InspectionRecognised(
          kind: InspectionFrameKind.fullClient,
          scale: 1,
          bestMarkerScore: 0.9,
          evidence: [],
        ),
      );

      final negCase = const CorpusCase(
        id: 'neg-no-catalog',
        image: 'frames/neg.png',
        clientWidth: 1920,
        clientHeight: 1080,
        kind: InspectionFrameKind.fullClient,
        expected: rejectOutcome,
      );
      final caseReport = screenshotCaseReportFromOutcome(
        negCase,
        missingOutcome,
        imageWidth: 1920,
        imageHeight: 1080,
      );
      expect(caseReport.failed, isTrue);
      expect(caseReport.outcome, failedOutcome);
      expect(caseReport.rejection, ScanRejectReason.catalogUnavailable.name);

      final baselineComparison = compareScreenshotWithBaseline([
        caseReport,
      ], const Baseline({'neg-no-catalog': rejectOutcome}));
      expect(baselineComparison.passed, isFalse);
      expect(baselineComparison.failedCases, ['neg-no-catalog']);

      final provisional = provisionalOutcomeFromScan(
        'neg-no-catalog',
        missingOutcome,
      );
      expect(provisional.failed, isTrue);
      expect(provisional.outcome, failedOutcome);

      final provisionalComparison = compareProvisionalOutcomes(
        [
          const ProvisionalShapeCase(
            id: 'neg-no-catalog',
            expected: 'noMarker',
          ),
        ],
        [provisional],
      );
      expect(provisionalComparison.passed, isFalse);
      expect(provisionalComparison.failedCases, ['neg-no-catalog']);
    });
  });
}
