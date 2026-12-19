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

/// Returns the entries of [notices] that name [_licencePath].
///
/// An entry is a paragraph, a list item (`-`, `*`, `+` or `1.`/`1)`, then a
/// space or tab), a heading line, a quote or a table row, with its
/// whitespace squashed, so facts can only count for the entry they sit in,
/// whatever its wording or line breaks.
List<String> placeLabelEntries(String notices) => notices
    .replaceAll('\r\n', '\n')
    .split(
      RegExp(
        // A blank line; a line that starts a list item, heading, quote or
        // table row; or the end of a heading line.
        r'\n\s*\n|\n(?=[ \t]*(?:[-*+][ \t]|\d+[.)][ \t]|#|>|\|))'
        r'|(?<=(?:^|\n)[ \t]*#[^\n]*)\n',
      ),
    )
    .where((entry) => entry.contains(_licencePath))
    .map((entry) => entry.replaceAll(RegExp(r'\s+'), ' '))
    .toList();

/// The facts the place-label entry must hold, given the pack's [copyright].
List<String> _facts(String copyright) => [
  'the-hideout/tarkov-dev',
  'src/data/maps.json',
  'MIT',
  copyright,
  'evidence/sources.json',
];

void main() {
  test('third-party notices credit the place labels', () {
    // The shipped notices are checked for facts, never for their wording.
    // The facts must sit in the one entry (paragraph, list item or section
    // start) that names the pack licence path, so an MIT elsewhere in the
    // file cannot stand in for this one. The copyright line comes from the
    // pack's own copy of the licence, so the holder is not hard-coded here.
    final generation = _activeGeneration();
    _expectLicence(generation);
    final copyright = File('${generation.path}/$_licencePath')
        .readAsLinesSync()
        .map((line) => line.trim())
        .firstWhere((line) => line.startsWith('Copyright'));
    final entries = placeLabelEntries(
      File('THIRD_PARTY_NOTICES.md').readAsStringSync(),
    );

    expect(entries, hasLength(1), reason: 'one entry names $_licencePath');
    for (final fact in _facts(copyright)) {
      expect(entries.single, contains(fact), reason: 'place label entry');
    }
  });

  test('a fact in a neighbouring entry does not count', () {
    const copyright = 'Copyright (c) 2000 Fixture Holder';
    const credit =
        'Labels from the-hideout/tarkov-dev src/data/maps.json,\n'
        '  $copyright, licence at $_licencePath and\n'
        '  evidence/sources.json.\n';
    final cases = {
      for (final marker in ['- ', '* ', '1. ', '2) ', '-\t', '3.\t'])
        'list $marker': '$marker$credit${marker}Other data, MIT licence.\n',
      'heading before': '## Other MIT data\n$credit',
      'heading after': '$credit## Other MIT data\n',
      'quote after': '$credit> Other data, MIT licence.\n',
      'table after': '$credit| Other | MIT |\n',
    };
    for (final MapEntry(key: name, value: notices) in cases.entries) {
      final entries = placeLabelEntries(notices);
      expect(entries, hasLength(1), reason: name);
      expect(entries.single, isNot(contains('MIT')), reason: name);
      expect(entries.single, contains(copyright), reason: name);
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
