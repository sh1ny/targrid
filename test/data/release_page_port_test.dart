import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/data/release_page_port.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('blackgrid/release_page');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'Windows receives the validated stable version as three integers',
    () async {
      expect(await openReleasePage('v12.34.56'), isTrue);
      expect(calls.single.method, 'openReleasePage');
      expect(calls.single.arguments, [12, 34, 56]);
    },
  );

  test('No remote URL crosses the Windows channel', () async {
    for (final tag in [
      'https://github.com/sh1ny/targrid/releases/download/v1.0.0/setup.exe',
      'v1.0.0-beta.1',
      'v1.0.0/../x',
      'v1.0.0?q=1',
    ]) {
      expect(await openReleasePage(tag), isFalse);
    }
    expect(calls, isEmpty);
  });
}
