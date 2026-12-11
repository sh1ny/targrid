import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart'
    show PointerScrollEvent, kSecondaryMouseButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/app_services.dart';
import 'package:targrid/application/map_controller.dart';
import 'package:targrid/data/database.dart';
import 'package:targrid/domain/map_coordinates.dart' show ViewportPoint;
import 'package:targrid/maps/runtime_artwork_plan.dart';
import 'package:targrid/maps/runtime_artwork_store.dart';
import 'package:targrid/ui/app.dart';
import 'package:targrid/ui/marker_popup.dart';
import 'package:targrid/ui/settings/map_artwork_settings.dart';
import 'package:targrid/ui/settings/settings_page.dart';
import 'package:targrid/ui/settings/settings_section.dart';

import '../maps/support/runtime_artwork_fixture.dart';
import '../support/pump_async.dart';

void main() {
  late ({RuntimeArtworkPlan plan, Map<Uri, Uint8List> originals}) fixture;
  late ({RuntimeArtworkPlan plan, Map<Uri, Uint8List> originals}) earlier;
  late Directory profile;
  late _ObservedStore store;
  late List<Uri> artworkGets;
  final dialog = find.byType(AlertDialog);
  Finder downloadInDialog() =>
      find.descendant(of: dialog, matching: find.text('Download maps'));
  Finder row(String id, String text) => find.descendant(
    of: find.byKey(ValueKey('map-artwork-$id'), skipOffstage: false),
    matching: find.text(text, skipOffstage: false),
  );

  setUpAll(() async {
    fixture = await syntheticArtwork();
    earlier = await syntheticArtwork(revision: 0);
  });
  setUp(() async {
    profile = await Directory.systemTemp.createTemp('targrid-maps-ui-');
    store = _ObservedStore(profile);
    artworkGets = [];
  });
  tearDown(() => profile.delete(recursive: true));

  Future<AppServices> show(
    WidgetTester tester, {
    Future<http.Response> Function(Uri, Uint8List)? artworkResponse,
  }) async {
    tester.view.physicalSize = const Size(1672, 941);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final services = (await tester.runAsync(() async {
      final services = AppServices(
        artworkStore: store,
        loadArtworkPlan: () async => fixture.plan,
        database: BlackgridDatabase(NativeDatabase.memory()),
        client: MockClient((req) async {
          final data = fixture.originals[req.url];
          if (data == null) return http.Response('', 404);
          artworkGets.add(req.url);
          return await artworkResponse?.call(req.url, data) ??
              http.Response.bytes(data, 200);
        }),
      );
      await services.initialize();
      return services;
    }))!;
    addPumpedTearDown(tester, services.dispose);
    await tester.pumpWidget(BlackgridApp(services: services));
    await pumpUntilComplete(tester, () => store.promptRead.future);
    await tester.pumpAndSettle();
    return services;
  }

  Future<void> displayFactory(WidgetTester tester, AppServices services) async {
    await pumpUntilComplete(
      tester,
      () => services.artwork!.open(services.maps.replaceArtwork),
    );
    await pumpUntilComplete(tester, () => services.settings.setMap('factory'));
    await pumpUntilComplete(tester, () => _factoryScene(services.maps));
    await tester.pumpAndSettle();
  }

  Future<void> openMapsSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('settings-sidebar')),
        matching: find.text('Maps'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a pending artwork check gives way to the ready picture', (
    tester,
  ) async {
    final resolveFactory = Completer<void>();
    await tester.runAsync(() async {
      await seedSyntheticFactory(store, fixture);
      await store.rememberPrompt();
    });
    store.beforeFactory = resolveFactory.future;
    late AppServices services;
    try {
      services = await show(tester);
      await pumpUntilComplete(
        tester,
        () => services.settings.setMap('factory'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Checking saved artwork…'), findsOneWidget);
      expect(find.text('Open Maps in Settings'), findsNothing);
      expect(services.maps.scene, isNull);
    } finally {
      resolveFactory.complete();
    }
    await displayFactory(tester, services);
    expect(find.text('Checking saved artwork…'), findsNothing);
    expect(services.maps.scene?.map.id, 'factory');
    expect(artworkGets, isEmpty);
  });

  testWidgets('a saved current map is available offline in Map and Settings', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await seedSyntheticFactory(store, fixture);
      await store.rememberPrompt();
    });
    final services = await show(tester);
    await displayFactory(tester, services);
    expect(services.maps.scene?.map.id, 'factory');
    expect(services.maps.unavailable, isFalse);
    expect(artworkGets, isEmpty);
    await openMapsSettings(tester);
    expect(row('factory', 'Downloaded map available'), findsOneWidget);
    expect(artworkGets, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets('shows the previous map after a replacement fails', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await seedSyntheticFactory(store, earlier);
      await store.rememberPrompt();
    });
    final services = await show(
      tester,
      artworkResponse: (url, bytes) async => url.path.endsWith('/factory.svg')
          ? http.Response('damaged', 200)
          : http.Response.bytes(bytes, 200),
    );
    await displayFactory(tester, services);
    final old = services.maps.scene;
    await pumpUntilComplete(tester, services.artwork!.install);
    expect(services.maps.scene, same(old));
    await openMapsSettings(tester);
    expect(row('factory', 'Previous map still available'), findsOneWidget);
    expect(row('factory', 'Download failed'), findsOneWidget);
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets(
    'reports a previous map when saved verification finds no replacement',
    (tester) async {
      final file = (await tester.runAsync(() async {
        final file = await seedSyntheticFactory(store, fixture);
        await store.rememberPrompt();
        return file;
      }))!;
      final services = await show(tester);
      await displayFactory(tester, services);
      final old = services.maps.scene;
      store.damageAfterFactoryCheck(file);
      await pumpUntilComplete(tester, services.artwork!.install);
      expect(services.maps.scene, same(old));
      expect(services.maps.unavailable, isFalse);
      await openMapsSettings(tester);
      expect(row('factory', 'Previous map still available'), findsOneWidget);
      expect(
        row('factory', 'Saved artwork did not pass verification.'),
        findsOneWidget,
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'reports a saved verification failure without losing an earlier download',
    (tester) async {
      await tester.runAsync(() async {
        await seedSyntheticFactory(store, earlier);
        final newest = await seedSyntheticFactory(store, fixture);
        await newest.writeAsBytes([1]);
        await store.rememberPrompt();
      });
      final services = await show(tester);
      await displayFactory(tester, services);
      expect(services.maps.scene?.map.id, 'factory');
      await openMapsSettings(tester);
      expect(row('factory', 'Earlier download available'), findsOneWidget);
      expect(
        row('factory', 'Saved artwork did not pass verification.'),
        findsOneWidget,
      );
      expect(artworkGets, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'first-run consent names the hosts, opens Maps, and shows ordered per-map progress',
    (tester) async {
      final customsEntered = Completer<void>();
      final releaseCustoms = Completer<void>();
      final services = await show(
        tester,
        artworkResponse: (url, bytes) async {
          if (url.host == 'assets.tarkov.dev') {
            if (!customsEntered.isCompleted) customsEntered.complete();
            await releaseCustoms.future;
          }
          return http.Response.bytes(bytes, 200);
        },
      );
      expect(dialog, findsOneWidget);
      for (final host in ['tarkov.dev', 'GitHub']) {
        expect(
          find.descendant(of: dialog, matching: find.textContaining(host)),
          findsOneWidget,
        );
      }
      expect(artworkGets, isEmpty);
      await pumpUntilComplete(
        tester,
        () => services.settings.setMap('factory'),
      );
      await tester.tap(downloadInDialog());
      try {
        await pumpUntilComplete(tester, () => customsEntered.future);
        await tester.pumpAndSettle();
        final page = tester.widget<SettingsPage>(find.byType(SettingsPage));
        expect(page.section, SettingsSection.maps);
        expect(row('factory', 'Ready'), findsOneWidget);
        expect(row('customs', 'Downloading…'), findsOneWidget);
        final busy = find.widgetWithText(FilledButton, 'Downloading maps…');
        expect(tester.widget<FilledButton>(busy).onPressed, isNull);
        await tester.tap(find.text('Back to Map'));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsNothing);
        expect(services.artwork!.installing, isTrue);
        final viewport = find.byKey(const Key('native-map-viewport'));
        final before = services.maps.transform;
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: tester.getCenter(viewport),
            scrollDelta: const Offset(0, -40),
          ),
        );
        await tester.pumpAndSettle();
        expect(services.maps.transform, isNot(before));
      } finally {
        releaseCustoms.complete();
      }
      await pumpUntilComplete(tester, services.artwork!.install);
      expect(
        artworkGets,
        unorderedEquals(
          fixture.plan.sourcesByHash.values.map((source) => source.uri),
        ),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets('unavailable viewport exposes no canvas markers or pins', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final services = await show(tester);
      await tester.tap(find.text('Not now'));
      await pumpUntilComplete(tester, () => store.promptWritten.future);
      await pumpUntilComplete(
        tester,
        () => services.settings.setMap('customs'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Map unavailable'), findsOneWidget);
      expect(find.text('The map picture is not available.'), findsOneWidget);
      services.maps.setSearch('nonmatching fixture term');
      await tester.pumpAndSettle();
      expect(find.text('No markers match your search'), findsNothing);

      final viewport = find.byKey(const Key('native-map-viewport'));
      final rect = tester.getRect(viewport);
      final retry = tester
          .getRect(find.text('Open Maps in Settings'))
          .inflate(16);
      Offset anchor(ViewportPoint point) =>
          rect.topLeft + Offset(point.x, point.y);
      final marker = services.maps.visibleMarkers().firstWhere((item) {
        final position = anchor(item.viewportPoint);
        return rect.deflate(100).contains(position) &&
            !retry.contains(position);
      });
      final point = anchor(marker.viewportPoint);
      await tester.tapAt(point);
      await tester.pumpAndSettle();
      expect(find.byType(MarkerPopup), findsNothing);
      expect(
        find.bySemanticsLabel(
          RegExp('^${RegExp.escape(marker.marker.name)}, '),
        ),
        findsNothing,
      );

      await tester.tapAt(point, buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: dialog, matching: find.text('Add pin')),
        findsNothing,
      );
      final before = services.maps.transform;
      await tester.sendEventToBinding(
        PointerScrollEvent(position: point, scrollDelta: const Offset(0, -40)),
      );
      await tester.pumpAndSettle();
      expect(services.maps.transform, before);
      expect(artworkGets, isEmpty);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'Not now survives reopening and Settings offers an explicit retry after a refused Labyrinth map',
    (tester) async {
      final first = await show(tester);
      expect(dialog, findsOneWidget);
      await tester.tap(find.text('Not now'));
      await pumpUntilComplete(tester, () => store.promptWritten.future);
      await tester.pumpAndSettle();
      expect(find.text('Map unavailable'), findsOneWidget);
      await tester.tap(find.text('Open Maps in Settings'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SettingsPage>(find.byType(SettingsPage)).section,
        SettingsSection.maps,
      );
      expect(artworkGets, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpUntilComplete(tester, first.dispose);
      store = _ObservedStore(profile);
      var refuseLabyrinth = true;
      final requestedLabyrinth = Completer<void>();
      final retryLabyrinth = Completer<void>();
      final services = await show(
        tester,
        artworkResponse: (url, bytes) async {
          if (url.path.endsWith('/labyrinth.svg')) {
            if (refuseLabyrinth) {
              requestedLabyrinth.complete();
              return http.Response('damaged', 200);
            }
            retryLabyrinth.complete();
          }
          return http.Response.bytes(bytes, 200);
        },
      );
      expect(dialog, findsNothing);
      expect(artworkGets, isEmpty);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      final sidebar = find.byKey(const Key('settings-sidebar'));
      await tester.tap(
        find.descendant(of: sidebar, matching: find.text('Maps')),
      );
      await tester.pumpAndSettle();
      final mapDownload = find.byType(MapArtworkSettings);
      for (final host in ['tarkov.dev', 'GitHub']) {
        expect(
          find.descendant(of: mapDownload, matching: find.textContaining(host)),
          findsOneWidget,
        );
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Download maps'));
      await pumpUntilComplete(tester, () => requestedLabyrinth.future);
      await pumpUntilComplete(tester, services.artwork!.install);
      expect(row('labyrinth', 'Map unavailable'), findsOneWidget);
      expect(row('labyrinth', 'Labyrinth'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey('map-artwork-labyrinth'),
            skipOffstage: false,
          ),
          matching: find.textContaining(
            'artwork hash did not match',
            skipOffstage: false,
          ),
        ),
        findsOneWidget,
      );
      refuseLabyrinth = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Retry download'));
      await pumpUntilComplete(tester, () => retryLabyrinth.future);
      await pumpUntilComplete(tester, services.artwork!.install);
      expect(row('labyrinth', 'Ready'), findsOneWidget);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'a failed Not now save reports the failure and admits no requests',
    (tester) async {
      await show(tester);
      await tester.runAsync(
        () =>
            Directory('${profile.path}/map-art/prompt-seen')
                .create(recursive: true),
      );
      await tester.tap(find.text('Not now'));
      await pumpUntilComplete(tester, () => store.promptWritten.future);
      await tester.pump();
      expect(
        find.text('Could not save your map download choice.'),
        findsOneWidget,
      );
      expect(artworkGets, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

class _ObservedStore extends RecheckingArtworkStore {
  _ObservedStore(super.profile);
  final promptRead = Completer<void>();
  final promptWritten = Completer<void>();
  Future<void>? beforeFactory;

  @override
  Future<RuntimeArtworkChoice> resolve(RuntimeArtworkMap plan) async {
    if (plan.id == 'factory') await beforeFactory;
    return super.resolve(plan);
  }

  @override
  Future<bool> promptSeen() async {
    try {
      return await super.promptSeen();
    } finally {
      if (!promptRead.isCompleted) promptRead.complete();
    }
  }

  @override
  Future<void> rememberPrompt() async {
    try {
      await super.rememberPrompt();
    } finally {
      promptWritten.complete();
    }
  }
}

Future<void> _factoryScene(MapController maps) {
  if (maps.scene?.map.id == 'factory') return Future.value();
  final rendered = Completer<void>();
  void observe() {
    if (maps.scene?.map.id != 'factory') return;
    maps.removeListener(observe);
    rendered.complete();
  }

  maps.addListener(observe);
  return rendered.future;
}
