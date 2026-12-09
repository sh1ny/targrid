import 'package:targrid/ui/map_answer_visibility.dart';
import 'package:test/test.dart';

void main() {
  test('dismissal is per inspection and per offer, never per item', () {
    final model = MapAnswerVisibility()..update(inspection: 1, offer: 7);
    model.dismiss(MapAnswerFloat.item);
    model.update(inspection: 1, offer: 7);
    expect(model.showsItem, isFalse);
    expect(model.showsReview, isTrue);
    model.dismiss(MapAnswerFloat.review);
    model.update(inspection: 2, offer: 7);
    expect(model.showsItem, isTrue);
    expect(model.showsReview, isFalse);
    model.update(inspection: 2, offer: 8);
    expect(model.showsReview, isTrue);
  });

  test('Escape prefers focus, falls back to recency and ignores repeat', () {
    final model = MapAnswerVisibility()..update(inspection: 1, offer: null);
    model.update(inspection: 1, offer: 7);
    expect(model.escapeTarget(), MapAnswerFloat.review);
    expect(
      model.escapeTarget(focused: MapAnswerFloat.item),
      MapAnswerFloat.item,
    );
    expect(
      model.escapeTarget(focused: MapAnswerFloat.review),
      MapAnswerFloat.review,
    );
    expect(model.escapeTarget(repeated: true), isNull);
    expect(model.escapeTarget(covered: true), isNull);
    model.dismiss(MapAnswerFloat.review);
    expect(
      model.escapeTarget(focused: MapAnswerFloat.review),
      MapAnswerFloat.item,
    );
    model.dismiss(MapAnswerFloat.item);
    expect(model.escapeTarget(), isNull);
  });

  test(
    'reprojection is not a new showing but returning from unavailable is',
    () {
      final model = MapAnswerVisibility()..update(inspection: 1, offer: 7);
      model.update(inspection: 1, offer: 7);
      expect(model.escapeTarget(), MapAnswerFloat.review);
      model.update(inspection: null, offer: 7);
      model.update(inspection: 1, offer: 7);
      expect(model.escapeTarget(), MapAnswerFloat.item);
    },
  );
}
