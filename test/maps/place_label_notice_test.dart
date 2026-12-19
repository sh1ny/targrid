import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pack-relative path of the tarkov.dev licence text the place labels credit.
const _licencePath = 'evidence/terms/tarkov-dev-software-LICENSE.txt';

/// Returns the active generation's directory, read from `active.json`.
Directory _activeGeneration() {
  final pointer = jsonDecode(
    File('assets/maps/active.json').readAsStringSync(),
  ) as Map<String, Object?>;
  return Directory('assets/maps/versions/${pointer['version']}');
}

/// Fails naming [_licencePath] when [generation] lacks the licence text.
void _expectLicence(Directory generation) {
  final licence = File('${generation.path}/$_licencePath');
  if (!licence.existsSync() || licence.lengthSync() == 0) {
    fail('The pack lacks $_licencePath (${generation.path})');
  }
}

void main() {
  test('third-party notices credit the place labels', () {
    // The shipped notices are checked for facts, wherever they appear, never
    // for their wording. The copyright line comes from the pack's own copy of
    // the licence, so the holder is not hard-coded here.
    final generation = _activeGeneration();
    _expectLicence(generation);
    final copyright = File('${generation.path}/$_licencePath')
        .readAsLinesSync()
        .map((line) => line.trim())
        .firstWhere((line) => line.startsWith('Copyright'));
    final notices = File('THIRD_PARTY_NOTICES.md').readAsStringSync();

    for (final fact in [
      'the-hideout/tarkov-dev',
      'src/data/maps.json',
      'MIT',
      copyright,
      _licencePath,
      'evidence/sources.json',
    ]) {
      expect(notices, contains(fact), reason: 'THIRD_PARTY_NOTICES.md');
    }
  });

  test('missing tarkov-dev licence in the pack fails naming the path', () {
    _expectLicence(_activeGeneration());

    final empty = Directory.systemTemp.createTempSync('place_label_notice');
    addTearDown(() => empty.deleteSync(recursive: true));
    expect(
      () => _expectLicence(empty),
      throwsA(
        isA<TestFailure>().having(
          (failure) => failure.message,
          'message',
          contains(_licencePath),
        ),
      ),
    );
  });
}
