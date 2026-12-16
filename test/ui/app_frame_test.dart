import 'dart:ui'
    show
        ImageByteFormat,
        Tristate,
        ViewFocusDirection,
        ViewFocusEvent,
        ViewFocusState;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/map_screen.dart';
import 'package:targrid/ui/quests/quests_screen.dart';
import 'package:targrid/ui/scanner_screen.dart';
import 'package:targrid/ui/settings/settings_page.dart';
import 'package:targrid/domain/settings.dart';

import '../support/m1_widget_harness.dart';
import '../support/real_fonts.dart';
import '../support/map_widget_harness.dart';
import '../support/rendered_text_style.dart';

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('wide frame fits real-font labels and shows Inspector pressed', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    await pumpM1(tester, size: const Size(1920, 1080));
    final wordmark = tester.widget<Text>(find.text('TARGRID'));
    expect(wordmark.style!.letterSpacing, closeTo(13 * .16, .01));
    expect(
      find.text('Search items, quests, maps and commands'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(key('top-search-opener')),
      isSemantics(label: 'Search', isButton: true),
    );
    final inspector = tester.widget<OutlinedButton>(key('inspector-toggle'));
    expect(
      inspector.style!.backgroundColor?.resolve({}),
      tester.element(key('inspector-toggle')).ember.hover,
    );
    final rail = key('shell-rail');
    expect(
      find.descendant(of: rail, matching: find.byType(Icon)),
      findsNothing,
      reason: 'rail glyphs are Targrid shapes, not Material font glyphs',
    );
    await tester.tap(key('nav-settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    final disabled = tester.widget<OutlinedButton>(key('inspector-toggle'));
    expect(disabled.onPressed, isNull);
    expect(
      disabled.style!.backgroundColor?.resolve({}),
      isNot(tester.element(key('inspector-toggle')).ember.hover),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('focused rail item keeps its entire outline while scrolling', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    await pumpM1(tester, size: const Size(960, 400));
    await tester.tap(key('nav-map'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(key('nav-scanner')).top -
          tester.getRect(key('nav-map')).bottom,
      2,
    );
    for (var i = 0; i < 7; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    final item = tester.getRect(key('nav-import'));
    final color = tester.element(key('nav-import')).ember.focus;
    final rail = tester.getRect(key('shell-rail'));
    final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
    await tester.runAsync(() async {
      final image = await layer.toImage(rail);
      try {
        final data = (await image.toByteData(format: ImageByteFormat.rawRgba))!;
        for (final point in [
          Offset(item.center.dx, item.top - 3),
          Offset(item.center.dx, item.bottom + 3),
          Offset(item.left - 3, item.center.dy),
          Offset(item.right + 3, item.center.dy),
        ]) {
          final p = point - rail.topLeft;
          final offset = (p.dy.floor() * image.width + p.dx.floor()) * 4;
          expect(
            data.getUint32(offset),
            (color.toARGB32() << 8 & 0xFFFFFFFF) | 0xFF,
            reason: 'Missing focus stroke at $point',
          );
        }
      } finally {
        image.dispose();
      }
    });
  });

  for (final (size, docked) in [
    (const Size(1920, 1080), true),
    (const Size(960, 720), false),
  ]) {
    testWidgets('workspace edges at ${size.width.toInt()} px', (tester) async {
      await tester.runAsync(loadRealFonts);
      await pumpM1(tester, size: size);
      final rail = tester.getRect(key('shell-rail'));
      if (!docked) {
        await tester.tap(key('inspector-toggle'));
        await tester.pumpAndSettle();
        expect(key('inspector-scrim'), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
        expect(key('inspector-scrim'), findsNothing);
      }
      final right = docked
          ? tester.getRect(key('shell-inspector')).left
          : size.width;
      void check(Finder surface, double inset) {
        final bounds = tester.getRect(surface);
        expect(bounds.left, rail.right + inset);
        expect(bounds.top, rail.top + inset);
        expect(bounds.right, right - inset);
        expect(bounds.bottom, rail.bottom - inset);
      }

      check(find.byType(MapScreen), 0);
      await press(tester, LogicalKeyboardKey.digit4);
      check(find.byType(QuestsScreen), 0);
      await press(tester, LogicalKeyboardKey.digit2);
      check(find.byType(ScannerScreen), 14);
    });
  }

  testWidgets('approved rail and labelled tools fit the first compact width', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    final h = await pumpM1(tester, size: const Size(960, 720));
    final top = key('shell-top-bar');
    final rail = key('shell-rail');
    final bar = tester.getRect(top);
    expect(bar.height, 44);
    expect(tester.getRect(rail).width, 64);
    expect(tester.getRect(rail).top, bar.bottom);
    final areaLabels = find.descendant(of: rail, matching: find.byType(Text));
    expect(tester.widgetList<Text>(areaLabels).map((text) => text.data), [
      'Map',
      'Scanner',
      'Market',
      'Quests',
      'Hideout',
      'Loadout',
      'Stats',
      'Import',
      'New',
      'Settings',
    ]);
    expect(
      tester
          .widgetList<Tooltip>(
            find.descendant(of: rail, matching: find.byType(Tooltip)),
          )
          .map((tooltip) => tooltip.message),
      [
        'Map (1)',
        'Scanner (2)',
        'Market, coming later',
        'Quests (4)',
        'Hideout, coming later',
        'Loadout, coming later',
        'Stats',
        'Import',
        "What's new",
        'Settings (,)',
      ],
    );
    expect(
      tester
          .widgetList<EmberIcon>(
            find.descendant(of: rail, matching: find.byType(EmberIcon)),
          )
          .map((icon) => icon.glyph),
      [
        EmberGlyph.map,
        EmberGlyph.scanner,
        EmberGlyph.market,
        EmberGlyph.quests,
        EmberGlyph.hideout,
        EmberGlyph.loadout,
        EmberGlyph.stats,
        EmberGlyph.folder,
        EmberGlyph.news,
        EmberGlyph.settings,
      ],
    );
    expect(key('nav-map').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Inspector (I)').hitTestable(), findsOneWidget);
    expect(
      find.descendant(of: top, matching: find.text('Inspector')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: top, matching: key('top-game-mode')),
      findsOneWidget,
    );
    for (final entry in h.services.raidTimers.view.entries) {
      expect(
        find.descendant(of: top, matching: find.text(entry.text)).hitTestable(),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('frame keys are window-local and leave an editor alone', (
    tester,
  ) async {
    await pumpM1(tester, size: const Size(960, 720));
    expect(find.byType(MapScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit4);
    expect(find.byType(QuestsScreen), findsOneWidget);
    for (final reserved in [
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
    ]) {
      await press(tester, reserved);
      expect(find.byType(QuestsScreen), findsOneWidget);
    }

    void setViewFocus(ViewFocusState state) =>
        tester.binding.handleViewFocusChanged(
          ViewFocusEvent(
            viewId: tester.view.viewId,
            state: state,
            direction: ViewFocusDirection.undefined,
          ),
        );
    setViewFocus(ViewFocusState.unfocused);
    await press(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(QuestsScreen), findsOneWidget);
    setViewFocus(ViewFocusState.focused);
    await tester.tap(key('top-search-opener'));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(QuestsScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    await press(tester, LogicalKeyboardKey.digit1);
    expect(find.byType(MapScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.comma);
    expect(find.byType(SettingsPage), findsOneWidget);
    await press(tester, LogicalKeyboardKey.keyI);
    await press(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(ScannerScreen), findsOneWidget);
    expect(key('inspector-scrim'), findsNothing);
  });

  testWidgets('Quests view controls are in the top bar and follow Ctrl F', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    await pumpM1(tester, size: const Size(960, 720));
    final semantics = tester.ensureSemantics();
    await tester.tap(key('nav-quests'));
    await tester.pumpAndSettle();
    final top = key('shell-top-bar');
    final search = key('top-search-opener');
    expect(tester.widget(search), isA<OutlinedButton>());
    expect(
      find.descendant(of: search, matching: find.text('Search')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(search),
      isSemantics(label: 'Search', isButton: true),
    );
    final tree = find.descendant(of: top, matching: key('quest-view-tree'));
    final progress = find.descendant(
      of: top,
      matching: key('quest-view-progress'),
    );
    expect(tree.hitTestable(), findsOneWidget);
    final track = find
        .ancestor(of: tree, matching: find.byType(SingleChildScrollView))
        .first;
    expect(tester.getSize(track).height, 30);
    expect(
      tester
          .getSize(find.ancestor(of: tree, matching: find.byType(TextButton)))
          .height,
      24,
    );
    await tester.tap(progress);
    await tester.pumpAndSettle();
    expect(key('quest-progress'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await press(tester, LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    final selected = tester.getSemantics(tree);
    expect(selected.flagsCollection.isSelected, Tristate.isTrue);
    expect(key('quest-progress'), findsNothing);
    semantics.dispose();
  });

  testWidgets('compact Quests menu remembers Progress across navigation', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    await pumpM1(tester, size: const Size(400, 720));
    await press(tester, LogicalKeyboardKey.digit4);
    final menu = key('quest-view-menu');
    Finder menuLabel(String label) =>
        find.descendant(of: menu, matching: find.text(label));
    expect(menuLabel('List'), findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progress').hitTestable());
    await tester.pumpAndSettle();
    expect(menuLabel('Progress'), findsOneWidget);
    expect(key('quest-progress'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit2);
    await press(tester, LogicalKeyboardKey.digit4);
    expect(menuLabel('Progress'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.comma);
    expect(find.byType(SettingsPage), findsOneWidget);
    await press(tester, LogicalKeyboardKey.escape);
    expect(menuLabel('Progress'), findsOneWidget);
    expect(key('quest-progress'), findsOneWidget);
  });

  testWidgets('Markers survives inspector close and area switch', (
    tester,
  ) async {
    await pumpM1(tester, size: const Size(1081, 720));
    final inspector = key('shell-inspector');
    final markers = find.descendant(
      of: inspector,
      matching: key('map-tab-markers'),
    );
    await tester.tap(markers);
    await tester.pumpAndSettle();
    expect(find.text('Find markers'), findsOneWidget);
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(key('nav-scanner'));
    await tester.pumpAndSettle();
    await tester.tap(key('nav-map'));
    await tester.pumpAndSettle();
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    expect(find.text('Find markers'), findsOneWidget);
  });

  testWidgets('Pins survives inspector close, Settings and map changes', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester, size: const Size(1081, 720));
    await tester.tap(key('map-tab-pins'));
    await tester.pumpAndSettle();
    expect(key('pins-add'), findsOneWidget);
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(key('nav-settings'));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.escape);
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    expect(key('pins-add'), findsOneWidget);
    await tester.runAsync(() => h.services.settings.setMap('thelab'));
    await settleMapFixture(tester, h);
    expect(h.services.maps.selectedMapId, 'thelab');
    expect(key('pins-add'), findsOneWidget);
    expect(key('raid-empty'), findsNothing);
  });

  bool tabFocused(WidgetTester tester, String tab) =>
      tester.widget<TextButton>(key('map-tab-$tab')).focusNode!.hasPrimaryFocus;

  testWidgets('the overlay focuses the active Map tab from outside', (
    tester,
  ) async {
    await pumpMapFixture(tester, size: const Size(1081, 720));
    await tester.tap(key('map-tab-pins'));
    await tester.pumpAndSettle();
    await tester.tap(key('nav-map'));
    await tester.pump();
    tester.view.physicalSize = const Size(960, 720);
    await tester.pumpAndSettle();
    expect(tabFocused(tester, 'pins'), isTrue);
    await press(tester, LogicalKeyboardKey.escape);
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    expect(tabFocused(tester, 'pins'), isTrue);
  });

  testWidgets('overlay fallback returns to the selected Map tab', (
    tester,
  ) async {
    final h = await pumpMapFixture(tester, size: const Size(960, 720));
    await tester.tap(key('inspector-toggle'));
    await tester.pumpAndSettle();
    await tester.tap(key('map-tab-pins'));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.digit2);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await press(tester, LogicalKeyboardKey.digit1);
    expect(key('pins-add'), findsOneWidget);
    expect(tabFocused(tester, 'pins'), isTrue);

    final pin = CustomPin(
      id: 'settings-opener',
      mapId: 'shoreline',
      x: .8,
      y: .8,
      frame: 'legacy-normalized',
      frameRevision: 0,
      label: 'Rally point',
      updatedAt: DateTime.utc(2026),
    );
    await tester.runAsync(() => h.services.settings.savePin(pin));
    await tester.pumpAndSettle();
    const rowKey = ValueKey('pin-row-settings-opener');
    final label = find.descendant(
      of: find.byKey(rowKey),
      matching: find.text(pin.label),
    );
    final opener = Focus.of(tester.element(label));
    opener.requestFocus();
    await tester.pump();
    expect(opener.hasPrimaryFocus, isTrue);
    await press(tester, LogicalKeyboardKey.comma);
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.runAsync(() => h.services.settings.removePin(pin));
    await tester.pumpAndSettle();
    expect(find.byKey(rowKey, skipOffstage: false), findsNothing);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(SettingsPage), findsNothing);
    expect(key('pins-add'), findsOneWidget);
    expect(
      tabFocused(tester, 'pins'),
      isTrue,
      reason: 'Primary focus: ${FocusManager.instance.primaryFocus}',
    );
  });

  testWidgets('a docked-to-overlay resize keeps the focused inspector editor', (
    tester,
  ) async {
    await pumpMapFixture(tester, size: const Size(1081, 720));
    await tester.tap(key('map-tab-markers'));
    await tester.pumpAndSettle();
    final search = key('marker-section-search');
    await tester.enterText(search, 'ground');
    final editor = find.descendant(
      of: search,
      matching: find.byType(EditableText),
    );
    final focus = tester.widget<EditableText>(editor).focusNode;
    expect(focus.hasPrimaryFocus, isTrue);
    tester.view.physicalSize = const Size(960, 720);
    await tester.pumpAndSettle();
    expect(key('inspector-scrim'), findsOneWidget);
    expect(focus.hasPrimaryFocus, isTrue);
    expect(tester.widget<EditableText>(editor).controller.text, 'ground');
  });

  for (final (width, height, scale) in [
    (960.0, 720.0, 1.0),
    (1081.0, 720.0, 1.0),
    (1920.0, 1080.0, 1.0),
    (1081.0, 720.0, 1.5),
  ]) {
    for (final theme in [ThemeChoice.dark, ThemeChoice.light]) {
      testWidgets(
        'Map inspector controls fit $width × $height at $scale in $theme',
        (tester) async {
          await tester.runAsync(loadRealFonts);
          final h = await pumpMapFixture(
            tester,
            size: Size(width, height),
            scale: scale,
            database: FixturePinsDatabase([
              for (var index = 0; index < 1234; index++)
                CustomPin(
                  id: 'pin-$index',
                  mapId: 'shoreline',
                  x: .8,
                  y: .8,
                  frame: 'legacy-normalized',
                  frameRevision: 0,
                  label: 'Pin $index',
                  updatedAt: DateTime.utc(2026),
                ),
            ]),
            extraMarkers: [
              for (final (category, filterKey) in [
                ('questItems', 'QuestItems'),
                ('bosses', 'BossSpawns'),
                ('spawns', 'PmcSpawns'),
                ('loot', 'lootLoose'),
                ('utility', 'locks'),
              ])
                {
                  'id': filterKey,
                  'name': filterKey,
                  'floorId': 'ground',
                  'category': category,
                  'filterKey': filterKey,
                  'position': {'x': 64, 'z': 64},
                  'details': <String, Object?>{},
                  'source': <String, Object?>{},
                },
            ],
          );
          await tester.runAsync(
            () => h.services.settings.setThemeChoice(theme),
          );
          await tester.pumpAndSettle();
          if (width <= 1080) {
            await tester.tap(key('inspector-toggle'));
            await tester.pumpAndSettle();
          }
          final panel = tester.getRect(key('map-inspector'));
          for (final (id, label) in [
            ('raid', 'Raid'),
            ('plan', 'Plan'),
            ('markers', 'Markers'),
            ('pins', 'Pins'),
          ]) {
            final tab = key('map-tab-$id');
            if (id == 'pins' && scale > 1) {
              tester
                  .widget<TextButton>(key('map-tab-markers'))
                  .focusNode!
                  .requestFocus();
              await tester.pumpAndSettle();
              await press(tester, LogicalKeyboardKey.tab);
              expect(tabFocused(tester, 'pins'), isTrue);
            }
            expect(tab.hitTestable(), findsOneWidget);
            final bounds = tester.getRect(tab);
            if (scale == 1) {
              expect(bounds.left, greaterThanOrEqualTo(panel.left + 14));
              expect(bounds.right, lessThanOrEqualTo(panel.right - 14));
            }
            final text = find.descendant(of: tab, matching: find.text(label));
            expect(
              DefaultTextStyle.of(tester.element(text)).style.fontFamily,
              'Geist',
            );
            if (id == 'pins') {
              final count = find.descendant(
                of: tab,
                matching: find.text('1,234'),
              );
              expect(count.hitTestable(), findsOneWidget);
              expectTabularGeist(renderedTextStyle(tester, count));
              continue;
            }
            await tester.tap(tab);
            await tester.pumpAndSettle();
          }
          final chips = key('marker-group-chips');
          expect(
            find
                .descendant(of: chips, matching: find.byType(OutlinedButton))
                .hitTestable(),
            findsNWidgets(8),
          );
          final ember = tester.element(chips).ember;
          final extracts = key('marker-chip-Extracts');
          final label = find.descendant(
            of: extracts,
            matching: find.text('Extracts'),
          );
          final count = find.descendant(
            of: key('marker-chip-Yours'),
            matching: find.text('1,234'),
          );
          expect(label.hitTestable(), findsOneWidget);
          expect(count.hitTestable(), findsOneWidget);
          expect(renderedTextStyle(tester, label).color, ember.accentText);
          final countStyle = renderedTextStyle(tester, count);
          expect(countStyle.color, ember.inkTertiary);
          expectTabularGeist(countStyle);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'one rail traversal stop, reserved slots and focus after Settings',
    (tester) async {
      await pumpM1(tester, size: const Size(960, 720));
      await tester.tap(key('nav-map'));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.end);
      await press(tester, LogicalKeyboardKey.home);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Map');
      await press(tester, LogicalKeyboardKey.space);
      expect(find.byType(MapScreen), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(MapScreen), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(QuestsScreen), findsOneWidget);
      await press(tester, LogicalKeyboardKey.end);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(SettingsPage), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(QuestsScreen), findsOneWidget);
      final focused = FocusManager.instance.primaryFocus!;
      expect(focused.debugLabel, 'Settings');
      await press(tester, LogicalKeyboardKey.tab);
      final next = FocusManager.instance.primaryFocus!;
      expect(next, isNot(same(focused)));
      final rail = tester.element(key('shell-rail'));
      var stillInRail = false;
      next.context!.visitAncestorElements((ancestor) {
        stillInRail = identical(ancestor, rail);
        return !stillInRail;
      });
      expect(stillInRail, isFalse);
    },
  );

  testWidgets(
    'Market, Hideout and Loadout still show their coming-later treatment',
    (tester) async {
      await pumpM1(tester, size: const Size(960, 720));
      for (final (name, label) in [
        ('market', 'Market'),
        ('hideout', 'Hideout'),
        ('loadout', 'Loadout'),
      ]) {
        final item = key('nav-$name');
        final tooltip = find.ancestor(of: item, matching: find.byType(Tooltip));
        expect(tester.widget<Tooltip>(tooltip).message, '$label, coming later');
        expect(
          tester
              .widget<Opacity>(
                find.descendant(of: item, matching: find.byType(Opacity)),
              )
              .opacity,
          .45,
        );
        await tester.tap(item);
        await tester.pumpAndSettle();
        expect(find.byType(MapScreen), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
      }
    },
  );

  for (final (width, scale) in [(640.0, 1.0), (1081.0, 1.5), (320.0, 1.5)]) {
    testWidgets('header retains usable actions at $width and $scale', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      await pumpM1(tester, size: Size(width, 720), scale: scale);
      await tester.tap(key('nav-quests'));
      await tester.pumpAndSettle();
      final top = key('shell-top-bar');
      final clock = key('raid-timer-strip');
      final inspector = key('inspector-toggle');
      final mode = key('top-game-mode');
      for (final control in [clock, inspector, mode]) {
        expect(control.hitTestable(), findsOneWidget);
      }
      if (width == 640) {
        final search = key('top-search-opener');
        expect(tester.widget(search), isA<IconButton>());
        final tooltip = find
            .ancestor(of: search, matching: find.byType(Tooltip))
            .first;
        expect(tester.widget<Tooltip>(tooltip).message, 'Search (Ctrl K)');
        expect(
          tester.getSemantics(search),
          isSemantics(label: 'Search', isButton: true),
        );
        await tester.tap(search);
        await tester.pumpAndSettle();
        expect(key('palette-query').hitTestable(), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(key('palette-query').hitTestable(), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
      }
      if (width == 320) {
        expect(key('shell-top-stacked'), findsOneWidget);
        expect(tester.getRect(top).height, greaterThan(2 * 44));
        expect(
          tester.getRect(mode).top,
          greaterThan(tester.getRect(inspector).bottom),
        );
        await tester.tap(key('top-search-opener'));
        await tester.pumpAndSettle();
        expect(key('palette-query').hitTestable(), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
      }
      await tester.tap(clock);
      await tester.pumpAndSettle();
      expect(
        Focus.of(tester.element(key('settings-title-raidTimers')))
            .hasPrimaryFocus,
        isTrue,
      );
    });
  }

  for (final (action, layer) in [
    ('nav-stats', find.text('PvP stats')),
    ('nav-import', find.byType(AlertDialog)),
    ('nav-whatsNew', find.text("What's New")),
    (
      'top-game-mode',
      find.byWidgetPredicate((widget) => widget is PopupMenuItem<GameMode>),
    ),
  ]) {
    testWidgets('$action owns shortcuts until it closes', (tester) async {
      await pumpM1(tester, size: const Size(960, 720));
      await tester.tap(key(action));
      await tester.pumpAndSettle();
      expect(layer, findsWidgets);
      await press(tester, LogicalKeyboardKey.digit2);
      await press(tester, LogicalKeyboardKey.keyI);
      expect(layer, findsWidgets);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(key('inspector-scrim'), findsNothing);
      await press(tester, LogicalKeyboardKey.escape);
      expect(layer, findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
    });
  }

  testWidgets(
    'Escape only closes the top layer and records no item, even on repeat',
    (tester) async {
      final h = await pumpM1(tester, size: const Size(960, 720));
      await tester.tap(key('inspector-toggle'));
      await tester.pumpAndSettle();
      final scrim = key('inspector-scrim');
      final results = key('command-palette');
      expect(scrim, findsOneWidget);
      await tester.tap(key('top-search-opener'));
      await tester.pumpAndSettle();
      await tester.enterText(key('palette-query'), 'Synthetic');
      await tester.pumpAndSettle();
      expect(results, findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(results, findsNothing);
      expect(scrim, findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      expect(scrim, findsNothing);
      expect(h.services.selection.selectedId, isNull);
      expect(h.services.history.rows, isEmpty);
    },
  );

  for (final (area, source, answer) in [
    ('map', MapScreen, MapScreen),
    ('scanner', ScannerScreen, ScannerScreen),
    ('quests', QuestsScreen, ScannerScreen),
  ]) {
    for (final fromSettings in [false, true]) {
      testWidgets(
        'confirmed item pick from $area opens ${fromSettings ? ScannerScreen : answer} (Settings: $fromSettings)',
        (tester) async {
          final h = await pumpM1(tester, size: const Size(960, 720));
          final item = h.services.catalog.snapshot!.items.values.first;
          await tester.tap(key('nav-$area'));
          await tester.pumpAndSettle();
          if (fromSettings) {
            await tester.tap(key('nav-settings'));
            await tester.pumpAndSettle();
          }
          await tester.tap(key('top-search-opener'));
          await tester.pumpAndSettle();
          final field = key('palette-query');
          await tester.enterText(field, item.name);
          await tester.pumpAndSettle();
          expect(h.services.selection.selectedId, isNull);
          expect(
            find.byType(fromSettings ? SettingsPage : source),
            findsOneWidget,
          );
          final result = key('palette-row-items-${item.id}');
          await tester.runAsync(() => tester.tap(result.first));
          await tester.pumpAndSettle();
          expect(h.services.selection.selectedId, item.id);
          expect(
            find.byType(fromSettings ? ScannerScreen : answer),
            findsOneWidget,
          );
        },
      );
    }
  }
}
