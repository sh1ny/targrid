import 'package:targrid/maps/artwork_output_closure.dart';
import 'package:targrid/maps/artwork_geometry.dart' show rawTilePath;
import 'package:test/test.dart';

const _blank =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _drawn =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _canonical =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _other =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _svg = 'artwork/test/Base.svg';
const _compiler = 'artwork/test/Base.compiler.svg';
const _vec = 'artwork/test/Base.vec';
const _floor = 'artwork/test/Raster/0/0.png';
const _dependency = 'artwork/dependencies/test/Base/0/0.png';
const _witness = 'evidence/tile-alpha/$_blank.png';
const _vectors = {_svg: _other, _compiler: _drawn, _vec: _other};

List<Map<String, Object?>> _grid(String id, String root, String drawn) => [
  for (var x = 0; x < 16; x++)
    for (var y = 0; y < 16; y++)
      {
        'x': x,
        'y': y,
        'empty': x != 0 || y != 0,
        'sourcePath': rawTilePath('test', id, x, y),
        'sourceSha256': x == 0 && y == 0 ? drawn : _blank,
        if (x == 0 && y == 0) 'path': '$root/0/0.png',
      },
];

Map<String, dynamic> _record() => {
  'id': 'test',
  'kind': 'vector',
  'floors': [
    {
      'id': 'Base',
      'artwork': {
        'components': [
          {
            'id': 'Base',
            'type': 'vector',
            'path': _vec,
            'sourceSvg': _svg,
            'compilerSvg': _compiler,
          },
        ],
      },
    },
    {
      'id': 'Raster',
      'sourceTileUrl': 'fixture',
      'artwork': {'tiles': _grid('Raster', 'artwork/test/Raster', _drawn)},
    },
  ],
  'rasterDependencies': [
    {
      'id': 'Base',
      'artwork': {
        'tiles': _grid(
          'dependency-Base',
          'artwork/dependencies/test/Base',
          _other,
        ),
      },
    },
  ],
};

const _originals = {
  ..._vectors,
  _floor: _drawn,
  _dependency: _other,
  _witness: _blank,
};

void main() {
  test('lists vector parts, raster dependencies and one witness per source with admitted hashes', () {
    final closure = ArtworkOutputClosure.fromRecord(_record());
    final pins = closure.bind(
      _originals,
      canonicalPin: (hash) => hash == _blank ? _canonical : null,
    );
    final actual = {..._originals, _witness: _canonical};
    ArtworkOutputClosure.verifyExact(
      pins,
      actual,
      canonicalSources: const {_blank: _canonical},
    );
    expect(pins.keys, unorderedEquals(actual.keys));
    expect(pins[_compiler]!.originalSha256, _drawn);
    expect(pins[_witness]!.originalSha256, _blank);
    expect(pins[_floor]!.originalSha256, _drawn);
    expect(pins[_dependency]!.originalSha256, _other);
  });

  test(
    'refuses extra, missing or incorrect hashes and unadmitted substitutions',
    () {
      final closure = ArtworkOutputClosure.fromRecord(_record());
      final pins = closure.bind(_originals);
      expect(
        () => closure.bind({..._originals}..remove(_witness)),
        throwsFormatException,
      );
      expect(
        () => closure.bind({
          ..._originals,
          _witness: _canonical,
        }, requireListedRasterOriginals: true),
        throwsFormatException,
      );
      const valid = _originals;
      for (final actual in [
        {...valid}..remove(_compiler),
        {...valid, 'artwork/test/extra.vec': _other},
        {...valid, _floor: _canonical},
        {...valid, _witness: _canonical},
      ]) {
        expect(
          () => ArtworkOutputClosure.verifyExact(pins, actual),
          throwsFormatException,
        );
      }
      expect(
        () => ArtworkOutputClosure.verifyExact(
          pins,
          valid,
          canonicalSources: const {_drawn: _canonical},
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'uncompiled output needs both intermediates but not the vector payload',
    () {
      final closure = ArtworkOutputClosure.fromRecord(
        _record(),
        compiled: false,
      );
      final actual = {
        _svg: _other,
        _compiler: _drawn,
        _floor: _drawn,
        _dependency: _other,
        _witness: _blank,
      };
      final pins = closure.bind(actual);
      ArtworkOutputClosure.verifyExact(pins, actual);
      expect(
        () => ArtworkOutputClosure.verifyExact(pins, {...actual, _vec: _other}),
        throwsFormatException,
      );
    },
  );
}
