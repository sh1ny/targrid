import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/domain/local_progress.dart';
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
    home: Center(child: TraderPortraitViewport(child: child)),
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
              state: ProgressTaskStatus.started,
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
