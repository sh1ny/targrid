import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/domain/local_progress_store.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/fake_item_icon_cache.dart';
import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/quest_test_rig.dart';
import 'quest_widget_harness.dart';

Finder _key(String key) => find.byKey(ValueKey(key));
Finder _in(String key, Finder child) =>
    find.descendant(of: _key(key), matching: child);
Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('List meters show recorded completion and leave unknowns blank', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          listQuest(
            'partial',
            objectives: [
              TaskObjective(id: 'recorded-done'),
              TaskObjective(id: 'still-unknown'),
            ],
          ),
          listQuest(
            'zero',
            objectives: [TaskObjective(id: 'recorded-zero', count: 3)],
          ),
          listQuest('unknown', objectives: [TaskObjective(id: 'not-recorded')]),
        ],
      ),
    );
    final progress = h.services.questTree.progress;
    await tester.runAsync(() async {
      await progress.setObjectiveComplete('recorded-done', true);
      await progress.setObjectiveCount('recorded-zero', 0);
      await h.services.questTree.setState(
        'unknown',
        ProgressTaskStatus.finished,
        fence: progress.writeFence(),
      );
    });
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await _tap(tester, 'nav-quests');

    final bar = _key('quest-list-objective-progress');
    for (final (id, count) in [('partial', '1/2'), ('zero', '0/1')]) {
      final meter = _in('quest-list-row-$id', bar);
      expect(tester.getSize(meter).height, 4);
      expect(_in('quest-list-row-$id', find.text(count)), findsOneWidget);
    }

    await _tap(tester, 'quest-list-status-done');
    expect(_key('quest-list-row-unknown'), findsOneWidget);
    expect(_in('quest-list-row-unknown', bar), findsNothing);
    expect(_in('quest-list-row-unknown', find.text('0/1')), findsNothing);
    expect(_in('quest-list-row-unknown', find.text('1/1')), findsNothing);
  });

  testWidgets('Recorded count and completion show next to unknowns', (
    tester,
  ) async {
    final h = await pumpM1(tester);
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          listQuest(
            'q',
            objectives: [
              TaskObjective(
                id: 'count',
                count: 3,
                description: 'Collect screws',
              ),
              TaskObjective(id: 'done', description: 'Mark the cache'),
              TaskObjective(
                id: 'missing',
                description: 'Find the report',
                optional: true,
              ),
            ],
          ),
        ],
      ),
    );
    final progress = h.services.questTree.progress;
    await tester.runAsync(() async {
      await progress.setObjectiveCount('count', 0);
      await progress.setObjectiveComplete('done', true);
      await h.services.questTree.setState(
        'q',
        ProgressTaskStatus.finished,
        fence: progress.writeFence(),
      );
    });
    await pumpUntilComplete(tester, () => h.services.localProgress.settled);
    await _tap(tester, 'nav-quests');
    await _tap(tester, 'quest-list-status-done');
    await _tap(tester, 'quest-list-row-q');
    expect(
      _in('quest-inspector-objective-count', find.text('0 of 3')),
      findsOneWidget,
    );
    expect(
      _in('quest-inspector-objective-done', find.bySemanticsLabel('Complete')),
      findsOneWidget,
    );
    expect(
      _in(
        'quest-inspector-objective-missing',
        find.bySemanticsLabel('Progress not recorded'),
      ),
      findsOneWidget,
    );
    expect(find.text('Progress not recorded for 1 of 3'), findsOneWidget);
    final done = tester.widget<Text>(find.text('Mark the cache'));
    expect(done.style?.decoration, TextDecoration.lineThrough);
    expect(
      tester
          .getSize(
            find.byKey(const ValueKey('quest-inspector-objective-missing')),
          )
          .height,
      30,
    );
    expect(
      tester.getTopLeft(find.text('Open in Tree')).dy,
      greaterThan(tester.getBottomLeft(find.text('Find the report')).dy),
    );
    expect(
      _in('quest-inspector-objective-missing', find.text('Optional')),
      findsOneWidget,
    );
    expect(find.text('1 of 3 listed objectives complete'), findsOneWidget);
  });

  testWidgets(
    'Keyboard activation reveals a long objective without growing its row',
    (tester) async {
      const description =
          'Recover the sealed folder from the fourth drawer behind the western stairs of the three-storey Dorms.';
      final h = await pumpM1(tester, size: const Size(960, 720));
      await installQuestCatalog(
        tester,
        h,
        questSnapshot(
          traders: traders,
          tasks: [
            listQuest(
              'q',
              objectives: [TaskObjective(id: 'long', description: description)],
            ),
          ],
        ),
      );
      await _tap(tester, 'nav-quests');
      await _tap(tester, 'quest-list-row-q');

      final row = find.byKey(const ValueKey('quest-inspector-objective-long'));
      expect(tester.getSize(row).height, 30);
      expect(find.text(description, findRichText: true), findsOneWidget);
      Focus.of(tester.element(find.text(description))).requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(description, findRichText: true), findsNWidgets(2));
      expect(tester.getSize(row).height, 30);
    },
  );

  testWidgets('Current progress cannot be read', (tester) async {
    final db = QuestWidgetDatabase();
    final rig = QuestTestRig(database: db);
    addTearDown(rig.close);
    await tester.runAsync(() async {
      await rig.start(
        questSnapshot(
          traders: traders,
          tasks: [
            listQuest(
              'q',
              objectives: [
                TaskObjective(id: 'missing', description: 'Find the report'),
              ],
            ),
          ],
        ),
        attach: true,
      );
      db.readFailure = const ProgressStorageFailure('Progress file locked.');
      rig.logState('unrelated', ProgressTaskStatus.started, rig.now, 1);
      await rig.when(() => rig.quests.questStates?.unavailableReason != null);
    });
    rig.quests.chooseQuest('q');
    await pumpQuests(tester, rig.quests, inspector: true);
    expect(find.text('Find the report'), findsOneWidget);
    expect(find.textContaining('Progress not recorded for'), findsNothing);
    expect(find.bySemanticsLabel('Progress unavailable'), findsOneWidget);
  });

  testWidgets('Picture missing or rebound', (tester) async {
    const first = 'https://assets.tarkov.dev/quest-a.webp';
    const second = 'https://assets.tarkov.dev/quest-b.webp';
    final cache = FakeItemIconCache();
    final h = await pumpM1(
      tester,
      itemIcons: cache,
      size: const Size(960, 720),
    );
    await installQuestCatalog(
      tester,
      h,
      questSnapshot(
        traders: traders,
        tasks: [
          listQuest('a', name: 'First quest', pictureLink: first),
          listQuest('b', name: 'Second quest', pictureLink: second),
          listQuest('c', name: 'No picture'),
        ],
      ),
    );
    final png = File.fromUri(
      h.createTempDirectory('quest-picture-').uri.resolve('quest.png'),
    )..writeAsBytesSync(tinyPng);
    await _tap(tester, 'nav-quests');
    expect(cache.questAcquires, isEmpty);
    await _tap(tester, 'quest-list-row-a');
    expect(cache.questAcquires, [('a', first)]);
    final frame = _key('quest-inspector-picture');
    final size = tester.getSize(frame);
    expect(size.width, closeTo(size.height * 2, 1));
    expect(_in('quest-inspector-picture', find.byType(Image)), findsNothing);
    final old = cache.leasesFor('a').single;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(old.released, isTrue);
    await _tap(tester, 'quest-list-row-b');
    expect(cache.questAcquires, [('a', first), ('b', second)]);
    old.value = ReadyPicture(png);
    await tester.pump();
    expect(_in('quest-inspector-picture', find.byType(Image)), findsNothing);
    final fresh = cache.leasesFor('b').single;
    fresh.value = ReadyPicture(png);
    await tester.runAsync(() async {
      await tester.pump();
      final image = tester.widget<Image>(
        _in('quest-inspector-picture', find.byType(Image)),
      );
      expect((image.image as ResizeImage).imageProvider, isA<FileImage>());
    });
    expect(tester.getSize(frame), size);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(fresh.released, isTrue);
    await _tap(tester, 'quest-list-row-c');
    expect(cache.questAcquires, [('a', first), ('b', second)]);
    expect(tester.getSize(frame), size);
  });
}
