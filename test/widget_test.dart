import 'package:targrid/domain/catalog.dart';
import 'package:targrid/ui/map_screen.dart';
import 'package:targrid/ui/panels.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/m1_widget_harness.dart';

void main() {
  testWidgets('Unknown first run shows the map without an inspection', (
    tester,
  ) async {
    final h = await pumpM1(tester, mode: GameMode.unknown);
    expect(find.byKey(const Key('nav-map')), findsOneWidget);
    expect(find.byKey(const Key('nav-scanner')), findsOneWidget);
    expect(find.byKey(const Key('nav-quests')), findsOneWidget);
    expect(find.text('Database'), findsNothing);
    expect(find.text('Progression'), findsNothing);
    expect(find.text('Tools'), findsNothing);
    expect(find.text('Latest accepted scan'), findsNothing);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.text('Active map'), findsNothing);
    expect(find.byKey(const Key('answer-strip')), findsNothing);
    expect(find.byKey(const Key('map-answer-card')), findsNothing);
    expect(find.byKey(const Key('map-review-notice')), findsNothing);
    expect(
      find.descendant(
        of: find.byType(MapScreen),
        matching: find.byWidgetPredicate(
          (w) => w is GridPanel && w.icon == Icons.center_focus_strong,
        ),
      ),
      findsNothing,
    );
    expect(h.requests, isEmpty);
    await tester.tap(find.byKey(const Key('nav-scanner')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('answer-strip')),
        matching: find.text('Find an item'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
