import 'dart:convert';

import 'package:flutter/services.dart';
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

  testWidgets('every other message goes on to the previous handler at once, '
      'the held read only after release, and the tear-down keeps the previous '
      'handler', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final answer = ByteData(1);
    final seen = <String>[];
    Future<ByteData?>? previous(
      String channel,
      MessageHandler? handler,
      ByteData? message,
    ) {
      seen.add(
        channel == 'flutter/assets'
            ? utf8.decode(Uint8List.sublistView(message!))
            : channel,
      );
      return Future.value(answer);
    }

    // Tear-downs run last-added first: these run after the hold's own.
    addTearDown(() => messenger.allMessagesHandler = null);
    addTearDown(() => expect(messenger.allMessagesHandler, same(previous)));
    messenger.allMessagesHandler = previous;
    final hold = QuestMapReadHold.install(tester);

    final other = messenger.send('flutter/assets', _assetKey('other.json'))!;
    final platform = messenger.send('test/other', ByteData(0))!;
    final held = messenger.send(
      'flutter/assets',
      _assetKey(mapSourceEvidencePath),
    )!;
    expect(seen, ['other.json', 'test/other']);
    expect(await other, same(answer));
    expect(await platform, same(answer));

    hold.release();
    expect(await held, same(answer));
    expect(seen, ['other.json', 'test/other', mapSourceEvidencePath]);
    expect(hold.entered, 1);
  });

  testWidgets('a handler that throws fails only its read', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final answer = ByteData(1);
    var calls = 0;
    messenger.setMockMessageHandler('flutter/assets', (_) {
      if (++calls == 1) throw StateError('unreadable');
      return Future.value(answer);
    });
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));
    final hold = QuestMapReadHold.install(tester);
    final before = messenger.pendingMessageCount;

    final failing = messenger.send(
      'flutter/assets',
      _assetKey(mapSourceEvidencePath),
    )!;
    final next = messenger.send(
      'flutter/assets',
      _assetKey(mapSourceEvidencePath),
    )!;
    hold.release();

    await expectLater(failing, throwsStateError);
    expect(await next, same(answer));
    expect(messenger.pendingMessageCount, before);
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
