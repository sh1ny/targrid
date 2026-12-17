import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/map_session_controller.dart';
import 'package:targrid/application/settings_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/game_folder_probe.dart';
import 'package:targrid/ui/settings/game_files_settings.dart';
import 'package:targrid/ui/settings/game_folder_checks.dart';

final class _Bindings extends MapSessionController {
  _Bindings(SettingsController settings) : super(settings: settings);

  @override
  GameFolderBinding logFolder = (revision: 0, path: null, failed: false);

  void logs(String? path, {bool failed = false}) {
    logFolder = (revision: logFolder.revision + 1, path: path, failed: failed);
    notifyListeners();
  }
}

const _empty = (status: GameFolderStatus.found, newest: null);
const _unreadable = (status: GameFolderStatus.unreadable, newest: null);

Future<_Bindings> _bindings(WidgetTester tester) async {
  final (session, settings, db) = (await tester.runAsync(() async {
    final db = BlackgridDatabase(NativeDatabase.memory());
    final settings = SettingsController(db);
    return (_Bindings(settings), settings, db);
  }))!;
  addTearDown(() async {
    await session.close();
    settings.dispose();
    await db.close();
  });
  return session;
}

void main() {
  testWidgets(
    'a retired scan cannot replace the new binding; rechecks retain the result',
    (tester) async {
      final session = await _bindings(tester);
      final calls =
          <
            ({
              String path,
              bool Function() cancelled,
              Completer<GameFolderCheck> result,
            })
          >[];
      final checks = GameFolderChecks(
        session,
        check: (path, _, cancelled) {
          final result = Completer<GameFolderCheck>();
          calls.add((path: path, cancelled: cancelled, result: result));
          return result.future;
        },
      );
      GameFolderView logs() => checks.view(GameFolderKind.logs);
      try {
        expect(logs().path, isNull);
        expect(logs().check.status, GameFolderStatus.checking);
        expect(calls, isEmpty);
        expect(checks.needsAttention, isFalse);

        session.logs('first');
        expect(logs().path, 'first');
        expect(logs().check.status, GameFolderStatus.checking);
        session.logs('second');
        expect(calls.map((call) => call.path), ['first', 'second']);
        expect(calls.first.cancelled(), isTrue);
        expect(logs().path, 'second');
        expect(logs().check.status, GameFolderStatus.checking);
        expect(checks.needsAttention, isFalse);
        final newest = DateTime.utc(2026, 12, 16, 11);
        calls[1].result.complete((
          status: GameFolderStatus.found,
          newest: newest,
        ));
        await tester.pump();
        calls[0].result.complete(_unreadable);
        await tester.pump();
        expect(logs().path, 'second');
        expect(logs().check, (status: GameFolderStatus.found, newest: newest));
        expect(checks.needsAttention, isFalse);

        var displayedChecking = false;
        checks.addListener(
          () => displayedChecking |=
              logs().check.status == GameFolderStatus.checking,
        );
        await tester.pump(const Duration(minutes: 1));
        expect(calls.map((call) => call.path), ['first', 'second', 'second']);
        expect(logs().check.newest, newest);
        calls.last.result.complete(_empty);
        await tester.pump();
        expect(logs().check, _empty);
        expect(displayedChecking, isFalse);
      } finally {
        checks.dispose();
      }
    },
  );

  testWidgets('a pending or unreadable binding reports the right status', (
    tester,
  ) async {
    final session = await _bindings(tester);
    final scan = Completer<GameFolderCheck>();
    final checks = GameFolderChecks(session, check: (_, _, _) => scan.future);
    final row = find.byKey(const Key('game-folder-logs'));
    Finder inside(Finder child) => find.descendant(of: row, matching: child);
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameFilesSettings(
              checks: checks,
              logs: '',
              screenshots: '',
              readLogs: () => '',
              readScreenshots: () => '',
              followLogs: true,
              cleanUp: false,
              setLogs: (_) async => true,
              setScreenshots: (_) async => true,
              setFollowLogs: (_) async => true,
              setCleanUp: (_) async => true,
            ),
          ),
        ),
      );
      expect(inside(find.text('Checking…')), findsOneWidget);
      expect(checks.needsAttention, isFalse);
      session.logs('readable-path-string');
      await tester.pump();
      expect(inside(find.text('Checking…')), findsOneWidget);
      expect(inside(find.text('readable-path-string')), findsOneWidget);
      scan.complete(_unreadable);
      await tester.pumpAndSettle();
      expect(inside(find.text('Could not read folder')), findsOneWidget);
      expect(inside(find.text('Folder not found')), findsNothing);
      expect(
        inside(find.widgetWithText(OutlinedButton, 'Change')),
        findsOneWidget,
      );
      expect(checks.needsAttention, isTrue);
      session.logs('', failed: true);
      await tester.pump();
      expect(inside(find.text('Could not read folder')), findsOneWidget);
      expect(inside(find.text('readable-path-string')), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      checks.dispose();
    }
  });
}
