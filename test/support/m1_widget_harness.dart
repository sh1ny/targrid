import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/data/scan_frame_recorder.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/ui/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/support/scan_ui_support.dart';
import 'm1_harness.dart';
import 'pump_async.dart';
import 'frame_driving_binding.dart';

Future<M1Harness> pumpM1(
  WidgetTester tester, {
  Size size = const Size(1672, 941),
  double scale = 1,
  GameMode mode = GameMode.pvp,
  ScanFakePorts? scanPorts,
  ScanFrameRecorder? scanFrameRecorder,
  BlackgridDatabase? database,
  PictureCache? itemIcons,
  DateTime Function()? clock,
  String releaseAppVersion = 'dev',
  Future<String?> Function(Future<void>)? checkLatestRelease,
  Future<String?> Function(String)? loadReleaseNotes,
  void Function(Map<String, dynamic> wire)? shapeWire,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Create native/external async resources in the real zone too; constructing
  // them under FakeAsync can strand initialization before runAsync returns.
  final h = (await runAsyncWithFrames(tester, () async {
    final result = M1Harness(
      scanPorts: scanPorts,
      scanFrameRecorder: scanFrameRecorder,
      database: database,
      itemIcons: itemIcons,
      clock: clock,
      releaseAppVersion: releaseAppVersion,
      checkLatestRelease: checkLatestRelease,
      loadReleaseNotes: loadReleaseNotes,
      shapeWire: shapeWire,
    );
    await result.initialize(mode: mode);
    return result;
  }))!;
  addPumpedTearDown(tester, h.dispose);
  await tester.pumpWidget(BlackgridApp(services: h.services));
  // The mounted Map starts a local progress read in the test zone; finish it
  // so later waits on the progress queue in the real zone are not stranded.
  await pumpUntilComplete(tester, () => h.services.localProgress.settled);
  await tester.pumpAndSettle();
  return h;
}

Future<void> tapM1Async(
  WidgetTester tester,
  Finder target,
  bool Function() completed,
) async {
  // Start external I/O in the real zone, but still drive the actual UI tap.
  await runAsyncWithFrames(tester, () => tester.tap(target));
  final elapsed = Stopwatch()..start();
  while (!completed()) {
    if (elapsed.elapsed > const Duration(seconds: 10)) {
      throw StateError('M1 UI action did not complete within 10 seconds.');
    }
    await runAsyncWithFrames(
      tester,
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}
