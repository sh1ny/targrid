import 'dart:io';
import 'dart:typed_data';

import 'package:vector_graphics_compiler/vector_graphics_compiler.dart';

/// Checks that [names], [sources] and [assets] describe the same icon set.
///
/// When [rebuild] is true, compiles all sources before writing any output.
/// Otherwise, compares the compiled bytes without changing the checkout.
List<String> checkIcons({
  required Directory sources,
  required Directory assets,
  required Set<String> names,
  required bool rebuild,
}) {
  final failures = <String>[];
  final sourceNames = {for (final name in names) '$name.svg'};
  final assetNames = {for (final name in names) '$name.svg.vec'};
  final sourceFiles = _files(sources, failures);
  final assetFiles = _files(assets, failures);
  for (final name in sourceNames.difference(sourceFiles.keys.toSet())) {
    failures.add('missing source: $name');
  }
  for (final name in sourceFiles.keys.where(
    (name) => !sourceNames.contains(name),
  )) {
    failures.add('unexpected source: $name');
  }
  final extraAssets = assetFiles.keys.where(
    (name) => !assetNames.contains(name),
  );
  for (final name in extraAssets) {
    if (!rebuild || !name.endsWith('.svg.vec')) {
      failures.add('unexpected asset: $name');
    }
  }
  if (rebuild && failures.isNotEmpty) return failures;

  final outputs = <String, Uint8List>{};
  for (final name in sourceNames) {
    final output = '$name.vec';
    final source = sourceFiles[name];
    final existing = assetFiles[output];
    if (!rebuild && existing == null) failures.add('missing asset: $output');
    if (source == null) continue;
    try {
      final bytes = encodeSvg(
        xml: source.readAsStringSync(),
        debugName: name,
        warningsAsErrors: true,
        enableMaskingOptimizer: false,
        enableClippingOptimizer: false,
        enableOverdrawOptimizer: false,
      );
      if (rebuild) {
        outputs[output] = bytes;
      } else if (existing != null &&
          !_sameBytes(bytes, existing.readAsBytesSync())) {
        failures.add('stale asset: $output');
      }
    } on Exception catch (error) {
      failures.add('$name: $error');
    }
  }
  if (rebuild && failures.isEmpty) {
    for (final entry in outputs.entries) {
      File.fromUri(assets.uri.resolve(entry.key)).writeAsBytesSync(entry.value);
    }
    for (final extra in extraAssets) {
      assetFiles[extra]!.deleteSync();
    }
  }
  return failures;
}

Map<String, File> _files(Directory directory, List<String> failures) {
  if (FileSystemEntity.typeSync(directory.path, followLinks: false) !=
      FileSystemEntityType.directory) {
    failures.add('not a directory: ${directory.path}');
    return const {};
  }
  final files = <String, File>{};
  for (final entity in directory.listSync(followLinks: false)) {
    if (entity is File) {
      files[entity.uri.pathSegments.last] = entity;
    } else {
      failures.add('not a regular file: ${entity.path}');
    }
  }
  return files;
}

bool _sameBytes(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
