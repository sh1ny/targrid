import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/data/game_folder_probe.dart';

void main() {
  late Directory root;
  setUp(() async => root = await Directory.systemTemp.createTemp('tg-folder-'));
  tearDown(() async => root.delete(recursive: true));

  Future<File> fixture(Directory dir, String name, int order) async {
    final file = File.fromUri(dir.uri.resolve(name));
    await file.writeAsBytes([order]);
    await file.setLastModified(DateTime.utc(2026, 12, 1, order));
    return file;
  }

  test('screenshots use the newest direct image, not other files', () async {
    await fixture(root, 'first.png', 1);
    final newest = await fixture(root, 'second.JPG', 2);
    await fixture(root, 'ignore.txt', 3);
    final nested = await Directory.fromUri(root.uri.resolve('nested/'))
        .create();
    await fixture(nested, 'ignore.png', 4);
    expect(
      await checkGameFolder(root.path, GameFolderKind.screenshots, () => false),
      (status: GameFolderStatus.found, newest: await newest.lastModified()),
    );
    expect(await newest.readAsBytes(), [2]);
  });

  test(
    'logs only check recognized files in the newest session folder',
    () async {
      final old = await Directory.fromUri(
        root.uri.resolve('log_2026.12.01_01-00-00/'),
      ).create();
      final current = await Directory.fromUri(
        root.uri.resolve('log_2026.12.01_02-00-00/'),
      ).create();
      await fixture(old, 'application_000.log', 4);
      await fixture(current, 'application_000.log', 1);
      final newest = await fixture(current, 'backend_000.log', 2);
      await fixture(current, 'ignore.txt', 3);
      expect(
        await checkGameFolder(root.path, GameFolderKind.logs, () => false),
        (status: GameFolderStatus.found, newest: await newest.lastModified()),
      );
    },
  );

  test('distinguishes an empty folder from a missing folder', () async {
    expect(await checkGameFolder(root.path, GameFolderKind.logs, () => false), (
      status: GameFolderStatus.found,
      newest: null,
    ));
    final missing = Directory.fromUri(root.uri.resolve('missing/'));
    expect(
      await checkGameFolder(missing.path, GameFolderKind.logs, () => false),
      (status: GameFolderStatus.missing, newest: null),
    );
  });
}
