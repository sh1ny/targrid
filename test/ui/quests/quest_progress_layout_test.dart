import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/trader_badge.dart';
import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/fake_item_icon_cache.dart';
import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

const _longName = 'A trader with a long name that needs a second line to fit';
final _scroll = find.byKey(const ValueKey('quest-progress-scroll'));
final _heading = find.byKey(const ValueKey('quest-progress-trader-heading'));
final _toggle = find.byKey(const ValueKey('inspector-toggle'));
final _inspector = find.byKey(const ValueKey('shell-inspector'));

Finder _row(String id) => find.byKey(ValueKey('quest-progress-trader-$id'));

Finder _inRow(String id, String label) =>
    find.descendant(of: _row(id), matching: find.text(label));

Finder get _scrollable =>
    find.descendant(of: _scroll, matching: find.byType(Scrollable));

Future<void> _open(
  WidgetTester tester,
  Size size, {
  double scale = 1,
  bool dockInspector = false,
  String traderName = _longName,
  List<int> levels = const [1, 2, 3, 4],
  int? nextPlayerLevel = 15,
  double? nextStanding = 0.2,
  FakeItemIconCache? cache,
}) async {
  await tester.runAsync(loadRealFonts);
  final shell = await pumpM1(
    tester,
    size: size,
    scale: scale,
    itemIcons: cache,
  );
  await installQuestCatalog(
    tester,
    shell,
    questSnapshot(
      tasks: [quest('a', trader: 'trader-0', kappa: true, lightkeeper: false)],
      traders: [
        CatalogTraderLevels(
          id: 'long',
          name: traderName,
          levels: levels,
          levelRequirements: {
            2: (
              playerLevel: nextPlayerLevel,
              standing: nextStanding,
              commerce: null,
            ),
          },
          portraitLink: 'https://assets.tarkov.dev/long.png',
        ),
        for (var i = 0; i < 18; i++)
          CatalogTraderLevels(
            id: 'trader-$i',
            name: 'Trader $i',
            levels: [1, 2],
          ),
        CatalogTraderLevels(id: 'last', name: 'Final trader', levels: [1, 2]),
      ],
    ),
  );
  await pumpUntilComplete(tester, () async {
    await shell.services.manualProgress.setLoyalty('long', 1);
    await shell.services.localProgress.settled;
  });
  await tester.tap(find.byKey(const ValueKey('nav-quests')));
  await tester.pumpAndSettle();
  final tab = find.byKey(const ValueKey('quest-view-progress'));
  final control = tab.evaluate().isNotEmpty
      ? tab
      : find.byKey(const ValueKey('quest-view-menu'));
  expect(tester.getRect(control).right, lessThan(size.width));
  if (dockInspector) expect(_inspector.hitTestable(), findsOneWidget);
  await chooseQuestView(tester, QuestView.progress);
  expect(_inspector, findsNothing);
  expect(_toggle, findsNothing);
}

void main() {
  for (final (size, docked, wideCards) in [
    (const Size(960, 720), false, false),
    (const Size(1081, 720), true, false),
    (const Size(1660, 870), true, true),
    (const Size(1920, 1080), true, true),
  ]) {
    testWidgets('real-font Progress layout fits at each frame size ($size)', (
      tester,
    ) async {
      await _open(tester, size, dockInspector: docked);
      final kappa = tester.getRect(
        find.byKey(const ValueKey('quest-progress-goal-Kappa')),
      );
      final lightkeeper = tester.getRect(
        find.byKey(const ValueKey('quest-progress-goal-Lightkeeper')),
      );
      if (wideCards) {
        expect(kappa.top, lightkeeper.top);
        expect(kappa.right, lessThan(lightkeeper.left));
        expect(
          tester
              .getSize(find.byKey(const ValueKey('quest-progress-card-Kappa')))
              .height,
          tester
              .getSize(
                find.byKey(const ValueKey('quest-progress-card-Lightkeeper')),
              )
              .height,
        );
      } else {
        expect(kappa.left, lightkeeper.left);
        expect(kappa.bottom, lessThan(lightkeeper.top));
      }
      final viewport = tester.getRect(_scroll);
      expect(viewport.left, lessThan(kappa.left + 1));
      expect(lightkeeper.right, lessThanOrEqualTo(viewport.right));
      final level = tester.widget<Text>(_inRow('long', 'LL1'));
      expect(level.style?.fontFamily, 'Geist');
      expect(
        level.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      _checkHorizontalText(tester, _scroll);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Progress uses the work column at the docking threshold', (
    tester,
  ) async {
    await _open(tester, const Size(1081, 720), dockInspector: true);
    expect(tester.getRect(_scroll).right, greaterThan(1000));
    expect(
      find.descendant(of: _heading, matching: find.text('Standing')),
      findsOneWidget,
    );
    for (final label in [
      _longName,
      'LL1',
      'LL2',
      'Player level: 15',
      'Standing: 0.20',
      'Unchecked',
    ]) {
      expect(_inRow('long', label), findsOneWidget);
    }
    _checkHorizontalText(tester, _scroll);
  });

  testWidgets('docked Progress keeps both single-word labels together', (
    tester,
  ) async {
    const name = 'Peacekeeper';
    await _open(
      tester,
      const Size(1081, 720),
      scale: 1.5,
      dockInspector: true,
      traderName: name,
    );
    await tester.scrollUntilVisible(_row('long'), 140, scrollable: _scrollable);
    await tester.pumpAndSettle();
    for (final (id, label) in [('long', name), ('trader-0', 'Unknown')]) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: _inRow(id, label), matching: find.byType(RichText)),
      );
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: label.length),
      );
      expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: label);
      expect(
        paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: label.length - 1,
            extentOffset: label.length,
          ),
        ),
        isNotEmpty,
        reason: label,
      );
    }
  });

  testWidgets('Loyalty keeps its LL label when there is no room for pips', (
    tester,
  ) async {
    final levels = List.generate(10, (index) => index + 1);
    await _open(tester, const Size(1081, 720), scale: 1.5, levels: levels);
    final label = _inRow('long', 'LL1');
    Finder pip(int level) => find.descendant(
      of: _row('long'),
      matching: find.byKey(ValueKey('quest-progress-pip-$level')),
    );
    await tester.scrollUntilVisible(_row('long'), 140, scrollable: _scrollable);
    await tester.pumpAndSettle();
    expect(label.hitTestable(), findsOneWidget);
    for (final level in levels) {
      expect(pip(level), findsNothing);
    }

    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pumpAndSettle();
    // The goals become shorter side by side, so the pinned heading can
    // cover the first row at the scroll offset saved from the stacked view.
    tester.state<ScrollableState>(_scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(label.hitTestable(), findsOneWidget);
    for (final level in levels) {
      expect(pip(level).hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  for (final (scale, threshold, standing) in [
    (1.0, 15, 0.2),
    (1.5, 15, 0.2),
    (1.5, null, 0.2),
    (1.75, null, null),
  ]) {
    testWidgets(
      'docked Progress fits both thresholds ($scale, $threshold, $standing)',
      (tester) async {
        await _open(
          tester,
          const Size(1081, 720),
          scale: scale,
          dockInspector: true,
          nextPlayerLevel: threshold,
          nextStanding: standing,
        );
        await tester.scrollUntilVisible(
          _row('long'),
          140,
          scrollable: _scrollable,
        );
        await tester.pumpAndSettle();
        _checkRequirementsFit(
          tester,
          threshold,
          standing == null ? 'Unknown' : '0.20',
        );
        expect(tester.takeException(), isNull);
        expect(_inRow('long', 'LL1').hitTestable(), findsOneWidget);
      },
    );
  }

  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'Progress pins the trader heading and scrolls to the final row ($scale)',
      (tester) async {
        await _open(tester, const Size(960, 720), scale: scale);
        await tester.scrollUntilVisible(
          _row('long'),
          140,
          scrollable: _scrollable,
        );
        await tester.pumpAndSettle();
        _checkTwoLineName(tester);
        _checkRequirementsFit(tester, 15, '0.20');
        await tester.scrollUntilVisible(
          find.text('Final trader'),
          180,
          scrollable: _scrollable,
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .getRect(_scroll)
              .contains(tester.getCenter(find.text('Final trader'))),
          isTrue,
        );
        expect(
          tester.getRect(_heading).top,
          closeTo(tester.getRect(_scroll).top, 1),
        );
        expect(
          tester.getRect(_heading).bottom,
          lessThan(tester.getCenter(find.text('Final trader')).dy),
        );
        _checkHorizontalText(tester, _scroll);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('sticky heading releases a covered trader portrait', (
    tester,
  ) async {
    final cache = FakeItemIconCache();
    await _open(tester, const Size(960, 720), cache: cache);
    final badge = find.descendant(
      of: _row('long'),
      matching: find.byType(TraderBadge),
    );
    final viewTop = tester.getTopLeft(_scroll).dy;
    final visibleLease = cache
        .leasesFor('long')
        .singleWhere((lease) => !lease.released);
    final previousAcquires = cache.leasesFor('long').length;
    final position = tester.state<ScrollableState>(_scrollable).position;
    position.jumpTo(
      position.pixels + tester.getTopLeft(badge).dy - viewTop - 2,
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(_heading).contains(tester.getCenter(badge)), isTrue);
    expect(
      tester.getRect(_heading).bottom,
      greaterThan(tester.getBottomLeft(badge).dy),
    );
    expect(visibleLease.released, isTrue);
    expect(cache.leasesFor('long'), hasLength(previousAcquires));

    position.jumpTo(position.pixels - tester.getSize(_heading).height - 4);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(badge).dy,
      greaterThan(tester.getBottomLeft(_heading).dy),
    );
    expect(cache.leasesFor('long'), hasLength(previousAcquires + 1));
    expect(cache.leasesFor('long').last.released, isFalse);
  });
}

void _checkTwoLineName(WidgetTester tester) {
  final label = _inRow('long', _longName);
  final level = _inRow('long', 'LL1');
  final paragraph = tester.renderObject<RenderParagraph>(label);
  final lineBoxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: _longName.length),
  );
  expect(lineBoxes.map((box) => box.top).toSet(), hasLength(2));
  final row = tester.getRect(_row('long'));
  final labelRect = tester.getRect(label);
  expect(labelRect.right, lessThanOrEqualTo(tester.getRect(level).left));
  for (final box in lineBoxes) {
    expect(labelRect.top + box.top, greaterThanOrEqualTo(row.top));
    expect(labelRect.top + box.bottom, lessThanOrEqualTo(row.bottom));
  }
}

void _checkRequirementsFit(
  WidgetTester tester,
  int? threshold,
  String standingThreshold,
) {
  final row = tester.getRect(_row('long'));
  final loyalty = tester.getRect(_inRow('long', 'LL2'));
  final playerLevel = _inRow('long', 'Player level: ${threshold ?? 'Unknown'}');
  final standing = find.descendant(
    of: _row('long'),
    matching: find.textContaining('Standing: $standingThreshold'),
  );
  expect(loyalty.overlaps(tester.getRect(playerLevel)), isFalse);
  expect(loyalty.bottom, lessThanOrEqualTo(tester.getRect(standing).top));
  expect(
    tester.getRect(playerLevel).bottom,
    lessThanOrEqualTo(tester.getRect(standing).top),
  );
  for (final finder in [playerLevel, standing]) {
    final paragraph = tester.renderObject<RenderParagraph>(finder);
    final end = paragraph.text.toPlainText().length;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: end - 1, extentOffset: end),
    );
    expect(boxes, isNotEmpty, reason: 'The last glyph must be laid out.');
    final origin = paragraph.localToGlobal(Offset.zero);
    for (final box in boxes) {
      expect(origin.dx + box.right, lessThan(row.right));
      expect(origin.dy + box.bottom, lessThanOrEqualTo(row.bottom));
    }
  }
}

void _checkHorizontalText(WidgetTester tester, Finder scroll) {
  final viewport = tester.getRect(scroll);
  final texts = find.descendant(of: scroll, matching: find.byType(RichText));
  for (final paragraph in tester.renderObjectList<RenderParagraph>(texts)) {
    final left = paragraph.localToGlobal(Offset.zero).dx;
    final selection = TextSelection(
      baseOffset: 0,
      extentOffset: paragraph.text.toPlainText().length,
    );
    for (final box in paragraph.getBoxesForSelection(selection)) {
      expect(left + box.left, greaterThanOrEqualTo(viewport.left));
      expect(left + box.right, lessThanOrEqualTo(viewport.right));
    }
  }
}
