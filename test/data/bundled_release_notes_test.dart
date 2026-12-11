import 'dart:convert';
import 'dart:io';

import 'package:targrid/data/bundled_release_notes.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Reads only bounded nonempty notes for the exact installed version',
    () async {
      final directory = Directory.systemTemp.createTempSync('bundled-notes-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/targrid-release-notes.json');
      expect(await readBundledReleaseNotes(file, '0.12.0'), isNull);
      file.writeAsStringSync(
        jsonEncode({'version': '0.12.0-beta.1', 'body': 'Beta only'}),
      );
      expect(await readBundledReleaseNotes(file, '0.12.0'), isNull);
      expect(await readBundledReleaseNotes(file, '0.12.0-beta.1'), 'Beta only');
      for (final contents in [
        '{',
        '{"version":"0.12.0","body":"  "}',
        jsonEncode({'version': '0.12.0', 'body': 'a' * (512 * 1024)}),
      ]) {
        file.writeAsStringSync(contents);
        expect(await readBundledReleaseNotes(file, '0.12.0'), isNull);
      }
    },
  );
}
