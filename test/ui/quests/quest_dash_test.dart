import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/ui/quests/quest_visuals.dart';

void main() {
  test('conditional routes consume whole dash strokes within the budget', () {
    final route = Path()..lineTo(18, 0);
    final fitting = boundedQuestDashes(route, on: 5, off: 4, limit: 2)!;
    final pieces = fitting.path.computeMetrics().toList();
    expect(fitting.pieces, 2);
    expect(pieces.map((piece) => piece.length), [5, 5]);
    expect(pieces[1].getTangentForOffset(0)!.position, const Offset(9, 0));
    expect(boundedQuestDashes(route, on: 5, off: 4, limit: 1), isNull);
  });
}
