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
/// space or tab) or a heading line, with its whitespace squashed, so facts
/// can only count for the entry they sit in, whatever its wording or line
/// breaks. Markdown emphasis (`*`, `**`, `_`, `__` at a word's edge) is
/// dropped, so `_MIT_` reads as MIT while `MIT_X` stays one longer name.
List<String> placeLabelEntries(String notices) => notices
    .replaceAll('\r\n', '\n')
    .split(
      RegExp(
        // A blank line, a line that starts a list item or heading, or the
        // end of a heading line.
        r'\n\s*\n|\n(?=[ \t]*(?:[-*+][ \t]|\d+[.)][ \t]|#))'
        r'|(?<=(?:^|\n)[ \t]*#[^\n]*)\n',
      ),
    )
    .map((entry) => entry.replaceAll(_emphasis, ''))
    .where((entry) => _token(_licencePath, path: true).hasMatch(entry))
    .map((entry) => entry.replaceAll(RegExp(r'\s+'), ' '))
    .toList();

/// An emphasis delimiter: one or two `*` or `_` opening before a word or
/// closing after one, never between two word characters.
final _emphasis = RegExp(
  r'(?<!\w)(?:\*{1,2}|_{1,2})(?=\S)|(?<=\S)(?:\*{1,2}|_{1,2})(?!\w)',
);

/// Matches [name] as a whole token: not inside a longer name such as
/// `the-hideout/tarkov-dev-svg-maps`, `maps.json.bak` or `Risbergson`, and
/// not followed by a further path segment, while a sentence's closing
/// period or other punctuation may follow it. A [path] also takes no
/// directory before it; a repository name may end a URL.
RegExp _token(String name, {bool path = false}) => RegExp(
  '(?<![\\w.${path ? '/' : ''}-])${RegExp.escape(name)}'
  '(?![\\w/-]|\\.\\w)',
);

/// The facts the place-label [entry] lacks, given the pack's [copyright].
List<String> missingFacts(String entry, String copyright) => [
  for (final (name, path) in [
    ('the-hideout/tarkov-dev', false),
    ('src/data/maps.json', true),
    ('MIT', false),
    (copyright, false),
    ('evidence/sources.json', true),
  ])
    if (!_token(name, path: path).hasMatch(entry)) name,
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
        .firstWhere(
          (line) => line.startsWith('Copyright'),
          orElse: () => fail('no Copyright line in $_licencePath'),
        );
    final entries = placeLabelEntries(
      File('THIRD_PARTY_NOTICES.md').readAsStringSync(),
    );

    expect(entries, hasLength(1), reason: 'one entry names $_licencePath');
    expect(missingFacts(entries.single, copyright), isEmpty);
  });

  test('a look-alike repository or licence name is not the credit', () {
    const copyright = 'Copyright (c) 2000 Fixture Holder';
    const entry =
        'Labels from the-hideout/tarkov-dev-svg-maps src/data/maps.json, '
        'MITRE terms, $copyright, licence at $_licencePath and '
        'evidence/sources.json.';
    expect(missingFacts(entry, copyright), ['the-hideout/tarkov-dev', 'MIT']);
  });

  test('look-alike paths do not count, sentence punctuation does not hurt', () {
    const copyright = 'Copyright (c) 2000 Fixture Holder';
    expect(placeLabelEntries('Licence at $_licencePath.bak, MIT.\n'), isEmpty);
    expect(
      missingFacts(
        'From the-hideout/tarkov-dev src/data/maps.json.bak, MIT, '
        '$copyright, evidence/sources.json.old',
        copyright,
      ),
      ['src/data/maps.json', 'evidence/sources.json'],
    );
    expect(
      missingFacts(
        'The file is src/data/maps.json; MIT; $copyright. Hashes are in '
        'evidence/sources.json. The repository is the-hideout/tarkov-dev.',
        copyright,
      ),
      isEmpty,
    );
    expect(placeLabelEntries('Licence at $_licencePath.\n'), hasLength(1));
  });

  test('extra path segments or a longer holder name do not count', () {
    const copyright = 'Copyright (c) 2000 Fixture Holder';
    expect(placeLabelEntries('Licence at old/$_licencePath, MIT.\n'), isEmpty);
    expect(
      missingFacts(
        'From the-hideout/tarkov-dev other/src/data/maps.json, MIT, '
        '${copyright}son, evidence/sources.json/backup',
        copyright,
      ),
      ['src/data/maps.json', copyright, 'evidence/sources.json'],
    );
    expect(
      missingFacts(
        'From https://github.com/the-hideout/tarkov-dev, `src/data/maps.json`, '
        'MIT licence, $copyright. Hashes in `evidence/sources.json`.',
        copyright,
      ),
      isEmpty,
    );
  });

  test('Markdown emphasis does not hide a fact or join a longer name', () {
    const copyright = 'Copyright (c) 2000 Fixture Holder';
    final emphasised = placeLabelEntries(
      'From __the-hideout/tarkov-dev__ *src/data/maps.json*, _MIT_, '
      '**$copyright**, licence at _${_licencePath}_ and '
      '**evidence/sources.json**.\n',
    );
    expect(emphasised, hasLength(1));
    expect(missingFacts(emphasised.single, copyright), isEmpty);

    final joined = placeLabelEntries(
      'From the-hideout/tarkov-dev src/data/maps.json, MIT_X, $copyright, '
      'licence at $_licencePath and evidence/sources.json.\n',
    );
    expect(missingFacts(joined.single, copyright), ['MIT']);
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
