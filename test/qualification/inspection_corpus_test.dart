@Tags(['qualification'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/screenshot_scanner.dart';
import 'package:targrid/application/scan_epoch.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/data/vision/inspection_recognition.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/vision_service.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/inspection_corpus.dart';
import 'support/scan_input.dart';

/// How long one job may take before the run reports where it stuck.
const _jobLimit = Duration(seconds: 60);

/// The inspection corpus runner (design D8), over user-supplied screenshots.
///
/// Needs `BLACKGRID_RELEASE_BUNDLE` (a built Release bundle) and
/// `BLACKGRID_CORPUS_DIR` (see `docs/qualification/m2/CORPUS.md`). With either
/// absent the test skips before anything is loaded. Nothing here touches the
/// game: the corpus is a set of saved PNG files.
void main() {
  final bundleEnv = Platform.environment['BLACKGRID_RELEASE_BUNDLE'];
  final corpusEnv = Platform.environment['BLACKGRID_CORPUS_DIR'];

  final fullScreenshotSkip = switch ((bundleEnv, corpusEnv)) {
    (null, _) =>
      'Unverified: requires BLACKGRID_RELEASE_BUNDLE (a built Release bundle).',
    (_, null) =>
      'Unverified: requires BLACKGRID_CORPUS_DIR (a corpus directory, see '
          'docs/qualification/m2/CORPUS.md).',
    (_, final dir)
        when !File('$dir${Platform.pathSeparator}baseline.json').existsSync() =>
      'Unverified: requires baseline.json in BLACKGRID_CORPUS_DIR.',
    _ => false,
  };

  test(
    'full screenshots preserve labeled outcomes',
    () async {
      final bundle = Directory(bundleEnv!).resolveSymbolicLinksSync();
      final corpusDir = Directory(corpusEnv!).absolute.path;
      File at(String relative) =>
          File('$corpusDir${Platform.pathSeparator}$relative');

      final cases = parseCorpus(at('corpus.json').readAsStringSync());
      expect(cases, isNotEmpty);
      final snapshot = CatalogSnapshot.fromJson(
        jsonDecode(at('catalog.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      final index = await buildTitleMatchIndexOffUi(snapshot);
      final baselineFile = at('baseline.json');
      expect(
        baselineFile.existsSync(),
        isTrue,
        reason: 'baseline.json is required for full-screenshot comparison',
      );
      final baseline = parseBaseline(baselineFile.readAsStringSync());

      final inputs = [
        'corpus.json',
        'catalog.json',
        'baseline.json',
        for (final c in cases) c.image,
      ];
      final collision = inputInsideOutput(corpusDir, inputs);
      if (collision != null) {
        fail('corpus input $collision lies inside $corpusOutputDir/');
      }

      final loaded = loadInspectionTemplates(bundle);
      if (loaded is! InspectionTemplatesLoaded) {
        fail('marker template: $loaded');
      }
      final service = VisionService<InspectionRequest, InspectionRecognition>(
        runtimeDirectory: bundle,
        jobFactory: inspectionRecognitionJobFactory,
        templates: loaded.templates,
      );
      final port = scanImageReader(service);
      final reports = <ScreenshotCaseReport>[];
      try {
        final startFailure = await port.start().timeout(
          _jobLimit,
          onTimeout: () => fail('start did not answer; state ${port.state}'),
        );
        expect(startFailure, isNull, reason: startFailure?.message);

        final fixedTime = DateTime.utc(2026, 12, 22);
        final input = FixtureScanInput(
          entries: [
            for (final c in cases)
              FixtureScanEntry(
                path: at(c.image).path,
                modifiedAtUtc: fixedTime,
              ),
          ],
          runContext: ScanRunContext.live(
            readEpoch: () => const ScanEpoch(0, 0),
          ),
        );
        var caseIndex = 0;
        await input.start<ScreenshotScanOutcome>(
          consume: (frame) async {
            final c = cases[caseIndex++];
            final outcome = await processScreenshotFrame(
              frame,
              vision: port,
              resolveCatalog: () => (index: index, mode: snapshot.mode),
            );
            final (w, h) = switch (frame) {
              ScanImageFrame(:final image) => (image.width, image.height),
              ScanDecodeFailedFrame() => (0, 0),
            };
            reports.add(
              screenshotCaseReportFromOutcome(
                c,
                outcome,
                imageWidth: w,
                imageHeight: h,
              ),
            );
            return outcome;
          },
          onError: (_, error, stackTrace) =>
              Error.throwWithStackTrace(error, stackTrace),
        );
        await input.close();
      } finally {
        await port.close();
      }

      expect(reports, hasLength(cases.length));
      for (final r in reports) {
        expect(
          r.dimensionMismatch,
          isFalse,
          reason:
              '${r.caseId}: image ${r.imageWidth}x${r.imageHeight} != '
              'declared ${r.clientWidth}x${r.clientHeight}',
        );
        expect(
          r.failed,
          isFalse,
          reason: '${r.caseId}: failed (${r.rejection})',
        );
      }
      final comparison = compareScreenshotWithBaseline(reports, baseline);
      expect(
        comparison.passed,
        isTrue,
        reason:
            'regressions=${comparison.regressions}, '
            'newFalsePositives=${comparison.newFalsePositives}, '
            'failedCases=${comparison.failedCases}, '
            'missingBaseline=${comparison.missingBaselineCases}, '
            'unbaselined=${comparison.unbaselinedCases}, '
            'dimensionMismatches=${comparison.dimensionMismatches}',
      );
    },
    skip: fullScreenshotSkip,
    timeout: Timeout.none,
  );

  final shapeManifestEnv = Platform.environment['BLACKGRID_SHAPE_MANIFEST'];
  final shapeSkip = switch ((bundleEnv, shapeManifestEnv)) {
    (null, _) =>
      'Unverified: requires BLACKGRID_RELEASE_BUNDLE (a built Release bundle).',
    (_, null) =>
      'Unverified: requires BLACKGRID_SHAPE_MANIFEST (local private shape '
          'manifest outside the repo).',
    _ => false,
  };

  test(
    'local shape set distinguishes inspection counts',
    () async {
      final bundle = Directory(bundleEnv!).resolveSymbolicLinksSync();
      final manifestFile = File(shapeManifestEnv!).absolute;
      final manifestDir = manifestFile.parent.path;
      final raw =
          jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
      final catalogPath = raw['catalog'] as String;
      final snapshot = CatalogSnapshot.fromJson(
        jsonDecode(File(catalogPath).readAsStringSync())
            as Map<String, dynamic>,
      );
      final index = await buildTitleMatchIndexOffUi(snapshot);
      final rawCases = (raw['cases'] as List).cast<Map<String, dynamic>>();

      final loaded = loadInspectionTemplates(bundle);
      if (loaded is! InspectionTemplatesLoaded) {
        fail('marker template: $loaded');
      }
      final service = VisionService<InspectionRequest, InspectionRecognition>(
        runtimeDirectory: bundle,
        jobFactory: inspectionRecognitionJobFactory,
        templates: loaded.templates,
      );
      final port = scanImageReader(service);

      var singlesMatched = 0;
      var singlesAccepted = 0;
      var singlesTies = 0;
      var pairsRefused = 0;
      var negativesNoWindow = 0;
      var falseFinds = 0;
      final provisionalOutcomes = <ProvisionalShapeOutcome>[];

      try {
        final startFailure = await port.start().timeout(
          _jobLimit,
          onTimeout: () => fail('start did not answer; state ${port.state}'),
        );
        expect(startFailure, isNull, reason: startFailure?.message);

        final fixedTime = DateTime.utc(2026, 12, 22);
        final input = FixtureScanInput(
          entries: [
            for (final c in rawCases)
              FixtureScanEntry(
                path: '$manifestDir${Platform.pathSeparator}${c['image']}',
                modifiedAtUtc: fixedTime,
              ),
          ],
          runContext: ScanRunContext.live(
            readEpoch: () => const ScanEpoch(0, 0),
          ),
        );
        var idx = 0;
        await input.start<ScreenshotScanOutcome>(
          consume: (frame) async {
            final c = rawCases[idx++];
            final id = c['id'] as String;
            final shape = c['shape'] as String;
            final wantW = c['width'] as int;
            final wantH = c['height'] as int;
            expect(frame, isA<ScanImageFrame>(), reason: '$id decode failed');
            final imgFrame = frame as ScanImageFrame;
            expect(
              (imgFrame.image.width, imgFrame.image.height),
              (wantW, wantH),
              reason: '$id dimension mismatch',
            );
            final outcome = await processScreenshotFrame(
              frame,
              vision: port,
              resolveCatalog: () => (index: index, mode: snapshot.mode),
            );
            provisionalOutcomes.add(provisionalOutcomeFromScan(id, outcome));
            switch (shape) {
              case 'single':
                switch (outcome) {
                  case ScreenshotScanAccepted():
                    singlesMatched++;
                    singlesAccepted++;
                  case ScreenshotScanMatchRejected(
                        outcome: OutcomeRejected(:final reason),
                      )
                      when reason != OutcomeRejectReason.noMarker &&
                          reason != OutcomeRejectReason.matcherFailed:
                    singlesMatched++;
                    if (reason == OutcomeRejectReason.ambiguous) {
                      singlesTies++;
                    }
                  default:
                    fail('$id (single) did not reach title matching: $outcome');
                }
              case 'pair':
                expect(
                  outcome,
                  isA<ScreenshotScanJobRejected>().having(
                    (o) => o.reason,
                    'reason',
                    InspectionRejection.multipleWindows,
                  ),
                  reason: '$id (pair) must refuse multipleWindows',
                );
                pairsRefused++;
              case 'negative':
                if (outcome is ScreenshotScanAccepted) {
                  falseFinds++;
                }
                expect(
                  outcome,
                  isA<ScreenshotScanMatchRejected>().having(
                    (o) => o.outcome.reason,
                    'reason',
                    OutcomeRejectReason.noMarker,
                  ),
                  reason: '$id (negative) must report no window',
                );
                negativesNoWindow++;
              default:
                fail('$id: unknown shape "$shape"');
            }
            return outcome;
          },
          onError: (_, error, stackTrace) =>
              Error.throwWithStackTrace(error, stackTrace),
        );
        await input.close();
      } finally {
        await port.close();
      }

      // Print totals only (never filenames, paths, or OCR text).
      // ignore: avoid_print
      print(
        'shape summary: singlesMatched=$singlesMatched '
        'singlesAccepted=$singlesAccepted ties=$singlesTies '
        'pairsRefused=$pairsRefused negativesNoWindow=$negativesNoWindow '
        'falseFinds=$falseFinds',
      );
      expect(singlesMatched, 23);
      expect(pairsRefused, 4);
      expect(negativesNoWindow, 7);
      expect(falseFinds, 0);

      final hasCompleteProvisionalLabels = rawCases.every(
        (c) => c['expected'] is String && (c['expected'] as String).isNotEmpty,
      );
      if (hasCompleteProvisionalLabels) {
        final provisionalExpected = [
          for (final c in rawCases)
            ProvisionalShapeCase(
              id: c['id'] as String,
              expected: c['expected'] as String,
            ),
        ];
        final comparison = compareProvisionalOutcomes(
          provisionalExpected,
          provisionalOutcomes,
        );
        // ignore: avoid_print
        print(
          'provisional identity check: '
          'matched=${comparison.matchedCount}/${provisionalExpected.length} '
          '(unconfirmed provisional labels; separate from confirmed coverage)',
        );
        expect(
          comparison.passed,
          isTrue,
          reason:
              'provisional mismatches=${comparison.mismatches}, '
              'missing=${comparison.missingCases}, '
              'duplicate=${comparison.duplicateCases}, '
              'unexpected=${comparison.unexpectedCases}, '
              'failed=${comparison.failedCases}',
        );
      } else {
        // ignore: avoid_print
        print(
          'provisional identity check: unverified '
          '(manifest lacks complete provisional labels)',
        );
      }
    },
    skip: shapeSkip,
    timeout: Timeout.none,
  );
}
