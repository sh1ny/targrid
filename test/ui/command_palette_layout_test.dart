import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/key_cap.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/verdict_plate.dart';

import '../support/m1_widget_harness.dart';
import '../support/real_fonts.dart';
import '../support/rendered_text_style.dart';

Finder _key(String label) => find.byKey(Key(label));

void main() {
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
