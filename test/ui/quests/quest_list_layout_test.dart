import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:targrid/ui/ember/ember_compact_controls.dart';
import 'package:targrid/ui/trader_badge.dart';
import 'package:targrid/ui/quests/quests_screen.dart' show QuestsScreen;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/quest_list_session.dart';
import 'package:targrid/maps/quest_map_lookup.dart' show QuestMap;
import 'package:targrid/ui/ember/ember_popup_menu_item.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

/// The top and bottom of every painted text line in [entry], top to bottom.
List<(double, double)> _textLines(WidgetTester tester, Finder entry) {
  final lines = <(double, double)>[];
  for (final element
      in find
          .descendant(of: entry, matching: find.byType(RichText))
          .evaluate()) {
    final text = element.renderObject! as RenderParagraph;
    // A trader badge's initials sit beside the lines, not among them.
    if (element.findAncestorWidgetOfExactType<TraderBadge>() != null) continue;
    expect(text.didExceedMaxLines, isFalse, reason: 'a cut-off line');
    final row = tester.getRect(entry).inflate(0.01);
    final painted = text.localToGlobal(Offset.zero) & text.textSize;
    expect(row.contains(painted.topLeft), isTrue, reason: 'text in its entry');
    expect(
      row.contains(painted.bottomRight),
      isTrue,
      reason: 'text in its entry',
    );
    final top = painted.top;
    for (final box in text.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: text.text.toPlainText().length,
      ),
    )) {
      final line = (top + box.top, top + box.bottom);
      if (lines.isEmpty || line.$1 > lines.last.$1 + 1) lines.add(line);
    }
  }
  return lines;
}

/// Checks that the space between entries is clearly larger than the space
/// between the lines inside any of them.
void _expectDistinct(WidgetTester tester, List<Finder> entries) {
  final lines = [for (final entry in entries) _textLines(tester, entry)];
  final inside = [
    for (final entry in lines)
      for (var i = 1; i < entry.length; i++) entry[i].$1 - entry[i - 1].$2,
  ].reduce(math.max);
  for (var i = 1; i < lines.length; i++) {
    final between = lines[i].first.$1 - lines[i - 1].last.$2;
    expect(between, greaterThan(2 * inside), reason: 'space above entry $i');
    expect(between, greaterThanOrEqualTo(16), reason: 'space above entry $i');
  }
}

/// Checks that [entry] is one tappable menu item, read as all of its [lines].
void _expectOneMenuItem(WidgetTester tester, Finder entry, List<String> lines) {
  expect(
    tester.getSemantics(
      find.descendant(of: entry, matching: find.byType(InkWell)),
    ),
    isSemantics(
      label: lines.join('\n'),
      isButton: true,
      hasTapAction: true,
      role: SemanticsRole.menuItem,
      children: const <Matcher>[],
    ),
  );
}

void _expectDetailStyle(WidgetTester tester, Finder detail) {
  final context = tester.element(detail);
  final style = tester
      .renderObject<RenderParagraph>(
        find.descendant(of: detail, matching: find.byType(RichText)),
      )
      .text
      .style!;
  expect(style.fontSize, EmberType.label.fontSize);
  expect(style.color, context.ember.inkTertiary);
}

void main() {
  for (final room in Brightness.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Other ideas entries are distinct (${room.name}, $scale)', (
        tester,
      ) async {
        await tester.runAsync(loadRealFonts);
        tester.platformDispatcher.platformBrightnessTestValue = room;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final h = await pumpM1(tester, scale: scale);
        const names = ['Prapor', 'Ragman', 'Jaeger', 'Lightkeeper', 'Skier'];
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: [
              for (final name in names)
                CatalogTraderLevels(id: name, name: name),
            ],
            tasks: [
              for (final (map, givers) in [
                ('woods', [...names, ...names]),
                ('customs', names),
                ('shoreline', ['Prapor', 'Ragman']),
                ('the-lab', [null]),
              ])
                for (final (i, giver) in givers.indexed)
                  listQuest(
                    '$map-$i',
                    trader: giver,
                    objectives: [
                      TaskObjective(
                        id: '$map-$i-work',
                        optional: false,
                        mapIds: [map],
                      ),
                    ],
                  ),
            ],
          ),
        );
        await tester.runAsync(() => tester.tap(_key('nav-quests')));
        await tester.pumpAndSettle();
        final list = tester
            .widget<QuestsScreen>(find.byType(QuestsScreen))
            .list;
        final maps = h.services.maps;
        await tester.runAsync(
          () => list.updateMapInventory(
            maps.pack,
            loading: maps.inventoryLoading,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Other ideas'));
        await tester.pumpAndSettle();

        final entries = find.byType(EmberPopupMenuItem<QuestMap>);
        const expected = [
          (
            'Customs',
            '0 active · 5 to pick up · '
                'Prapor, Ragman, Jaeger, Lightkeeper, Skier',
          ),
          ('Shoreline', '0 active · 2 to pick up · Prapor, Ragman'),
          ('Labs', '0 active · 1 to pick up'),
        ];
        expect(entries, findsNWidgets(expected.length));
        _expectDistinct(tester, [
          for (var i = 0; i < expected.length; i++) entries.at(i),
        ]);
        // The first entry's details wrap.
        expect(_textLines(tester, entries.first).length, greaterThan(2));
        for (final (i, (name, details)) in expected.indexed) {
          final entry = entries.at(i);
          final detail = find.descendant(
            of: entry,
            matching: find.text(details),
          );
          expect(
            find.descendant(of: entry, matching: find.text(name)),
            findsOneWidget,
          );
          _expectDetailStyle(tester, detail);
          _expectOneMenuItem(tester, entry, [name, details]);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'Compact trader picker entries are distinct (${room.name}, $scale)',
        (tester) async {
          await tester.runAsync(loadRealFonts);
          tester.platformDispatcher.platformBrightnessTestValue = room;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final h = await pumpM1(
            tester,
            size: const Size(960, 900),
            scale: scale,
          );
          await installQuestCatalog(
            tester,
            h,
            questSnapshot(traders: traders, tasks: [listQuest('quest')]),
          );
          await tester.tap(_key('nav-quests'));
          await tester.pumpAndSettle();
          await tester.tap(_key('quest-list-trader-picker'));
          await tester.pumpAndSettle();
          final entries = find.byType(EmberPopupMenuItem<QuestTraderFilter>);
          // All traders, the two traders and Other.
          expect(entries, findsNWidgets(4));
          _expectDistinct(tester, [for (var i = 0; i < 4; i++) entries.at(i)]);
          for (final (i, lines) in const [
            ['All traders', '1 available'],
            ['Therapist', 'Loyalty level unknown', '1 available'],
            ['Mechanic', 'Loyalty level unknown', '0 available'],
            ['Other', '0 available'],
          ].indexed) {
            _expectOneMenuItem(tester, entries.at(i), lines);
          }
          final therapist = entries.at(1);
          for (final detail in ['Loyalty level unknown', '1 available']) {
            _expectDetailStyle(
              tester,
              find.descendant(of: therapist, matching: find.text(detail)),
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final room in Brightness.values) {
    testWidgets(
      'List filter chips are compact and selected labels contrast in ${room.name}',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        tester.platformDispatcher.platformBrightnessTestValue = room;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final h = await pumpM1(tester);
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [listQuest('quest', kappa: true)],
          ),
        );
        await tester.tap(_key('nav-quests'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(EmberChip, 'Kappa only'));
        await tester.pumpAndSettle();

        for (final text in ['By map', 'Kappa only']) {
          final chip = find.widgetWithText(EmberChip, text);
          expect(tester.getSize(chip).height, 24);
          expect(tester.widget<EmberChip>(chip).selected, isTrue);
          final label = find.descendant(of: chip, matching: find.text(text));
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: label, matching: find.byType(RichText)),
          );
          final colors = tester.element(chip).ember;
          expect(paragraph.text.style!.color, colors.accentText);
          final fill = Color.alphaBlend(colors.accentSoft, colors.canvas);
          final luminances = [
            fill.computeLuminance(),
            colors.accentText.computeLuminance(),
          ]..sort();
          expect(
            (luminances.last + .05) / (luminances.first + .05),
            greaterThanOrEqualTo(4.5),
          );
        }
      },
    );
  }

  for (final (width, scale, showMapTag) in [
    (1920.0, 1.0, true),
    (1081.0, 1.5, false),
  ]) {
    testWidgets(
      'List aligns columns and drops the map tag first ($width at $scale)',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        final h = await pumpM1(tester, size: Size(width, 720), scale: scale);
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [
              listQuest(
                'one',
                mapId: 'woods',
                objectives: [TaskObjective(id: 'first')],
              ),
              listQuest(
                'two',
                mapId: 'customs',
                objectives: [
                  TaskObjective(id: 'second'),
                  TaskObjective(id: 'third'),
                ],
              ),
              listQuest(
                'ready',
                kappa: true,
                mapId: 'woods',
                objectives: [TaskObjective(id: 'untouched')],
              ),
            ],
          ),
        );
        await tester.runAsync(() async {
          await h.services.questTree.progress.setObjectiveComplete(
            'first',
            true,
          );
          await h.services.questTree.progress.setObjectiveComplete(
            'second',
            true,
          );
          await tester.tap(_key('nav-quests'));
        });
        await pumpUntilComplete(tester, () => h.services.localProgress.settled);
        await tester.pumpAndSettle();
        final list = tester
            .widget<QuestsScreen>(find.byType(QuestsScreen))
            .list;
        final maps = h.services.maps;
        await pumpUntilComplete(
          tester,
          () => list.updateMapInventory(
            maps.pack,
            loading: maps.inventoryLoading,
          ),
        );
        await tester.pumpAndSettle();

        Finder within(String id, Finder matcher) =>
            find.descendant(of: _key('quest-list-row-$id'), matching: matcher);
        Finder label(String id, String text) => within(id, find.text(text));
        expect(
          label('one', 'Woods'),
          showMapTag ? findsOneWidget : findsNothing,
        );
        expect(
          label('two', 'Customs'),
          showMapTag ? findsOneWidget : findsNothing,
        );
        double right(Finder finder) => tester.getTopRight(finder).dx;
        if (showMapTag) {
          expect(right(label('one', 'Woods')), right(label('two', 'Customs')));
        }
        expect(right(label('one', '1/1')), right(label('two', '1/2')));
        for (final id in ['one', 'two', 'ready']) {
          expect(label(id, 'Map').hitTestable(), findsOneWidget);
        }
        expect(label('ready', 'Ready to start'), findsOneWidget);
        expect(label('ready', '0/1'), findsNothing);
        final semantics = tester.ensureSemantics();
        try {
          await tester.pump();
          expect(
            tester.getSemantics(_key('quest-list-row-ready')).label,
            contains('Needed for Kappa'),
          );
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('Docked List keeps trader and state words intact at 150%', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = await pumpM1(tester, size: const Size(1081, 720), scale: 1.5);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: [CatalogTraderLevels(id: 'peacekeeper', name: 'Peacekeeper')],
        tasks: [
          listQuest(
            'row',
            name: 'Cargo inspection',
            trader: 'peacekeeper',
            mapId: 'woods',
            objectives: [
              TaskObjective(id: 'document'),
              TaskObjective(id: 'folder'),
            ],
          ),
        ],
      ),
    );
    await tester.runAsync(
      () =>
          h.services.questTree.progress.setObjectiveComplete('document', true),
    );
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await tester.tap(_key('nav-quests'));
    await tester.pumpAndSettle();
    expect(_key('shell-inspector').hitTestable(), findsOneWidget);
    expect(_key('inspector-scrim'), findsNothing);

    final row = _key('quest-list-row-row');
    expect(tester.getSize(row).height, 66);
    for (final word in ['Peacekeeper', 'Available', '1/2']) {
      final label = find.descendant(
        of: row,
        matching: find.textContaining(word),
      );
      final paragraph = tester.renderObject<RenderParagraph>(label);
      final start = paragraph.text.toPlainText().indexOf(word);
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + word.length),
      );
      expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: word);
      expect(tester.getRect(row).contains(tester.getCenter(label)), isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(960, 720),
    const Size(1081, 720),
    const Size(1920, 1080),
  ]) {
    for (final room in Brightness.values) {
      testWidgets('Compact and wide layouts (${size.width}, ${room.name})', (
        tester,
      ) async {
        await tester.runAsync(loadRealFonts);
        tester.platformDispatcher.platformBrightnessTestValue = room;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final h = await pumpM1(tester, size: size);
        final gateName = List.filled(
          12,
          'A very long prerequisite name',
        ).join(' ');
        final longName = List.filled(12, 'A very long quest name').join(' ');
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [
              listQuest('gate', name: gateName, level: 99),
              listQuest('long', name: longName, prerequisites: [needs('gate')]),
              for (var i = 0; i < 30; i++) listQuest('ordinary-$i', level: 99),
              listQuest('last', name: 'Last quest', level: 99),
            ],
          ),
        );
        await tester.tap(_key('nav-quests'));
        await tester.pumpAndSettle();
        final sidebar = _key('quest-list-traders');
        final picker = _key('quest-list-trader-picker');
        expect(size.width > 1081 ? sidebar : picker, findsOneWidget);
        expect(size.width > 1081 ? picker : sidebar, findsNothing);
        for (final tab in ['availableNow', 'active', 'locked', 'done']) {
          expect(_key('quest-list-status-$tab').hitTestable(), findsOneWidget);
        }
        if (size.width <= 1081) {
          await tester.tap(picker);
          await tester.pumpAndSettle();
          expect(find.text('Therapist'), findsWidgets);
          await tester.tap(find.text('Therapist').hitTestable().last);
          await tester.pumpAndSettle();
          final badge = find.descendant(
            of: picker,
            matching: find.byType(TraderBadge),
          );
          expect(tester.getSize(badge), const Size.square(18));
          expect(tester.getSize(picker).height, 24);
          final chip = find.descendant(
            of: picker,
            matching: find.byType(EmberChip),
          );
          expect(tester.widget<EmberChip>(chip).selected, isTrue);
        }
        await tester.tap(_key('quest-list-status-locked'));
        await tester.pumpAndSettle();
        final scroll = _key('quest-list-scroll');
        final rows = find.descendant(
          of: scroll,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          ),
        );
        expect(
          tester.widget<Scrollable>(rows).axisDirection,
          AxisDirection.down,
        );
        await tester.ensureVisible(_key('quest-list-row-long'));
        await tester.tap(_key('quest-list-row-long'));
        await tester.pumpAndSettle();
        final panel = _key('shell-inspector');
        final reason = find.descendant(
          of: panel,
          matching: find.text('Requires $gateName finished.'),
        );
        expect(
          find.descendant(of: panel, matching: find.text(longName)),
          findsOneWidget,
        );
        expect(reason, findsOneWidget);
        expect(
          tester.getSize(reason).width,
          lessThan(tester.getSize(panel).width),
        );
        if (size.width <= 1080) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
        await tester.scrollUntilVisible(
          _key('quest-list-row-last'),
          200,
          scrollable: rows,
        );
        expect(_key('quest-list-row-last').hitTestable(), findsOneWidget);
        expect(tester.getRect(scroll).right, lessThanOrEqualTo(size.width));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
