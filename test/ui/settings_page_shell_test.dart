import 'package:targrid/ui/ember/ember_segments.dart';

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;

import 'package:drift/native.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/app.dart';
import 'package:targrid/ui/scanner_screen.dart';
import 'package:targrid/ui/quests/quests_screen.dart';
import 'package:targrid/ui/settings/settings_page.dart';
import 'package:targrid/ui/settings/settings_section.dart';
import 'package:targrid/ui/map_workspace.dart';
import 'package:targrid_progress/targrid_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/m1_widget_harness.dart';
import '../support/map_widget_harness.dart';
import '../support/quest_shell_fixture.dart';
import '../support/quest_test_rig.dart';
import '../support/raid_timer_support.dart';
import 'support/progress_read_failing_database.dart';
import 'support/scan_ui_support.dart';
import '../support/pump_async.dart';

/// The synthetic folder the commit tests save, which watchers can bind to
/// without touching the machine.
const _folder = 'C:/blackgrid-synthetic-missing/screenshots';

Finder get _settingsAction => find.byKey(const Key('nav-settings'));

Finder get _page => find.byType(SettingsPage);

Finder _title(SettingsSection section) =>
    find.byKey(Key('settings-title-${section.name}'));

Finder _navSection(SettingsSection section) =>
    find.byKey(Key('settings-nav-${section.name}'));

class _SeasonalCatalogGate extends BlackgridDatabase {
  _SeasonalCatalogGate() : super(NativeDatabase.memory());

  final entered = Completer<void>();
  final released = Completer<void>();

  @override
  Future<CatalogSnapshot?> loadCatalog(GameMode mode) async {
    if (mode == GameMode.seasonal && !entered.isCompleted) {
      entered.complete();
      await released.future;
    }
    return super.loadCatalog(mode);
  }

  void release() {
    if (!released.isCompleted) released.complete();
  }
}

Future<void> _whenModeChanges(Listenable session, bool Function() ready) {
  final reached = Completer<void>();
  void changed() {
    if (!ready()) return;
    session.removeListener(changed);
    reached.complete();
  }

  session.addListener(changed);
  changed();
  return reached.future;
}

Finder _back(String area) => find.widgetWithText(TextButton, 'Back to $area');

Finder get _topBar => find.byKey(const Key('shell-top-bar'));

Finder get _statusBar => find.byKey(const Key('shell-status-bar'));

Finder get _answerStrip => find.byKey(const Key('answer-strip'));

Future<void> _open(WidgetTester tester) async {
  final services = tester
      .widget<BlackgridApp>(find.byType(BlackgridApp))
      .services;
  await tester.runAsync(() async {
    await tester.tap(_settingsAction);
    await tester.pumpAndSettle();
  });
  await pumpUntilComplete(tester, () => services.localProgress.settled);
  await tester.pumpAndSettle();
  expect(_page, findsOneWidget, reason: 'the Settings action opens the page');
}

Future<void> _openFromStatus(WidgetTester tester, String key) async {
  final services = tester
      .widget<BlackgridApp>(find.byType(BlackgridApp))
      .services;
  await tester.runAsync(() async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  });
  await pumpUntilComplete(tester, () => services.localProgress.settled);
  await tester.pumpAndSettle();
  expect(_page, findsOneWidget, reason: 'the status item opens the page');
}

Future<void> _escape(WidgetTester tester) async {
  // A commit that saves a folder binds watchers, which need the real zone.
  await tester.runAsync(() => tester.sendKeyEvent(LogicalKeyboardKey.escape));
  await tester.pumpAndSettle();
}

bool _inView(WidgetTester tester, Finder target) {
  final rect = tester.getRect(target);
  final page = tester.getRect(_page);
  return rect.top >= page.top && rect.bottom <= page.bottom;
}

bool _holdsFocus(WidgetTester tester, Finder title) =>
    Focus.of(tester.element(title)).hasPrimaryFocus;

Future<void> _expandDiagnostics(WidgetTester tester) async {
  final toggle = find.byKey(const Key('settings-diagnostics-toggle'));
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
  expect(find.text('Map inputs'), findsOneWidget);
}

void main() {
  for (final fromGeneral in [false, true]) {
    for (final withReport in [false, true]) {
      testWidgets(
        '${fromGeneral ? 'General' : 'Top bar'} clears a saved pick ${withReport ? 'with' : 'without'} a known log mode',
        (tester) async {
          final root = await tester.runAsync(
            () =>
                Directory.systemTemp.createTemp('targrid-mode-choice-widget-'),
          );
          addTearDown(() => root!.delete(recursive: true));
          final db = fromGeneral && withReport ? _SeasonalCatalogGate() : null;
          final h = await pumpM1(
            tester,
            database: db,
            size: const Size(960, 720),
            mode: withReport ? GameMode.unknown : GameMode.pvp,
            clock: () => DateTime(2026, 10, 8),
          );
          if (db != null) addTearDown(db.release);
          final services = h.services;
          File? application;
          if (withReport) {
            await tester.runAsync(() async {
              final folder = await Directory(
                '${root!.path}/log_2026.10.07_00-00-00',
              ).create();
              final file = File('${folder.path}/application.log');
              application = file;
              await file.writeAsString(
                '2026-10-07 00:01:00.000|1.0|Info|application|Session mode: Pve\n',
              );
              await services.settings.setMapInputs(gameLogDirectory: root.path);
            });
            await pumpUntilComplete(
              tester,
              () => _whenModeChanges(
                services.mapSession,
                () => services.mapSession.state.modeFromLog,
              ),
            );
          }
          if (fromGeneral) {
            await _open(tester);
            final control = find.byWidgetPredicate(
              (widget) => widget is EmberSegments<GameMode>,
            );
            await tester.runAsync(
              () => tester.tap(
                find.descendant(of: control, matching: find.text('Seasonal')),
              ),
            );
          } else {
            final chip = find.byKey(const Key('top-game-mode'));
            await tester.tap(chip);
            await tester.pumpAndSettle();
            await tester.runAsync(
              () => tester.tap(find.text('Seasonal').hitTestable()),
            );
          }
          await pumpUntilComplete(
            tester,
            () => services.settings.writesSettled,
          );
          expect(services.mapSession.effectiveMode, GameMode.seasonal);
          if (db != null) {
            await pumpUntilComplete(tester, () => db.entered.future);
          } else {
            await tester.pumpAndSettle();
          }
          var reported = withReport ? GameMode.pve : GameMode.unknown;
          if (!fromGeneral) {
            await tester.tap(find.byKey(const Key('top-game-mode')));
            await tester.pumpAndSettle();
          } else if (application case final file?) {
            final seasonalLoad = services.automaticRefreshes;
            await tester.runAsync(
              () => file.writeAsString(
                '2026-10-07 00:01:01.000|1.0|Info|application|Session mode: Regular\n',
                mode: FileMode.append,
                flush: true,
              ),
            );
            await pumpUntilComplete(
              tester,
              () => _whenModeChanges(
                services.mapSession,
                () => services.mapSession.state.modeFromLog,
              ),
            );
            expect(db!.released.isCompleted, isFalse);
            db.release();
            await pumpUntilComplete(tester, () => seasonalLoad);
            await tester.pumpAndSettle();
            reported = GameMode.pvp;
            final control = find.byWidgetPredicate(
              (widget) => widget is EmberSegments<GameMode>,
            );
            expect(
              tester.widget<EmberSegments<GameMode>>(control).selected,
              reported,
            );
            expect(find.text('Not saved. Try again.'), findsNothing);
          }
          await tester.runAsync(() => tester.tap(find.text('Use game log')));
          await pumpUntilComplete(
            tester,
            () => services.settings.writesSettled,
          );
          expect(services.settings.settings.mode, GameMode.unknown);
          await tester.pumpAndSettle();
          expect(services.settings.settings.modePickedAt, isNull);
          expect(services.mapSession.effectiveMode, reported);
          if (fromGeneral) {
            expect(
              tester
                  .widget<TextButton>(
                    find.widgetWithText(TextButton, 'Use game log'),
                  )
                  .onPressed,
              isNull,
            );
          } else {
            final chip = find.byKey(const Key('top-game-mode'));
            expect(
              find.descendant(
                of: chip,
                matching: find.text(withReport ? 'PvE' : 'Unknown'),
              ),
              findsOneWidget,
            );
            await tester.tap(chip);
            await tester.pumpAndSettle();
            final clear = find.ancestor(
              of: find.text('Use game log'),
              matching: find.byWidgetPredicate(
                (widget) => widget is PopupMenuItem<GameMode>,
              ),
            );
            expect(
              tester.widget<PopupMenuItem<GameMode>>(clear).enabled,
              isFalse,
            );
          }
        },
      );
    }
  }

  testWidgets(
    'Shortcuts and Diagnostics remain selected at clamped positions',
    (tester) async {
      await pumpM1(tester, size: const Size(960, 720));
      final semantics = tester.ensureSemantics();
      try {
        await _open(tester);
        for (final section in [
          SettingsSection.shortcuts,
          SettingsSection.diagnostics,
        ]) {
          final destination = _navSection(section);
          await tester.tap(destination);
          await tester.pumpAndSettle();
          expect(
            tester.getSemantics(destination).flagsCollection.isSelected,
            Tristate.isTrue,
          );
          expect(_title(section), findsOneWidget);
        }
        final scroll = tester
            .widget<SingleChildScrollView>(
              find.byKey(const Key('settings-content-scroll')),
            )
            .controller!;
        final focus = FocusManager.instance.primaryFocus;
        final gameFiles = tester.renderObject(
          _title(SettingsSection.gameFiles),
        );
        final viewport = RenderAbstractViewport.of(gameFiles);
        scroll.jumpTo(viewport.getOffsetToReveal(gameFiles, 0).offset);
        await tester.pumpAndSettle();
        expect(
          tester
              .getSemantics(_navSection(SettingsSection.gameFiles))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        expect(FocusManager.instance.primaryFocus, same(focus));
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        expect(
          tester
              .getSemantics(_navSection(SettingsSection.general))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
      } finally {
        semantics.dispose();
      }
    },
  );
  testWidgets(
    'keyboard focus scroll updates the sidebar without taking focus',
    (tester) async {
      await pumpM1(tester, size: const Size(960, 500));
      await _open(tester);
      final content = tester.widget<SingleChildScrollView>(
        find.byKey(const Key('settings-content-scroll')),
      );
      final itemData = tester.renderObject(_title(SettingsSection.itemData));
      final threshold = RenderAbstractViewport.of(itemData)
          .getOffsetToReveal(itemData, 0)
          .offset;
      final semantics = tester.ensureSemantics();
      try {
        final position = content.controller!.position;
        expect(position.pixels, lessThan(threshold));
        for (var tabs = 0; tabs < 60 && position.pixels < threshold; tabs++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
        }
        expect(position.pixels, greaterThanOrEqualTo(threshold));
        expect(
          tester
              .getSemantics(_navSection(SettingsSection.itemData))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        final focused = FocusManager.instance.primaryFocus!.context!;
        expect(
          focused.findAncestorWidgetOfExactType<SingleChildScrollView>()?.key,
          const Key('settings-content-scroll'),
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('Settings version and Flutter title name Targrid', (
    tester,
  ) async {
    await pumpMapFixture(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Targrid',
    );
    expect(find.text('TARGRID'), findsOneWidget);

    await _open(tester);
    expect(
      find.text('The version of Targrid you are running.'),
      findsOneWidget,
    );
  });

  testWidgets('settings-page: Open and go back', (tester) async {
    final h = await pumpMapFixture(tester);
    await tester.runAsync(() => h.services.settings.setMap('thelab'));
    await tester.pumpAndSettle();
    final workspace = tester.element(find.byType(MapWorkspace));
    final selected = h.services.maps.selectedMapId;
    expect(selected, 'thelab');

    await _open(tester);
    expect(_topBar, findsOneWidget);
    expect(_statusBar, findsOneWidget);
    expect(_answerStrip, findsNothing);
    expect(find.byType(MapWorkspace), findsNothing);

    await tester.tap(_back('Map'));
    await tester.pumpAndSettle();

    expect(_page, findsNothing);
    expect(_topBar, findsOneWidget);
    expect(_statusBar, findsOneWidget);
    expect(_answerStrip, findsNothing);
    expect(find.byKey(const Key('map-answer-card')), findsNothing);
    expect(tester.element(find.byType(MapWorkspace)), same(workspace));
    expect(h.services.maps.selectedMapId, selected);
  });

  testWidgets('settings-page: Inspector hidden while open', (tester) async {
    await pumpM1(tester, size: const Size(1660, 870));
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    if (find.byKey(const Key('shell-inspector')).evaluate().isEmpty) {
      await tester.tap(find.byKey(const Key('inspector-toggle')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('shell-inspector')), findsOneWidget);

    await _open(tester);
    expect(find.byKey(const Key('shell-inspector')), findsNothing);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('inspector-toggle')))
          .onPressed,
      isNull,
    );

    await _escape(tester);

    expect(_page, findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(find.byKey(const Key('shell-inspector')), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('inspector-toggle')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('settings-page: Switch area from Settings', (tester) async {
    await pumpM1(tester);
    await _open(tester);
    expect(find.byType(ScannerScreen), findsNothing);

    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();

    expect(_page, findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(find.byType(MapWorkspace), findsNothing);
  });

  testWidgets('settings-page: Choose the area Settings was opened from', (
    tester,
  ) async {
    await pumpM1(tester);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.byType(ScannerScreen), findsNothing);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(
      tester.getSemantics(_settingsAction).flagsCollection.isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.byKey(const Key('nav-scanner')))
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );

    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();

    expect(_page, findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(find.byType(MapWorkspace), findsNothing);

    await tester.tap(find.byKey(const Key('nav-quests')));
    await tester.pumpAndSettle();
    await _open(tester);
    expect(find.byType(QuestsScreen), findsNothing);
    expect(
      tester.getSemantics(_settingsAction).flagsCollection.isSelected,
      Tristate.isTrue,
    );
    await tester.tap(find.byKey(const Key('nav-quests')));
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(find.byType(QuestsScreen), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('settings-page: Back to Quests', (tester) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: [CatalogTraderLevels(id: 'mechanic', name: 'Mechanic')],
        tasks: [
          CatalogTask(
            id: 'gunsmith',
            name: 'Gunsmith Part 1',
            traderId: 'mechanic',
          ),
        ],
      ),
    );
    await tester.tap(find.byKey(const Key('nav-quests')));
    await tester.pumpAndSettle();
    h.services.questTree.chooseQuest('gunsmith');
    await tester.pumpAndSettle();
    await _open(tester);
    await tester.tap(_back('Quests'));
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(find.byType(QuestsScreen), findsOneWidget);
    expect(h.services.questTree.currentTrader?.name, 'Mechanic');
    expect(h.services.questTree.selectedId, 'gunsmith');
  });

  testWidgets('settings-page: Item search from Settings', (tester) async {
    final h = await pumpM1(tester);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    await _open(tester);
    final item = h.services.catalog.snapshot!.items['item-a']!;

    await tester.tap(find.byKey(const Key('top-search-opener')));
    await tester.pumpAndSettle();
    final search = find.byKey(const Key('palette-query'));
    await tester.enterText(search, 'item-a');
    await tester.pumpAndSettle();
    expect(_page, findsOneWidget, reason: 'typing alone does not close it');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(h.services.selection.selectedId, 'item-a');
    expect(_page, findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(
      find.descendant(of: _answerStrip, matching: find.text(item.name)),
      findsOneWidget,
    );
  });

  testWidgets('settings-page: Escape with an unsaved invalid edit', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    final before = h.services.settings.raidTimers.runThroughSeconds;
    await _open(tester);
    final field = find.byKey(
      const ValueKey('commit-field-Run-through length (m:ss)'),
    );
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, '0:30');

    await _escape(tester);

    expect(_page, findsNothing);
    expect(h.services.settings.raidTimers.runThroughSeconds, before);
    expect(h.services.settings.error, isNull);
  });

  testWidgets('settings-page: Map keys while Settings is open', (tester) async {
    final h = await pumpMapFixture(tester);
    h.services.maps.setSelectedMarker('ground-exit');
    await tester.pumpAndSettle();
    final selected = h.services.maps.selectedMarkerProjection;
    expect(selected, isNotNull, reason: 'a marker is selected');
    final workspace = tester.element(find.byType(MapWorkspace));
    await _open(tester);

    for (final key in [
      LogicalKeyboardKey.keyN,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.delete,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(_page, findsOneWidget, reason: '$key leaves Settings open');
      expect(find.byType(Dialog), findsNothing, reason: '$key');
      expect(find.byType(BottomSheet), findsNothing, reason: '$key');
    }
    await _escape(tester);

    expect(_page, findsNothing);
    expect(tester.element(find.byType(MapWorkspace)), same(workspace));
    expect(
      h.services.maps.selectedMarkerProjection?.marker.id,
      selected!.marker.id,
    );
  });

  testWidgets('settings-page: Escape with a valid edit', (tester) async {
    final h = await pumpM1(tester);
    await _open(tester);
    final toggle = find.byKey(const Key('type-folder-screenshots'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Screenshot folder');
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, _folder);

    await _escape(tester);
    await pumpUntil(
      tester,
      () => h.services.settings.settings.screenshotDirectory == _folder,
    );

    expect(_page, findsNothing);
    final stored = (await tester.runAsync(h.services.database.readSettings))!;
    expect(stored.settings.screenshotDirectory, _folder);
  });

  testWidgets('settings-page: Scan while Settings is open', (tester) async {
    final ports = ScreenshotScanPorts();
    final h = await pumpM1(tester, scanPorts: ports);
    final shots = h.createTempDirectory('settings-open-scan-');
    await _open(tester);

    await tester.runAsync(
      () => publishScreenshotScan(
        h.services,
        ports,
        shots,
        text: 'Alternative component',
      ),
    );
    await tester.pumpAndSettle();

    final accepted = h.services.scans.latest;
    expect(accepted, isNotNull);
    expect(_page, findsOneWidget);
    await tester.tap(_back('Map'));
    await tester.pumpAndSettle();

    expect(_page, findsNothing);
    final item = h.services.catalog.snapshot!.items[accepted!.itemId]!;
    expect(
      find.descendant(
        of: find.byKey(const Key('map-answer-card')),
        matching: find.text(item.name),
      ),
      findsOneWidget,
    );
  });

  testWidgets('settings-page: Settings action while open', (tester) async {
    await pumpM1(tester);
    await _openFromStatus(tester, 'status-progress');
    final progress = _title(SettingsSection.localProgress);
    final position = tester.getTopLeft(progress);
    expect(_inView(tester, progress), isTrue);

    await tester.tap(_settingsAction);
    await tester.pumpAndSettle();

    expect(_page, findsOneWidget);
    expect(tester.getTopLeft(progress), position);
    expect(_holdsFocus(tester, progress), isTrue);
  });

  testWidgets('settings-page: Status bar Progress', (tester) async {
    await pumpM1(tester);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();

    await _openFromStatus(tester, 'status-progress');

    final progress = _title(SettingsSection.localProgress);
    expect(_inView(tester, progress), isTrue);
    expect(_holdsFocus(tester, progress), isTrue);
    await tester.tap(_back('Scanner'));
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
  });

  testWidgets('settings-page: Already open', (tester) async {
    await pumpM1(tester);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    await _open(tester);
    await tester.tap(find.byKey(const Key('settings-nav-raidTimers')));
    await tester.pumpAndSettle();
    final itemData = _title(SettingsSection.itemData);
    expect(_inView(tester, itemData), isFalse);

    await tester.tap(find.byKey(const Key('status-item-data')));
    await tester.pumpAndSettle();

    expect(_page, findsOneWidget);
    expect(_inView(tester, itemData), isTrue);
    expect(_holdsFocus(tester, itemData), isTrue);
    expect(_back('Scanner'), findsOneWidget);
    await tester.tap(_back('Scanner'));
    await tester.pumpAndSettle();
    expect(find.byType(ScannerScreen), findsOneWidget);
  });

  testWidgets('settings-page: Reopen', (tester) async {
    await pumpM1(tester);
    await _open(tester);
    await _expandDiagnostics(tester);

    await tester.tap(_back('Map'));
    await tester.pumpAndSettle();
    await _open(tester);

    expect(find.text('Map inputs'), findsNothing);
  });

  testWidgets('settings-page: Open at a section', (tester) async {
    await pumpM1(tester);

    await _openFromStatus(tester, 'status-progress');

    expect(_inView(tester, _title(SettingsSection.localProgress)), isTrue);
    expect(find.text('Map inputs'), findsNothing);
  });

  testWidgets('settings-diagnostics: Local progress error stays reachable', (
    tester,
  ) async {
    await pumpM1(tester, database: ProgressReadFailingDatabase());
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    final status = find.byKey(const Key('status-progress'));
    expect(
      find.descendant(of: status, matching: find.text('Progress unavailable')),
      findsOneWidget,
    );

    await _openFromStatus(tester, 'status-progress');

    final title = _title(SettingsSection.localProgress);
    expect(_inView(tester, title), isTrue);
    expect(
      find.descendant(
        of: find.byKey(const Key('settings-local-progress')),
        matching: find.textContaining(ProgressReadFailingDatabase.failure),
      ),
      findsWidgets,
    );
  });
}
