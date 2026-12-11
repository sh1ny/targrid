import 'git.dart';

/// Returns the published body of [tag]'s section, preserving its line breaks.
///
/// Normalizes CRLF and the final line the same way `Git.output` normalizes the
/// tagged file before publication. A suffix such as a date can follow the tag.
String releaseChangelogSection(String changelog, String tag) {
  final lines = changelog.trimRight().split(RegExp(r'\r?\n'));
  final heading = RegExp('^## ${RegExp.escape(tag)}(?:[ \\t].*)?\$');
  final start = lines.indexWhere(heading.hasMatch);
  if (start < 0) {
    throw ReleaseException(
      'CHANGELOG.md has no "## $tag" section (missing section).',
    );
  }
  final body = StringBuffer();
  var empty = true;
  for (var index = start + 1; index < lines.length; index++) {
    final line = lines[index];
    if (line.startsWith('## ')) break;
    if (empty && line.trim().isNotEmpty) empty = false;
    body.writeln(line);
  }
  if (empty) {
    throw ReleaseException('The "## $tag" section of CHANGELOG.md is empty.');
  }
  return body.toString();
}
