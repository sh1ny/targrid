import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/app.dart';
import 'package:targrid/ui/ember/ember_segments.dart';
import 'package:targrid/ui/settings/settings_page.dart';

import '../support/m1_widget_harness.dart';
import '../support/pump_async.dart';
import '../support/raid_timer_support.dart';

/// Opens the Settings page from the top bar.
Future<void> _openSettings(WidgetTester tester) async {
  final services = tester
      .widget<BlackgridApp>(find.byType(BlackgridApp))
      .services;
  await tester.runAsync(() async {
    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
  });
  await pumpUntilComplete(tester, () => services.localProgress.settled);
  await tester.pumpAndSettle();
  expect(find.byType(SettingsPage), findsOneWidget);
}

void main() {
  testWidgets(
    'Map file inputs persist independently of the Follow logs preference',
    (tester) async {
      final h = await pumpM1(tester);
      await _openSettings(tester);
      final settings = h.services.settings;
      Future<void> commit(
        String label,
        String text,
        bool Function() saved,
      ) async {
        final kind = label == 'Game log folder' ? 'logs' : 'screenshots';
        final toggle = find.byKey(ValueKey('type-folder-$kind'));
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        final field = find.byKey(ValueKey('commit-field-$label'));
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field, text);
        // A saved folder binds watchers, so the commit starts in the real zone.
        await tester.runAsync(
          () => tester.testTextInput.receiveAction(TextInputAction.done),
        );
        await tester.pump();
        await pumpUntil(tester, saved);
      }

      await commit(
        'Game log folder',
        ' C:/blackgrid-synthetic-missing/logs ',
        () =>
            settings.settings.gameLogDirectory ==
            'C:/blackgrid-synthetic-missing/logs',
      );
      await commit(
        'Screenshot folder',
        ' C:/blackgrid-synthetic-missing/screenshots ',
        () =>
            settings.settings.screenshotDirectory ==
            'C:/blackgrid-synthetic-missing/screenshots',
      );
      final follow = find.text('Follow logs');
      await tester.ensureVisible(follow);
      await tester.pumpAndSettle();
      await tapM1Async(
        tester,
        follow,
        () => !h.services.settings.settings.followGameLogs,
      );
      final persisted = (await tester.runAsync(
        () => h.services.database.readSettings(),
      ))!.settings;
      expect(persisted.gameLogDirectory, 'C:/blackgrid-synthetic-missing/logs');
      expect(
        persisted.screenshotDirectory,
        'C:/blackgrid-synthetic-missing/screenshots',
      );
      expect(persisted.followGameLogs, isFalse);
      expect(
        h.services.settings.settings.gameLogDirectory,
        persisted.gameLogDirectory,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mode and catalog refresh configuration are working supporting controls',
    (tester) async {
      final h = await pumpM1(tester);
      await _openSettings(tester);
      await tapM1Async(
        tester,
        find.descendant(
          of: find.byType(EmberSegments<GameMode>),
          matching: find.text('PvE'),
        ),
        () =>
            h.services.catalog.mode == GameMode.pve &&
            !h.services.catalog.loading,
      );
      expect(h.services.catalog.mode, GameMode.pve);
      final refresh = find.widgetWithText(OutlinedButton, 'Refresh item data');
      await tester.ensureVisible(refresh);
      await tester.pumpAndSettle();
      await tapM1Async(
        tester,
        refresh,
        () =>
            h.services.catalog.snapshot?.mode == GameMode.pve &&
            !h.services.catalog.loading,
      );
      expect(h.services.catalog.snapshot?.mode, GameMode.pve);
      expect(h.requests.every((r) => r.method == 'GET'), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
