import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/quest_state_projection.dart';
import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/quests/quest_availability_text.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/quest_list_fixtures.dart';

QuestStateProjection _projection(List<CatalogTask> tasks) =>
    QuestStateProjection.build(
      catalog: ProgressCatalog(
        tasks: tasks,
        stations: const [],
        traders: [CatalogTraderLevels(id: 'p', name: 'Prapor')],
      ),
      mode: GameMode.pvp,
      winners: const {},
    )!;

void main() {
  test(
    'Compact prerequisite instructions distinguish blocked and unchecked gates',
    () {
      final cases = [
        ('start', [TaskStatus.active], 'Start Briefing'),
        ('fail', [TaskStatus.failed], 'Fail Briefing'),
        (
          'start-or-finish',
          [TaskStatus.active, TaskStatus.complete],
          'Start Briefing',
        ),
        (
          'finish-or-fail',
          [TaskStatus.complete, TaskStatus.failed],
          'Finish or fail Briefing',
        ),
        ('unchecked', [TaskStatus.unknown], 'Check Briefing'),
      ];
      final projection = _projection([
        listQuest('peer', name: 'Briefing'),
        for (final (id, statuses, _) in cases)
          listQuest(
            id,
            level: 20,
            prerequisites: [
              TaskPrerequisite(taskId: 'peer', statuses: statuses),
            ],
          ),
        listQuest(
          'missing',
          prerequisites: [
            TaskPrerequisite(
              taskId: 'opaque-id',
              statuses: [TaskStatus.complete],
            ),
          ],
        ),
      ]);
      for (final (id, _, expected) in cases) {
        final reasons = questLockReasons(
          projection,
          projection.byId[id]!,
          compact: true,
        );
        if (id == 'unchecked') {
          expect(reasons, contains(expected));
        } else {
          expect(reasons.first, expected);
        }
      }
      expect(
        questLockReasons(
          projection,
          projection.byId['missing']!,
          compact: true,
        ).first,
        'After a prerequisite',
      );
    },
  );

  test(
    'Compact loyalty reasons preserve the comparison and hide missing IDs',
    () {
      final cases = [
        (Comparison.atLeast, 'Prapor LL2'),
        (Comparison.greaterThan, 'Prapor LL>2'),
        (Comparison.atMost, 'Prapor LL≤2'),
        (Comparison.lessThan, 'Prapor LL<2'),
        (Comparison.equal, 'Prapor LL=2'),
      ];
      final projection = _projection([
        for (final (comparison, _) in cases)
          listQuest(
            comparison.name,
            traderRequirements: [
              TraderRequirement(
                traderId: 'p',
                type: TraderRequirementType.level,
                comparison: comparison,
                value: 2,
              ),
            ],
          ),
        listQuest(
          'missing',
          traderRequirements: const [
            TraderRequirement(
              traderId: 'opaque-id',
              type: TraderRequirementType.level,
              comparison: Comparison.atLeast,
              value: 2,
            ),
          ],
        ),
      ]);
      for (final (comparison, expected) in cases) {
        expect(
          questLockReasons(
            projection,
            projection.byId[comparison.name]!,
            compact: true,
          ).first,
          expected,
        );
      }
      expect(
        questLockReasons(
          projection,
          projection.byId['missing']!,
          compact: true,
        ).first,
        'Trader LL2',
      );
    },
  );
  test('Season 1 locks name the requirement', () {
    String? trader(String id) => id == 'trader' ? 'Prapor' : null;
    String? quest(String id) => id == 'peer' ? 'Big Customer' : null;
    String checked(CheckedReason reason) =>
        checkedQuestReason(reason, trader: trader, quest: quest);
    String unchecked(UncheckedReason reason) =>
        uncheckedQuestReason(reason, trader: trader, quest: quest);
    expect(
      checked(
        const LoyaltyTooLow(
          traderId: 'trader',
          comparison: Comparison.atMost,
          required: 2,
          actual: 3,
        ),
      ),
      'Requires Prapor loyalty at most 2.',
    );
    expect(
      unchecked(TraderDialogue(traderIds: ['trader'])),
      'Talk to Prapor to check this quest.',
    );
    expect(
      checked(const AlternativeTaken(taskId: 'peer')),
      'Blocked by Big Customer.',
    );
    expect(
      checked(const AlternativeAccepted(taskId: 'peer')),
      'Starting Big Customer locks this choice.',
    );
  });

  test('An unchecked gate is not proof of failure', () {
    String? unknown(String _) => null;
    expect(
      uncheckedQuestReason(
        const LevelUnset(required: 18),
        trader: unknown,
        quest: unknown,
      ),
      'Needs player level 18. Your level is unknown.',
    );
    expect(
      checkedQuestReason(
        const AlternativeTaken(taskId: 'catalog-id'),
        trader: unknown,
        quest: unknown,
      ),
      'Blocked by another quest.',
    );
  });
}
