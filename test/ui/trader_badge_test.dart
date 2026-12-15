import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/application/quest_state_projection.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/picture_viewport.dart';
import 'package:targrid/ui/trader_badge.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../support/fake_item_icon_cache.dart';
import '../support/real_fonts.dart';

void main() {
  const link = 'https://assets.tarkov.dev/portrait.png';
  final trader = CatalogTraderLevels(
    id: 'trader',
    name: 'Test Trader',
    portraitLink: link,
  );
  late FakeItemIconCache cache;
  setUp(() => cache = FakeItemIconCache());

  Widget badge([CatalogTraderLevels? value]) => TraderBadge(
    name: (value ?? trader).name,
    trader: value ?? trader,
    cache: cache,
  );
  Widget host(Widget child) => MaterialApp(
    home: Center(child: PictureViewport(child: child)),
  );

  Future<void> showFile(WidgetTester tester, List<int> bytes) async {
    final directory = Directory.systemTemp.createTempSync('trader-badge-test');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File.fromUri(directory.uri.resolve('portrait.png'))
      ..writeAsBytesSync(bytes);
    await tester.runAsync(() async {
      cache.leases.last.value = ReadyPicture(file);
      await tester.pump();
      final finder = find.byType(Image);
      final image = tester.widget<Image>(finder);
      final stream = image.image.resolve(
        createLocalImageConfiguration(tester.element(finder)),
      );
      final done = Completer<void>();
      final listener = ImageStreamListener(
        (_, _) => done.complete(),
        onError: (_, _) => done.complete(),
      );
      stream.addListener(listener);
      await done.future;
      stream.removeListener(listener);
    });
    await tester.pump();
  }

  testWidgets('portrait replaces initials at the same size', (tester) async {
    await tester.pumpWidget(host(badge()));
    await tester.pump();
    expect(find.text('TT'), findsOneWidget);
    final size = tester.getSize(find.byType(TraderBadge));
    await showFile(tester, tinyPng);
    expect(find.text('TT'), findsNothing);
    expect(tester.getSize(find.byType(TraderBadge)), size);
    expect(size, const Size.square(28));
  });

  testWidgets('missing and undecodable portraits leave initials', (
    tester,
  ) async {
    await tester.pumpWidget(host(badge()));
    await tester.pump();
    expect(find.text('TT'), findsOneWidget);
    await showFile(tester, [0, 1, 2]);
    expect(find.text('TT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'entering the viewport acquires the catalog trader; clipped badges acquire nothing',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        host(
          SizedBox(
            height: 100,
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(children: [const SizedBox(height: 130), badge()]),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(cache.traderAcquires, isEmpty);
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(cache.traderAcquires, [(trader.id, link)]);
    },
  );

  testWidgets('relayout acquires and releases without scrolling', (
    tester,
  ) async {
    final above = ValueNotifier<double>(130);
    addTearDown(above.dispose);
    await tester.pumpWidget(
      host(
        SizedBox(
          height: 100,
          child: SingleChildScrollView(
            child: Column(
              children: [
                ValueListenableBuilder<double>(
                  valueListenable: above,
                  builder: (_, height, _) => SizedBox(height: height),
                ),
                badge(),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(cache.traderAcquires, isEmpty);
    above.value = 25;
    await tester.pumpAndSettle();
    expect(cache.traderAcquires, [(trader.id, link)]);
    above.value = 130;
    await tester.pumpAndSettle();
    expect(cache.leases.single.released, isTrue);
  });

  testWidgets('hide and rebind release old work without serving late results', (
    tester,
  ) async {
    await tester.pumpWidget(host(badge()));
    await tester.pump();
    final first = cache.leases.single;
    final next = CatalogTraderLevels(
      id: trader.id,
      name: 'Another',
      portraitLink: '$link/next',
    );
    await tester.pumpWidget(host(badge(next)));
    await tester.pump();
    expect(first.released, isTrue);
    first.value = ReadyPicture(File('unused.png'));
    await tester.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.text('A'), findsOneWidget);
    final second = cache.leases.last;
    await tester.pumpWidget(
      host(Visibility(visible: false, maintainState: true, child: badge(next))),
    );
    await tester.pump();
    expect(second.released, isTrue);
  });

  for (final brightness in Brightness.values) {
    testWidgets('recorded ring shapes and colors in $brightness', (
      tester,
    ) async {
      final colors = brightness == Brightness.dark
          ? EmberColors.dark
          : EmberColors.light;
      const frame = ValueKey('badge-raster');
      for (final state in QuestDisplayState.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Center(
              child: RepaintBoundary(
                key: frame,
                child: SizedBox.square(
                  dimension: 40,
                  child: Center(
                    child: TraderBadge(name: 'Trader', state: state),
                  ),
                ),
              ),
            ),
          ),
        );
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(frame),
        );
        final pixels = (await tester.runAsync(() async {
          final image = boundary.toImageSync(pixelRatio: 2);
          try {
            return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          } finally {
            image.dispose();
          }
        }))!;
        Color pixel(int x, [int y = 31]) {
          final start = (y * 2 * 80 + x * 2 + 1) * 4;
          return Color.fromARGB(
            pixels.getUint8(start + 3),
            pixels.getUint8(start),
            pixels.getUint8(start + 1),
            pixels.getUint8(start + 2),
          );
        }

        final fill = switch (state) {
          QuestDisplayState.active => colors.ink,
          QuestDisplayState.done => colors.ok,
          QuestDisplayState.failed => colors.errInk,
          QuestDisplayState.available => colors.canvas,
          QuestDisplayState.locked => colors.press,
        };
        expect(
          pixel(35),
          colors.canvas,
          reason: 'Canvas-colored gap for $state',
        );
        if (state == QuestDisplayState.available ||
            state == QuestDisplayState.locked) {
          expect(pixel(31), fill, reason: 'Center of $state');
          final ringColor = state == QuestDisplayState.available
              ? colors.ok
              : colors.inkTertiary;
          expect(
            [
              for (var y = 27; y < 35; y++)
                for (var x = 27; x < 35; x++) pixel(x, y),
            ],
            contains(ringColor),
            reason: 'Outline of $state',
          );
          continue;
        }
        expect(
          pixel(29),
          state == QuestDisplayState.active ? colors.canvas : fill,
          reason: 'Left of $state',
        );
        expect(pixel(33), fill, reason: 'Right of $state');
      }
    });

    testWidgets('uses the real monogram font and corner ring in $brightness', (
      tester,
    ) async {
      await tester.runAsync(loadRealFonts);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const Center(
            child: TraderBadge(
              name: '  A\u0301lpha   Bear Charlie ',
              state: QuestDisplayState.active,
            ),
          ),
        ),
      );
      final initial = tester.widget<Text>(find.text('A\u0301B'));
      expect(initial.style!.fontFamily, 'Literata');
      expect(initial.style!.fontSize, 11);
      final frame = tester.getRect(find.byType(TraderBadge));
      final ring = tester.getRect(
        find.byKey(const ValueKey('trader-badge-ring')),
      );
      expect(ring.size, const Size.square(12));
      expect(ring.bottomRight, frame.bottomRight + const Offset(3, 3));
    });
  }
}
