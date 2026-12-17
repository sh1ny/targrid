import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/ember/view_states.dart';

void main() {
  testWidgets('Material and line icons occupy the same empty-state badge', (
    tester,
  ) async {
    Widget host(Widget child) => MaterialApp(
      theme: blackgridTheme(Brightness.dark),
      home: Scaffold(body: child),
    );
    await tester.pumpWidget(
      host(
        const EmberEmptyState(
          icon: Icons.search,
          title: 'No matches',
          instruction: 'Try a different search.',
        ),
      ),
    );
    final material = find.byIcon(Icons.search);
    final materialBox = tester.getRect(material);
    final color = tester.widget<Icon>(material).color;
    await tester.pumpWidget(
      host(
        const EmberEmptyState(
          glyph: EmberGlyph.search,
          title: 'No matches',
          instruction: 'Try a different search.',
        ),
      ),
    );
    final line = find.byType(EmberIcon);
    expect(tester.widget<EmberIcon>(line).color, color);
    expect(tester.getRect(line).size, const Size.square(EmberSize.icon));
    expect(tester.getCenter(line), materialBox.center);
    expect(find.text('No matches'), findsOneWidget);
  });
}
