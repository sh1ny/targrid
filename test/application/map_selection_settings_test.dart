import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/domain/settings.dart';

import '../support/map_widget_harness.dart';
import 'support/gated_database.dart';

final class _GatedPinDatabase extends GatedDatabase {
  _GatedPinDatabase() : super(NativeDatabase.memory());

  final removalEntered = Completer<void>();
  final removalGate = Completer<void>();

  @override
  Future<void> removePin(CustomPin pin) async {
    removalEntered.complete();
    await removalGate.future;
    await super.removePin(pin);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final pin = CustomPin(
    id: 'selection-pin',
    mapId: 'shoreline',
    x: .5,
    y: .5,
    frame: 'legacy-normalized',
    frameRevision: 0,
    label: 'Selection pin',
    updatedAt: DateTime.utc(2026),
  );

  test('a saved pin is selectable before the first settings edit', () async {
    final h = await MapWidgetHarness.create(
      database: FixturePinsDatabase([pin]),
    );
    addTearDown(h.dispose);
    expect(h.services.maps.selectPin(pin.id), isTrue);
    expect(h.services.maps.selectedPin, same(pin));
  });

  for (final hide in [true, false]) {
    final action = hide ? 'hide' : 'removal';
    test('a failed pin write keeps the selected pin: $action', () async {
      final db = _GatedPinDatabase();
      final h = await MapWidgetHarness.create(database: db);
      addTearDown(h.dispose);
      final settings = h.services.settings;
      final maps = h.services.maps;
      expect(await settings.savePin(pin), isTrue);
      expect(maps.selectPin(pin.id), isTrue);

      final gate = hide ? db.saveGate = Completer<void>() : db.removalGate;
      final write = hide
          ? settings.setMarker('CustomPins', false)
          : settings.removePin(pin);
      await (hide ? db.saveEntered.future : db.removalEntered.future);
      try {
        expect(maps.selection?.id, pin.id);
      } finally {
        gate.completeError(StateError('fixture write failed'));
        expect(await write, isFalse);
      }
      expect(maps.selection?.id, pin.id);
      expect(maps.selectedPin?.label, pin.label);
    });
  }
}
