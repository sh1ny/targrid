import 'decision.dart';
import 'number_text.dart';

/// The single price used beside a compact verdict plate.
final class CompactItemQuote {
  const CompactItemQuote._(
    this.amount,
    this.source, {
    this.flea = false,
    this.excluded = false,
  });

  /// Picks the price for [decision], falling back to the trader for open verdicts.
  factory CompactItemQuote.fromDecision(ItemDecision decision) {
    if (decision.recommendation == Recommendation.priceUnavailable) {
      return const CompactItemQuote._(null, null);
    }
    final useFlea = switch (decision.recommendation) {
      Recommendation.flea => true,
      Recommendation.keep ||
      Recommendation.keepForLater ||
      Recommendation.check =>
        decision.fleaEligible != false && decision.fleaGross != null,
      _ => false,
    };
    if (useFlea) {
      return CompactItemQuote._(decision.fleaGross, 'Flea', flea: true);
    }
    final trader = decision.traderGross;
    return CompactItemQuote._(
      trader,
      trader == null ? null : decision.traderName ?? 'Trader',
      excluded: trader != null && decision.fleaEligible == false,
    );
  }

  /// Gross roubles, if known.
  final num? amount;

  /// The Flea or trader label when a source is known.
  final String? source;

  /// Whether this is the Flea quote whose age can be shown separately.
  final bool flea;

  /// Whether a trader quote is shown and the item cannot be sold on the Flea.
  final bool excluded;

  /// The formatted amount; does not add a source, age, or verdict reason.
  String get label => amount == null ? 'No price' : rub(amount);
}
