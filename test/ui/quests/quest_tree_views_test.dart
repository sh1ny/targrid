import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/quest_tree_controller.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid/ui/quests/quests_screen.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/quest_test_rig.dart';
import 'quest_widget_harness.dart';

void main() {
  const reward = [CatalogItemReward(itemId: 'marker', quantity: 1)];
  Finder control(String label) => find.text(label).first;
  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(control(label));
    await tester.pumpAndSettle();
  }

  Future<QuestTestRig> start(
    WidgetTester tester, {
    bool hasKappa = true,
    bool hasKnownParents = true,
  }) async {
    final rig = QuestTestRig();
    addTearDown(rig.close);
    await tester.runAsync(
      () => rig.start(
        questSnapshot(
          traders: traders,
          items: [marker],
          tasks: [
            quest('root', kappa: false),
            quest(
              'parent',
              prerequisites: hasKnownParents ? [needs('root')] : null,
            ),
            quest(
              'target',
              trader: 'mechanic',
              kappa: hasKappa,
              finish: reward,
              prerequisites: [needs('parent')],
            ),
            quest(
              'next',
              trader: 'mechanic',
              kappa: false,
              prerequisites: [needs('target'), needs('unrelated')],
            ),
            quest('unrelated', finish: reward),
            quest('isolated', kappa: false),
            quest(
              'unchecked',
              trader: 'missing-trader',
              kappa: false,
              prerequisites: null,
            ),
          ],
        ),
        attach: true,
      ),
    );
    await pumpQuests(tester, rig.quests, inspector: true);
    return rig;
  }

  testWidgets('quest-tree: Focused graph', (tester) async {
    final rig = await start(tester);
    rig.quests.chooseQuest('target');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Around selected').first);
    await tester.pumpAndSettle();
    for (final id in ['root', 'parent', 'target', 'next']) {
      expect(node(id), findsOneWidget);
    }
    expect(node('unrelated'), findsNothing);
    expect(rig.quests.nodeDimmed('next'), isFalse);
    expect(rig.quests.onPath('next'), isFalse);
    expect(
      find.text('An unlock shown here can also need quests outside this view.'),
      findsOneWidget,
    );
    rig.quests.selectQuest('parent');
    await tester.pumpAndSettle();
    expect(node('next'), findsNothing);
    expect(rig.quests.currentTrader!.id, 'mechanic');
  });

  testWidgets('quest-tree: Unknown flags and missing coverage', (tester) async {
    final rig = await start(tester);
    await tester.tap(find.text('Kappa path').first);
    await tester.pumpAndSettle();
    expect(node('root'), findsOneWidget);
    expect(node('parent'), findsOneWidget);
    expect(node('target'), findsOneWidget);
    expect(node('next'), findsNothing);
    expect(node('unrelated'), findsNothing);
    rig.quests.selectQuest('parent');
    await tester.pumpAndSettle();
    expect(find.text('Kappa: Unknown'), findsOneWidget);
    expect(
      find.text('1 quest with unknown Kappa status not shown.'),
      findsOneWidget,
    );
    rig.quests.selectQuest('root');
    await tester.pumpAndSettle();
    expect(find.text('Kappa: not itself marked for Kappa'), findsOneWidget);
    await tester.runAsync(
      () => mark(rig, 'target', ProgressTaskStatus.finished),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: node('target'),
        matching: find.textContaining('Done'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Kappa path without marked quests still reports unknown flags', (
    tester,
  ) async {
    await start(tester, hasKappa: false);
    await choose(tester, 'Kappa path');
    expect(
      find.text('No quests are marked for Kappa in this mode'),
      findsOneWidget,
    );
    expect(
      find.text('2 quests with unknown Kappa status not shown.'),
      findsOneWidget,
    );
  });

  testWidgets('quest-tree: Owning trader jump from Kappa path', (tester) async {
    final rig = await start(tester);
    await choose(tester, 'Kappa path');
    rig.quests.selectQuest('parent');
    await tester.pumpAndSettle();
    await choose(tester, "Open in Therapist's quests");
    expect(rig.quests.treeScope, QuestTreeScope.wholeTrader);
    expect(rig.quests.selectedId, 'parent');
    expect(node('parent').hitTestable(), findsOneWidget);
    expect(
      tester.state<QuestsScreenState>(find.byType(QuestsScreen)).graphHasFocus,
      isTrue,
    );
  });

  testWidgets('quest-tree: A prerequisite list is unknown', (tester) async {
    final rig = await start(tester, hasKnownParents: false);
    await choose(tester, 'Kappa path');
    expect(find.text('Some prerequisites are unknown.'), findsOneWidget);
    expect(node('root'), findsNothing);
    rig.quests.selectQuest('target');
    await tester.pumpAndSettle();
    expect(rig.quests.unlockPath!.uncheckedTaskIds, {'parent'});
  });

  testWidgets('quest-tree: No valid selection or no known links', (
    tester,
  ) async {
    final rig = await start(tester);
    await choose(tester, 'Around selected');
    expect(find.text('Choose a quest in Whole trader.'), findsOneWidget);
    rig.quests.chooseQuest('unrelated');
    await tester.pumpAndSettle();
    // `unrelated` has one known unlock, but its unlock has another branch.
    expect(node('next'), findsOneWidget);
    expect(node('target'), findsNothing);
    rig.quests.selectQuest(null);
    await tester.pumpAndSettle();
    expect(find.text('Choose a quest in Whole trader.'), findsOneWidget);
    rig.quests.chooseQuest('isolated');
    await tester.pumpAndSettle();
    expect(find.text('No linked quests in this data.'), findsOneWidget);
    rig.quests.chooseQuest('unchecked');
    await tester.pumpAndSettle();
    expect(find.text('Some prerequisites are unknown.'), findsOneWidget);
    expect(
      find.descendant(
        of: node('unchecked'),
        matching: find.textContaining('Other trader'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('quest-tree: Trader pick and return to Around selected', (
    tester,
  ) async {
    final rig = await start(tester);
    rig.quests.chooseQuest('target');
    await tester.pumpAndSettle();
    await choose(tester, 'Around selected');
    rig.quests.switchTrader('therapist');
    await tester.pumpAndSettle();
    expect(rig.quests.treeScope, QuestTreeScope.wholeTrader);
    expect(rig.quests.selectedId, isNull);
    expect(rig.quests.nodeDimmed('unrelated'), isFalse);
    await choose(tester, 'Around selected');
    expect(rig.quests.selectedId, 'target');
    expect(rig.quests.currentTrader!.id, 'therapist');
  });

  testWidgets('quest-tree: Hidden and visible matches', (tester) async {
    final rig = await start(tester);
    rig.quests.chooseQuest('target');
    await tester.pumpAndSettle();
    await choose(tester, 'Kappa path');
    rig.quests.chooseReward('marker');
    await tester.pumpAndSettle();
    expect(find.text('Rewards MS2000 marker · 2 quests'), findsOneWidget);
    expect(
      find.text('MS2000 marker rewards in this view: 1 quest'),
      findsOneWidget,
    );
    expect(rig.quests.matchCount('therapist'), 1);
    expect(rig.quests.matchCount('mechanic'), 1);
    rig.quests.chooseQuest('isolated');
    await tester.pumpAndSettle();
    await choose(tester, 'Around selected');
    rig.quests.chooseReward('marker');
    await tester.pumpAndSettle();
    expect(
      find.text('MS2000 marker rewards in this view: 0 quests'),
      findsOneWidget,
    );
    expect(rig.quests.scrollRequest, isNull);
  });

  testWidgets(
    'quest-tree: Explicit jumps from each graph view focus their node',
    (tester) async {
      final rig = await start(tester);
      // Arrow traversal in an isolated slice cannot reach any hidden node.
      rig.quests.chooseQuest('isolated');
      await tester.pumpAndSettle();
      await choose(tester, 'Around selected');
      final screen = tester.state<QuestsScreenState>(find.byType(QuestsScreen));
      screen.restoreQuestFocus('isolated');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(rig.quests.focusedId, 'isolated');
      final state = tester.state<QuestsScreenState>(find.byType(QuestsScreen));
      for (final (scope, destination, next) in [
        (QuestTreeScope.wholeTrader, 'target', QuestTreeScope.wholeTrader),
        (
          QuestTreeScope.aroundSelected,
          'target',
          QuestTreeScope.aroundSelected,
        ),
        (QuestTreeScope.kappaPath, 'target', QuestTreeScope.kappaPath),
        (QuestTreeScope.kappaPath, 'unrelated', QuestTreeScope.wholeTrader),
      ]) {
        rig.quests.chooseTreeScope(scope);
        await tester.pumpAndSettle();
        rig.quests.chooseQuest(destination);
        await tester.pumpAndSettle();
        expect(rig.quests.treeScope, next);
        expect(rig.quests.selectedId, destination);
        expect(rig.quests.focusedId, destination);
        expect(node(destination).hitTestable(), findsOneWidget);
        expect(state.graphHasFocus, isTrue);
      }
      for (final scope in QuestTreeScope.values) {
        rig.quests.chooseTreeScope(scope);
        await tester.pumpAndSettle();
        rig.quests.openInTrader('parent');
        await tester.pumpAndSettle();
        expect(rig.quests.treeScope, QuestTreeScope.wholeTrader);
        expect(rig.quests.selectedId, 'parent');
        expect(node('parent').hitTestable(), findsOneWidget);
        expect(state.graphHasFocus, isTrue);
      }
    },
  );

  testWidgets('quest-tree: Replacing an open Around selected menu', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 1080);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final rig = await start(tester);
    rig.quests.chooseQuest('target');
    rig.quests.chooseTreeScope(QuestTreeScope.aroundSelected);
    await tester.pumpAndSettle();
    final state = tester.state<QuestsScreenState>(find.byType(QuestsScreen));
    state.restoreQuestFocus('parent');
    await tester.pumpAndSettle();
    await tester.tap(node('parent'), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(find.text('Show details'), findsOneWidget);

    for (final id in ['parent', 'next']) {
      final target = node(id);
      // Dispatch the node gesture before the old anchor's deferred release.
      tester
          .widget<QuestCanvasNode>(target)
          .onMenu(TapDownDetails(globalPosition: tester.getCenter(target)));
      await tester.pumpAndSettle();
      expect(rig.quests.selectedId, id);
      expect(
        find.text('Show details'),
        findsOneWidget,
        reason: 'Reopened for $id',
      );
      expect(node('parent'), findsOneWidget);
      expect(node('next'), findsOneWidget);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Show details'), findsNothing);
    expect(rig.quests.selectedId, 'next');
    expect(node('unrelated'), findsOneWidget);
  });

  testWidgets('quest-tree: Opening the menu does not move the drawn graph', (
    tester,
  ) async {
    final rig = await start(tester);
    rig.quests.chooseQuest('target');
    rig.quests.chooseTreeScope(QuestTreeScope.aroundSelected);
    await tester.pumpAndSettle();
    final warning = find.text(
      'An unlock shown here can also need quests outside this view.',
    );
    expect(warning, findsOneWidget);
    final state = tester.state<QuestsScreenState>(find.byType(QuestsScreen));
    state.restoreQuestFocus('parent');
    await tester.pumpAndSettle();
    final parent = node('parent');
    final original = tester.getRect(parent);
    await tester.tap(parent, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(find.text('Show details'), findsOneWidget);
    expect(tester.getRect(parent), original);
    expect(warning, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(warning, findsNothing);
  });

  testWidgets('quest-tree: Opening a menu in Around selected', (tester) async {
    final rig = await start(tester);
    for (final (keyboard, hide) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      rig.quests.chooseQuest('target');
      await tester.pumpAndSettle();
      await choose(tester, 'Around selected');
      rig.quests.focusQuest('parent');
      await tester.pumpAndSettle();
      if (keyboard) {
        final state = tester.state<QuestsScreenState>(
          find.byType(QuestsScreen),
        );
        state.restoreQuestFocus('parent');
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      } else {
        final state = tester.state<QuestsScreenState>(
          find.byType(QuestsScreen),
        );
        state.restoreQuestFocus('parent');
        await tester.pumpAndSettle();
        await tester.tap(node('parent'), buttons: kSecondaryMouseButton);
      }
      await tester.pumpAndSettle();
      expect(find.text('Show details'), findsOneWidget);
      expect(node('next'), findsOneWidget);
      if (hide) {
        final screen = tester.widget<QuestsScreen>(find.byType(QuestsScreen));
        final view = screen.view as ValueNotifier<QuestView>;
        view.value = QuestView.progress;
        await tester.pumpAndSettle();
        view.value = QuestView.tree;
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
      expect(node('next'), findsNothing);
      expect(rig.quests.selectedId, 'parent');
    }
  });
}
