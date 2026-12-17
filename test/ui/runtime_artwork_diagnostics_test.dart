import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/app_services.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/maps/runtime_artwork_store.dart';
import 'package:targrid/ui/app.dart';
import 'package:targrid/ui/map_diagnostics.dart';

import '../maps/support/runtime_artwork_fixture.dart';
import '../support/pump_async.dart';
import '../support/real_fonts.dart';

const _prefix = 'Last map install failure:';
const _withCode =
    '$_prefix Customs, moving the folder into place, Windows error 5';
const _withoutCode = '$_prefix Customs, moving the folder into place';
const _size = Size(1270, 1000);
final _group = find.byType(MapDiagnostics);
final _line = find.textContaining(_prefix);
final _baseline = find.descendant(
  of: _group,
  matching: find.text('No sampled player position'),
);

void main() {
  setUpAll(() async {
    await loadRealFonts();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('Map inputs has no failure row in a fresh session', (
    tester,
  ) async {
    await _show(tester, () => 5);
    expect(_line, findsNothing);
    expect(tester.getRect(_group).bottom, tester.getRect(_baseline).bottom);
  });

  testWidgets(
    'open Map inputs shows the sanitized Windows failure as its last line',
    (tester) async {
      final services = await _show(tester, () => 5);
      expect(_line, findsNothing);
      await _install(tester, services);
      _expectLastLine(tester, _withCode);
    },
  );

  testWidgets('the lease failure line names the file lock', (tester) async {
    final services = await _show(
      tester,
      () => null,
      prepareProfile: (profile) async {
        await Directory('${profile.path}/map-art/install.lock').create();
      },
    );
    await _install(tester, services);
    _expectLastLine(tester, '$_prefix using a map file lock');
  });

  testWidgets('the next failure replaces the line and omits a missing code', (
    tester,
  ) async {
    int? code = 5;
    final services = await _show(tester, () => code);
    await _install(tester, services);
    _expectLastLine(tester, _withCode);
    code = null;
    await _install(tester, services);
    _expectLastLine(tester, _withoutCode);
  });
}

Future<AppServices> _show(
  WidgetTester tester,
  int? Function() errorCode, {
  Brightness brightness = Brightness.light,
  Future<void> Function(Directory)? prepareProfile,
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final services = (await tester.runAsync(() async {
    final fixture = await syntheticArtwork();
    final profile = await Directory.systemTemp.createTemp(
      'targrid-map-inputs-',
    );
    addTearDown(() => profile.delete(recursive: true));
    final store = RuntimeArtworkStore(
      profile,
      rename: (stage, destination) async {
        if (!destination.replaceAll('\\', '/').contains('/customs/')) {
          return stage.rename(destination);
        }
        final code = errorCode();
        throw FileSystemException(
          'Private message https://example.invalid/path',
          r'C:\Users\private\stage',
          code == null ? null : OSError('A private OS message', code),
        );
      },
    );
    await store.rememberPrompt();
    await prepareProfile?.call(profile);
    final services = AppServices(
      artworkStore: store,
      loadArtworkPlan: () async => fixture.plan,
      database: BlackgridDatabase(NativeDatabase.memory()),
      client: MockClient((req) async {
        final data = fixture.originals[req.url];
        return data == null
            ? http.Response('', 404)
            : http.Response.bytes(data, 200);
      }),
    );
    await services.initialize();
    return services;
  }))!;
  addPumpedTearDown(tester, services.dispose);
  await tester.pumpWidget(BlackgridApp(services: services));
  await tester.runAsync(() async {
    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
  });
  await pumpUntilComplete(tester, () => services.localProgress.settled);
  final toggle = find.byKey(const Key('settings-diagnostics-toggle'));
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
  expect(_group, findsOneWidget);
  return services;
}

Future<void> _install(WidgetTester tester, AppServices services) async {
  await pumpUntilComplete(
    tester,
    () => withArtworkRenameTimers(services.artwork!.install, []),
  );
  await tester.pumpAndSettle();
}

void _expectLastLine(WidgetTester tester, String expected) {
  expect(_line, findsOneWidget);
  final text = tester.widget<Text>(_line);
  expect(text.data, expected);
  expect(text.style, tester.widget<Text>(_baseline).style);
  expect(tester.getRect(_group).bottom, tester.getRect(_line).bottom);
}
