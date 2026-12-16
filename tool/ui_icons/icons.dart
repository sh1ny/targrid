import 'dart:io';

import 'package:targrid/ui/ember/ember_glyph.dart';

import 'icon_set.dart';

void main(List<String> args) {
  final rebuild = switch (args) {
    ['--check'] => false,
    ['--rebuild'] => true,
    _ => null,
  };
  if (rebuild == null) {
    stderr.writeln(
      'usage: dart run tool/ui_icons/icons.dart --check|--rebuild',
    );
    exitCode = 2;
    return;
  }
  final failures = checkIcons(
    sources: Directory('tool/ui_icons/svg'),
    assets: Directory('assets/ui_icons'),
    names: {for (final glyph in EmberGlyph.values) glyph.name},
    rebuild: rebuild,
  );
  if (failures.isEmpty) {
    stdout.writeln(
      '${EmberGlyph.values.length} UI icons ${rebuild ? 'rebuilt' : 'match their sources'}.',
    );
    return;
  }
  failures.forEach(stderr.writeln);
  exitCode = 1;
}
