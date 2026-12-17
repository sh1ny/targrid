import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/data/release_awareness_store.dart';
import 'package:targrid/domain/settings.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/settings/settings_page.dart';

import '../support/m1_harness.dart';
import '../support/m1_widget_harness.dart';
import '../support/pump_async.dart';
import '../support/real_fonts.dart';
import '../support/rendered_text_style.dart';

const _installedText = 'Map details stay open after changing views.';
const _channel = MethodChannel('blackgrid/release_page');
Finder _key(String key) => find.byKey(Key(key));
final _rail = _key('nav-whatsNew');
final _close = _key('whats-new-close');
final _dot = _key('whats-new-unread');
final _dialog = _key('whats-new-dialog');

Future<M1Harness> _pumpRelease(
  WidgetTester tester, {
  bool optedIn = false,
  bool unread = false,
  Size size = const Size(960, 720),
  double scale = 1,
  String? notes = _installedText,
  Future<String?> Function(String)? loadNotes,
  Future<String?> Function(Future<void>)? check,
}) async {
  final db = (await tester.runAsync(() async {
    final db = BlackgridDatabase(NativeDatabase.memory());
    if (optedIn) await db.saveSettings(AppSettings(), updateConsent: true);
    if (unread) await SqliteReleaseAwarenessStore(db).markNotesRead('0.11.0');
    return db;
  }))!;
  final h = await pumpM1(
    tester,
    size: size,
    scale: scale,
    database: db,
    releaseAppVersion: '0.12.0+500',
    checkLatestRelease: check ?? (_) async => 'v0.13.0',
    loadReleaseNotes: loadNotes ?? (_) async => notes,
  );
  final releases = h.services.releaseAwareness;
  bool ready() =>
      (loadNotes != null || releases.notesLoaded) &&
      (!optedIn || releases.availableTag != null);
  if (!ready()) {
    final loaded = Completer<void>();
    void listener() {
      if (ready() && !loaded.isCompleted) loaded.complete();
    }

    releases.addListener(listener);
    await pumpUntilComplete(tester, () => loaded.future);
    releases.removeListener(listener);
  }
  return h;
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(_rail);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

List<MethodCall> _browser(WidgetTester tester, {bool fail = false}) {
  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    calls.add(call);
    if (fail) throw PlatformException(code: 'launch_failed');
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  return calls;
}

void main() {
  testWidgets(
    'Installed notes render locally and the index opens only on click',
    (tester) async {
      final launches = _browser(tester);
      await _pumpRelease(
        tester,
        notes: 'Added:\n- **Fast maps** with `offline` notes.\n- [A reference](https://example.invalid/a)',
      );
      await _open(tester);
      expect(find.text("What's new in 0.12.0"), findsOneWidget);
      expect(find.text('Added'), findsOneWidget);
      final bullet = find.text('Fast maps with offline notes.');
      expect(bullet, findsOneWidget);
      final span = tester.widget<Text>(bullet).textSpan! as TextSpan;
      final code = span.children!.whereType<TextSpan>().singleWhere(
        (child) => child.text == 'offline',
      );
      expect(code.style!.fontFamily, EmberType.mono.fontFamily);
      expect(code.style!.fontFamilyFallback, contains('Consolas'));
      expect(find.text('A reference'), findsOneWidget);
      expect(launches, isEmpty);
      await tester.tap(find.text('All release notes'));
      await tester.pumpAndSettle();
      expect(launches.single.method, 'openReleaseIndex');
      expect(launches.single.arguments, isNull);
      expect(_close.hitTestable(), findsOneWidget);
    },
  );

  testWidgets('New shows installed notes while checks are off', (tester) async {
    var requests = 0;
    await _pumpRelease(
      tester,
      check: (_) async {
        requests++;
        return null;
      },
    );
    final tooltip = find.ancestor(of: _rail, matching: find.byType(Tooltip));
    expect(tester.widget<Tooltip>(tooltip).message, "What's new");
    await _open(tester);
    expect(find.text(_installedText), findsOneWidget);
    expect(find.textContaining('is available'), findsNothing);
    expect(requests, 0);
  });

  testWidgets(
    'A refused release index launch leaves the installed notes open',
    (tester) async {
      final launches = _browser(tester, fail: true);
      await _pumpRelease(tester);
      await _open(tester);
      await tester.tap(find.text('All release notes'));
      await tester.pumpAndSettle();
      expect(launches.single.method, 'openReleaseIndex');
      expect(find.text("Couldn't open all release notes."), findsOneWidget);
      expect(find.text(_installedText), findsOneWidget);
      expect(_close.hitTestable(), findsOneWidget);
    },
  );

  testWidgets('Only Open release page launches', (tester) async {
    final launches = _browser(tester);
    await _pumpRelease(tester, optedIn: true);
    await _open(tester);
    expect(find.text(_installedText), findsOneWidget);
    expect(find.text('Version 0.13.0 is available'), findsOneWidget);
    expect(launches, isEmpty);
    await tester.tap(find.text('Open release page'));
    await tester.pumpAndSettle();
    expect(launches.single.method, 'openReleasePage');
    expect(launches.single.arguments, [0, 13, 0]);
    expect(_dialog, findsOneWidget);
  });

  testWidgets(
    'Missing notes and a refused browser launch keep Close available',
    (tester) async {
      final launches = _browser(tester, fail: true);
      await _pumpRelease(tester, optedIn: true, notes: null);
      await _open(tester);
      expect(
        find.text('Release notes are not available for this build.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Open release page'));
      await tester.pumpAndSettle();
      expect(launches, hasLength(1));
      expect(find.text("Couldn't open the release page."), findsOneWidget);
      expect(_close.hitTestable(), findsOneWidget);
    },
  );

  testWidgets('Only visible installed notes clear the Ink dot', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = await _pumpRelease(tester, unread: true);
    final controller = h.services.releaseAwareness;
    expect(_dot, findsOneWidget);
    expect(tester.getSize(_dot), const Size(6, 6));
    expect(
      (tester.widget<DecoratedBox>(_dot).decoration as BoxDecoration).color,
      tester.element(_rail).ember.ink,
    );
    expect(tester.getSemantics(_rail).value, 'Unread release notes');
    semantics.dispose();
    final acknowledged = Completer<void>();
    void listener() {
      if (!controller.hasUnreadNotes && !acknowledged.isCompleted) {
        acknowledged.complete();
      }
    }

    controller.addListener(listener);
    await _open(tester);
    await pumpUntilComplete(tester, () => acknowledged.future);
    controller.removeListener(listener);
    expect(find.text(_installedText), findsOneWidget);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(_dot, findsNothing);
    final profile = await tester.runAsync(
      () => SqliteReleaseAwarenessStore(h.db).read(),
    );
    expect(profile!.readVersion, '0.12.0');
  });

  testWidgets('Dismissing before notes load does not mark them read', (
    tester,
  ) async {
    final pending = Completer<String?>();
    final h = await _pumpRelease(
      tester,
      unread: true,
      loadNotes: (_) => pending.future,
    );
    await _open(tester);
    expect(find.text(_installedText), findsNothing);
    await tester.tap(_close);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      pending.complete(_installedText);
    });
    await tester.pumpAndSettle();
    expect(_dot, findsOneWidget);
    final profile = await tester.runAsync(
      () => SqliteReleaseAwarenessStore(h.db).read(),
    );
    expect(profile!.readVersion, '0.11.0');
  });

  testWidgets(
    'Activate New by pointer and keyboard without changing the current area',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpRelease(tester);
      await tester.tap(_key('nav-scanner'));
      await tester.pumpAndSettle();
      for (final keyboard in [false, true]) {
        if (keyboard) {
          await _press(tester, LogicalKeyboardKey.end);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await _press(tester, LogicalKeyboardKey.enter);
        } else {
          await _open(tester);
        }
        expect(_dialog, findsOneWidget);
        await _press(tester, LogicalKeyboardKey.escape);
        expect(
          tester.getSemantics(_key('nav-scanner')).flagsCollection.isSelected,
          Tristate.isTrue,
        );
        expect(
          tester.getSemantics(_rail).flagsCollection.isSelected,
          Tristate.isFalse,
        );
      }
      semantics.dispose();
    },
  );

  testWidgets(
    'Close and Escape return to New from the workspace and Settings',
    (tester) async {
      await _pumpRelease(tester);
      await _open(tester);
      await tester.tap(_close);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'New');
      await tester.tap(_key('nav-settings'));
      await tester.pumpAndSettle();
      await _open(tester);
      await _press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'New');
    },
  );

  testWidgets('Modal keys and traversal never activate the covered workspace', (
    tester,
  ) async {
    await _pumpRelease(tester, optedIn: true);
    final scrim = _key('inspector-scrim');
    await tester.tap(_key('inspector-toggle'));
    await tester.pumpAndSettle();
    expect(scrim, findsOneWidget);
    await _open(tester);
    expect(
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<AlertDialog>(),
      isNotNull,
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await _press(tester, LogicalKeyboardKey.slash);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(_key('command-palette'), findsNothing);
    expect(_key('shortcuts-sheet'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await _press(tester, LogicalKeyboardKey.tab);
      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<AlertDialog>(),
        isNotNull,
      );
    }
    await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_dialog, findsNothing);
    expect(scrim, findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'New');
  });

  testWidgets('New is not a command palette action', (tester) async {
    await _pumpRelease(tester);
    await tester.tap(_key('top-search-opener'));
    await tester.pumpAndSettle();
    await tester.enterText(_key('palette-query'), 'New');
    await tester.pumpAndSettle();
    expect(_key('command-palette'), findsOneWidget);
    expect(_key('palette-row-commands-whatsNew'), findsNothing);
    await _press(tester, LogicalKeyboardKey.enter);
    expect(_dialog, findsNothing);
  });

  for (final room in Brightness.values) {
    for (final (size, scale) in [
      (const Size(960, 720), 1.0),
      (const Size(1081, 720), 1.0),
      (const Size(1920, 1080), 1.0),
      (const Size(1081, 720), 1.5),
    ]) {
      testWidgets(
        'Real-font release dialog stays usable at $size ($room, $scale)',
        (tester) async {
          await tester.runAsync(loadRealFonts);
          tester.platformDispatcher.platformBrightnessTestValue = room;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _pumpRelease(
            tester,
            size: size,
            scale: scale,
            optedIn: true,
            notes:
                '$_installedText\n\nAdded:\n${List.filled(50, '- A change with enough words to wrap when the text is enlarged.').join('\n')}',
          );
          await tester.tap(_key('nav-settings'));
          await tester.pumpAndSettle();
          expect(
            _key('check-for-updates-switch').hitTestable(),
            findsOneWidget,
          );
          expect(
            renderedTextStyle(
              tester,
              find.text('Check for updates'),
            ).fontFamily,
            'Geist',
          );
          await _press(tester, LogicalKeyboardKey.escape);
          await _open(tester);
          expect(Theme.of(tester.element(_dialog)).brightness, room);
          expect(_close.hitTestable(), findsOneWidget);
          expect(find.text('Open release page').hitTestable(), findsOneWidget);
          expect(
            renderedTextStyle(
              tester,
              find.text("What's new in 0.12.0"),
            ).fontFamily,
            'Literata',
          );
          expect(
            renderedTextStyle(
              tester,
              find.textContaining(_installedText),
            ).fontFamily,
            'Geist',
          );
          expect(
            renderedTextStyle(
              tester,
              find.text('Open release page'),
            ).fontFamily,
            'Geist',
          );
          final scroll = find.descendant(
            of: _dialog,
            matching: find.byType(Scrollable),
          );
          await tester.drag(scroll, const Offset(0, -180));
          await tester.pumpAndSettle();
          expect(
            tester.state<ScrollableState>(scroll).position.pixels,
            greaterThan(0),
          );
          expect(_close.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
