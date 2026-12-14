import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/ui/ember/theme_access.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid/ui/quests/quest_visuals.dart';
import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

Finder _key(String name) => find.byKey(ValueKey(name));

void main() {
  testWidgets('quest-tree: Only recorded objective progress is shown', (
    tester,
  ) async {
    final h = await pumpM1(tester, size: const Size(960, 720));
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          listQuest('zero', objectives: [TaskObjective(id: 'zero-objective')]),
          listQuest(
            'unknown',
            objectives: [TaskObjective(id: 'unknown-objective')],
          ),
        ],
      ),
    );
    await tester.runAsync(
      () => h.services.questTree.progress.setObjectiveComplete(
        'zero-objective',
        false,
      ),
    );
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await tester.tap(_key('nav-quests'));
    await tester.pumpAndSettle();
    await chooseQuestView(tester, QuestView.tree);
    expect(
      find.descendant(
        of: node('zero'),
        matching: find.textContaining('0 of 1 objectives'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: node('unknown'), matching: find.text('Available')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: node('unknown'),
        matching: find.textContaining('objectives'),
      ),
      findsNothing,
    );
  });
  for (final (size, theme) in [
    (const Size(960, 720), Brightness.light),
    (const Size(1081, 720), Brightness.dark),
    (const Size(1920, 1080), Brightness.dark),
  ]) {
    testWidgets(
      'Tree states and selected path at ${size.width} in ${theme.name}',
      (tester) async {
        await tester.runAsync(loadRealFonts);
        tester.platformDispatcher.platformBrightnessTestValue = theme;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final h = await pumpM1(tester, size: size);
        await installQuestCatalog(
          tester,
          h,
          questSnapshot(
            traders: traders,
            tasks: [
              listQuest('done', name: 'Supply inventory'),
              listQuest('open', name: 'Check the reserve'),
              listQuest('locked', name: 'Secure the manifest', level: 20),
              listQuest('failed', name: 'Recover the case', restartable: false),
              listQuest(
                'active',
                name: 'Trace the shipment',
                objectives: [
                  TaskObjective(id: 'invoice'),
                  TaskObjective(id: 'stock'),
                ],
                prerequisites: [
                  needs('done'),
                  needs('open'),
                  needs('locked'),
                  needs('failed', [TaskStatus.failed]),
                ],
              ),
              listQuest('elsewhere', name: 'Deliver the samples'),
            ],
          ),
        );
        final q = h.services.questTree;
        await tester.runAsync(() async {
          for (final (id, status) in [
            ('done', ProgressTaskStatus.finished),
            ('failed', ProgressTaskStatus.failed),
            ('active', ProgressTaskStatus.started),
          ]) {
            await q.progress.setTaskState(id, status);
          }
          await q.progress.setObjectiveComplete('invoice', true);
        });
        await pumpUntilComplete(tester, () => h.services.localProgress.settled);
        await tester.tap(_key('nav-quests'));
        await tester.pumpAndSettle();
        await chooseQuestView(tester, QuestView.tree);
        q.selectQuest('active');
        await tester.pumpAndSettle();
        expect(Theme.of(tester.element(node('active'))).brightness, theme);
        expect(_key('quest-trader-picker').hitTestable(), findsOneWidget);
        expect(_key('quest-search').hitTestable(), findsOneWidget);
        expect(
          _key('quest-minimap'),
          size.width == 1920 ? findsOneWidget : findsNothing,
        );
        for (final (id, word) in [
          ('done', 'Done'),
          ('open', 'Available'),
          ('locked', 'Locked'),
          ('failed', 'Failed'),
          ('active', 'Active'),
        ]) {
          expect(
            find
                .descendant(of: node(id), matching: find.text(word))
                .hitTestable(),
            findsOneWidget,
          );
        }
        final colors = tester.element(node('active')).ember;
        final links =
            tester
                    .widget<CustomPaint>(
                      find.byWidgetPredicate(
                        (w) => w is CustomPaint && w.painter is QuestGraphEdges,
                      ),
                    )
                    .painter!
                as QuestGraphEdges;
        for (final (id, dashed, color) in [
          ('locked', true, colors.accentLine),
          ('failed', false, colors.errInk),
        ]) {
          final border =
              tester
                      .widget<CustomPaint>(
                        find.descendant(
                          of: node(id),
                          matching: find.byWidgetPredicate(
                            (w) => w is CustomPaint && w.painter is QuestBorder,
                          ),
                        ),
                      )
                      .painter!
                  as QuestBorder;
          expect(border.dashed, dashed);
          expect(border.color, color);
          final link = links.routes.singleWhere(
            (route) => route.edge.from == id,
          );
          expect(links.strokeWidth(link.edge), 2);
        }
        expect(
          find.descendant(
            of: node('failed'),
            matching: find.byIcon(Icons.close),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('1 of 2 objectives'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
