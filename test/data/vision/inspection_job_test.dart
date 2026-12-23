import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:targrid/data/capture/capture_frame.dart';
import 'package:targrid/data/capture/capture_snapshot.dart';
import 'package:targrid/data/vision/inspection_geometry.dart';
import 'package:targrid/data/vision/inspection_recognition.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/data/vision/vision_job.dart';
import 'package:targrid/data/vision/vision_native.dart';
import 'package:targrid/data/vision/vision_primitives.dart';
import 'package:targrid/data/vision/vision_runtime.dart';
import 'package:targrid/data/vision/vision_service.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:flutter_test/flutter_test.dart';

import '../capture/support/fake_capture_platform.dart';
import 'support/clock_capture_platform.dart';
import 'support/holdable_vision_native.dart';
import 'support/shared_frame_registry.dart';

/// The .82 marker gate as the native single-precision value.
final double gate = (Float32List(1)..[0] = 0.82)[0];

const int frameWidth = 200;
const int frameHeight = 40;

/// 1080p client: processing scale 1, a 16 px scaled marker.
const InspectionRequest targeted = InspectionRequest(
  kind: InspectionFrameKind.targeted,
  clientWidth: 1920,
  clientHeight: 1080,
);
const InspectionRequest fullClient = InspectionRequest(
  kind: InspectionFrameKind.fullClient,
  clientWidth: 1920,
  clientHeight: 1080,
);

/// Top-level so it can be sent to the worker: a job whose crop cap is far
/// below 256 KiB, so an ordinary crop is "oversized" without a large frame.
VisionJob<InspectionRequest, InspectionRecognition> smallCropJob() =>
    InspectionRecognitionJob(cropByteLimit: 256);

VisionTemplate markerTemplate() => VisionTemplate(
  markerTemplateName,
  VisionImage(
    Uint8List.fromList([for (var i = 0; i < 28 * 28; i++) (i * 37) & 0xff]),
    width: 28,
    height: 28,
    stride: 28,
    channels: 1,
  ),
);

VisionTemplate firTemplate({bool constant = false}) => VisionTemplate(
  firTemplateName,
  VisionImage(
    constant
        ? Uint8List(28 * 28)
        : Uint8List.fromList([
            for (var i = 0; i < 28 * 28; i++) (i * 19) & 255,
          ]),
    width: 28,
    height: 28,
    stride: 28,
    channels: 1,
  ),
);

VisionImage frameImage({int width = frameWidth, int height = frameHeight}) =>
    VisionImage(
      Uint8List(width * height * 4),
      width: width,
      height: height,
      stride: width * 4,
      channels: 4,
    );

CaptureFrameMetadata frameMetadata({
  int width = frameWidth,
  int height = frameHeight,
  int originX = 0,
  int originY = 0,
  bool clipped = false,
}) => CaptureFrameMetadata(
  width: width,
  height: height,
  stride: width * 4,
  desktopLeft: originX,
  desktopTop: originY,
  requested: clipped
      ? CaptureRect(0, 0, width + 10, height)
      : CaptureRect(0, 0, width, height),
  captured: clipped
      ? CaptureRect(10, 0, width, height)
      : CaptureRect(0, 0, width, height),
  clipped: clipped,
  clientWidth: 1920,
  clientHeight: 1080,
  dpi: 96,
  hwnd: 1,
  pid: 2,
  tid: 3,
  exeName: 'EscapeFromTarkov.exe',
  qpcBefore: 10,
  qpcAfter: 20,
  capturedAtUtc: DateTime.utc(2026, 10, 9),
  requestId: 1,
);

typedef Answer = VisionAnswer<InspectionRecognition>;

/// A real [VisionService] running the real job in a worker over the scripted
/// fake native.
final class Rig {
  Rig({
    VisionScript script = const VisionScript(),
    VisionJobFactory<InspectionRequest, InspectionRecognition> jobFactory =
        inspectionRecognitionJobFactory,
    VisionNativeOpener? opener,
    bool firFake = false,
    bool constantFirResize = false,
    bool constantFirTemplate = false,
    bool withFirTemplate = true,
    bool withTemplate = true,
  }) : control = VisionControlBlock(),
       directory = createFakeRuntimeDirectory(),
       frames = FakeFrameRegistry.create() {
    service = VisionService<InspectionRequest, InspectionRecognition>(
      runtimeDirectory: directory.path,
      jobFactory: jobFactory,
      templates: [
        if (withTemplate) markerTemplate(),
        if (withTemplate && withFirTemplate)
          firTemplate(constant: constantFirTemplate),
      ],
      opener:
          opener ??
          (firFake
              ? firVisionOpener(control.address, script, constantFirResize)
              : holdableVisionOpener(control.address, script)),
      platformFactory: clockPlatformFactory(control.address),
      registryFactory: sharedFrameRegistryFactory(frames.address),
      qpcNow: control.clock.now,
    );
  }

  final VisionControlBlock control;
  final Directory directory;
  final FakeFrameRegistry frames;
  late final VisionService<InspectionRequest, InspectionRecognition> service;

  Future<Answer> run(
    InspectionRequest request, {
    int width = frameWidth,
    int height = frameHeight,
    VisionImage? image,
  }) => service.submit(
    image ?? frameImage(width: width, height: height),
    request,
  );

  /// The recognition of a delivered answer; fails the test otherwise.
  Future<InspectionRecognition> recognition(
    InspectionRequest request, {
    int width = frameWidth,
    int height = frameHeight,
    VisionImage? image,
  }) async {
    final answer = await run(
      request,
      width: width,
      height: height,
      image: image,
    );
    expect(answer, isA<VisionDelivered<InspectionRecognition>>());
    return (answer as VisionDelivered<InspectionRecognition>).result;
  }

  Future<void> dispose() async {
    await service.close();
    expect(frames.liveCount, 0, reason: 'live frames at teardown');
    control.free();
    directory.deleteSync(recursive: true);
  }
}

Rig newRig({
  VisionScript script = const VisionScript(),
  VisionJobFactory<InspectionRequest, InspectionRecognition> jobFactory =
      inspectionRecognitionJobFactory,
  bool firFake = false,
  bool constantFirResize = false,
  bool constantFirTemplate = false,
  bool withFirTemplate = true,
  bool withTemplate = true,
}) {
  final rig = Rig(
    script: script,
    jobFactory: jobFactory,
    withTemplate: withTemplate,
    firFake: firFake,
    constantFirResize: constantFirResize,
    constantFirTemplate: constantFirTemplate,
    withFirTemplate: withFirTemplate,
  );
  addTearDown(rig.dispose);
  return rig;
}

InspectionRecognised recognised(InspectionRecognition result) {
  expect(result, isA<InspectionRecognised>());
  return result as InspectionRecognised;
}

/// `b | g << 8 | r << 16`, how the fake logs the colour bounds.
int packed(List<int> bounds) => bounds[0] | bounds[1] << 8 | bounds[2] << 16;

// Preserve corner pixels and script NCC independently per search region.
VisionNativeOpener firVisionOpener(
  int address,
  VisionScript script,
  bool constantFirResize,
) {
  final open = holdableVisionOpener(address, script);
  return (a, b, c) => FirNative(open(a, b, c), constantFirResize);
}

final class FirNative implements VisionNative {
  FirNative(this.inner, bool constantFirResize)
    : primitives = FirPrimitives(inner.primitives, constantFirResize);
  final VisionNative inner;
  @override
  final VisionPrimitives primitives;
  @override
  int get visionAbi => inner.visionAbi;
  @override
  String get tessVersion => inner.tessVersion;
  @override
  VisionEngine? createEngine() => inner.createEngine();
  @override
  void close() => inner.close();
}

final class FirPrimitives implements VisionPrimitives {
  FirPrimitives(this.inner, this.constantFirResize);
  final VisionPrimitives inner;
  final bool constantFirResize;
  @override
  Uint8List toGray(VisionImage src, {required bool rgbOrder}) {
    inner.toGray(src, rgbOrder: rgbOrder);
    return Uint8List.fromList([
      for (var y = 0; y < src.height; y++)
        for (var x = 0; x < src.width; x++)
          src.bytes[y * src.stride + x * src.channels],
    ]);
  }

  @override
  Uint8List resize(VisionImage src, int dw, int dh, int interp) {
    final result = inner.resize(src, dw, dh, interp);
    if (src.channels == 1 &&
        result.length > 1 &&
        !(constantFirResize && src.width == 28 && dw == 21)) {
      result[0] = 1;
    }
    return result;
  }

  @override
  Uint8List thresholdBinaryInv(VisionImage src, int thresh, int maxval) =>
      inner.thresholdBinaryInv(src, thresh, maxval);
  @override
  TemplateMatch matchTemplateBest(VisionImage image, VisionImage template) {
    inner.matchTemplateBest(image, template);
    return TemplateMatch(image.bytes[0] == 7 ? 0.9 : 0.5, 1, 2);
  }

  @override
  List<TemplatePeak> matchTemplatePeaks(
    VisionImage image,
    VisionImage template,
    double threshold,
    int cap,
  ) => inner.matchTemplatePeaks(image, template, threshold, cap);
  @override
  int? findInRangeRow(
    VisionImage src,
    int row,
    int startX,
    List<int> lo,
    List<int> hi,
  ) => inner.findInRangeRow(src, row, startX, lo, hi);
}

VisionImage firFrame(
  List<(int, int, bool)> windows, {
  int width = 260,
  int height = 350,
}) {
  final image = frameImage(width: width, height: height);
  for (final (mx, my, positive) in windows) {
    void pixel(int x, int y, int b, int g, int r) {
      final i = ((my + y) * width + mx + x) * 4;
      image.bytes.setRange(i, i + 4, [b, g, r, 255]);
    }

    pixel(-8, 275, positive ? 7 : 1, 0, 0);
    for (final x in [60, 65, 70, 75]) {
      for (final y in [323, 324, 325]) {
        pixel(x, y, 26, 26, 26);
      }
    }
  }
  return image;
}

VisionImage scaledFirFrame(double scale) {
  const mx = 20;
  const my = 10;
  final width = mx + (80 * scale).floor() + 1;
  final height = my + (330 * scale).floor() + 1;
  final image = frameImage(width: width, height: height);
  void pixel(int x, int y, int value) {
    final i =
        ((my + (y * scale).floor()) * width + mx + (x * scale).floor()) * 4;
    image.bytes.setRange(i, i + 4, [value, value, value, 255]);
  }

  pixel(-8, 275, 7);
  for (final x in [60, 65, 70, 75]) {
    for (final y in [323, 324, 325]) {
      pixel(x, y, 26);
    }
  }
  return image;
}

void main() {
  test('opposite-state windows keep independent FIR evidence', () async {
    final rig = newRig(
      firFake: true,
      script: const VisionScript(
        peaks: [TemplatePeak(20, 10, 0.95), TemplatePeak(150, 10, 0.9)],
      ),
    );
    final answer = await rig.run(
      targeted,
      image: firFrame([(20, 10, true), (150, 10, false)]),
    );
    final evidence = recognised(
      (answer as VisionDelivered<InspectionRecognition>).result,
    ).evidence;
    expect(evidence.map((e) => e.fir.value), [FirState.yes, FirState.no]);
    expect(evidence.map((e) => e.fir.reason), [
      InspectionFirReason.iconFound,
      InspectionFirReason.iconAbsent,
    ]);
    expect(evidence.map((e) => e.fir.searchedRegion), [
      const TitleRegion(x: 12, y: 285, width: 88, height: 55),
      const TitleRegion(x: 142, y: 285, width: 88, height: 55),
    ]);
    expect(rig.control.callsOf(VisionOp.matchBest), hasLength(2));
  });

  test(
    'complete bottom-edge corner with nonzero x remains searchable',
    () async {
      final rig = newRig(
        firFake: true,
        script: const VisionScript(peaks: [TemplatePeak(20, 10, 0.9)]),
      );
      final answer = await rig.run(
        targeted,
        image: firFrame([(20, 10, true)], height: 340),
      );
      final fir = recognised(
        (answer as VisionDelivered<InspectionRecognition>).result,
      ).evidence.single.fir;
      expect(fir.value, FirState.yes);
      expect(
        fir.searchedRegion,
        const TitleRegion(x: 12, y: 285, width: 88, height: 55),
      );
      expect(rig.control.callsOf(VisionOp.matchBest).single.args.take(4), [
        88,
        55,
        21,
        21,
      ]);
    },
  );

  test('FIR cache is separate, bounded and uses existing resize modes', () async {
    final rig = newRig(
      firFake: true,
      script: const VisionScript(
        peaks: [TemplatePeak(20, 10, 0.9)],
        // Keep the title empty: this test exercises template caching, not OCR,
        // and eight full title pipelines overflow the fake's 64-entry call log.
        findRowResults: [0],
      ),
    );
    Future<void> scan(double scale) async {
      final answer = await rig.run(
        InspectionRequest(
          kind: InspectionFrameKind.targeted,
          clientWidth: (1920 * scale).round(),
          clientHeight: (1080 * scale).round(),
        ),
        image: scaledFirFrame(scale),
      );
      final failure = switch (answer) {
        VisionFailureAnswer<InspectionRecognition>(:final failure) =>
          failure.message,
        VisionJobFailed<InspectionRecognition>(:final description) =>
          description,
        VisionUnavailableAnswer<InspectionRecognition>(:final reason) => reason,
        _ => '${answer.runtimeType}',
      };
      expect(
        answer,
        isA<VisionDelivered<InspectionRecognition>>(),
        reason: 'scale $scale: $failure',
      );
      final result = recognised(
        (answer as VisionDelivered<InspectionRecognition>).result,
      );
      expect(result.evidence.single.fir.value, FirState.yes, reason: '$scale');
    }

    int resizesTo(int side) => rig.control
        .callsOf(VisionOp.resize)
        .where(
          (c) =>
              c.args[0] == 28 &&
              c.args[1] == 28 &&
              c.args[2] == side &&
              c.args[3] == side,
        )
        .length;

    for (final scale in [1.0, 0.5, 0.75, 1.25, 1.5]) {
      await scan(scale);
    }
    expect([10, 15, 21, 26, 31].map(resizesTo), [1, 1, 1, 1, 1]);
    await scan(1.5);
    expect(resizesTo(31), 1);
    await scan(1.0);
    expect(resizesTo(21), 2, reason: 'oldest FIR size was evicted');
    // Marker size 21 must not reuse the check image of the same size.
    await scan(1.3125);
    expect(resizesTo(21), 3);
    final firResizes = rig.control
        .callsOf(VisionOp.resize)
        .where((c) => c.args[0] == 28 && [10, 15, 26, 31].contains(c.args[2]));
    expect(firResizes.map((c) => c.args[4]), [
      visionInterArea,
      visionInterArea,
      visionInterArea,
      visionInterCubic,
    ]);
  });

  test(
    'intact corner is invariant to frame kind and captured origin',
    () async {
      for (final request in [targeted, fullClient]) {
        for (final origin in [(0, 0), (-80, -40)]) {
          final rig = newRig(
            firFake: true,
            script: const VisionScript(peaks: [TemplatePeak(20, 10, 0.9)]),
          );
          final id = rig.frames.createFrame(260, 350, zeros: true);
          final frame = CaptureFrame(
            id,
            frameMetadata(
              width: 260,
              height: 350,
              originX: origin.$1,
              originY: origin.$2,
              clipped: origin.$1 != 0,
            ),
            rig.frames,
          );
          frame.withPixels(
            (bytes) => bytes.setAll(0, firFrame([(20, 10, true)]).bytes),
          );
          final answer = await rig.service.submitFrame(frame, request);
          expect(frame.isReleased, isTrue);
          expect(rig.frames.liveCount, 0);
          final fir = recognised(
            (answer as VisionDelivered<InspectionRecognition>).result,
          ).evidence.single.fir;
          expect(fir.value, FirState.yes, reason: '${request.kind} $origin');
          expect(
            fir.searchedRegion,
            const TitleRegion(x: 12, y: 285, width: 88, height: 55),
          );
        }
      }
    },
  );

  test('FIR reading and title survive release and isolate transfer', () async {
    final rig = newRig(
      firFake: true,
      script: const VisionScript(
        peaks: [TemplatePeak(20, 10, 0.9)],
        ocrTexts: ['TITLE'],
      ),
    );
    final id = rig.frames.createFrame(260, 350, zeros: true);
    final frame = CaptureFrame(
      id,
      frameMetadata(width: 260, height: 350),
      rig.frames,
    );
    frame.withPixels(
      (bytes) => bytes.setAll(0, firFrame([(20, 10, true)]).bytes),
    );
    final answer = await rig.service.submitFrame(frame, targeted);
    expect(frame.isReleased, isTrue);
    expect(rig.frames.liveCount, 0);
    final e = recognised(
      (answer as VisionDelivered<InspectionRecognition>).result,
    ).evidence.single;
    expect(e.text, 'TITLE');
    expect(e.crop, isNotEmpty);
    expect(e.fir.value, FirState.yes);
    expect(e.fir.reason, InspectionFirReason.iconFound);
    expect(
      e.fir.searchedRegion,
      const TitleRegion(x: 12, y: 285, width: 88, height: 55),
    );
    expect(e.fir.score, 0.9);
  });

  test('native FIR failure propagates and releases frame', () async {
    final rig = newRig(
      firFake: true,
      script: const VisionScript(
        peaks: [TemplatePeak(20, 10, 0.9)],
        failures: [(op: VisionOp.matchBest, call: 0, status: -4)],
      ),
    );
    final id = rig.frames.createFrame(260, 350, zeros: true);
    final frame = CaptureFrame(
      id,
      frameMetadata(width: 260, height: 350),
      rig.frames,
    );
    frame.withPixels(
      (bytes) => bytes.setAll(0, firFrame([(20, 10, true)]).bytes),
    );
    final answer = await rig.service.submitFrame(frame, targeted);
    expect(
      answer,
      isA<VisionFailureAnswer<InspectionRecognition>>().having(
        (a) => a.failure,
        'failure',
        isA<VisionNativeFailure>().having((f) => f.status, 'status', -4),
      ),
    );
    expect(frame.isReleased, isTrue);
    expect(rig.frames.liveCount, 0);
  });

  test('native FIR template resize failure propagates', () async {
    final rig = newRig(
      firFake: true,
      script: const VisionScript(
        peaks: [TemplatePeak(20, 10, 0.9)],
        failures: [(op: VisionOp.resize, call: 1, status: -3)],
      ),
    );
    final answer = await rig.run(targeted, image: firFrame([(20, 10, true)]));
    expect(
      answer,
      isA<VisionFailureAnswer<InspectionRecognition>>().having(
        (a) => a.failure,
        'failure',
        isA<VisionNativeFailure>().having((f) => f.status, 'status', -3),
      ),
    );
    expect(rig.control.callsOf(VisionOp.matchBest), isEmpty);
  });

  test('constant resized check is unreadable and never reaches NCC', () async {
    final rig = newRig(
      firFake: true,
      constantFirResize: true,
      script: const VisionScript(peaks: [TemplatePeak(20, 10, 0.9)]),
    );
    final answer = await rig.run(targeted, image: firFrame([(20, 10, true)]));
    final fir = recognised(
      (answer as VisionDelivered<InspectionRecognition>).result,
    ).evidence.single.fir;
    expect(fir.reason, InspectionFirReason.cornerUnreadable);
    expect(fir.value, FirState.unknown);
    expect(rig.control.callsOf(VisionOp.matchBest), isEmpty);
  });

  test('missing FIR template fails rather than producing No', () async {
    final rig = newRig(withFirTemplate: false);
    final answer = await rig.run(targeted);
    expect(
      answer,
      isA<VisionJobFailed<InspectionRecognition>>().having(
        (a) => a.description,
        'description',
        contains(firTemplateName),
      ),
    );
    expect(rig.control.operationCount, 0);
  });

  test('constant source check template fails worker startup', () async {
    final rig = newRig(constantFirTemplate: true);
    final answer = await rig.run(targeted);
    expect(
      answer,
      isA<VisionUnavailableAnswer<InspectionRecognition>>()
          .having((a) => a.reason, 'reason', contains(firTemplateName))
          .having((a) => a.reason, 'reason', contains('zero variance')),
    );
    expect(
      rig.service.unavailableReason,
      isA<VisionInvalidTemplateStart>()
          .having((failure) => failure.name, 'name', firTemplateName)
          .having(
            (failure) => failure.detail,
            'detail',
            contains('zero variance'),
          ),
    );
    expect(rig.control.operationCount, 0);
  });

  test('template under 2px or larger than frame rejects scaleOutOfRange '
      'without matching', () async {
    // A 192x108 client scales the 28 px template to 1 px; a 7680x4320 client
    // scales it to 64 px, taller than the 40 px frame.
    for (final (width, height) in [(192, 108), (7680, 4320)]) {
      for (final kind in InspectionFrameKind.values) {
        final rig = newRig();
        final request = InspectionRequest(
          kind: kind,
          clientWidth: width,
          clientHeight: height,
        );

        final result = await rig.recognition(request);

        expect(
          result,
          isA<InspectionRejected>()
              .having(
                (r) => r.reason,
                'reason',
                InspectionRejection.scaleOutOfRange,
              )
              .having((r) => r.kind, 'kind', kind)
              .having((r) => r.scale, 'scale', processingScale(width, height))
              .having((r) => r.bestMarkerScore, 'bestMarkerScore', isNull),
          reason: '$kind ${width}x$height',
        );
        expect(rig.control.operationCount, 0, reason: 'no native call at all');
      }
    }
  });

  test('best score 0.8199 yields no evidence and no OCR call', () async {
    final rig = newRig(
      script: const VisionScript(peaks: [], bestScore: 0.8199),
    );

    final result = recognised(await rig.recognition(targeted));

    expect(result.kind, InspectionFrameKind.targeted);
    expect(result.bestMarkerScore, 0.8199);
    expect(result.evidence, isEmpty);
    // No peak at the gate: the best score comes from the one no-peak query.
    expect(rig.control.callsOf(VisionOp.peaks), hasLength(1));
    expect(rig.control.callsOf(VisionOp.matchBest), hasLength(1));
    expect(rig.control.callsOf(VisionOp.recognise), isEmpty);
    expect(rig.control.callsOf(VisionOp.findRow), isEmpty);
  });

  test('best score exactly 0.82 runs title extraction', () async {
    // The single-precision gate value is the real boundary; the decimal 0.82
    // is just above it.
    for (final score in [gate, 0.82]) {
      final rig = newRig(
        script: VisionScript(
          peaks: [TemplatePeak(40, 12, score)],
          ocrTexts: const ['  SALEWA FIRST AID KIT \n'],
        ),
      );

      final result = recognised(await rig.recognition(targeted));

      expect(result.bestMarkerScore, score);
      expect(result.evidence, hasLength(1), reason: '$score');
      final evidence = result.evidence.single;
      expect(evidence.markerScore, score);
      expect(evidence.markerX, 40);
      expect(evidence.markerY, 12);
      expect(evidence.titleStatus, InspectionTitleStatus.read);
      expect(evidence.text, 'SALEWA FIRST AID KIT');
      expect(rig.control.callsOf(VisionOp.recognise), hasLength(1));
      expect(rig.control.callsOf(VisionOp.matchBest), isEmpty);
    }
  });

  test('targeted extraction runs the specified stages with the specified '
      'arguments', () async {
    final rig = newRig(
      script: const VisionScript(
        peaks: [TemplatePeak(40, 12, 0.9)],
        findRowResults: [130],
      ),
    );

    final result = recognised(await rig.recognition(targeted));

    // Marker 16 px at (40, 12): title x 59, probe row 12 + 8, close button at
    // x 130 ends the title 64 px before it: width 130 - 64 - 59 = 7.
    final evidence = result.evidence.single;
    expect(
      evidence.titleRect,
      const TitleRegion(x: 59, y: 12, width: 7, height: 17),
    );
    expect(result.scale, 1.0);

    final calls = rig.control.calls;
    expect(calls.map((c) => c.op), [
      VisionOp.toGray,
      VisionOp.resize,
      VisionOp.peaks,
      VisionOp.findRow,
      VisionOp.resize,
      VisionOp.toGray,
      VisionOp.threshold,
      VisionOp.recognise,
    ]);
    // The BGRX frame is converted with BGR weights.
    expect(calls[0].args.take(4), [frameWidth, frameHeight, 4, 0]);
    // 28 -> 16: area. The peak scan runs on the 16 px gray template with the
    // native cap and the gate.
    expect(calls[1].args.take(6), [28, 28, 16, 16, visionInterArea, 1]);
    expect(calls[2].args.take(5), [frameWidth, frameHeight, 16, 16, 4096]);
    expect(calls[2].doubleAt(5), gate);
    // The probe runs on the colour frame with the three BGR bounds.
    expect(calls[3].args.take(7), [
      frameWidth,
      frameHeight,
      20,
      59,
      packed(closeButtonBgrLo),
      packed(closeButtonBgrHi),
      4,
    ]);
    // 7x17 crop, x2 enlarged with cubic interpolation, then gray, then
    // inverted threshold at 120.
    expect(calls[4].args.take(6), [7, 17, 14, 34, visionInterCubic, 4]);
    expect(calls[5].args.take(3), [14, 34, 4]);
    expect(calls[6].args.take(4), [14, 34, 120, 255]);
    expect(calls[7].args.take(3), [14, 34, 1]);
    expect(evidence.cropWidth, 14);
    expect(evidence.cropHeight, 34);
  });

  test('targeted frame with two separated peaks gives two entries in score '
      'order', () async {
    final rig = newRig(
      script: const VisionScript(
        // Raster order: the lower score comes first.
        peaks: [TemplatePeak(20, 10, 0.9), TemplatePeak(100, 10, 0.95)],
        ocrTexts: ['HIGH', 'LOW'],
      ),
    );

    final result = recognised(await rig.recognition(targeted));

    expect(result.kind, InspectionFrameKind.targeted);
    expect(result.bestMarkerScore, 0.95);
    expect(result.evidence.map((e) => (e.markerX, e.markerY, e.markerScore)), [
      (100, 10, 0.95),
      (20, 10, 0.9),
    ]);
    // Each entry has its own title read, in score order.
    expect(result.evidence.map((e) => e.text), ['HIGH', 'LOW']);
    expect(rig.control.callsOf(VisionOp.peaks), hasLength(1));
    expect(rig.control.callsOf(VisionOp.matchBest), isEmpty);
  });

  test('targeted peak overflow rejects markerPeaksOverflow', () async {
    final rig = newRig(
      script: const VisionScript(
        failures: [(op: VisionOp.peaks, call: 0, status: -6)],
      ),
    );

    expect(
      await rig.recognition(targeted),
      isA<InspectionRejected>()
          .having(
            (r) => r.reason,
            'reason',
            InspectionRejection.markerPeaksOverflow,
          )
          .having((r) => r.kind, 'kind', InspectionFrameKind.targeted)
          .having((r) => r.scale, 'scale', 1.0)
          .having((r) => r.bestMarkerScore, 'bestMarkerScore', isNull),
    );
    expect(rig.control.callsOf(VisionOp.recognise), isEmpty);
  });

  test(
    'two separated peaks give two evidence entries in score order',
    () async {
      final rig = newRig(
        script: const VisionScript(
          // Raster order: the lower score comes first.
          peaks: [TemplatePeak(20, 10, 0.9), TemplatePeak(100, 10, 0.95)],
          ocrTexts: ['HIGH', 'LOW'],
        ),
      );

      final result = recognised(await rig.recognition(fullClient));

      expect(result.kind, InspectionFrameKind.fullClient);
      expect(result.bestMarkerScore, 0.95);
      expect(
        result.evidence.map((e) => (e.markerX, e.markerY, e.markerScore)),
        [(100, 10, 0.95), (20, 10, 0.9)],
      );
      // Each entry has its own title read, in score order.
      expect(result.evidence.map((e) => e.text), ['HIGH', 'LOW']);
      final peaks = rig.control.callsOf(VisionOp.peaks).single;
      expect(peaks.args.take(5), [frameWidth, frameHeight, 16, 16, 4096]);
      expect(peaks.doubleAt(5), gate);
      expect(
        rig.control.callsOf(VisionOp.matchBest),
        isEmpty,
        reason: 'peaks already give the best score',
      );
    },
  );

  test('overlapping peaks are suppressed and at most 8 inspections are read', () async {
    final rig = newRig(
      script: VisionScript(
        // Ten markers 17 px apart do not suppress each other; a lower peak one
        // pixel from the first does.
        peaks: [
          for (var i = 0; i < 10; i++)
            TemplatePeak(i * 17, 10, 0.99 - i * 0.01),
          const TemplatePeak(1, 10, 0.83),
        ],
      ),
    );

    final result = recognised(await rig.recognition(fullClient));

    expect(result.evidence, hasLength(8));
    expect(result.evidence.map((e) => e.markerX), [
      for (var i = 0; i < 8; i++) i * 17,
    ]);
    expect(rig.control.callsOf(VisionOp.recognise), hasLength(8));
  });

  test('no peak at .82 gives empty evidence with best score', () async {
    final rig = newRig(script: const VisionScript(peaks: [], bestScore: 0.6));

    final result = recognised(await rig.recognition(fullClient));

    expect(result.evidence, isEmpty);
    // With no peak the best match is asked once, for the score observed.
    expect(result.bestMarkerScore, 0.6);
    expect(rig.control.callsOf(VisionOp.peaks), hasLength(1));
    expect(rig.control.callsOf(VisionOp.matchBest), hasLength(1));
    expect(rig.control.callsOf(VisionOp.recognise), isEmpty);
  });

  test(
    'peak overflow is a typed rejection, any other native failure aborts',
    () async {
      final overflow = newRig(
        script: const VisionScript(
          failures: [(op: VisionOp.peaks, call: 0, status: -6)],
        ),
      );
      expect(
        await overflow.recognition(fullClient),
        isA<InspectionRejected>()
            .having(
              (r) => r.reason,
              'reason',
              InspectionRejection.markerPeaksOverflow,
            )
            .having((r) => r.kind, 'kind', InspectionFrameKind.fullClient)
            .having((r) => r.scale, 'scale', 1.0)
            .having((r) => r.bestMarkerScore, 'bestMarkerScore', isNull),
      );

      for (final (request, op) in [
        (fullClient, VisionOp.peaks),
        (targeted, VisionOp.peaks),
      ]) {
        final rig = newRig(
          script: VisionScript(failures: [(op: op, call: 0, status: -4)]),
        );
        final answer = await rig.run(request);
        expect(
          answer,
          isA<VisionFailureAnswer<InspectionRecognition>>().having(
            (a) => a.failure,
            'failure',
            isA<VisionNativeFailure>().having((f) => f.status, 'status', -4),
          ),
          reason: 'op $op',
        );
      }
    },
  );

  test('empty or off-frame title region is emptyTitleRegion with no probe or '
      'OCR', () async {
    // Marker at x 190: the title would start at 190 + 19 = 209, past the
    // 200 px frame edge.
    final offFrame = newRig(
      script: const VisionScript(peaks: [TemplatePeak(190, 12, 0.9)]),
    );
    final off = recognised(await offFrame.recognition(targeted))
        .evidence
        .single;
    expect(off.titleStatus, InspectionTitleStatus.emptyTitleRegion);
    expect(off.text, isEmpty);
    expect(off.crop, isEmpty);
    expect(off.markerX, 190);
    expect(offFrame.control.callsOf(VisionOp.findRow), isEmpty);
    expect(offFrame.control.callsOf(VisionOp.recognise), isEmpty);

    // A close button left of the title start narrows it to nothing: the probe
    // runs, OCR does not, and the request still succeeds.
    final narrowed = newRig(
      script: const VisionScript(
        peaks: [TemplatePeak(40, 12, 0.9)],
        findRowResults: [100],
      ),
    );
    final empty = recognised(await narrowed.recognition(targeted))
        .evidence
        .single;
    expect(empty.titleStatus, InspectionTitleStatus.emptyTitleRegion);
    expect(empty.text, isEmpty);
    expect(narrowed.control.callsOf(VisionOp.findRow), hasLength(1));
    expect(narrowed.control.callsOf(VisionOp.recognise), isEmpty);

    // Next to a readable entry in the same request: it is still read.
    final mixed = newRig(
      script: const VisionScript(
        peaks: [TemplatePeak(190, 10, 0.99), TemplatePeak(20, 10, 0.9)],
        ocrTexts: ['READ'],
      ),
    );
    final result = recognised(await mixed.recognition(fullClient));
    expect(result.evidence.map((e) => e.titleStatus), [
      InspectionTitleStatus.emptyTitleRegion,
      InspectionTitleStatus.read,
    ]);
    expect(result.evidence.map((e) => e.text), ['', 'READ']);
  });

  test('native OCR failure aborts with the typed failure', () async {
    final rig = newRig(
      script: const VisionScript(
        peaks: [TemplatePeak(40, 12, 0.9)],
        failures: [(op: VisionOp.recognise, call: 0, status: -3)],
      ),
    );

    final answer = await rig.run(targeted);

    expect(
      answer,
      isA<VisionFailureAnswer<InspectionRecognition>>().having(
        (a) => a.failure,
        'failure',
        isA<VisionNativeFailure>().having((f) => f.status, 'status', -3),
      ),
    );

    // A failure on the second of two titles discards the whole request.
    final partial = newRig(
      script: const VisionScript(
        peaks: [TemplatePeak(20, 10, 0.9), TemplatePeak(100, 10, 0.95)],
        failures: [(op: VisionOp.recognise, call: 1, status: -3)],
      ),
    );
    expect(
      await partial.run(fullClient),
      isA<VisionFailureAnswer<InspectionRecognition>>(),
    );
    expect(partial.control.callsOf(VisionOp.recognise), hasLength(2));
  });

  test('a missing marker template is a job failure, not a result', () async {
    final rig = newRig(withTemplate: false);

    final answer = await rig.run(targeted);

    expect(
      answer,
      isA<VisionJobFailed<InspectionRecognition>>().having(
        (a) => a.description,
        'description',
        contains(markerTemplateName),
      ),
    );
    expect(rig.control.operationCount, 0);
  });

  test(
    'evidence crop and text survive frame release and isolate transfer',
    () async {
      final rig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(40, 12, 0.9)],
          ocrTexts: ['SALEWA FIRST AID KIT'],
          patternedThreshold: true,
        ),
      );
      final frame = CaptureFrame(
        rig.frames.createFrame(frameWidth, frameHeight),
        frameMetadata(),
        rig.frames,
      );

      final answer = await rig.service.submitFrame(frame, targeted);

      // The worker released the frame before it answered.
      expect(frame.isReleased, isTrue);
      expect(rig.frames.liveCount, 0);
      final result = recognised(
        (answer as VisionDelivered<InspectionRecognition>).result,
      );
      final evidence = result.evidence.single;
      expect(evidence.text, 'SALEWA FIRST AID KIT');
      expect(evidence.cropWidth * evidence.cropHeight, evidence.crop.length);
      expect(evidence.crop, isNotEmpty);
      // The crop holds the leftmost columns of each patterned threshold row.
      final [sourceWidth, ...] = rig.control
          .callsOf(VisionOp.threshold)
          .single
          .args;
      expect(evidence.crop, [
        for (var y = 0; y < evidence.cropHeight; y++)
          for (var x = 0; x < evidence.cropWidth; x++)
            patternByte(y * sourceWidth + x),
      ]);
      // Plain owned bytes, not a window onto a larger or foreign buffer.
      expect(evidence.crop.buffer.lengthInBytes, evidence.crop.length);
      expect(evidence.cropDownscaled, isFalse);
    },
  );

  test('crop above 256 KiB is downscaled and flagged while OCR used full '
      'size', () async {
    expect(inspectionCropByteLimit, 256 * 1024);
    const script = VisionScript(
      peaks: [TemplatePeak(40, 12, 0.9)],
      patternedThreshold: true,
    );

    // The 141x17 title crop is enlarged to 282x34. The pattern's rightmost
    // black pixel is in column 269, so OCR reads 278x34 = 9452 bytes. Under
    // the production cap that is kept whole.
    final whole = newRig(script: script);
    final kept = recognised(await whole.recognition(targeted)).evidence.single;
    expect(kept.cropDownscaled, isFalse);
    expect((kept.cropWidth, kept.cropHeight), (278, 34));

    // Under a 256 byte cap it is over the limit.
    final capped = newRig(script: script, jobFactory: smallCropJob);
    final evidence = recognised(await capped.recognition(targeted))
        .evidence
        .single;

    expect(evidence.cropDownscaled, isTrue);
    expect(evidence.cropWidth * evidence.cropHeight, lessThanOrEqualTo(256));
    expect(evidence.crop.length, evidence.cropWidth * evidence.cropHeight);
    // OCR read the full-size crop, and the preview was an area shrink of it.
    expect(capped.control.callsOf(VisionOp.recognise).single.args.take(3), [
      278,
      34,
      1,
    ]);
    final shrink = capped.control.callsOf(VisionOp.resize).last;
    expect(shrink.args.take(6), [
      278,
      34,
      evidence.cropWidth,
      evidence.cropHeight,
      visionInterArea,
      1,
    ]);
  });

  test('stage timestamps are non-decreasing', () async {
    final rig = newRig(
      script: const VisionScript(
        peaks: [TemplatePeak(190, 10, 0.99), TemplatePeak(20, 10, 0.9)],
      ),
    );

    final answer =
        await rig.run(fullClient) as VisionDelivered<InspectionRecognition>;

    final result = recognised(answer.result);
    expect(result.evidence, hasLength(2));
    // The marker search is shared by every entry; each entry then runs its
    // own title stages, one after the other.
    var previous = answer.startedQpc;
    for (final e in result.evidence) {
      expect(e.qpcMarker, greaterThanOrEqualTo(answer.startedQpc));
      var stage = e.qpcMarker;
      for (final stamp in [e.qpcTitle, e.qpcPreprocess, e.qpcOcr]) {
        expect(stamp, greaterThanOrEqualTo(stage));
        stage = stamp;
      }
      expect(e.qpcTitle, greaterThanOrEqualTo(previous));
      previous = e.qpcOcr;
    }
    expect(previous, lessThanOrEqualTo(answer.finishedQpc));
  });

  group('title margin', () {
    /// The title the fake thresholded for [threshold], bounded to [width]
    /// columns as tightly packed bytes.
    Uint8List expectedTitle(VisionCall threshold, int? ink, int width) {
      final [sourceWidth, height, ...] = threshold.args;
      final source = titleInkImage(sourceWidth, height, ink);
      return Uint8List.fromList([
        for (var y = 0; y < height; y++)
          ...source.sublist(y * sourceWidth, y * sourceWidth + width),
      ]);
    }

    /// Checks the single OCR call read exactly [expected], [width] wide.
    void expectOcrRead(VisionCall ocr, Uint8List expected, int width) {
      final height = expected.length ~/ width;
      expect(ocr.args.take(5), [
        width,
        height,
        1,
        width,
        pixelChecksum(expected, width, height, width),
      ]);
    }

    test('OCR receives the bounded title image', () async {
      for (final request in [targeted, fullClient]) {
        final rig = newRig(
          script: const VisionScript(
            peaks: [TemplatePeak(40, 12, 0.9)],
            titleInk: [100],
          ),
        );

        final evidence = recognised(await rig.recognition(request))
            .evidence
            .single;

        final threshold = rig.control.callsOf(VisionOp.threshold).single;
        // The 141x17 title enlarges to 282x34; ink ends at x 100, so OCR
        // reads columns 0 through 108.
        expect(threshold.args.take(2), [282, 34], reason: '${request.kind}');
        final expected = expectedTitle(threshold, 100, 109);
        expectOcrRead(
          rig.control.callsOf(VisionOp.recognise).single,
          expected,
          109,
        );
        expect((evidence.cropWidth, evidence.cropHeight), (109, 34));
        expect(evidence.crop, expected);
      }
    });

    test('OCR receives a boundary title unchanged', () async {
      // Ink in the last column, and ink closer to it than the margin.
      for (final ink in [281, 276]) {
        final rig = newRig(
          script: VisionScript(
            peaks: [TemplatePeak(40, 12, 0.9)],
            titleInk: [ink],
          ),
        );

        final evidence = recognised(await rig.recognition(targeted))
            .evidence
            .single;

        final threshold = rig.control.callsOf(VisionOp.threshold).single;
        final expected = expectedTitle(threshold, ink, 282);
        expectOcrRead(
          rig.control.callsOf(VisionOp.recognise).single,
          expected,
          282,
        );
        expect((evidence.cropWidth, evidence.cropHeight), (282, 34));
        expect(evidence.crop, expected, reason: 'ink $ink');
      }
    });

    test('blank title skips OCR and retains white preview', () async {
      final rig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(40, 12, 0.9)],
          titleInk: [null],
          ocrTexts: ['INVENTED'],
        ),
      );

      final answer =
          await rig.run(targeted) as VisionDelivered<InspectionRecognition>;

      final evidence = recognised(answer.result).evidence.single;
      expect(evidence.titleStatus, InspectionTitleStatus.read);
      expect(evidence.text, isEmpty);
      expect(rig.control.callsOf(VisionOp.recognise), isEmpty);
      expect((evidence.cropWidth, evidence.cropHeight), (282, 34));
      expect(evidence.crop, everyElement(255));
      expect(evidence.crop, hasLength(282 * 34));
      expect(evidence.cropDownscaled, isFalse);
      var stage = answer.startedQpc;
      for (final stamp in [
        evidence.qpcMarker,
        evidence.qpcTitle,
        evidence.qpcPreprocess,
        evidence.qpcOcr,
        answer.finishedQpc,
      ]) {
        expect(stamp, greaterThanOrEqualTo(stage));
        stage = stamp;
      }
    });

    test('blank title is followed by a readable second peak', () async {
      final rig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 10, 0.95), TemplatePeak(100, 10, 0.9)],
          titleInk: [null, 10],
          ocrTexts: ['SECOND'],
        ),
      );

      final result = recognised(await rig.recognition(fullClient));

      expect(result.evidence.map((e) => e.titleStatus), [
        InspectionTitleStatus.read,
        InspectionTitleStatus.read,
      ]);
      expect(result.evidence.map((e) => e.text), ['', 'SECOND']);
      final thresholds = rig.control.callsOf(VisionOp.threshold);
      expect(thresholds, hasLength(2));
      // Each peak is bounded on its own: the second is not widened or
      // narrowed by the first.
      final expected = expectedTitle(thresholds[1], 10, 19);
      expectOcrRead(
        rig.control.callsOf(VisionOp.recognise).single,
        expected,
        19,
      );
      expect(result.evidence[1].crop, expected);
      expect(result.evidence[0].crop, everyElement(255));
    });

    test(
      'preview equals bounded OCR input and titleRect retains source geometry',
      () async {
        final rig = newRig(
          script: const VisionScript(
            peaks: [TemplatePeak(40, 12, 0.9)],
            titleInk: [50],
            ocrTexts: ['SHORT'],
          ),
        );
        final frame = CaptureFrame(
          rig.frames.createFrame(frameWidth, frameHeight),
          frameMetadata(),
          rig.frames,
        );

        final answer = await rig.service.submitFrame(frame, targeted);

        expect(frame.isReleased, isTrue);
        expect(rig.frames.liveCount, 0);
        final evidence = recognised(
          (answer as VisionDelivered<InspectionRecognition>).result,
        ).evidence.single;
        expect(
          evidence.titleRect,
          const TitleRegion(x: 59, y: 12, width: 141, height: 17),
        );
        final threshold = rig.control.callsOf(VisionOp.threshold).single;
        final expected = expectedTitle(threshold, 50, 59);
        expectOcrRead(
          rig.control.callsOf(VisionOp.recognise).single,
          expected,
          59,
        );
        expect(evidence.text, 'SHORT');
        expect((evidence.cropWidth, evidence.cropHeight), (59, 34));
        expect(evidence.cropDownscaled, isFalse);
        expect(evidence.crop, expected);
        // Plain owned bytes, not a window onto the wider threshold output.
        expect(evidence.crop.buffer.lengthInBytes, evidence.crop.length);
      },
    );
  });

  test('scaled template is cached for four sizes, oldest evicted', () async {
    // Scales 1, 1.5, 2, 2.5, 3 give 16, 24, 32, 40 and 48 px templates. The
    // scan finds no peak, so only template resizes happen.
    final rig = newRig(script: const VisionScript(peaks: []));
    InspectionRequest at(double scale) => InspectionRequest(
      kind: InspectionFrameKind.targeted,
      clientWidth: (1920 * scale).round(),
      clientHeight: (1080 * scale).round(),
    );
    int templateResizes() => rig.control
        .callsOf(VisionOp.resize)
        .where((c) => c.args[0] == 28 && c.args[1] == 28)
        .length;

    for (final scale in [1.0, 1.5, 2.0, 2.5, 3.0]) {
      await rig.recognition(at(scale), height: 60);
    }
    expect(templateResizes(), 5);
    final resizes = rig.control.callsOf(VisionOp.resize);
    expect(resizes.map((c) => c.args[2]), [16, 24, 32, 40, 48]);
    // Shrinking (below 28 px) uses area interpolation, enlarging cubic.
    expect(resizes.map((c) => c.args[4]), [
      visionInterArea,
      visionInterArea,
      visionInterCubic,
      visionInterCubic,
      visionInterCubic,
    ]);

    await rig.recognition(at(3.0), height: 60);
    expect(templateResizes(), 5, reason: 'newest size is cached');

    await rig.recognition(at(1.0), height: 60);
    expect(templateResizes(), 6, reason: 'oldest size was evicted');
  });

  test(
    'a template already at the scaled size is used without a resize',
    () async {
      expect(scaledTemplateSize(1.75), 28);
      final rig = newRig(script: const VisionScript(peaks: []));

      await rig.recognition(
        const InspectionRequest(
          kind: InspectionFrameKind.targeted,
          clientWidth: 3360,
          clientHeight: 1890,
        ),
      );

      expect(rig.control.callsOf(VisionOp.resize), isEmpty);
      expect(rig.control.callsOf(VisionOp.matchBest).single.args.take(4), [
        frameWidth,
        frameHeight,
        28,
        28,
      ]);
    },
  );

  test('job runs through VisionService over a fake native without loading a '
      'library', () async {
    final rig = newRig(
      script: const VisionScript(peaks: [TemplatePeak(40, 12, 0.9)]),
    );

    final answer = await rig.run(targeted);

    expect(answer, isA<VisionDelivered<InspectionRecognition>>());
    expect(
      (answer as VisionDelivered<InspectionRecognition>).result,
      isA<InspectionRecognised>(),
    );
    // The fake opener ran once, in the worker; no real library was opened.
    expect(rig.control.openCount, 1);
    expect(rig.service.state, VisionServiceState.ready);
    expect(Isolate.current.debugName, isNot('bgv_worker'));
    expect(rig.control.operationCount, greaterThan(0));
  });

  group('screenshot policy', () {
    void fillRect(
      VisionImage img,
      int x0,
      int y0,
      int w,
      int h,
      int b,
      int g,
      int r,
    ) {
      final xStart = x0 < 0 ? 0 : x0;
      final yStart = y0 < 0 ? 0 : y0;
      final xEnd = x0 + w > img.width ? img.width : x0 + w;
      final yEnd = y0 + h > img.height ? img.height : y0 + h;
      for (var y = yStart; y < yEnd; y++) {
        final row = y * img.stride;
        for (var x = xStart; x < xEnd; x++) {
          final off = row + x * 4;
          img.bytes[off] = b;
          img.bytes[off + 1] = g;
          img.bytes[off + 2] = r;
          img.bytes[off + 3] = 255;
        }
      }
    }

    /// Paints a synthetic inspect header matching the measured Tarkov anatomy
    /// at ([mx], [my]) scaled by [scale].
    void paintInspectHeader(
      VisionImage img,
      int mx,
      int my,
      double scale, {
      int unscaledWidth = 220,
      bool closeButton = true,
      bool breakStrip = false,
      bool clipGlyph = false,
      bool drawTitleGlyphs = false,
    }) {
      int s(num v) => (v * scale).round();
      final totalW = s(unscaledWidth);
      // Title bar background (dy = 0..20s): uniform dark slate BGR(27,27,25).
      fillRect(img, mx, my, totalW, s(21), 27, 27, 25);
      // Dark gap below title bar (dy = 21..27s): pure black.
      fillRect(img, mx, my + s(21), totalW, s(7), 0, 0, 0);
      // Secondary category/weight row (dy = 28..37s).
      fillRect(img, mx, my + s(28), totalW, s(10), 42, 41, 39);
      // Dark 3D preview area (dy = 38..74s): pure black.
      fillRect(img, mx, my + s(38), totalW, s(37), 0, 0, 0);

      if (drawTitleGlyphs) {
        // Generated glyph-like strokes inside the title band, keeping top
        // margin padding (dy = 2s) clean and ending before the right edge.
        final strokeW = math.max(1, s(2));
        final strokeH = math.max(4, s(8));
        final glyphY = my + s(5);
        for (var gx = 26; gx < 114; gx += 6) {
          fillRect(img, mx + s(gx), glyphY, strokeW, strokeH, 220, 222, 225);
          if ((gx ~/ 6).isEven) {
            fillRect(
              img,
              mx + s(gx),
              glyphY,
              math.max(2, s(4)),
              math.max(1, s(2)),
              215,
              217,
              220,
            );
          }
        }
      }
      if (closeButton) {
        final closeX = mx + totalW - s(10);
        fillRect(img, closeX, my + s(2), s(8), s(16), 12, 12, 65);
      }
      if (breakStrip) {
        // Crossing bright border interrupts the title strip.
        fillRect(img, mx + s(90), my, s(12), s(21), 200, 200, 200);
      }
      if (clipGlyph) {
        // Bright glyph pixels right against the narrowed title end.
        final closeX = mx + totalW - s(10);
        final titleEnd = closeX - (64 * scale).truncate();
        fillRect(img, titleEnd - s(6), my + s(6), s(8), s(8), 230, 230, 230);
      }
    }

    /// Paints a synthetic container window with a title bar, close button, and
    /// a grid directly beneath the title bar (no dark gap or dark 3D preview).
    void paintContainerGrid(
      VisionImage img,
      int mx,
      int my,
      double scale, {
      int unscaledWidth = 220,
    }) {
      int s(num v) => (v * scale).round();
      final totalW = s(unscaledWidth);
      fillRect(img, mx, my, totalW, s(21), 27, 27, 25);
      final closeX = mx + totalW - s(10);
      fillRect(img, closeX, my + s(2), s(8), s(16), 12, 12, 65);
      // Container grid cells directly under title bar.
      fillRect(img, mx, my + s(21), totalW, s(54), 52, 54, 50);
      for (var gx = mx; gx < mx + totalW; gx += s(20)) {
        fillRect(img, gx, my + s(21), 1, s(54), 95, 97, 92);
      }
      for (var gy = my + s(21); gy < my + s(75); gy += s(20)) {
        fillRect(img, mx, gy, totalW, 1, 95, 97, 92);
      }
    }

    test('searches beyond the center band', () async {
      // 1. Intact inspect strips near all 4 corners at two scales.
      for (final (clientW, clientH, frameW, frameH) in [
        (1920, 1080, 620, 320),
        (3440, 1440, 840, 420),
      ]) {
        final scale = processingScale(clientW, clientH);
        final corners = [
          (12, 12),
          (frameW - (240 * scale).round(), 12),
          (12, frameH - (90 * scale).round()),
          (frameW - (240 * scale).round(), frameH - (90 * scale).round()),
        ];
        for (final (mx, my) in corners) {
          final img = frameImage(width: frameW, height: frameH);
          fillRect(img, 0, 0, frameW, frameH, 80, 80, 80);
          paintInspectHeader(img, mx, my, scale);
          final closeX = mx + (220 * scale).round() - (10 * scale).round();
          final rig = newRig(
            script: VisionScript(
              peaks: [TemplatePeak(mx, my, 0.95)],
              findRowResults: [closeX],
              ocrTexts: const ['Salewa First Aid Kit'],
            ),
          );
          final req = InspectionRequest(
            kind: InspectionFrameKind.fullClient,
            clientWidth: clientW,
            clientHeight: clientH,
            screenshotPolicy: true,
          );
          final result = recognised(await rig.recognition(req, image: img));
          expect(result.evidence, hasLength(1));
          expect(result.evidence.single.markerX, mx);
          expect(result.evidence.single.markerY, my);
          expect(result.evidence.single.text, 'Salewa First Aid Kit');
          expect(result.evidence.single.titleRect.x, greaterThan(mx));
          expect(result.evidence.single.titleRect.y, my);
          expect(result.evidence.single.fir, isNotNull);
        }
      }

      // 2. Overflow and no-marker cases in screenshot mode.
      const shot1080 = InspectionRequest(
        kind: InspectionFrameKind.fullClient,
        clientWidth: 1920,
        clientHeight: 1080,
        screenshotPolicy: true,
      );
      final overflowRig = newRig(
        script: const VisionScript(
          failures: [(op: VisionOp.peaks, call: 0, status: -6)],
        ),
      );
      expect(
        await overflowRig.recognition(shot1080),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.markerPeaksOverflow,
        ),
      );
      final noMarkerRig = newRig(
        script: const VisionScript(peaks: [], bestScore: 0.55),
      );
      final noMarkerResult = recognised(
        await noMarkerRig.recognition(shot1080),
      );
      expect(noMarkerResult.evidence, isEmpty);
      expect(noMarkerResult.bestMarkerScore, 0.55);

      // 3. Inventory/menu icons and container grids alone give no window.
      final negImg = frameImage(width: 600, height: 300);
      fillRect(negImg, 0, 0, 600, 300, 60, 62, 58);
      paintContainerGrid(negImg, 20, 20, 1.0);
      paintContainerGrid(negImg, 280, 20, 1.0);
      final negRig = newRig(
        script: const VisionScript(
          peaks: [
            TemplatePeak(20, 20, 0.96),
            TemplatePeak(280, 20, 0.95),
            TemplatePeak(40, 160, 0.90), // lone menu icon on gray background
          ],
          findRowResults: [230, 490, null],
        ),
      );
      final negResult = recognised(
        await negRig.recognition(shot1080, image: negImg),
      );
      expect(negResult.evidence, isEmpty);
      expect(negRig.control.callsOf(VisionOp.recognise), isEmpty);

      // 4. Valid inspect window beside 4 marked container grids and after 8
      // stronger container peaks (9th peak!) is still found alone.
      final mixedImg = frameImage(width: 800, height: 500);
      fillRect(mixedImg, 0, 0, 800, 500, 70, 70, 70);
      final containerPeaks = <TemplatePeak>[];
      for (var i = 0; i < 8; i++) {
        final cx = (i % 4) * 190 + 10;
        final cy = (i ~/ 4) * 100 + 10;
        paintContainerGrid(mixedImg, cx, cy, 1.0, unscaledWidth: 170);
        containerPeaks.add(TemplatePeak(cx, cy, 0.99 - i * 0.01));
      }
      // 9th peak: weaker score than all 8 containers, real inspect window.
      paintInspectHeader(mixedImg, 50, 260, 1.0);
      final validCloseX = 50 + 220 - 10;
      final mixedRig = newRig(
        script: VisionScript(
          peaks: [...containerPeaks, const TemplatePeak(50, 260, 0.88)],
          findRowResults: [validCloseX],
          ocrTexts: const ['Surv12 field surgical kit'],
        ),
      );
      final mixedResult = recognised(
        await mixedRig.recognition(shot1080, image: mixedImg),
      );
      expect(mixedResult.evidence, hasLength(1));
      expect(mixedResult.evidence.single.markerX, 50);
      expect(mixedResult.evidence.single.markerY, 260);
      expect(mixedResult.evidence.single.text, 'Surv12 field surgical kit');
      expect(mixedRig.control.callsOf(VisionOp.recognise), hasLength(1));

      // 5. Intact title strip containing generated glyph strokes is accepted
      // at both 1080p and 1440p scales.
      for (final (clientW, clientH, frameW, frameH) in [
        (1920, 1080, 620, 320),
        (3440, 1440, 840, 420),
      ]) {
        final scale = processingScale(clientW, clientH);
        final img = frameImage(width: frameW, height: frameH);
        fillRect(img, 0, 0, frameW, frameH, 70, 70, 70);
        paintInspectHeader(img, 40, 40, scale, drawTitleGlyphs: true);
        final closeX = 40 + (220 * scale).round() - (10 * scale).round();
        final rig = newRig(
          script: VisionScript(
            peaks: const [TemplatePeak(40, 40, 0.95)],
            findRowResults: [closeX],
            ocrTexts: const ['Salewa First Aid Kit'],
          ),
        );
        final req = InspectionRequest(
          kind: InspectionFrameKind.fullClient,
          clientWidth: clientW,
          clientHeight: clientH,
          screenshotPolicy: true,
        );
        final result = recognised(await rig.recognition(req, image: img));
        expect(result.evidence, hasLength(1));
        expect(result.evidence.single.text, 'Salewa First Aid Kit');
      }

      // 6. Container grid directly above an intact inspect window (dy = +24)
      // has uncovered grid pixels in its gap band and is not counted as a
      // second inspect window.
      final aboveImg = frameImage(width: 600, height: 300);
      fillRect(aboveImg, 0, 0, 600, 300, 60, 60, 60);
      paintContainerGrid(aboveImg, 40, 100, 1.0);
      paintInspectHeader(aboveImg, 40, 124, 1.0);
      final aboveCloseX = 40 + 220 - 10;
      final aboveRig = newRig(
        script: VisionScript(
          peaks: const [
            TemplatePeak(40, 100, 0.96),
            TemplatePeak(40, 124, 0.92),
          ],
          findRowResults: [aboveCloseX],
          ocrTexts: const ['Salewa First Aid Kit'],
        ),
      );
      final aboveResult = recognised(
        await aboveRig.recognition(shot1080, image: aboveImg),
      );
      expect(aboveResult.evidence, hasLength(1));
      expect(aboveResult.evidence.single.markerY, 124);
      expect(aboveResult.evidence.single.text, 'Salewa First Aid Kit');
    });

    test('refuses competing or incomplete headers', () async {
      const shot1080 = InspectionRequest(
        kind: InspectionFrameKind.fullClient,
        clientWidth: 1920,
        clientHeight: 1080,
        screenshotPolicy: true,
      );

      // 1. Two inspect headers in forward and reversed score order -> multipleWindows.
      final twoImg = frameImage(width: 600, height: 300);
      fillRect(twoImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(twoImg, 20, 20, 1.0);
      paintInspectHeader(twoImg, 300, 20, 1.0);

      for (final peaks in [
        const [TemplatePeak(20, 20, 0.96), TemplatePeak(300, 20, 0.92)],
        const [TemplatePeak(20, 20, 0.92), TemplatePeak(300, 20, 0.96)],
      ]) {
        final rig = newRig(
          script: VisionScript(
            peaks: peaks,
            ocrTexts: const ['Same Item', 'Same Item'],
          ),
        );
        expect(
          await rig.recognition(shot1080, image: twoImg),
          isA<InspectionRejected>().having(
            (r) => r.reason,
            'reason',
            InspectionRejection.multipleWindows,
          ),
        );
        expect(rig.control.callsOf(VisionOp.recognise), isEmpty);
      }

      // 2. Two overlapping inspect headers where the foreground interrupts
      // the background title and hides its close button -> multipleWindows.
      final overlapImg = frameImage(width: 600, height: 300);
      fillRect(overlapImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(overlapImg, 20, 20, 1.0, closeButton: false);
      paintInspectHeader(overlapImg, 100, 16, 1.0);
      final overlapRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.96), TemplatePeak(100, 16, 0.92)],
        ),
      );
      expect(
        await overlapRig.recognition(shot1080, image: overlapImg),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.multipleWindows,
        ),
      );

      // 2b. Small diagonal cascades (+24,+24, +24,+40), up-right overlaps
      // (+24,-50, +30,-30), and vertically aligned overlaps (0,+24, 0,+21,
      // 0,+40, -12,+24) where the foreground covers the background's dark gap
      // or preview in both score orders must all refuse multipleWindows.
      for (final (dx, dy) in const [
        (24, 24),
        (24, 40),
        (24, -50),
        (30, -30),
        (0, 24),
        (0, 21),
        (0, 40),
        (-12, 24),
      ]) {
        final cascadeImg = frameImage(width: 600, height: 300);
        fillRect(cascadeImg, 0, 0, 600, 300, 60, 60, 60);
        const bgX = 40;
        const bgY = 100;
        paintInspectHeader(cascadeImg, bgX, bgY, 1.0);
        paintInspectHeader(cascadeImg, bgX + dx, bgY + dy, 1.0);
        final fgCloseX = bgX + dx + 220 - 10;
        for (final peaks in [
          [
            const TemplatePeak(bgX, bgY, 0.96),
            TemplatePeak(bgX + dx, bgY + dy, 0.92),
          ],
          [
            const TemplatePeak(bgX, bgY, 0.92),
            TemplatePeak(bgX + dx, bgY + dy, 0.96),
          ],
        ]) {
          final cascadeRig = newRig(
            script: VisionScript(peaks: peaks, findRowResults: [fgCloseX]),
          );
          expect(
            await cascadeRig.recognition(shot1080, image: cascadeImg),
            isA<InspectionRejected>().having(
              (r) => r.reason,
              'reason',
              InspectionRejection.multipleWindows,
            ),
          );
        }
      }

      // 3. Single header with clipped right edge (no close button) -> incompleteName.
      final clippedImg = frameImage(width: 600, height: 300);
      fillRect(clippedImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(clippedImg, 450, 20, 1.0, closeButton: false);
      final clippedRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(450, 20, 0.95)],
          findRowResults: [null],
        ),
      );
      expect(
        await clippedRig.recognition(shot1080, image: clippedImg),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.incompleteName,
        ),
      );

      // 4. Single header with a crossing border interrupting the title strip -> incompleteName.
      final brokenImg = frameImage(width: 600, height: 300);
      fillRect(brokenImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(brokenImg, 20, 20, 1.0, breakStrip: true);
      final brokenRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.95)],
          findRowResults: [230],
        ),
      );
      expect(
        await brokenRig.recognition(shot1080, image: brokenImg),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.incompleteName,
        ),
      );

      // 4b. Cover starting below yTop (hiding glyphs without touching y=my+2) -> incompleteName (F2).
      final lowerCoverImg = frameImage(width: 600, height: 300);
      fillRect(lowerCoverImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(lowerCoverImg, 20, 20, 1.0);
      // Dark tooltip covering rows y=25..34 across x=80..140, leaving y=22 untouched.
      fillRect(lowerCoverImg, 80, 25, 60, 10, 4, 4, 4);
      final lowerCoverRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.95)],
          findRowResults: [230],
        ),
      );
      expect(
        await lowerCoverRig.recognition(shot1080, image: lowerCoverImg),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.incompleteName,
        ),
      );

      // 4c. Slate container window overlapping the right half of the title with
      // a 1 px border and supplying its own close button -> incompleteName (F2).
      final slateCoverImg = frameImage(width: 600, height: 300);
      fillRect(slateCoverImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(slateCoverImg, 20, 20, 1.0, closeButton: false);
      paintContainerGrid(slateCoverImg, 130, 20, 1.0, unscaledWidth: 160);
      // Thin 1 px dark border on the container's left edge.
      fillRect(slateCoverImg, 130, 20, 1, 21, 0, 0, 0);
      final slateCoverRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.95)],
          findRowResults: [280],
        ),
      );
      expect(
        await slateCoverRig.recognition(shot1080, image: slateCoverImg),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.incompleteName,
        ),
      );

      // 4d. Single header with in-frame close button and clipped glyph at title end -> incompleteName (F5).
      final clipGlyphImg = frameImage(width: 600, height: 300);
      fillRect(clipGlyphImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(clipGlyphImg, 20, 20, 1.0, clipGlyph: true);
      final clipGlyphRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.95)],
          findRowResults: [230],
        ),
      );
      expect(
        await clipGlyphRig.recognition(shot1080, image: clipGlyphImg),
        isA<InspectionRejected>().having(
          (r) => r.reason,
          'reason',
          InspectionRejection.incompleteName,
        ),
      );

      // 5. Duplicate peaks of one intact header yield one title.
      final dupImg = frameImage(width: 600, height: 300);
      fillRect(dupImg, 0, 0, 600, 300, 60, 60, 60);
      paintInspectHeader(dupImg, 20, 20, 1.0);
      final dupRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.96), TemplatePeak(22, 21, 0.90)],
          findRowResults: [230],
          ocrTexts: ['Horse figurine'],
        ),
      );
      final dupResult = recognised(
        await dupRig.recognition(shot1080, image: dupImg),
      );
      expect(dupResult.evidence, hasLength(1));
      expect(dupResult.evidence.single.text, 'Horse figurine');

      // 6. Repeat with live policy -> original per-peak evidence, never screenshot refusals.
      final liveRig = newRig(
        script: const VisionScript(
          peaks: [TemplatePeak(20, 20, 0.96), TemplatePeak(300, 20, 0.92)],
          findRowResults: [230, 510],
          ocrTexts: ['First', 'Second'],
        ),
      );
      final liveResult = recognised(
        await liveRig.recognition(fullClient, image: twoImg),
      );
      expect(liveResult.evidence, hasLength(2));
      expect(liveResult.evidence.map((e) => e.text), ['First', 'Second']);
    });
  });
}
