import 'dart:io';

import 'game_log/session_folders.dart';
import 'screenshot_directory_watcher.dart' show hasScreenshotExtension;

/// The two effective game inputs shown in Settings.
enum GameFolderKind { logs, screenshots }

/// The result of resolving or checking one input folder.
enum GameFolderStatus { checking, missing, unreadable, found }

/// Folder availability and the newest matching file's last-write time.
typedef GameFolderCheck = ({GameFolderStatus status, DateTime? newest});

/// A metadata-only scan of one resolved folder, cancellable between reads.
typedef GameFolderProbe = Future<GameFolderCheck> Function(
  String path,
  GameFolderKind kind,
  bool Function() cancelled,
);

/// Checks the same direct entries as intake, without opening file contents.
///
/// [cancelled] stops the scan after the current filesystem operation completes;
/// the caller discards the result of a retired scan.
Future<GameFolderCheck> checkGameFolder(
  String path,
  GameFolderKind kind,
  bool Function() cancelled,
) async {
  var directory = Directory(path);
  try {
    if (kind == GameFolderKind.logs) {
      Directory? latest;
      String? latestName;
      await for (final entity in directory.list(followLinks: false)) {
        if (cancelled()) break;
        if (entity is! Directory) continue;
        final name = sessionPathBasename(entity.path);
        if (parseSessionFolderTime(name) == null) continue;
        if (latestName == null ||
            compareSessionFolderNames(name, latestName) > 0) {
          latest = entity;
          latestName = name;
        }
      }
      if (latest == null || cancelled()) {
        return (status: GameFolderStatus.found, newest: null);
      }
      directory = latest;
    }
    DateTime? newest;
    await for (final entity in directory.list(followLinks: false)) {
      if (cancelled()) break;
      if (entity is! File) continue;
      final matches = switch (kind) {
        GameFolderKind.logs => sessionLogFilePatterns.values.any(
          (pattern) => pattern.hasMatch(sessionPathBasename(entity.path)),
        ),
        GameFolderKind.screenshots => hasScreenshotExtension(entity.path),
      };
      if (!matches) continue;
      final stat = await entity.stat();
      if (stat.type == FileSystemEntityType.file &&
          (newest == null || stat.modified.isAfter(newest))) {
        newest = stat.modified;
      }
    }
    return (status: GameFolderStatus.found, newest: newest);
  } on FileSystemException catch (error) {
    final code = error.osError?.errorCode;
    final absent = code == 2 || (Platform.isWindows ? code == 3 : code == 20);
    if (absent && directory.path != path && kind == GameFolderKind.logs) {
      return (status: GameFolderStatus.found, newest: null);
    }
    return (
      status: absent ? GameFolderStatus.missing : GameFolderStatus.unreadable,
      newest: null,
    );
  }
}
