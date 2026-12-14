import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/ui/quests/quest_availability_text.dart';
import 'package:targrid_progress/targrid_progress.dart';

void main() {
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
