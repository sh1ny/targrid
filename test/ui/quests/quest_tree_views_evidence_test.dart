import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/quest_tree_controller.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/ui/quests/quest_tree_layout.dart';
import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart' show questSnapshot;
import '../../support/quest_tree_fixtures.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

const _directory = String.fromEnvironment('QUEST_VIEWS_EVIDENCE_DIR');

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  for (final (size, theme) in [
    (const Size(960, 720), Brightness.light),
    (const Size(1920, 1080), Brightness.dark),
  ]) {
    testWidgets('capture Tree views at ${size.width.toInt()} in ${theme.name}', (
      tester,
    ) async {
      Future<void> tap(Finder finder) async {
        expect(finder.hitTestable(), findsOneWidget);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> capture(String state) async {
        expect(tester.takeException(), isNull);
        final layer =
            tester.binding.renderViews.single.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final directory = await Directory(_directory).create(recursive: true);
          final image = await layer.toImage(Offset.zero & size, pixelRatio: 1);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File(
              '${directory.path}/$state-${size.width.toInt()}-${theme.name}.png',
            ).writeAsBytes(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            );
          } finally {
            image.dispose();
          }
        });
      }

      await tester.runAsync(() async {
        await loadRealFonts();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      tester.platformDispatcher.platformBrightnessTestValue = theme;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final frozen = questTreeFixtures()['regular']!;
      final collector = frozen.tasks.singleWhere(
        (t) => t.normalizedName == 'collector',
      );
      final unknown = collector.prerequisites!
          .map((row) => frozen.tasksById[row.taskId]!)
          .singleWhere((task) => task.normalizedName == 'chemical-part-3')
          .id;
      final primary = frozen.tasksById[unknown]!.prerequisites!.single.taskId;
      final pack = jsonDecode(
        File('assets/maps/active.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final envelope = jsonDecode(
        File(
          'assets/maps/versions/${pack['version']}/evidence/quests/tasks_en.json',
        ).readAsStringSync(),
      ) as Map<String, Object?>;
      final names = envelope['data']! as Map<String, Object?>;
      final tasks = [
        for (final task in frozen.tasks)
          CatalogTask.fromJson({
            ...task.toJson(),
            'name': names['${task.id} name'] ?? task.name,
            if (task.id == unknown) 'kappaRequired': null,
          }),
      ];
      expect(tasks.length, greaterThan(450));
      final h = await pumpM1(tester, size: size);
      await installQuestCatalog(
        tester,
        h,
        questSnapshot(tasks: tasks, traders: frozen.traders!),
      );
      final q = h.services.questTree;
      await tester.runAsync(() async {
        await q.progress.setTaskState(unknown, ProgressTaskStatus.started);
        await q.progress.setTaskState(primary, ProgressTaskStatus.finished);
      });
      await pumpUntilComplete(tester, () => h.services.localProgress.settled);
      await tap(_key('nav-quests'));
      await chooseQuestView(tester, QuestView.tree);
      final docked = size.width > 1080;
      if (docked) await tap(_key('inspector-toggle'));

      QuestTrader? largest;
      var largestChain = 0;
      for (final trader in q.traders) {
        q.switchTrader(trader.id);
        final graph = layoutTraderQuests(q.view!, node: const Size(196, 50));
        if (graph.largestChainSize > largestChain) {
          largest = trader;
          largestChain = graph.largestChainSize;
        }
      }
      q.switchTrader(largest!.id);
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Fit'));
      await capture('whole-fit');
      for (var i = 0; i < 3; i++) {
        await tap(find.byTooltip('Zoom in'));
      }
      await capture('zoomed');

      q.chooseQuest(unknown);
      q.chooseTreeScope(QuestTreeScope.aroundSelected);
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Fit'));
      expect(q.unlockPath!.taskIds, isNotEmpty);
      await capture('around');

      q.chooseTreeScope(QuestTreeScope.kappaPath);
      await tester.pumpAndSettle();
      await tap(_key('inspector-toggle'));
      expect(find.text('Kappa: Unknown'), findsOneWidget);
      await capture('kappa');

      await tap(find.text('Open in List'));
      expect(_key('quest-list-row-$unknown').hitTestable(), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'Quest List row $unknown',
      );
      await capture('list');
    }, skip: _directory.isEmpty);
  }
}
