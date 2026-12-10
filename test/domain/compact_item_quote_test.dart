import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/domain/compact_item_quote.dart';
import 'package:targrid/domain/decision.dart';

void main() {
  ItemDecision decision(
    Recommendation verdict, {
    bool? fleaEligible,
    num? flea = 1234567,
    num? trader = 21000,
  }) => ItemDecision(
    recommendation: verdict,
    reasons: const [],
    warnings: const [],
    fleaEligible: fleaEligible,
    fleaGross: flea,
    traderGross: trader,
    traderName: 'Therapist',
  );

  test(
    'Compact quote gives keep and check one current price with trader fallback',
    () {
      for (final verdict in [
        Recommendation.keep,
        Recommendation.keepForLater,
        Recommendation.check,
      ]) {
        final normal = CompactItemQuote.fromDecision(decision(verdict));
        expect(normal.label, '₽1,234,567');
        expect(normal.source, 'Flea');
        expect(normal.flea, isTrue);
        final excluded = CompactItemQuote.fromDecision(
          decision(verdict, fleaEligible: false),
        );
        expect(excluded.label, '₽21,000');
        expect(excluded.source, 'Therapist');
        expect(excluded.excluded, isTrue);
        final missing = CompactItemQuote.fromDecision(
          decision(verdict, flea: null, trader: null),
        );
        expect(missing.label, 'No price');
        expect(missing.source, isNull);
      }
    },
  );

  test('Terminal verdicts choose only the winning quote or no price', () {
    expect(
      CompactItemQuote.fromDecision(decision(Recommendation.trader)).label,
      '₽21,000',
    );
    expect(
      CompactItemQuote.fromDecision(decision(Recommendation.flea)).label,
      '₽1,234,567',
    );
    expect(
      CompactItemQuote.fromDecision(decision(Recommendation.priceUnavailable))
          .label,
      'No price',
    );
  });
}
