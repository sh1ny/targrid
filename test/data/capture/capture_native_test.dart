import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/data/capture/capture_native.dart';
import 'package:targrid/data/capture/capture_snapshot.dart';

void main() {
  test('decodeTriggerEvent reads the native source value', () {
    final p = calloc<BgcTriggerEvent>();
    addTearDown(() => calloc.free(p));
    expect(decodeTriggerEvent(p.ref).source, TriggerSource.mouse);
    p.ref.source = 1;
    expect(decodeTriggerEvent(p.ref).source, TriggerSource.hotkey);
  });

  test('BgcTriggerEvent is 40 bytes with source at offset 32', () {
    expect(sizeOf<BgcTriggerEvent>(), 40);
    final p = calloc<BgcTriggerEvent>();
    addTearDown(() => calloc.free(p));
    p.ref
      ..qpc = 0x1122334455667788
      ..source = 1
      ..reserved = 0;
    final bytes = p.cast<Uint8>().asTypedList(40);
    // Little-endian uint32 at offsets 32 and 36.
    expect(bytes.sublist(32, 36), [1, 0, 0, 0]);
    expect(bytes.sublist(36, 40), [0, 0, 0, 0]);
    // qpc stays at offset 24.
    expect(bytes[24], 0x88);
    expect(bytes[31], 0x11);
  });
}
