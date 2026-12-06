import 'dart:async';

import 'package:drift/native.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../application/support/gated_database.dart';
import '../support/m1_harness.dart';
import '../support/raid_timer_support.dart';

const _runThroughMessage =
    'The run-through length must be between 1:00 and 30:00.';
const _reputationMessage =
    'The Fence reputation must be between −7.00 and 6.00.';
const _chooseMode = 'Choose a game mode first.';
const _notSavedMessage = 'Not saved. Try again.';

final _runThrough = find.widgetWithText(TextField, 'Run-through length (m:ss)');
final _reputation = find.widgetWithText(TextField, 'Fence reputation');

/// Checks that the page shows the Raid timers section; the page is already
/// on screen.
Future<void> _openSettings(WidgetTester tester) async {
  expect(find.byKey(const Key('settings-title-raidTimers')), findsOneWidget);
}

/// Types [text] in [field] and commits it the way a user does: the keyboard's
/// done action. Leaving the field commits too (see the focus-loss test).
Future<void> _enterAndSubmit(
  WidgetTester tester,
  Finder field,
  String text,
) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.runAsync(
    () => tester.testTextInput.receiveAction(TextInputAction.done),
  );
  await tester.pump();
}

void main() {
  testWidgets('valid run-through length is saved', (tester) async {
    final h = await pumpTimerSettingsPage(tester);
    await _openSettings(tester);
    // The field starts at the default 7:10.
    expect(tester.widget<TextField>(_runThrough).controller!.text, '7:10');

    await _enterAndSubmit(tester, _runThrough, '8:00');
    await pumpUntil(
      tester,
      () => h.services.settings.settings.raidTimers.runThroughSeconds == 480,
    );
    expect(find.text(_runThroughMessage), findsNothing);

    // Moving to another field commits what was typed, with no Save button.
    await tester.ensureVisible(_runThrough);
    await tester.enterText(_runThrough, '9:00');
    await tester.ensureVisible(_reputation);
    await tester.tap(_reputation);
    await tester.pump();
    await pumpUntil(
      tester,
      () => h.services.settings.settings.raidTimers.runThroughSeconds == 540,
    );
    final stored = await tester.runAsync(h.services.database.readSettings);
    expect(stored!.settings.raidTimers.runThroughSeconds, 540);
  });

  testWidgets('invalid run-through lengths are refused', (tester) async {
    final h = await pumpTimerSettingsPage(tester);
    await _openSettings(tester);
    final before = h.services.settings.settings.raidTimers.runThroughSeconds;
    for (final bad in const ['0:30', '31:00', 'abc']) {
      await _enterAndSubmit(tester, _runThrough, bad);
      expect(find.text(_runThroughMessage), findsOneWidget, reason: bad);
      expect(
        h.services.settings.settings.raidTimers.runThroughSeconds,
        before,
        reason: bad,
      );
    }
    // Editing again clears the message.
    await tester.enterText(_runThrough, '8');
    await tester.pumpAndSettle();
    expect(find.text(_runThroughMessage), findsNothing);
    expect(h.services.settings.settings.raidTimers.runThroughSeconds, before);
  });

  testWidgets('out-of-range reputation is refused', (tester) async {
    final h = await pumpTimerSettingsPage(tester);
    await _openSettings(tester);
    await _enterAndSubmit(tester, _reputation, '7.5');
    expect(find.text(_reputationMessage), findsOneWidget);
    expect(h.services.settings.settings.raidTimers.fenceReputation, isEmpty);
    await _enterAndSubmit(tester, _reputation, '-7.01');
    expect(find.text(_reputationMessage), findsOneWidget);
    expect(h.services.settings.settings.raidTimers.fenceReputation, isEmpty);
    await _enterAndSubmit(tester, _reputation, 'abc');
    expect(find.text(_reputationMessage), findsOneWidget);
    expect(h.services.settings.settings.raidTimers.fenceReputation, isEmpty);
  });

  testWidgets('reputation edits the active mode\'s value', (tester) async {
    // Nothing is saved as the mode; the logs say the session is PvP.
    final h = await pumpTimerSettingsPage(tester, mode: GameMode.unknown);
    await useLogLines(tester, h, const [
      ('22:00:10.000', 'Session mode: Regular'),
    ]);
    await pumpUntil(tester, () => h.services.catalog.mode == GameMode.pvp);
    expect(h.services.settings.settings.mode, GameMode.unknown);

    await _openSettings(tester);
    await _enterAndSubmit(tester, _reputation, '2.50');
    await pumpUntil(
      tester,
      () =>
          h.services.settings.settings.raidTimers.fenceReputation[GameMode
              .pvp] ==
          2.5,
    );
    expect(h.services.settings.settings.raidTimers.fenceReputation, {
      GameMode.pvp: 2.5,
    });
    expect(tester.widget<TextField>(_reputation).controller!.text, '2.50');
  });

  testWidgets('reputation field disabled without a mode', (tester) async {
    await _noModePage(tester);
    expect(tester.widget<TextField>(_reputation).enabled, isFalse);
    // The Item and map data row says it too: one line per section.
    expect(find.text(_chooseMode), findsNWidgets(2));
  });

  testWidgets('a failed reputation edit does not follow a mode change', (
    tester,
  ) async {
    final h = await pumpTimerSettingsPage(tester);
    final settings = h.services.settings;
    await tester.runAsync(() async {
      await settings.setFenceReputation(GameMode.pve, 1.25);
      await h.db.customStatement(
        'CREATE TRIGGER reject_reputation BEFORE INSERT ON preferences '
        "BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END",
      );
    });
    await _enterAndSubmit(tester, _reputation, '2.50');
    await tester.runAsync(() => settings.writesSettled);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_reputation).controller!.text, '2.50');
    expect(find.text(_notSavedMessage), findsOneWidget);

    await tester.runAsync(() async {
      await h.db.customStatement('DROP TRIGGER reject_reputation');
      await h.services.setMode(GameMode.pve);
    });
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_reputation).controller!.text, '1.25');
    expect(find.text(_notSavedMessage), findsNothing);
  });

  testWidgets(
    'timer entries wait for another save and apply without resubmitting',
    (tester) async {
      final db = GatedDatabase(NativeDatabase.memory());
      final h = await pumpTimerSettingsPage(tester, database: db);
      await _openSettings(tester);
      final settings = h.services.settings;
      final runThrough = settings.raidTimers.runThroughSeconds;
      final mode = h.services.catalog.mode;
      final reputation = settings.raidTimers.fenceReputationFor(mode);
      final gate = db.saveGate = Completer<void>();
      await tester.runAsync(() async {
        unawaited(settings.setThemeChoice(ThemeChoice.light));
        await db.saveEntered.future;
      });
      try {
        await _enterAndSubmit(tester, _runThrough, '8:00');
        await _enterAndSubmit(tester, _reputation, '2.50');
        expect(tester.widget<TextField>(_runThrough).controller!.text, '8:00');
        expect(settings.raidTimers.runThroughSeconds, runThrough);
        expect(settings.raidTimers.fenceReputationFor(mode), reputation);
      } finally {
        db.saveGate = null;
        await tester.runAsync(() async {
          gate.complete();
          await settings.writesSettled;
        });
      }
      await tester.pumpAndSettle();
      expect(find.text(_notSavedMessage), findsNothing);
      expect(settings.raidTimers.runThroughSeconds, 480);
      expect(settings.raidTimers.fenceReputationFor(mode), 2.5);
    },
  );

  testWidgets('timer switches are saved', (tester) async {
    final h = await pumpTimerSettingsPage(tester);
    await _openSettings(tester);
    for (final (label, read) in <(String, bool Function())>[
      ('Time in raid', () => h.services.settings.raidTimers.showTimeInRaid),
      ('Run-through', () => h.services.settings.raidTimers.showRunThrough),
      ('Scav cooldown', () => h.services.settings.raidTimers.showScavCooldown),
      ('Show raid timers', () => h.services.settings.raidTimers.enabled),
    ]) {
      // The whole row is the switch, so pressing the name turns it off.
      final name = find.text(label);
      await tester.ensureVisible(name);
      await tester.pumpAndSettle();
      await tester.runAsync(() => tester.tap(name));
      await pumpUntil(tester, () => !read());
    }
    final stored = await tester.runAsync(h.services.database.readSettings);
    expect(stored!.settings.raidTimers.enabled, isFalse);
    expect(stored.settings.raidTimers.showScavCooldown, isFalse);
  });
}

Future<M1Harness> _noModePage(WidgetTester tester) async {
  final h = await pumpTimerSettingsPage(tester, mode: GameMode.unknown);
  expect(h.services.catalog.mode, GameMode.unknown);
  await _openSettings(tester);
  await tester.ensureVisible(_reputation);
  await tester.pumpAndSettle();
  return h;
}
