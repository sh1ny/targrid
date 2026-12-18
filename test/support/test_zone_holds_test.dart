import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/maps/map_source_identity.dart';

import 'test_zone_holds.dart';

ByteData _assetKey(String key) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(key)));

void main() {
  testWidgets('a released read goes on to the asset handler', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final answer = ByteData(1);
    messenger.setMockMessageHandler('flutter/assets', (_) async => answer);
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));
    final hold = QuestMapReadHold.install(tester);
    final before = messenger.pendingMessageCount;

    final read = messenger.send(
      'flutter/assets',
      _assetKey(mapSourceEvidencePath),
    )!;
    expect(hold.entered, 1);
    expect(messenger.pendingMessageCount, before + 1);

    hold.release();
    expect(await read, same(answer));
  });

  testWidgets('a read still held when the test ends leaves nothing pending', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final before = messenger.pendingMessageCount;
    // Added before the hold, so it runs after the hold's own tear-down.
    addTearDown(() {
      expect(messenger.pendingMessageCount, before);
      expect(messenger.allMessagesHandler, isNull);
    });
    final hold = QuestMapReadHold.install(tester);

    messenger.send('flutter/assets', _assetKey(mapSourceEvidencePath));

    expect(hold.entered, 1);
    expect(messenger.pendingMessageCount, before + 1);
  });
}
