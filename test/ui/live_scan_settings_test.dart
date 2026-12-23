import 'package:targrid/ui/ember/ember_compact_controls.dart';
import 'package:targrid/ui/settings/settings_row.dart';

import 'dart:async';

import 'package:targrid/application/scan_coordinator.dart';
import 'package:targrid/data/vision/vision_failure.dart';
import 'package:targrid/data/vision/marker_template.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/ui/ember/ember_toggle_switch.dart';
import 'package:targrid/ui/settings/live_scan_settings.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/scan_ui_support.dart';

const _switchKey = Key('live-scan-switch');
const _statusKey = Key('live-scan-status');

Future<ScanUiRig> _pump(
  WidgetTester tester, {
  bool liveScanSaved = false,
}) async {
  tester.view.physicalSize = const Size(420, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final rig = (await tester.runAsync(
    () => ScanUiRig.create(liveScanSaved: liveScanSaved),
  ))!;
  addTearDown(() async => tester.runAsync(rig.dispose));
  await tester.pumpWidget(
    MaterialApp(
      theme: blackgridTheme(Brightness.dark),
      home: Scaffold(
        body: LiveScanSettings(
          scanner: rig.coordinator,
          timingLog: rig.timingLog,
        ),
      ),
    ),
  );
  return rig;
}

/// Runs [action] in the real zone, then pumps until [done] holds. The
/// database lives in another isolate, so this is a bounded condition poll.
Future<void> _until(
  WidgetTester tester,
  bool Function() done, [
  Future<void> Function()? action,
]) async {
  if (action != null) await tester.runAsync(action);
  final elapsed = Stopwatch()..start();
  while (!done()) {
    if (elapsed.elapsed > const Duration(seconds: 10)) {
      throw StateError('Condition not reached within 10 seconds.');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  await tester.pump();
}

/// Whether the switch row [key] is on.
bool _switchValueOf(WidgetTester tester, Key key) => tester
    .widget<EmberToggleSwitch>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(EmberToggleSwitch),
      ),
    )
    .on;

bool _switchValue(WidgetTester tester) => _switchValueOf(tester, _switchKey);

String _status(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(_statusKey)).data!;

Finder _toggle(Key key) => find.descendant(
  of: find.byKey(key),
  matching: find.byType(EmberToggleSwitch),
);

void _expectStatusAboveSeparator(WidgetTester tester, Finder row, Key status) {
  final line = find.descendant(of: row, matching: find.byKey(status));
  expect(line, findsOneWidget);
  expect(tester.getBottomLeft(row).dy - tester.getBottomLeft(line).dy, 12);
}

void main() {
  testWidgets('switch on shows ready status', (tester) async {
    final rig = await _pump(tester);
    expect(_switchValue(tester), isFalse);
    expect(_status(tester), contains('off'));

    await tester.tap(_toggle(_switchKey));
    await _until(
      tester,
      () => rig.coordinator.status.state == LiveScanState.ready,
    );

    expect(_switchValue(tester), isTrue);
    expect(_status(tester), 'Live scan is ready');
    _expectStatusAboveSeparator(tester, find.byKey(_switchKey), _statusKey);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unavailable status names the missing file', (tester) async {
    final rig = await _pump(tester);
    rig.ports.markerOverride = const InspectionTemplatesUnavailable(
      VisionMissingFile('data/vision/inspection_marker.pgm'),
    );

    await tester.tap(_toggle(_switchKey));
    await _until(
      tester,
      () => rig.coordinator.status.state == LiveScanState.unavailable,
    );

    expect(_switchValue(tester), isTrue, reason: 'the switch still shows on');
    expect(_status(tester), contains('inspection_marker.pgm'));
    expect(_status(tester), contains('unavailable'));
  });

  testWidgets('unavailable timing log status is shown', (tester) async {
    final rig = await _pump(tester);
    expect(find.textContaining('Timing log unavailable'), findsNothing);

    await tester.runAsync(rig.failTimingLog);
    await tester.pump();

    expect(find.textContaining('Timing log unavailable'), findsOneWidget);
    expect(find.textContaining('scan-timings.jsonl'), findsOneWidget);
  });

  testWidgets('failed switch-on save reverts and shows an error', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await tester.runAsync(rig.failSaves);

    await tester.tap(_toggle(_switchKey));
    await _until(tester, () => rig.coordinator.error != null);

    expect(_switchValue(tester), isFalse);
    expect(rig.coordinator.status.state, LiveScanState.off);
    expect(rig.ports.captures, isEmpty, reason: 'the pipeline never started');
    expect(find.textContaining('the preference was not saved'), findsOneWidget);
  });

  testWidgets('failed switch-off save stays off and shows an error', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await tester.tap(_toggle(_switchKey));
    await _until(
      tester,
      () => rig.coordinator.status.state == LiveScanState.ready,
    );
    expect(_switchValue(tester), isTrue);
    await tester.runAsync(rig.failSaves);

    await tester.tap(_toggle(_switchKey));
    await _until(tester, () => rig.coordinator.error != null);
    await tester.runAsync(() => rig.coordinator.settled);
    await tester.pump();

    expect(_switchValue(tester), isFalse);
    expect(rig.coordinator.status.state, LiveScanState.off);
    expect(find.textContaining('preference was not saved'), findsOneWidget);
  });

  group('hotkey:', () {
    const statusKey = Key('scan-hotkey-status');
    const pickerKey = Key('scan-hotkey-picker');
    final setting = find.ancestor(
      of: find.byKey(pickerKey),
      matching: find.byType(SettingsRow),
    );

    String hotkeyStatus(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(statusKey)).data!;
    EmberPillSelect<ScanHotkey> picker(WidgetTester tester) =>
        tester.widget<EmberPillSelect<ScanHotkey>>(find.byKey(pickerKey));

    testWidgets('registered hotkey', (tester) async {
      final rig = await _pump(tester);
      await tester.runAsync(rig.ready);
      await tester.pump();

      expect(hotkeyStatus(tester), contains('F9'));
      expect(hotkeyStatus(tester), contains('scans at the cursor'));
      _expectStatusAboveSeparator(tester, setting, statusKey);
      expect(picker(tester).value, ScanHotkey.f9);
      expect(picker(tester).onChanged, isNotNull);
    });

    testWidgets('hotkey held by another application', (tester) async {
      final rig = await _pump(tester);
      rig.ports.heldKeys.add(ScanHotkey.f9);
      await tester.runAsync(rig.ready);
      await tester.pump();

      final text = hotkeyStatus(tester);
      expect(text, contains('F9'));
      expect(text, contains('unavailable'));
      expect(text, contains('Win32 error 1409'));
      expect(text, contains('mouse scans still work'));
      expect(picker(tester).onChanged, isNotNull);
    });

    testWidgets('rebind refused', (tester) async {
      final rig = await _pump(tester);
      await tester.runAsync(rig.ready);
      rig.ports.platform!.trigger.heldKeys.add(ScanHotkey.f10);
      await tester.pump();

      await tester.tap(find.byKey(pickerKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('F10').last);
      await _until(tester, () => rig.coordinator.hotkeyError != null);
      await tester.runAsync(() => rig.coordinator.settled);
      await tester.pump();

      expect(
        find.textContaining('F10 could not be registered'),
        findsOneWidget,
      );
      _expectStatusAboveSeparator(
        tester,
        setting,
        const Key('scan-hotkey-error'),
      );
      expect(find.textContaining('Win32 error 1409'), findsWidgets);
      expect(picker(tester).value, ScanHotkey.f9);
      expect(hotkeyStatus(tester), contains('F9'));
    });

    testWidgets('live scan off', (tester) async {
      await _pump(tester);

      expect(hotkeyStatus(tester), contains('F9'));
      expect(hotkeyStatus(tester), contains('while live scan is on'));
      expect(picker(tester).value, ScanHotkey.f9);
      expect(picker(tester).onChanged, isNotNull);
    });

    testWidgets('live scan starting', (tester) async {
      final rig = await _pump(tester);
      final gate = Completer<InspectionTemplatesResult>();
      final loader = rig.ports.markerLoader;
      rig.ports.markerGate = gate.future;
      await tester.tap(_toggle(_switchKey));
      await _until(
        tester,
        () => rig.coordinator.status.state == LiveScanState.starting,
      );

      expect(picker(tester).onChanged, isNull);
      expect(hotkeyStatus(tester), contains('while live scan is on'));

      gate.complete(await loader(''));
      await _until(
        tester,
        () => rig.coordinator.status.state == LiveScanState.ready,
      );
      expect(picker(tester).onChanged, isNotNull);
    });

    testWidgets('picker offers Off and F1 to F24', (tester) async {
      await _pump(tester);
      final labels = [for (final item in picker(tester).items) item.value];
      expect(labels, ScanHotkey.values);
    });

    testWidgets('binding off while ready says the hotkey is off', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.runAsync(rig.ready);
      await tester.runAsync(() => rig.coordinator.setHotkey(ScanHotkey.off));
      await tester.pump();

      expect(hotkeyStatus(tester), 'Scan hotkey off');
      expect(picker(tester).value, ScanHotkey.off);
    });
  });

  testWidgets('only live scan and key remain when ready', (tester) async {
    final rig = await _pump(tester);
    await tester.runAsync(rig.ready);
    await tester.pump();

    expect(find.text('Live scan'), findsOneWidget);
    expect(find.text('Scan key'), findsOneWidget);
    expect(find.text('Live scan is ready'), findsOneWidget);
    expect(find.text('F9 scans at the cursor'), findsOneWidget);
    expect(find.byKey(const Key('record-frames-switch')), findsNothing);
    expect(find.byKey(const Key('record-frames-status')), findsNothing);
    expect(find.text('Record scan frames'), findsNothing);
    expect(find.byType(SettingsRow), findsNWidgets(2));
  });
}
