import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/catalog_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/app.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/settings/item_map_data_settings.dart';

import '../support/m1_harness.dart';
import '../support/pump_async.dart';
import '../support/real_fonts.dart';

class _UnreadableCatalog extends BlackgridDatabase {
  _UnreadableCatalog() : super(NativeDatabase.memory());

  @override
  Future<CatalogSnapshot?> loadCatalog(GameMode mode) async =>
      throw StateError('synthetic cache read failure');
}

Future<M1Harness> _openHarness(
  WidgetTester tester, {
  GameMode mode = GameMode.pvp,
  bool invalid = false,
  bool unreadable = false,
}) async {
  await tester.runAsync(loadRealFonts);
  final h = (await tester.runAsync(() async {
    final h = M1Harness(
      database: unreadable ? _UnreadableCatalog() : null,
      shapeWire: invalid ? (wire) => wire['items'] = {'invalid': true} : null,
    );
    await h.initialize(mode: mode);
    return h;
  }))!;
  addPumpedTearDown(tester, h.dispose);
  return h;
}

Future<void> _show(WidgetTester tester, M1Harness h, Brightness brightness) =>
    tester.pumpWidget(
      MaterialApp(
        theme: blackgridTheme(brightness),
        home: Scaffold(
          body: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.5,
            maxScaleFactor: 1.5,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 430,
                child: ItemMapDataSettings(
                  catalog: h.services.catalog,
                  map: h.services.mapData,
                ),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('offline item data retains one manual Refresh in $brightness', (
      tester,
    ) async {
      final h = await _openHarness(tester);
      final catalog = h.services.catalog;
      final saved = catalog.snapshot;
      h.offline = true;
      await tester.runAsync(catalog.refresh);
      int fetches() =>
          h.requests.where((r) => r.url.path == '/regular/items').length;
      final before = fetches();
      expect(saved, isNotNull);
      expect(catalog.snapshot, same(saved));

      await _show(tester, h, brightness);
      expect(find.text('Item data out of date'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is EmberIcon && widget.glyph == EmberGlyph.wifioff,
        ),
        findsOneWidget,
      );
      final body = find.text(catalog.error!);
      expect(body, findsOneWidget);
      expect(
        tester.widget<Text>(body).style?.color,
        tester.element(body).ember.ink,
      );
      final refresh = find.widgetWithText(OutlinedButton, 'Refresh');
      expect(refresh.hitTestable(), findsOneWidget);
      expect(find.text('Refresh item data'), findsNothing);
      expect(fetches(), before, reason: 'displaying a failure must not retry');

      h.offline = false;
      final finished = Completer<void>();
      void listener() {
        if (catalog.status == CatalogStatus.current) finished.complete();
      }

      catalog.addListener(listener);
      try {
        await pumpUntilComplete(tester, () async {
          await tester.tap(refresh);
          await finished.future;
        });
      } finally {
        catalog.removeListener(listener);
      }
      await tester.pump();
      expect(fetches(), before + 1);
      expect(find.text('Item data out of date'), findsNothing);
      expect(find.text('Refresh item data'), findsOneWidget);
    });
  }

  testWidgets('item data error and Refresh fit with enlarged real fonts', (
    tester,
  ) async {
    final h = await _openHarness(tester, mode: GameMode.unknown, invalid: true);
    final catalog = h.services.catalog;
    await tester.runAsync(() async {
      await catalog.setMode(GameMode.pvp);
      await catalog.refresh();
    });
    expect(catalog.snapshot, isNull);
    await _show(tester, h, Brightness.light);
    expect(find.text('No item data yet'), findsOneWidget);
    final body = find.text(catalog.error!);
    expect(body, findsOneWidget);
    expect(
      tester.widget<Text>(body).style?.color,
      tester.element(body).ember.errInk,
    );
    expect(
      find.widgetWithText(OutlinedButton, 'Refresh').hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'cache read failure names the saved file read and offers Refresh',
    (tester) async {
      final h = await _openHarness(
        tester,
        mode: GameMode.unknown,
        unreadable: true,
      );
      await tester.runAsync(() => h.services.catalog.setMode(GameMode.pvp));
      await _show(tester, h, Brightness.dark);
      expect(find.text('No item data yet'), findsOneWidget);
      expect(find.text('Saved item data could not be opened.'), findsOneWidget);
      expect(find.text('Could not be opened'), findsOneWidget);
      expect(find.text('Download failed'), findsNothing);
      expect(
        find.widgetWithText(OutlinedButton, 'Refresh').hitTestable(),
        findsOneWidget,
      );
      expect(h.requests.where((r) => r.url.path == '/regular/items'), isEmpty);

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(BlackgridApp(services: h.services));
      await pumpUntilComplete(tester, () => h.services.localProgress.settled);
      await tester.pumpAndSettle();
      expect(find.text('Item data could not be opened'), findsOneWidget);
      expect(find.text('Item data download failed'), findsNothing);
    },
  );

  testWidgets('stale item data without failure does not use a failure banner', (
    tester,
  ) async {
    final h = await _openHarness(tester);
    await tester.runAsync(() => h.services.catalog.setMode(GameMode.pvp));
    expect(h.services.catalog.status, CatalogStatus.stale);
    await _show(tester, h, Brightness.dark);
    expect(find.text('Item data out of date'), findsOneWidget);
    expect(find.text('Refresh item data'), findsOneWidget);
    expect(find.text('Refresh'), findsNothing);
  });
}
