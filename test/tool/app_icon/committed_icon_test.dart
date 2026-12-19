import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/app_icon/ico.dart';
import '../../../tool/app_icon/provenance.dart';

const _sourceDir = 'windows/runner/resources/app_icon';
const _icoPath = 'windows/runner/resources/app_icon.ico';
const _vecPath = 'assets/app_icon/app_icon.vec';

SourceRecord _source() => switch (parseSourceRecord(
  File('$_sourceDir/provenance.json').readAsStringSync(),
)) {
  SourceParsed(:final record) => record,
  SourceInvalid(:final failures) => fail(failures.join('\n')),
};

Uint8List? _bytesIfPresent(String path) {
  final file = File(path);
  return file.existsSync() ? file.readAsBytesSync() : null;
}

void main() {
  // The candidates record is a design record under docs/, which tests do not
  // read; tool/app_icon/check_pick.dart, run by mise run test, checks that
  // app_icon.svg is the picked candidate.
  test('the committed source record names a picked candidate, the pick date, author and tools', () {
    final record = _source();

    expect(record.author, isNotEmpty);
    expect(record.tools, isNotEmpty);
    expect(record.pickedCandidate, isNotEmpty);
    expect(record.pickDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
  });

  test('the committed ico holds the ten sizes, 32 bpp, DIB below 256 and PNG at 256, none fully transparent', () {
    final bytes = File(_icoPath).readAsBytesSync();
    expect(checkIco(bytes), isEmpty);

    final images = switch (parseIco(bytes)) {
      IcoParsed(:final images) => images,
      IcoUnreadable(:final reason) => fail(reason),
    };
    expect([for (final i in images) i.width], icoRequiredSizes);
    for (final image in images) {
      expect(image.bitCount, 32, reason: '${image.width} px');
      expect(
        image.format,
        image.width == 256 ? IcoImageFormat.png : IcoImageFormat.dib,
        reason: '${image.width} px',
      );
    }
  });

  test(
    'the committed sources and ico match the hashes in the source record',
    () {
      expect(
        checkHashBinding(
          _source(),
          svg: File('$_sourceDir/$sourceSvgName').readAsBytesSync(),
          smallSvg: _bytesIfPresent('$_sourceDir/$smallSvgName'),
          ico: File(_icoPath).readAsBytesSync(),
          vec: _bytesIfPresent(_vecPath),
        ),
        isEmpty,
      );
    },
  );

  test(
    'the committed vec matches its recorded hash and the compiled source',
    () {
      final vec = _bytesIfPresent(_vecPath);
      expect(
        vec,
        isNotNull,
        reason: '$_vecPath is missing; run $iconBuildCommand',
      );
      final svg = File('$_sourceDir/$sourceSvgName').readAsBytesSync();

      expect(
        checkHashBinding(
          _source(),
          svg: svg,
          smallSvg: _bytesIfPresent('$_sourceDir/$smallSvgName'),
          ico: File(_icoPath).readAsBytesSync(),
          vec: vec,
        ),
        isEmpty,
      );
      expect(checkCompiledVec(svg, vec!), isEmpty);
    },
  );
}
