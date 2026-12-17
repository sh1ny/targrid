import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/key_cap.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/verdict_plate.dart';

import '../fixtures/m1/catalog/fixture.dart';
import '../support/m1_widget_harness.dart';
import '../support/map_widget_harness.dart';
import '../support/real_fonts.dart';
import '../support/rendered_text_style.dart';

Finder _key(String label) => find.byKey(Key(label));

void main() {
  for (final width in [960.0, 520.0]) {
    testWidgets(
      'long palette names use all space beside short labels at $width px',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        final long = List.filled(8, 'Long fixture result').join(' ');
        final item = '$long component';
        final quest = '$long errand';
        final map = '$long coast';
        final wire = wireFixture();
        wire['items_en']['data']['item-a Name'] = item;
        wire['tasks_en']['data']['task-a name'] = quest;
        wire['traders_en']['data']['trader-a Nickname'] = 'Prapor';
        wire['tasks']['data']['tasks']['task-a']['map'] = 'shoreline';
        await pumpMapFixture(
          tester,
          size: Size(width, 720),
          artwork: false,
          shorelineName: map,
          client: MockClient((request) async {
            final value = wire[request.url.pathSegments.last];
            return http.Response(
              jsonEncode(value ?? {}),
              value == null ? 404 : 200,
            );
          }),
        );
        await tester.tap(_key('top-search-opener'));
        await tester.pumpAndSettle();
        await tester.enterText(_key('palette-query'), 'long fixture');
        await tester.pumpAndSettle();

        Finder inRow(Finder row, String text) =>
            find.descendant(of: row, matching: find.text(text));
        void expectFills(Finder row, String name, String kind, double end) {
          final title = tester.getRect(inRow(row, name));
          final label = tester.getRect(inRow(row, kind));
          expect(label.left - title.right, closeTo(8, .01));
          expect(label.right, closeTo(end, .01));
        }

        final itemRow = _key('palette-row-items-item-a');
        final price = find
            .descendant(of: itemRow, matching: find.textContaining('₽'))
            .first;
        expectFills(itemRow, item, 'Item', tester.getRect(price).left - 10);
        final mapRow = _key('palette-row-maps-shoreline');
        expectFills(mapRow, map, 'Map', tester.getRect(mapRow).right - 10);
        final questRow = _key('palette-row-quests-task-a');
        expectFills(
          questRow,
          quest,
          'Prapor',
          tester.getRect(inRow(questRow, map)).left - 10,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final width in [960.0, 520.0]) {
    testWidgets('item and map labels stay beside their names at $width px', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      await pumpM1(
        tester,
        size: Size(width, 720),
        shapeWire: (wire) {
          wire['items_en']['data']['item-a Name'] = 'Test component';
        },
      );
      await tester.tap(_key('top-search-opener'));
      await tester.pumpAndSettle();
      final input = _key('palette-query');
      final panel = _key('command-palette');
      if (width == 960) {
        expect(tester.getSize(panel).width, 640);
      } else {
        expect(tester.getSize(panel).width, lessThan(640));
      }
      Finder inRow(Finder row, String text) =>
          find.descendant(of: row, matching: find.text(text));
      void expectAdjacent(Finder row, String name, String kind) {
        final title = tester.getRect(inRow(row, name));
        final label = tester.getRect(inRow(row, kind));
        expect(label.left - title.right, closeTo(8, .01));
      }

      await tester.enterText(input, 'Test component');
      await tester.pumpAndSettle();
      final item = _key('palette-row-items-item-a');
      expectAdjacent(item, 'Test component', 'Item');
      final verdict = find.descendant(
        of: item,
        matching: find.byType(VerdictPlate),
      );
      expect(
        tester.getRect(item).right - tester.getRect(verdict).right,
        closeTo(10, .01),
      );

      await tester.enterText(input, 'Shoreline');
      await tester.pumpAndSettle();
      expectAdjacent(_key('palette-row-maps-shoreline'), 'Shoreline', 'Map');
      expect(_key('palette-all-shortcuts').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'a narrow palette keeps long quest labels inside and omits an unknown map',
    (tester) async {
      await tester.runAsync(loadRealFonts);
      const title =
          'Long fixture quest to recover the documents hidden near the fenced warehouse';
      const trader = 'Long fixture trader name for a cramped palette row';
      const unknownMap = 'not-a-catalog-map';
      await pumpM1(
        tester,
        size: const Size(960, 720),
        scale: 1.5,
        shapeWire: (wire) {
          wire['tasks_en']['data']['task-a name'] = title;
          wire['tasks_en']['data']['unknown name'] =
              'Long fixture quest with unknown location';
          wire['traders_en']['data']['trader-a Nickname'] = trader;
          final tasks = wire['tasks']['data']['tasks'] as Map;
          tasks['task-a']['map'] = 'shoreline';
          tasks['unknown'] = {
            ...tasks['task-a'] as Map,
            'id': 'unknown',
            'name': 'unknown name',
            'normalizedName': 'unknown-location',
            'map': unknownMap,
            'objectives': <Object>[],
          };
        },
      );
      await tester.tap(_key('top-search-opener'));
      await tester.pumpAndSettle();
      await tester.enterText(_key('palette-query'), 'long fixture quest');
      await tester.pumpAndSettle();

      final palette = tester.getRect(_key('command-palette'));
      final known = _key('palette-row-quests-task-a');
      final unknown = _key('palette-row-quests-unknown');
      Finder inside(Finder parent, String text) =>
          find.descendant(of: parent, matching: find.text(text));
      for (final row in [known, unknown]) {
        final bounds = tester.getRect(row);
        expect(palette.contains(bounds.topLeft), isTrue);
        expect(bounds.right, lessThanOrEqualTo(palette.right));
        final name = inside(row, trader);
        expect(tester.getRect(name).right, lessThanOrEqualTo(bounds.right));
      }
      final map = inside(known, 'Shoreline');
      expect(map, findsOneWidget);
      expect(tester.getSize(map).width, lessThanOrEqualTo(112));
      expect(inside(unknown, unknownMap), findsNothing);
      expect(inside(unknown, 'Shoreline'), findsNothing);
      expect(_key('palette-all-shortcuts').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final room in Brightness.values) {
    for (final size in [
      const Size(960, 720),
      const Size(1081, 720),
      const Size(1920, 1080),
    ]) {
      testWidgets(
        'X22 floats preserve hit targets and footer with shipped fonts at $size ($room)',
        (tester) async {
          await tester.runAsync(loadRealFonts);
          tester.platformDispatcher.platformBrightnessTestValue = room;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          const name =
              'Component with a particularly long description for a field repair kit';
          final h = await pumpM1(
            tester,
            size: size,
            shapeWire: (wire) {
              final data = wire['items']['data']['items'] as Map;
              final item = data['item-a'] as Map;
              final token = item['name'] as String;
              final translations = wire['items_en']['data'] as Map;
              translations[token] = name;
              for (var index = 0; index < 38; index++) {
                data['extra-$index'] = {...item, 'id': 'extra-$index'};
              }
            },
          );
          await tester.tap(_key('top-search-opener'));
          await tester.pumpAndSettle();
          final surface = _key('command-palette');
          final field = _key('palette-query');
          final all = _key('palette-all-shortcuts');
          expect(tester.getRect(surface).top, 72);
          expect(tester.getSize(surface).width, 640);
          expect(tester.getSize(_key('palette-input')).height, 48);
          expect(tester.widget<TextField>(field).style!.fontFamily, 'Geist');
          final input = tester.widget<TextField>(field);
          expect(input.cursorColor, tester.element(field).ember.focus);
          expect(input.decoration!.focusedBorder, InputBorder.none);
          expect(input.decoration!.filled, isFalse);
          expect(
            find.descendant(
              of: _key('palette-footer'),
              matching: find.byType(KeyCap),
            ),
            findsNWidgets(3),
          );
          final query = h.services.catalog.snapshot!.items['item-a']!.name;
          expect(query, name);
          await tester.enterText(field, query);
          await tester.pumpAndSettle();
          final showAll = _key('palette-row-items-showAll');
          await tester.ensureVisible(showAll);
          await tester.tap(showAll);
          await tester.pumpAndSettle();
          expect(_key('palette-scroll').hitTestable(), findsOneWidget);
          expect(
            tester.getSize(_key('palette-scroll')).height,
            lessThanOrEqualTo(470),
          );
          expect(all.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(all).bottom,
            lessThanOrEqualTo(size.height - 16),
          );
          final row = _key('palette-row-items-extra-16');
          final visible = find
              .byWidgetPredicate((w) => w is VerdictPlate && w.compact)
              .hitTestable();
          expect(visible, findsWidgets);
          final active = tester.widgetList<VerdictPlate>(visible).first;
          expect(active.compact, isTrue);
          expect(row.hitTestable(), findsOneWidget);
          expect(tester.getSize(row).height, 38);
          await tester.tap(all);
          await tester.pumpAndSettle();
          expect(surface, findsNothing);
          expect(_key('shortcuts-sheet'), findsOneWidget);
          expect(_key('shortcuts-list').hitTestable(), findsOneWidget);
          final sheet = _key('shortcuts-sheet');
          final title = find
              .descendant(of: sheet, matching: find.text('Shortcuts'))
              .first;
          expect(renderedTextStyle(tester, title).fontFamily, 'Literata');
          final fit = _key('shortcut-sheet-Fit map');
          expect(fit.hitTestable(), findsOneWidget);
          expect(tester.getSize(fit).height, 28);
          expect(
            renderedTextStyle(
              tester,
              find.descendant(of: fit, matching: find.text('Home')),
            ).fontFamily,
            'Geist',
          );
          expect(_key('nav-map').hitTestable(), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
