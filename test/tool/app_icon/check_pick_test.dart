import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../tool/app_icon/check_pick.dart';

const _svg = '<svg/>';

Map<String, Object?> _candidate(String file, {String? concept}) => {
  'file': file,
  'author': 'Someone',
  'method': 'ai-assisted',
  'tools': ['ChatGPT'],
  'date': '2026-10-31',
  'prompt': concept == null ? 'a prompt' : null,
  'concept': concept,
};

/// Writes a candidates folder with one concept PNG and two vector candidates
/// (a redraws the concept, b is original), and an icon folder whose record
/// picks [picked] with [concept] and whose app_icon.svg holds [svg].
({String iconDir, String candidatesDir}) _fixture(
  Directory root, {
  String picked = 'vector/a.svg',
  String? concept = 'concepts/01-a.png',
  String svg = _svg,
}) {
  final candidatesDir = '${root.path}/candidates';
  final iconDir = '${root.path}/icon';
  void write(String path, String text) =>
      (File(path)..createSync(recursive: true)).writeAsStringSync(text);

  write('$candidatesDir/concepts/01-a.png', 'png');
  write('$candidatesDir/vector/a.svg', _svg);
  write('$candidatesDir/vector/b.svg', '<svg b/>');
  write(
    '$candidatesDir/provenance.json',
    jsonEncode({
      'schemaVersion': 1,
      'candidates': [
        _candidate('concepts/01-a.png'),
        _candidate('vector/a.svg', concept: 'concepts/01-a.png'),
        _candidate('vector/b.svg'),
      ],
    }),
  );
  write('$iconDir/app_icon.svg', svg);
  write(
    '$iconDir/provenance.json',
    jsonEncode({
      'schemaVersion': 1,
      'author': 'Someone',
      'method': 'ai-assisted',
      'tools': ['Claude Code'],
      'date': '2026-10-31',
      'pickedCandidate': picked,
      'pickDate': '2026-11-01',
      'concept': concept,
      'sha256': {
        'app_icon.svg': sha256.convert(utf8.encode(svg)).toString(),
        'app_icon.ico': sha256.convert([1]).toString(),
      },
    }),
  );
  return (iconDir: iconDir, candidatesDir: candidatesDir);
}

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('check_pick_'));
  tearDown(() => root.deleteSync(recursive: true));

  List<String> check(({String iconDir, String candidatesDir}) dirs) =>
      checkCommittedPick(
        iconDir: dirs.iconDir,
        candidatesDir: dirs.candidatesDir,
      );

  test('the picked candidate, its concept and identical bytes pass', () {
    expect(check(_fixture(root)), isEmpty);
  });

  test('a hand-edited app_icon.svg names the svg and the candidate', () {
    final failures = check(_fixture(root, svg: '<svg edited/>'));
    expect(failures, hasLength(1));
    expect(failures.single, contains('app_icon.svg: differs'));
    expect(failures.single, contains('vector/a.svg'));
  });

  test('a concept other than the picked candidate\'s is named', () {
    final failures = check(
      _fixture(root, picked: 'vector/b.svg', svg: '<svg b/>'),
    );
    expect(failures, [contains('is not the concept of vector/b.svg')]);
  });

  test('a pick missing from the candidates record is named', () {
    final failures = check(_fixture(root, picked: 'vector/c.svg'));
    expect(failures, [contains('"vector/c.svg" is not in the candidates')]);
  });

  test('a missing record names its path', () {
    final dirs = _fixture(root);
    File('${dirs.candidatesDir}/provenance.json').deleteSync();
    expect(check(dirs), [endsWith('candidates/provenance.json: missing')]);
  });
}
