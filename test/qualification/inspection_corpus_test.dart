@Tags(['qualification'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:targrid/application/output_path_guard.dart';
import 'package:targrid/application/recognition_matcher.dart';
import 'package:targrid/application/scan_coordinator.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/data/capture/capture_frame.dart';
import 'package:targrid/data/capture/capture_native.dart';
import 'package:targrid/data/vision/inspection_recognition.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/data/vision/vision_runtime.dart';
import 'package:targrid/data/vision/vision_service.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/inspection_corpus.dart';
import 'support/scan_input.dart';

/// How long one job may take before the run reports where it stuck.
const _jobLimit = Duration(seconds: 60);

/// The bundle's capture DLL. The factories are top-level so they are always
/// sendable: a closure in the test body would share a context with the
/// service itself.
String _bundleCaptureDll() =>
    '${Directory(Platform.environment['BLACKGRID_RELEASE_BUNDLE']!).resolveSymbolicLinksSync()}'
    '${Platform.pathSeparator}$captureLibraryName';

CapturePlatform _bundleCapture() =>
    NativeCapturePlatform.open(_bundleCaptureDll());

FrameRegistry _bundleFrames() => _bundleCapture().frames;

/// The inspection corpus runner (design D8), over user-supplied screenshots.
///
/// Needs `BLACKGRID_RELEASE_BUNDLE` (a built Release bundle) and
/// `BLACKGRID_CORPUS_DIR` (see `docs/qualification/m2/CORPUS.md`). With either
/// absent the test skips before anything is loaded. Nothing here touches the
/// game: the corpus is a set of saved PNG files.
void main() {
  final bundleEnv = Platform.environment['BLACKGRID_RELEASE_BUNDLE'];
  final corpusEnv = Platform.environment['BLACKGRID_CORPUS_DIR'];
  final skip = switch ((bundleEnv, corpusEnv)) {
    (null, _) => 'Requires BLACKGRID_RELEASE_BUNDLE (a built Release bundle).',
    (_, null) =>
      'Requires BLACKGRID_CORPUS_DIR (a corpus directory, see '
          'docs/qualification/m2/CORPUS.md).',
    _ => false,
  };

  test(
    'corpus coverage and false positives do not regress against the baseline',
    () async {
      final bundle = Directory(bundleEnv!).resolveSymbolicLinksSync();
      final corpusDir = Directory(corpusEnv!).absolute.path;
      File at(String relative) =>
          File('$corpusDir${Platform.pathSeparator}$relative');

      final cases = parseCorpus(at('corpus.json').readAsStringSync());
      expect(cases, isNotEmpty);
      // The catalog is the app's cache format: CatalogSnapshot.toJson.
      final snapshot = CatalogSnapshot.fromJson(
        jsonDecode(at('catalog.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      final index = await buildTitleMatchIndexOffUi(snapshot);
      final baselineFile = at('baseline.json');
      final baseline = baselineFile.existsSync()
          ? parseBaseline(baselineFile.readAsStringSync())
          : null;

      // The run writes only under out/; refuse before any write when an
      // input lives there, a write would overwrite an input, or a path
      // passes through a link.
      final inputs = [
        'corpus.json',
        'catalog.json',
        if (baseline != null) 'baseline.json',
        for (final c in cases) c.image,
      ];
      final collision = inputInsideOutput(corpusDir, inputs);
      if (collision != null) {
        fail('corpus input $collision lies inside $corpusOutputDir/');
      }
      final protectedInputs = [for (final input in inputs) at(input).path];
      void guardWrite(String path) {
        final unsafe = unsafeOutputReason(
          path,
          protectedFiles: protectedInputs,
        );
        if (unsafe != null) fail('refusing to write: $unsafe');
      }

      final outPath = at(corpusOutputDir).path;
      final reportPath = '$outPath${Platform.pathSeparator}report.json';
      guardWrite(reportPath);
      final outDir = Directory(outPath)..createSync(recursive: true);
      final cropDir = Directory('${outDir.path}${Platform.pathSeparator}crops')
        ..createSync(recursive: true);

      final loaded = loadInspectionTemplates(bundle);
      if (loaded is! InspectionTemplatesLoaded) {
        fail('marker template: $loaded');
      }
      final service = VisionService<InspectionRequest, InspectionRecognition>(
        runtimeDirectory: bundle,
        jobFactory: inspectionRecognitionJobFactory,
        templates: loaded.templates,
        platformFactory: _bundleCapture,
        registryFactory: _bundleFrames,
      );
      final reports = <CaseReport>[];
      try {
        final failure = await service.start().timeout(
          _jobLimit,
          onTimeout: () => fail('start did not answer; state ${service.state}'),
        );
        expect(failure, isNull, reason: failure?.message);

        String? decodedPath;
        BgrxImage? decoded;
        BgrxImage load(CorpusCase c) {
          if (decodedPath != c.image) {
            decoded = decodePngBgrx(at(c.image).readAsBytesSync());
            decodedPath = c.image;
          }
          // Checked per case: cases sharing an image may declare other sizes.
          final mismatch = clientSizeMismatch(c, decoded!);
          if (mismatch != null) fail(mismatch);
          return decoded!;
        }

        Future<TimedRecognition> recognise(
          CorpusCase c,
          InspectionFrameKind kind,
        ) async {
          var image = load(c);
          if (kind == InspectionFrameKind.targeted) {
            final region = targetedRegion(
              clientWidth: c.clientWidth,
              clientHeight: c.clientHeight,
              cursorX: c.cursorX!,
              cursorY: c.cursorY!,
            );
            if (region == null) fail('${c.id}: cursor region is off-client');
            image = image.crop(region);
          }
          final frame = VisionImage(
            image.bytes,
            width: image.width,
            height: image.height,
            stride: image.stride,
            channels: 4,
          );
          final watch = Stopwatch()..start();
          final answer = await service
              .submit(
                frame,
                InspectionRequest(
                  kind: kind,
                  clientWidth: c.clientWidth,
                  clientHeight: c.clientHeight,
                ),
              )
              .timeout(
                _jobLimit,
                onTimeout: () => fail('${c.id}: job did not answer'),
              );
          watch.stop();
          if (answer is! VisionDelivered<InspectionRecognition>) {
            fail('${c.id}: job answered $answer');
          }
          return (result: answer.result, elapsed: watch.elapsed);
        }

        Future<String?> writeCrop(String id, InspectionEvidence e) async {
          if (e.crop.isEmpty) return null;
          // A separator in the id would place the crop outside crops/.
          if (id.contains(RegExp(r'[\\/]'))) {
            fail('case id $id cannot name a crop file');
          }
          final path = '${cropDir.path}${Platform.pathSeparator}$id.png';
          guardWrite(path);
          // Replaced through a temp file, so a hard link at the crop path is
          // replaced rather than written through to the input it shares.
          writeBytesViaTemp(path, cropToPng(e.crop, e.cropWidth, e.cropHeight));
          return path;
        }

        for (final c in cases) {
          reports.add(
            await evaluateCase(
              c,
              recognise: recognise,
              match: ({required targeted, fullClient}) => matchRecognitionOffUi(
                index,
                targeted: targeted,
                fullClient: fullClient,
                mode: snapshot.mode,
              ),
              writeCrop: writeCrop,
            ),
          );
        }
      } finally {
        await service.close();
      }

      final report = buildReport(reports, baseline: baseline);
      guardWrite(reportPath);
      writeViaTemp(
        reportPath,
        const JsonEncoder.withIndent('  ').convert(report),
      );
      // ignore: avoid_print
      print('corpus summary: ${jsonEncode(report['summary'])}');

      if (baseline != null) {
        final comparison = compareWithBaseline(reports, baseline);
        expect(
          comparison.passed,
          isTrue,
          reason:
              'regressions ${comparison.regressions}, new false positives '
              '${comparison.newFalsePositives}; coverage '
              '${comparison.current.coverage} vs '
              '${comparison.baseline.coverage}, false positives '
              '${comparison.current.falsePositives} vs '
              '${comparison.baseline.falsePositives}',
        );
      }
    },
    skip: skip,
    timeout: Timeout.none,
  );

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
        platformFactory: _bundleCapture,
        registryFactory: _bundleFrames,
      );
      final port = scanVisionPort(service);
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
        );
        var caseIndex = 0;
        await input.start<ScreenshotScanOutcome>(
          consume: (frame) async {
            final c = cases[caseIndex++];
            final outcome = await processScreenshotFrame(
              frame,
              vision: port,
              index: index,
              mode: snapshot.mode,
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
        platformFactory: _bundleCapture,
        registryFactory: _bundleFrames,
      );
      final port = scanVisionPort(service);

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
              index: index,
              mode: snapshot.mode,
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
