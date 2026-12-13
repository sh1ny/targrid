import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/ember/progress_bar.dart';

const _raster = Key('progress-bar-raster');

void main() {
  for (final (brightness, colors) in [
    (Brightness.dark, EmberColors.dark),
    (Brightness.light, EmberColors.light),
  ]) {
    testWidgets('paints the compact and headline ratios in $brightness', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      await _pump(tester, brightness, done: 1, total: 4);
      expect(tester.getSize(find.byKey(_raster)), const Size(100, 4));
      final node = tester.getSemantics(find.bySemanticsLabel('Quests'));
      expect(node.value, '1 of 4');
      expect(await _pixels(tester), [colors.inkSecondary, colors.press]);

      await _pump(tester, brightness, done: 4, total: 4, headline: true);
      expect(tester.getSize(find.byKey(_raster)), const Size(100, 8));
      expect(await _pixels(tester), [colors.ok, colors.ok]);

      await _pump(tester, brightness, done: 4, total: 4, allowComplete: false);
      expect(await _pixels(tester), [colors.inkSecondary, colors.inkSecondary]);

      await _pump(tester, brightness, done: 0, total: 4);
      expect(await _pixels(tester), [colors.press, colors.press]);
      semantics.dispose();
    });
  }

  testWidgets('does not draw a fraction for missing counts or a zero total', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final (done, total) in [(null, 4), (1, null), (0, 0)]) {
      await _pump(tester, Brightness.dark, done: done, total: total);
      expect(tester.getSize(find.byKey(_raster)).height, 0);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Quests')).value,
        total == 0 ? 'No total to track' : 'Unknown',
      );
    }
    semantics.dispose();
  });
}

Future<void> _pump(
  WidgetTester tester,
  Brightness brightness, {
  required int? done,
  required int? total,
  bool headline = false,
  bool allowComplete = true,
}) => tester.pumpWidget(
  MaterialApp(
    theme: ThemeData(brightness: brightness),
    home: Center(
      child: SizedBox(
        width: 100,
        child: RepaintBoundary(
          key: _raster,
          child: EmberProgressBar(
            done: done,
            total: total,
            label: 'Quests',
            headline: headline,
            allowComplete: allowComplete,
          ),
        ),
      ),
    ),
  ),
);

Future<List<Color>> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_raster),
  );
  return (await tester.runAsync(() async {
    final image = boundary.toImageSync();
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return [
        for (final x in [12, 72])
          Color.fromARGB(
            bytes.getUint8((image.width + x) * 4 + 3),
            bytes.getUint8((image.width + x) * 4),
            bytes.getUint8((image.width + x) * 4 + 1),
            bytes.getUint8((image.width + x) * 4 + 2),
          ),
      ];
    } finally {
      image.dispose();
    }
  }))!;
}
