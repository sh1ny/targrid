import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/domain/compact_item_quote.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/decision.dart';
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/map_shortcuts.dart';
import 'package:targrid/domain/verdict_reason.dart';
import 'package:targrid/ui/map_screen.dart';
import 'package:targrid/ui/quests/quests_screen.dart';
import 'package:targrid/ui/scanner_screen.dart';
import 'package:targrid/ui/verdict_plate.dart';
import 'package:targrid/ui/item_icon.dart';
import 'package:targrid/ui/trader_badge.dart';

import '../application/support/gated_database.dart';
import '../fixtures/m1/catalog/fixture.dart';
import '../support/fake_item_icon_cache.dart';
import '../support/m1_widget_harness.dart';
import '../support/map_widget_harness.dart';
import '../support/pump_async.dart';

Finder key(String name) => find.byKey(Key(name));
final _palette = key('command-palette');
final _query = key('palette-query');
final _footer = key('palette-all-shortcuts');
Finder _item(String id) => key('palette-row-items-$id');
Finder _command(String id) => key('palette-row-commands-$id');

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> _ctrlK(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await _press(tester, LogicalKeyboardKey.keyK);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
}

Future<void> _open(WidgetTester tester, [String text = '']) async {
  await _ctrlK(tester);
  expect(_palette, findsOneWidget);
  if (text.isNotEmpty) {
    await tester.enterText(_query, text);
    await tester.pumpAndSettle();
  }
}

Future<void> _activate(WidgetTester tester, Finder row) async {
  expect(row.hitTestable(), findsOneWidget);
  await tester.runAsync(() => tester.tap(row));
  await tester.pumpAndSettle();
}

void main() {
  for (final (width, scale) in [(640.0, 1.5), (1660.0, 1.0)]) {
    testWidgets(
      'Full and compact Search open one palette and typing records nothing ($width)',
      (tester) async {
        final h = await pumpM1(tester, size: Size(width, 720), scale: scale);
        await tester.tap(key('top-search-opener'));
        await tester.pumpAndSettle();
        expect(_palette, findsOneWidget);
        expect(
          tester.widget<TextField>(_query).decoration!.hintText,
          'Search items, quests, maps, commands…',
        );
        await tester.enterText(_query, 'item-a');
        await tester.pumpAndSettle();
        expect(_item('item-a'), findsOneWidget);
        expect(h.services.history.rows, isEmpty);
        expect(h.services.selection.selectedId, isNull);
      },
    );
  }

  testWidgets(
    'No result shows one query-aware line and keeps editing available',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _open(tester, 'not a fixture result');
      expect(
        find.text('Nothing matches “not a fixture result”'),
        findsOneWidget,
      );
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_palette, findsOneWidget);
      expect(h.services.history.rows, isEmpty);
      await tester.enterText(_query, 'item-a');
      await tester.pumpAndSettle();
      expect(_item('item-a'), findsOneWidget);
    },
  );

  testWidgets(
    'Empty query shows working commands, keys and keyless destinations only',
    (tester) async {
      await pumpMapFixture(tester, size: const Size(1660, 870));
      await _open(tester);
      expect(key('palette-group-commands'), findsOneWidget);
      expect(key('palette-group-items'), findsNothing);
      for (final (id, cap) in [
        ('map', '1'),
        ('scanner', '2'),
        ('quests', '4'),
        ('settings', ','),
        ('inspector', 'I'),
      ]) {
        expect(
          find.descendant(of: _command(id), matching: find.text(cap)),
          findsOneWidget,
        );
      }
      for (final id in ['stats', 'import']) {
        expect(
          find.descendant(of: _command(id), matching: find.text('Map')),
          findsOneWidget,
        );
      }
      for (final name in ['Market', 'Hideout', 'Loadout', 'Live scan']) {
        expect(
          find.descendant(of: _palette, matching: find.text(name)),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'Arrows wrap and Tab cycles group starts and the footer without leaving the dialog',
    (tester) async {
      await pumpMapFixture(tester);
      await _open(tester, 'shoreline');
      final map = key('palette-row-maps-shoreline');
      expect(map, findsOneWidget);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      expect(tester.widget<Semantics>(map).properties.selected, isTrue);
      await _press(tester, LogicalKeyboardKey.tab);
      final button = tester.widget<TextButton>(_footer);
      expect(button.focusNode!.hasPrimaryFocus, isTrue);
      await _press(tester, LogicalKeyboardKey.tab);
      expect(
        tester.widget<TextField>(_query).focusNode!.hasPrimaryFocus,
        isTrue,
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(
        tester.widget<TextField>(_query).focusNode!.hasPrimaryFocus,
        isTrue,
      );
      expect(tester.widget<Semantics>(map).properties.selected, isTrue);
    },
  );

  testWidgets(
    'Map item selection preserves the overlay and restores the inspector opener',
    (tester) async {
      final h = await pumpMapFixture(tester, size: const Size(960, 720));
      await tester.tap(key('inspector-toggle'));
      await tester.pumpAndSettle();
      final opener = FocusManager.instance.primaryFocus;
      await _open(tester, 'item-a');
      await _activate(tester, _item('item-a'));
      expect(_palette, findsNothing);
      expect(key('inspector-scrim'), findsOneWidget);
      expect(key('map-answer-card'), findsOneWidget);
      expect(h.services.selection.selectedId, 'item-a');
      await pumpUntilComplete(tester, () => h.services.history.load());
      expect(h.services.history.rows.single.itemId, 'item-a');
      expect(FocusManager.instance.primaryFocus, same(opener));
    },
  );

  testWidgets(
    'Recovery over Map’s overlay focuses Item and map data at 960 pixels',
    (tester) async {
      final h = await pumpMapFixture(
        tester,
        size: const Size(960, 720),
        packFails: true,
      );
      await tester.tap(key('inspector-toggle'));
      await tester.pumpAndSettle();
      await _open(tester, 'item-a');
      expect(_item('item-a'), findsOneWidget);
      await _activate(tester, key('palette-row-maps-recover'));
      final title = key('settings-title-itemData');
      expect(title.hitTestable(), findsOneWidget);
      expect(Focus.of(tester.element(title)).hasPrimaryFocus, isTrue);
      expect(h.services.selection.selectedId, isNull);
    },
  );

  testWidgets(
    'Results use Quest Tree, the map hand-pick and the Stats dialog',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _open(tester, 'task-a');
      await _activate(tester, key('palette-row-quests-task-a'));
      expect(find.byType(QuestsScreen), findsOneWidget);
      expect(h.services.questTree.selectedId, 'task-a');
      await _open(tester, 'thelab');
      await _activate(tester, key('palette-row-maps-thelab'));
      await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
      await settleMapFixture(tester, h);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(h.services.settings.settings.followGameLogs, isFalse);
      expect(h.services.maps.selectedMapId, 'thelab');
      await _open(tester, 'Stats');
      await _activate(tester, _command('stats'));
      expect(find.text('PvP stats'), findsOneWidget);
    },
  );

  testWidgets(
    'A quest result closes a covering overlay and focuses its Tree node',
    (tester) async {
      final h = await pumpMapFixture(tester, size: const Size(960, 720));
      await tester.tap(key('inspector-toggle'));
      await tester.pumpAndSettle();
      await _open(tester, 'task-a');
      await _activate(tester, key('palette-row-quests-task-a'));
      expect(key('inspector-scrim'), findsNothing);
      expect(h.services.questTree.focusedId, 'task-a');
      expect(find.byType(QuestsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'A Maps result stays open during another settings write and can run afterward',
    (tester) async {
      final db = GatedDatabase(NativeDatabase.memory());
      final h = await pumpMapFixture(tester, database: db);
      final settings = h.services.settings;
      final gate = db.saveGate = Completer<void>();
      unawaited(settings.setAlertVolume(42));
      try {
        await pumpUntilComplete(tester, () => db.saveEntered.future);
        await _open(tester, 'thelab');
        expect(key('palette-row-maps-thelab'), findsOneWidget);
        await _press(tester, LogicalKeyboardKey.enter);
        expect(_palette, findsOneWidget);
        expect(h.services.maps.selectedMapId, 'shoreline');
      } finally {
        db.saveGate = null;
        gate.complete();
      }
      await pumpUntilComplete(tester, () => settings.writesSettled);
      expect(h.services.maps.selectedMapId, 'shoreline');
      expect(
        tester.widget<TextField>(_query).focusNode!.hasPrimaryFocus,
        isTrue,
      );

      await _press(tester, LogicalKeyboardKey.enter);
      await pumpUntilComplete(tester, () => settings.writesSettled);
      await settleMapFixture(tester, h);
      expect(_palette, findsNothing);
      expect(h.services.maps.selectedMapId, 'thelab');
    },
  );

  for (final fail in [false, true]) {
    testWidgets(
      'A failed map write keeps the current area and a late save preserves newer focus (fail: $fail)',
      (tester) async {
        final db = GatedDatabase(NativeDatabase.memory());
        final h = await pumpMapFixture(tester, database: db);
        await tester.tap(key('nav-quests'));
        await tester.pumpAndSettle();
        if (fail) {
          await tester.runAsync(
            () => db.customStatement(
              "CREATE TRIGGER broken_map BEFORE INSERT ON preferences "
              "BEGIN SELECT RAISE(ABORT, 'fixture write failure'); END",
            ),
          );
        }
        final gate = db.saveGate = Completer<void>();
        try {
          await _open(tester, 'thelab');
          await _activate(tester, key('palette-row-maps-thelab'));
          await pumpUntilComplete(tester, () => db.saveEntered.future);
          if (!fail) {
            await tester.tap(key('nav-scanner'));
            await tester.pumpAndSettle();
            await _open(tester);
          }
        } finally {
          gate.complete();
        }
        await pumpUntilComplete(
          tester,
          () => h.services.settings.writesSettled,
        );
        await settleMapFixture(tester, h);
        if (fail) {
          expect(find.byType(QuestsScreen), findsOneWidget);
          expect(
            find.text(
              'Settings could not be saved. Your previous settings are kept.',
            ),
            findsOneWidget,
          );
          expect(h.services.maps.selectedMapId, 'shoreline');
        } else {
          expect(find.byType(ScannerScreen), findsOneWidget);
          expect(
            tester.widget<TextField>(_query).focusNode!.hasPrimaryFocus,
            isTrue,
          );
          expect(h.services.settings.settings.selectedMap, 'thelab');
        }
      },
    );
  }

  testWidgets(
    'A mode switch retires old item and quest rows without clearing query',
    (tester) async {
      final h = await pumpMapFixture(tester);
      await _open(tester, 'item-a');
      final stale = tester
          .widget<InkWell>(
            find.descendant(
              of: _item('item-a'),
              matching: find.byType(InkWell),
            ),
          )
          .onTap!;
      await tester.runAsync(() => h.services.setMode(GameMode.pve));
      await tester.pumpAndSettle();
      stale();
      await tester.pumpAndSettle();
      expect(_palette, findsOneWidget);
      expect(tester.widget<TextField>(_query).controller!.text, 'item-a');
      expect(h.services.history.rows, isEmpty);
      await tester.runAsync(h.services.catalog.refresh);
      await tester.pumpAndSettle();
      expect(_item('item-a'), findsOneWidget);
    },
  );

  testWidgets(
    'Menu preview and manual confirmation agree after an FIR override',
    (tester) async {
      final h = await pumpM1(
        tester,
        shapeWire: (wire) {
          (wire['hideout']['data'] as Map).clear();
          wire['crafts']['data'] = [];
          wire['barters']['data'] = [];
        },
      );
      final selection = h.services.selection;
      await tester.runAsync(() async {
        await h.progressReady();
        await selection.selectManual(
          h.services.catalog.snapshot!.items['item-a']!,
        );
        selection.setFir(FirState.yes);
      });
      expect(selection.decision!.recommendation, Recommendation.keep);
      await tester.tap(key('nav-scanner'));
      await tester.pumpAndSettle();
      await _open(tester, 'item-a');
      final preview = tester.widget<VerdictPlate>(
        find.descendant(
          of: _item('item-a'),
          matching: find.byType(VerdictPlate),
        ),
      );
      expect(preview.compact, isTrue);
      expect(preview.decision.recommendation, Recommendation.check);
      expect(selection.fir, FirState.yes);
      await _activate(tester, _item('item-a'));
      expect(selection.fir, FirState.unknown);
      expect(
        selection.decision!.recommendation,
        preview.decision.recommendation,
      );
    },
  );

  testWidgets(
    'Mixed-source results render in order with ink matches and correct metadata',
    (tester) async {
      final wire = wireFixture();
      wire['items_en']['data']['item-a Name'] = 'Map component';
      wire['tasks_en']['data']['task-a name'] = 'Map task';
      wire['tasks']['data']['tasks']['task-a']['map'] = 'shoreline';
      await pumpMapFixture(
        tester,
        artwork: false,
        shorelineName: 'Map coast',
        client: MockClient((req) async {
          final value = wire[req.url.pathSegments.last];
          return http.Response(
            jsonEncode(value ?? {}),
            value == null ? 404 : 200,
          );
        }),
      );
      await _open(tester, 'map');
      final tops = [
        for (final group in ['items', 'quests', 'maps', 'commands'])
          tester.getTopLeft(key('palette-group-$group')).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      final quest = key('palette-row-quests-task-a');
      expect(
        find.descendant(of: quest, matching: find.byType(TraderBadge)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quest, matching: find.text('Map coast')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quest, matching: find.text('Map task')),
        findsOneWidget,
      );
      Finder inQuest(Finder child) =>
          find.descendant(of: quest, matching: child);
      final trader = tester
          .widget<TraderBadge>(inQuest(find.byType(TraderBadge)))
          .name;
      final title = tester.getRect(inQuest(find.text('Map task')));
      final traderLabel = tester.getRect(inQuest(find.text(trader)));
      final map = tester.getRect(inQuest(find.text('Map coast')));
      expect(traderLabel.left - title.right, 8);
      expect(tester.getRect(quest).right - map.right, 10);
      expect(
        find.descendant(
          of: _item('item-a'),
          matching: find.byKey(genericItemIconKey),
        ),
        findsOneWidget,
      );
      for (
        var i = 0;
        i < 10 &&
            tester.widget<Semantics>(_item('item-a')).properties.selected !=
                true;
        i++
      ) {
        await _press(tester, LogicalKeyboardKey.arrowDown);
      }
      expect(
        tester.widget<Semantics>(_item('item-a')).properties.selected,
        isTrue,
      );
      await _press(tester, LogicalKeyboardKey.tab);
      expect(tester.widget<Semantics>(quest).properties.selected, isTrue);
    },
  );

  testWidgets(
    'named quest results show initials without acquiring a portrait',
    (tester) async {
      final cache = FakeItemIconCache();
      await pumpM1(
        tester,
        itemIcons: cache,
        shapeWire: (wire) {
          wire['traders']['data']['trader-a']['imageLink'] =
              'https://assets.tarkov.dev/trader-a.png';
          wire['tasks_en']['data']['task-a name'] = 'Portrait errand';
        },
      );
      await _open(tester, 'portrait errand');
      final quest = key('palette-row-quests-task-a');
      expect(
        find.descendant(of: quest, matching: find.text('SA')),
        findsOneWidget,
      );
      expect(cache.traderAcquires, isEmpty);
    },
  );

  testWidgets('Other is not a trader badge', (tester) async {
    await pumpM1(
      tester,
      shapeWire: (wire) {
        wire['traders_en']['data'].remove('trader-a Nickname');
        wire['traders']['data']['trader-a'].remove('name');
        wire['tasks_en']['data']['task-a name'] = 'Portraitless errand';
      },
    );
    await _open(tester, 'portraitless errand');
    final quest = key('palette-row-quests-task-a');
    expect(
      find.descendant(of: quest, matching: find.text('Other')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: quest, matching: find.byType(TraderBadge)),
      findsNothing,
    );
    expect(find.descendant(of: quest, matching: find.text('O')), findsNothing);
  });

  testWidgets(
    'Browsing leaves icon and source clients idle until confirming an item',
    (tester) async {
      final cache = FakeItemIconCache();
      final h = await pumpM1(tester, itemIcons: cache);
      final folder = h.createTempDirectory('palette-icon-');
      final file = File.fromUri(folder.uri.resolve('stored.webp'))
        ..writeAsBytesSync(tinyWebp);
      final a = h.services.catalog.snapshot!.items['item-a']!;
      cache.cached[(a.id, a.iconLink)] = ReadyPicture(file);
      final count = h.requests.length;
      await _open(tester);
      await tester.runAsync(() async {
        await tester.enterText(_query, 'component');
        await tester.pump();
      });
      final image = find.descendant(
        of: _item('item-a'),
        matching: find.byType(Image),
      );
      expect(image, findsOneWidget);
      await tester.runAsync(() async {
        final stream = tester
            .widget<Image>(image)
            .image
            .resolve(createLocalImageConfiguration(tester.element(image)));
        final ready = Completer<void>();
        final listener = ImageStreamListener(
          (_, _) => ready.complete(),
          onError: (error, stack) => ready.completeError(error, stack),
        );
        stream.addListener(listener);
        try {
          await ready.future;
        } finally {
          stream.removeListener(listener);
        }
      });
      await tester.pump();
      expect(
        find.descendant(
          of: _item('item-a'),
          matching: find.byKey(readyItemIconKey),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _item('item-b'),
          matching: find.byKey(genericItemIconKey),
        ),
        findsOneWidget,
      );
      await _press(tester, LogicalKeyboardKey.arrowDown);
      expect(cache.acquires, isEmpty);
      expect(h.requests, hasLength(count));
      await _activate(tester, _item('item-a'));
      expect(cache.acquires, contains((a.id, a.iconLink)));
      expect(h.requests, hasLength(count));
    },
  );

  testWidgets('Retained mode data stays searchable after a refresh fails', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    h.failNetwork = true;
    await tester.runAsync(h.services.catalog.refresh);
    final count = h.requests.length;
    await _open(tester, 'item-a');
    expect(_item('item-a'), findsOneWidget);
    expect(key('palette-row-items-recover'), findsNothing);
    expect(h.requests, hasLength(count));
  });

  testWidgets('Only Scanner shows a verdict reason for the same item', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester);
    await _open(tester, 'item-a');
    final row = _item('item-a');
    final preview = tester.widget<VerdictPlate>(
      find.descendant(of: row, matching: find.byType(VerdictPlate)),
    );
    final quote = CompactItemQuote.fromDecision(preview.decision);
    final why = verdictReason(preview.decision);
    expect(
      find.descendant(of: row, matching: find.text(quote.label)),
      findsOneWidget,
    );
    expect(find.descendant(of: row, matching: find.text(why)), findsNothing);
    await _activate(tester, row);
    final card = key('map-answer-card');
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text(quote.label)),
      findsOneWidget,
    );
    expect(find.descendant(of: card, matching: find.text(why)), findsNothing);
    await tester.tap(key('nav-scanner'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: key('answer-strip'), matching: find.text(why)),
      findsOneWidget,
    );
    expect(h.services.selection.selectedId, 'item-a');
  });

  testWidgets(
    'An unavailable source changes from loading to recovery without hiding matches',
    (tester) async {
      final wire = wireFixture();
      final (entered, release) = (await tester.runAsync(
        () async => (Completer<void>(), Completer<void>()),
      ))!;
      var fail = false;
      final h = await pumpMapFixture(
        tester,
        client: MockClient((req) async {
          if (fail) {
            if (!entered.isCompleted) entered.complete();
            await release.future;
            return http.Response('{}', 503);
          }
          final value = wire[req.url.pathSegments.last];
          return http.Response(
            jsonEncode(value ?? {}),
            value == null ? 404 : 200,
          );
        }),
      );
      fail = true;
      Future<void>? refreshing;
      final coast = key('palette-row-maps-shoreline');
      try {
        await tester.runAsync(() async {
          await h.services.catalog.setMode(GameMode.pve);
          refreshing = h.services.catalog.refresh();
          await entered.future.timeout(const Duration(seconds: 10));
        });
        await _open(tester, 'shoreline');
        expect(find.text('Items are loading'), findsOneWidget);
        expect(key('palette-row-items-recover'), findsNothing);
        expect(coast, findsOneWidget);
      } finally {
        await tester.runAsync(() async {
          release.complete();
          await refreshing?.timeout(const Duration(seconds: 10));
        });
      }
      await tester.pumpAndSettle();
      expect(find.text('Items are loading'), findsNothing);
      expect(key('palette-row-items-recover'), findsOneWidget);
      expect(coast, findsOneWidget);
    },
  );

  testWidgets(
    'Map command uses the committed cap and the same fit action as the toolbar',
    (tester) async {
      final h = await pumpMapFixture(tester);
      final settings = h.services.settings;
      await tester.runAsync(
        () => settings.setMapShortcut(
          MapShortcut.fitMap,
          'B',
          scanHolds: h.services.scanner.holdsScanKey,
        ),
      );
      final maps = h.services.maps;
      final fitted = maps.transform.translationX;
      maps.panBy(40, 0);
      await _open(tester, 'fit map');
      final fit = _command('map-fitMap');
      expect(
        find.descendant(of: fit, matching: find.text('B')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: fit, matching: find.text('Home')),
        findsNothing,
      );
      await _activate(tester, fit);
      expect(h.services.maps.transform.translationX, fitted);
    },
  );

  testWidgets('Leaving and returning keeps Map viewport and Tree selection', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester);
    final maps = h.services.maps;
    final x = maps.transform.translationX;
    maps.panBy(40, 0);
    await _open(tester, 'task-a');
    await _activate(tester, key('palette-row-quests-task-a'));
    expect(h.services.questTree.selectedId, 'task-a');
    await _open(tester, 'map');
    await _activate(tester, _command('map'));
    expect(maps.transform.translationX, x + 40);
    await _open(tester, 'quests');
    await _activate(tester, _command('quests'));
    expect(h.services.questTree.selectedId, 'task-a');
  });

  testWidgets('Missing display names do not surface raw identities as labels', (
    tester,
  ) async {
    await pumpM1(
      tester,
      shapeWire: (wire) {
        (wire['items']['data']['items']['item-a'] as Map)
          ..remove('name')
          ..remove('normalizedName')
          ..remove('shortName');
      },
    );
    await _open(tester, 'item-a');
    expect(_item('item-a'), findsNothing);
    expect(find.text('Nothing matches “item-a”'), findsOneWidget);
  });

  testWidgets(
    'A late Map save does not steal focus moved within the same area',
    (tester) async {
      final db = GatedDatabase(NativeDatabase.memory());
      final h = await pumpMapFixture(tester, database: db);
      final quests = key('nav-quests');
      await tester.tap(quests);
      await tester.pumpAndSettle();
      await tester.tap(key('top-search-opener'));
      await tester.pumpAndSettle();
      final gate = db.saveGate = Completer<void>();
      FocusNode? newerFocus;
      try {
        await tester.enterText(_query, 'thelab');
        await tester.pumpAndSettle();
        await _activate(tester, key('palette-row-maps-thelab'));
        await pumpUntilComplete(tester, () => db.saveEntered.future);
        final restored = FocusManager.instance.primaryFocus;
        await tester.tap(quests);
        await tester.pumpAndSettle();
        newerFocus = FocusManager.instance.primaryFocus;
        expect(newerFocus, isNot(same(restored)));
      } finally {
        gate.complete();
      }
      await pumpUntilComplete(tester, () => h.services.settings.writesSettled);
      await settleMapFixture(tester, h);
      expect(h.services.settings.settings.selectedMap, 'thelab');
      expect(find.byType(QuestsScreen), findsOneWidget);
      expect(FocusManager.instance.primaryFocus, same(newerFocus));
    },
  );

  testWidgets(
    'Scanner keeps price in the plate and both compact surfaces put it beside',
    (tester) async {
      final h = await pumpM1(
        tester,
        shapeWire: (wire) {
          (wire['tasks']['data']['tasks'] as Map).clear();
          (wire['hideout']['data'] as Map).clear();
          wire['crafts']['data'] = [];
          wire['barters']['data'] = [];
          wire['items']['data']['items']['item-a']['avg24hPrice'] = 1234567;
        },
      );
      await tester.runAsync(() => h.recordPlayerLevel(1));
      final price = find.text('₽1,234,567');
      void beside(Finder surface) {
        final plate = find.descendant(
          of: surface,
          matching: find.byType(VerdictPlate),
        );
        expect(find.descendant(of: surface, matching: price), findsOneWidget);
        expect(find.descendant(of: plate, matching: price), findsNothing);
      }

      await _open(tester, 'item-a');
      beside(_item('item-a'));
      await _activate(tester, _item('item-a'));
      beside(key('map-answer-card'));
      await tester.tap(key('nav-scanner'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: key('answer-strip'), matching: find.text('Yes')),
      );
      await tester.pumpAndSettle();
      expect(
        h.services.selection.decision!.recommendation,
        Recommendation.flea,
      );
      final plate = find.descendant(
        of: key('answer-strip'),
        matching: find.byType(VerdictPlate),
      );
      expect(find.descendant(of: plate, matching: price), findsOneWidget);
    },
  );

  testWidgets(
    'Compact row uses trader fallback or No price without a second line',
    (tester) async {
      await pumpM1(
        tester,
        shapeWire: (wire) {
          final items = wire['items']['data']['items'] as Map;
          items['item-a']['types'] = ['noFlea'];
          items['item-b']['types'] = ['noFlea'];
          items['item-b']['sellToTrader'] = [];
        },
      );
      await _open(tester, 'component');
      for (final (id, label) in [('item-a', '₽120'), ('item-b', 'No price')]) {
        final row = _item(id);
        expect(
          find.descendant(of: row, matching: find.text(label)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('Flea')),
          findsNothing,
        );
        expect(tester.getSize(row).height, 38);
      }
    },
  );
}
