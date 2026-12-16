import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/ember_compact_controls.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/ember_theme.dart';

import '../../support/real_fonts.dart';

void main() {
  testWidgets('shared controls use the agreed sizes and preserve selection', (
    tester,
  ) async {
    await tester.runAsync(loadRealFonts);
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: blackgridTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => Wrap(
                children: [
                  EmberChip(
                    label: 'Kappa only',
                    selected: selected,
                    onPressed: () => setState(() => selected = !selected),
                  ),
                  const EmberCompactIconButton(
                    glyph: EmberGlyph.plus,
                    label: 'Zoom in',
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final chip = find.byType(EmberChip);
    expect(
      tester.getSemantics(chip),
      isSemantics(label: 'Kappa only', hasToggledState: true, isToggled: false),
    );
    expect(tester.getSize(chip).height, 24);
    expect(
      tester.getSize(find.byType(EmberCompactIconButton)),
      const Size.square(28),
    );
    await tester.tap(chip);
    await tester.pump();
    expect(selected, isTrue);
    expect(
      tester.getSemantics(chip),
      isSemantics(label: 'Kappa only', hasToggledState: true, isToggled: true),
    );
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });

  for (final (current, next) in [('F', 'G'), ('Page Down', 'Page Down')]) {
    testWidgets('arrow navigation starts at the current choice ($current)', (
      tester,
    ) async {
      final choices = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: blackgridTheme(Brightness.dark),
          home: Scaffold(
            body: Center(
              child: EmberPillSelect<String>(
                tooltip: 'Choose a key',
                value: current,
                onChanged: choices.add,
                items: [
                  for (final key in ['A', 'F', 'G', 'Page Down'])
                    DropdownMenuItem(value: key, child: Text(key)),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(choices, [next]);
    });
  }

  testWidgets(
    'pill picker distinguishes dismissal from choosing a null value',
    (tester) async {
      await tester.runAsync(loadRealFonts);
      final choices = <String?>[];
      const key = ValueKey('voice');
      await tester.pumpWidget(
        MaterialApp(
          theme: blackgridTheme(Brightness.light),
          home: Scaffold(
            body: Center(
              child: EmberPillSelect<String?>(
                key: key,
                tooltip: 'Choose voice',
                value: 'sample',
                onChanged: choices.add,
                items: const [
                  DropdownMenuItem(
                    value: 'sample',
                    child: Text('Sample voice'),
                  ),
                  DropdownMenuItem(child: Text('Windows default')),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byKey(key)).height, 28);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Windows default'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(choices, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Windows default'));
      await tester.pumpAndSettle();
      expect(choices, [null]);
    },
  );
}
