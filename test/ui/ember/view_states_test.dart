import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/ui/ember/ember_icon.dart';
import 'package:targrid/ui/ember/ember_theme.dart';
import 'package:targrid/ui/ember/view_states.dart';

import '../../support/real_fonts.dart';

void main() {
  for (final (tone, scale, label) in [
    (
      EmberBannerTone.neutral,
      1.0,
      'offline banner preserves content and shows one compact action',
    ),
    (
      EmberBannerTone.error,
      1.8,
      'error banner wraps at enlarged text and keeps action reachable',
    ),
  ]) {
    testWidgets(label, (tester) async {
      await tester.runAsync(loadRealFonts);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var refreshed = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: blackgridTheme(Brightness.dark),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EmberStateBanner(
                      title: tone == EmberBannerTone.error
                          ? 'No item data yet'
                          : 'Item data out of date',
                      message: 'The current item data could not be downloaded.',
                      tone: tone,
                      connectionFailure: tone == EmberBannerTone.neutral,
                      action: OutlinedButton(
                        onPressed: () => refreshed++,
                        child: const Text('Refresh'),
                      ),
                    ),
                    if (tone == EmberBannerTone.neutral)
                      const Text('Saved item data'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final glyph = find.byType(EmberIcon);
      expect(
        tester.widget<EmberIcon>(glyph).glyph,
        tone == EmberBannerTone.error ? EmberGlyph.error : EmberGlyph.wifioff,
      );
      expect(tester.getSize(glyph), const Size.square(16));
      final action = find.widgetWithText(OutlinedButton, 'Refresh');
      if (scale == 1) {
        expect(tester.getSize(action).height, 24);
        expect(find.text('Saved item data').hitTestable(), findsOneWidget);
      }
      await tester.tap(action);
      expect(refreshed, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
