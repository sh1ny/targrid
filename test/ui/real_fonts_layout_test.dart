// Width checks that need the app's real fonts (see loadRealFonts). Every test
// in this file runs with Geist and Literata loaded.
import 'package:targrid/domain/inspection_context.dart';
import 'package:targrid/domain/verdict_reason.dart';
import 'package:targrid/ui/answer_strip.dart';
import 'package:targrid/ui/app.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/labels.dart' show mapLabel;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/m1_harness.dart';
import '../support/m1_widget_harness.dart';
import '../support/real_fonts.dart';
import '../support/pump_async.dart';
import '../support/rendered_text_style.dart';

Finder _inStrip(Finder matching) => find.descendant(
  of: find.byKey(const Key('answer-strip')),
  matching: matching,
);

void _useRoom(WidgetTester tester, Brightness room) {
  tester.platformDispatcher.platformBrightnessTestValue = room;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

double _textWidth(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

void main() {
  testWidgets('icon-only clock fits its slot with equal end insets', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    await pumpM1(tester, size: const Size(420, 720), scale: 1.5);
    final chip = find.byKey(const Key('raid-timer-strip'));
    final icon = find.descendant(of: chip, matching: find.byType(EmberIcon));
    final text = find.descendant(of: chip, matching: find.byType(Text));
    expect(text, findsNothing);
    final box = tester.getRect(chip);
    final clock = tester.getRect(icon);
    expect(clock.left - box.left, closeTo(4, 0.1));
    expect(box.right - clock.right, closeTo(4, 0.1));
    expect(tester.takeException(), isNull);
  });
  for (final (room, size) in [
    (Brightness.dark, const Size(960, 720)),
    (Brightness.light, const Size(1920, 1080)),
  ]) {
    testWidgets('clock has equal rendered end insets ($room)', (tester) async {
      await tester.runAsync(loadRealFonts);
      _useRoom(tester, room);
      await pumpM1(tester, size: size);
      final chip = find.byKey(const Key('raid-timer-strip'));
      final clock = find.descendant(of: chip, matching: find.byType(EmberIcon));
      final row = find.ancestor(of: clock, matching: find.byType(Row)).first;
      final bounds = tester.getRect(chip);
      final content = tester.getRect(row);
      expect(
        content.left - bounds.left,
        closeTo(bounds.right - content.right, 0.1),
      );
      final texts = find.descendant(
        of: chip,
        matching: find.byWidgetPredicate(
          (widget) => widget is RichText && widget.maxLines == 1,
        ),
      );
      expect(texts, findsNWidgets(3));
      final baselines = tester
          .renderObjectList<RenderParagraph>(texts)
          .map(
            (paragraph) => paragraph
                .localToGlobal(
                  Offset(
                    0,
                    paragraph.getDryBaseline(
                      BoxConstraints.tight(paragraph.size),
                      TextBaseline.alphabetic,
                    )!,
                  ),
                )
                .dy,
          );
      expect(baselines, everyElement(closeTo(baselines.first, 0.1)));
    });
    testWidgets('mode menu opens below the chip and marks its mode ($room)', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      _useRoom(tester, room);
      await pumpM1(tester, size: size);
      final chip = find.byKey(const Key('top-game-mode'));
      final anchor = tester.getRect(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      final clear = find.text('Use game log');
      expect(clear, findsOneWidget);
      expect(tester.getRect(clear).top, greaterThanOrEqualTo(anchor.bottom));
      final marked = find.ancestor(
        of: find.byWidgetPredicate(
          (widget) => widget is EmberIcon && widget.glyph == EmberGlyph.check,
        ),
        matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
      );
      expect(marked, findsOneWidget);
      expect(
        find.descendant(of: marked, matching: find.text('PvP')),
        findsOneWidget,
      );
    });
  }

  for (final (room, size) in [
    (Brightness.dark, const Size(960, 720)),
    (Brightness.light, const Size(1660, 870)),
  ]) {
    testWidgets(
      'item title keeps Literata beside Geist palette controls ($room)',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        _useRoom(tester, room);
        final h = await pumpM1(tester, size: size);
        final item = h.services.catalog.snapshot!.items['item-a']!;
        await tester.runAsync(() => h.services.selection.selectManual(item));
        await tester.tap(find.byKey(const Key('nav-scanner')));
        await tester.pumpAndSettle();

        expect(
          renderedTextStyle(tester, _inStrip(find.text(item.name))).fontFamily,
          'Literata',
        );
        await tester.tap(find.byKey(const Key('top-search-opener')));
        await tester.pumpAndSettle();
        final field = find.byKey(const Key('palette-query'));
        expect(
          renderedTextStyle(
            tester,
            find.text('Search items, quests, maps, commands…'),
          ).fontFamily,
          'Geist',
        );
        expect(
          tester.getSize(find.byKey(const Key('palette-input'))).height,
          48,
        );
        await tester.enterText(field, 'Component');
        await tester.pumpAndSettle();
        final editable = find.descendant(
          of: field,
          matching: find.byType(EditableText),
        );
        expect(tester.widget<EditableText>(editable).style.fontFamily, 'Geist');
        final row = find.byKey(Key('palette-row-items-${item.id}'));
        final result = find.descendant(of: row, matching: find.text(item.name));
        expect(renderedTextStyle(tester, result).fontFamily, 'Geist');
        expect(tester.getSize(row).height, 38);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('map picker trigger and options use Geist ($room)', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      _useRoom(tester, room);
      final h = await pumpM1(tester, size: size);
      final picker = find.byKey(const Key('map-picker'));
      final current =
          h.services.maps.selectedMapId ??
          h.services.settings.settings.selectedMap;
      Finder textIn(Finder parent) =>
          find.descendant(of: parent, matching: find.text(mapLabel(current)));
      expect(renderedTextStyle(tester, textIn(picker)).fontFamily, 'Geist');
      await tester.tap(picker);
      await tester.pumpAndSettle();
      final selected = find.byKey(Key('map-picker-item-$current'));
      expect(
        find.descendant(
          of: selected,
          matching: find.byWidgetPredicate(
            (widget) => widget is EmberIcon && widget.glyph == EmberGlyph.check,
          ),
        ),
        findsOneWidget,
      );
      expect(renderedTextStyle(tester, textIn(selected)).fontFamily, 'Geist');
      final otherId = current == 'woods' ? 'customs' : 'woods';
      final other = find.byKey(Key('map-picker-item-$otherId'));
      expect(
        renderedTextStyle(
          tester,
          find.descendant(of: other, matching: find.text(mapLabel(otherId))),
        ).fontFamily,
        'Geist',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('grouped prices and counts have tabular advances ($room)', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      _useRoom(tester, room);
      final h = await pumpM1(
        tester,
        size: size,
        shapeWire: (wire) {
          final item = wire['items']['data']['items']['item-a'] as Map;
          item['avg24hPrice'] = 11111;
          item['sellToTrader'] = [
            {'trader': 'trader-a', 'price': 8888, 'currency': 'RUB'},
          ];
          final station = wire['hideout']['data']['station-a'] as Map;
          final level = (station['levels'] as List).single as Map;
          final part = (level['itemRequirements'] as List).first as Map;
          part['count'] = 11111;
        },
      );
      await tester.runAsync(() async {
        await h.progressReady();
        await h.services.selection.selectManual(
          h.services.catalog.snapshot!.items['item-a']!,
        );
      });
      await tester.tap(find.byKey(const Key('nav-scanner')));
      await tester.pumpAndSettle();
      final answerPrice = find.descendant(
        of: find.byKey(const Key('answer-price')),
        matching: find.text('₽11,111'),
      );
      expectTabularGeist(renderedTextStyle(tester, answerPrice));
      final strip = tester.getRect(find.byKey(const Key('answer-strip')));
      expect(strip.contains(tester.getTopLeft(answerPrice)), isTrue);
      expect(tester.getRect(answerPrice).right, lessThanOrEqualTo(strip.right));

      Finder price(String row, String value) =>
          find.descendant(of: find.byKey(Key(row)), matching: find.text(value));
      final flea = price('prices-flea', '₽11,111');
      final trader = price('prices-trader', '₽8,888');
      expect(tester.getTopRight(flea).dx, tester.getTopRight(trader).dx);
      final priceStyle = renderedTextStyle(tester, flea);
      final count = find.byKey(const Key('why-summary'));
      expect(tester.widget<Text>(count).data, contains('11,111'));
      final countStyle = renderedTextStyle(tester, count);
      for (final (style, a, b) in [
        (priceStyle, '₽11,111', '₽88,888'),
        (countStyle, '11,111', '88,888'),
      ]) {
        expectTabularGeist(style);
        expect(_textWidth(a, style), closeTo(_textWidth(b, style), 0.001));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('workspace-shell: Wide top bar fits at 1300px', (tester) async {
    await tester.runAsync(loadRealFonts);
    await pumpM1(tester, size: const Size(1300, 870));
    final bar = find.byKey(const Key('shell-top-bar'));
    final barRect = tester.getRect(bar);
    final mode = tester.getRect(find.byKey(const Key('top-game-mode')));
    final inspector = tester.getRect(find.byKey(const Key('inspector-toggle')));
    final search = tester.getRect(find.byKey(const Key('top-search-opener')));
    expect(search.width, lessThanOrEqualTo(480));
    expect(search.right, lessThanOrEqualTo(mode.left));
    expect(mode.right, lessThanOrEqualTo(inspector.left));
    expect(inspector.right, lessThanOrEqualTo(barRect.right));
    expect(barRect.right, lessThanOrEqualTo(1300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('workspace-shell: Long reason with Found in raid at 1300px', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final longName = 'Long task name ${'y' * 100}';
    tester.view.physicalSize = const Size(1300, 870);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = (await tester.runAsync(() async {
      final result = M1Harness(
        shapeWire: (wire) {
          wire['tasks_en'] = {
            'data': {'task-a name': longName},
          };
        },
      );
      await result.initialize();
      await result.progressReady();
      await result.services.selection.selectManual(
        result.services.catalog.snapshot!.items['item-a']!,
      );
      result.services.selection.setFir(FirState.yes);
      return result;
    }))!;
    addPumpedTearDown(tester, h.dispose);
    await tester.pumpWidget(BlackgridApp(services: h.services));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    final reasonText = verdictReason(h.services.selection.decision!);
    expect(reasonText.length, greaterThanOrEqualTo(120));
    final reason = _inStrip(find.byKey(const Key('answer-verdict-reason')));
    expect(tester.widget<Text>(reason).data, reasonText);
    expect(tester.widget<Text>(reason).maxLines, isNull);
    final plate = tester.getRect(
      _inStrip(find.byKey(const Key('verdict-plate'))),
    );
    final fir = tester.getRect(_inStrip(find.byType(FirControls)));
    final price = tester.getRect(
      _inStrip(find.byKey(const Key('answer-price'))),
    );
    final strip = tester.getRect(find.byKey(const Key('answer-strip')));
    for (final rect in [plate, fir, price]) {
      expect(rect.left, greaterThanOrEqualTo(strip.left));
      expect(rect.right, lessThanOrEqualTo(strip.right));
    }
    final beside = (fir.center.dy - plate.center.dy).abs() <= 4;
    final under = fir.top >= plate.bottom && (fir.left - plate.left).abs() <= 1;
    expect(beside || under, isTrue, reason: 'plate $plate fir $fir');
    expect(
      tester.renderObject<RenderParagraph>(reason).didExceedMaxLines,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });
}
