import 'dart:io';

import 'package:test/test.dart';

import '../../../tool/ui_icons/icon_set.dart';

const _first =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M0 0h8v8z"/></svg>';
const _second =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path d="M0 0h6v6z"/></svg>';

void main() {
  late Directory root;
  late Directory sources;
  late Directory assets;
  late File first;
  late File firstAsset;

  List<String> run({bool rebuild = false}) => checkIcons(
    sources: sources,
    assets: assets,
    names: const {'first', 'second'},
    rebuild: rebuild,
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync('targrid-ui-icons-');
    sources = Directory('${root.path}/sources')..createSync();
    assets = Directory('${root.path}/assets')..createSync();
    first = File('${sources.path}/first.svg')..writeAsStringSync(_first);
    File('${sources.path}/second.svg').writeAsStringSync(_second);
    firstAsset = File('${assets.path}/first.svg.vec');
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('Current assets reproduce', () {
    expect(run(rebuild: true), isEmpty);
    final before = firstAsset.readAsBytesSync();
    expect(run(), isEmpty);
    expect(firstAsset.readAsBytesSync(), before);
  });

  test('An icon is stale, missing, or unexpected', () {
    expect(run(rebuild: true), isEmpty);
    final before = firstAsset.readAsBytesSync();
    first.writeAsStringSync(_second);
    final secondAsset = File('${assets.path}/second.svg.vec')..deleteSync();
    final extra = File('${assets.path}/extra.svg.vec')..writeAsStringSync('x');
    expect(
      run(),
      unorderedEquals([
        'stale asset: first.svg.vec',
        'missing asset: second.svg.vec',
        'unexpected asset: extra.svg.vec',
      ]),
    );
    expect(firstAsset.readAsBytesSync(), before);
    expect(secondAsset.existsSync(), isFalse);
    expect(extra.readAsStringSync(), 'x');
    expect(run(rebuild: true), isEmpty);
    expect(run(), isEmpty);
  });

  test('Missing or additional sources do not rewrite assets', () {
    expect(run(rebuild: true), isEmpty);
    final before = firstAsset.readAsBytesSync();
    first.deleteSync();
    File('${sources.path}/extra.svg').writeAsStringSync(_first);
    expect(
      run(rebuild: true),
      unorderedEquals([
        'missing source: first.svg',
        'unexpected source: extra.svg',
      ]),
    );
    expect(firstAsset.readAsBytesSync(), before);
  });
}
