import 'dart:convert';
import 'dart:io';

/// The notes file beside the packaged Flutter assets, under the executable.
const bundledReleaseNotesPath = 'data/targrid-release-notes.json';

/// The largest notes file the build and runtime accept.
const maxBundledReleaseNotesBytes = 512 * 1024;

/// Decodes nonempty notes only when they belong to [version].
String? decodeBundledReleaseNotes(List<int> bytes, String version) {
  if (bytes.length > maxBundledReleaseNotesBytes) return null;
  try {
    final Object? doc = jsonDecode(utf8.decode(bytes));
    if (doc case {'version': final String actual, 'body': final String body}
        when actual == version && body.trim().isNotEmpty) {
      return body;
    }
  } on FormatException {
    return null;
  }
  return null;
}

/// Reads the local notes without following any URL or loading more than the cap.
Future<String?> readBundledReleaseNotes(File file, String version) async {
  try {
    final reader = await file.open();
    try {
      final length = await reader.length();
      if (length > maxBundledReleaseNotesBytes) return null;
      final bytes = await reader.read(length + 1);
      return bytes.length == length
          ? decodeBundledReleaseNotes(bytes, version)
          : null;
    } finally {
      await reader.close();
    }
  } on IOException {
    return null;
  }
}

/// Opens the notes file relative to the installed executable, not the cwd.
Future<String?> loadInstalledReleaseNotes(
  String version,
) => readBundledReleaseNotes(
  File(
    '${File(Platform.resolvedExecutable).parent.path}/$bundledReleaseNotesPath',
  ),
  version,
);
