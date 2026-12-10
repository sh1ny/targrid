import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/command_palette_results.dart';
import 'package:targrid/application/command_palette_sources.dart';
import 'package:targrid/domain/catalog.dart';

import '../support/map_widget_harness.dart';

typedef _Row = (String id, String label, String? alias);

PaletteSource<Object?> _source(
  Iterable<_Row> rows, {
  GameMode? mode,
  PaletteSourceStatus status = PaletteSourceStatus.ready,
}) => PaletteSource<_Row>(
  rows,
  idOf: (v) => v.$1,
  labelOf: (v) => v.$2,
  aliasOf: (v) => v.$3,
  mode: mode,
  status: status,
);

List<String> _ids(PaletteResults model, PaletteGroup group) => [
  for (final row in model[group].rows) row.id.value,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Accepted items, corrected quests and maps without artwork are searchable',
    () async {
      final h = await MapWidgetHarness.create(
        artwork: false,
        shorelineName: 'Fixture Coast',
      );
      addTearDown(h.dispose);
      final model = PaletteResults()
        ..refresh(paletteSources(h.services, const []));
      model.setQuery('item-a');
      expect(_ids(model, PaletteGroup.items), contains('item-a'));
      model.setQuery('task-a');
      expect(_ids(model, PaletteGroup.quests), contains('task-a'));
      model.setQuery('Coast');
      expect(_ids(model, PaletteGroup.maps), ['shoreline']);
      expect(model[PaletteGroup.maps].rows.single.label, 'Fixture Coast');
    },
  );

  test(
    'Rank matches by exact name, prefix, substring, alias and stable ties',
    () {
      final model = PaletteResults()
        ..refresh({
          PaletteGroup.items: _source([
            ('b', 'LED wire', null),
            ('z', 'Spool', 'led'),
            ('lEd-box', 'Bulb', null),
            ('a', 'led wire', null),
            ('c', 'Coiled wire', null),
            ('exact', 'LED', null),
          ]),
          PaletteGroup.quests: _source([('quest', 'Lead the LEDs', null)]),
          PaletteGroup.maps: _source([('map', 'LED Avenue', null)]),
          PaletteGroup.commands: _source([('show', 'Show LED', null)]),
        })
        ..setQuery('  LeD  ');
      expect(_ids(model, PaletteGroup.items), [
        'exact',
        'a',
        'b',
        'c',
        'lEd-box',
        'z',
      ]);
      expect(model[PaletteGroup.items].rows[3].matchStart, 3);
      expect(model[PaletteGroup.items].rows[4].matchStart, -1);
      expect(model.runnable.map((row) => row.id.group), [
        ...List.filled(6, PaletteGroup.items),
        PaletteGroup.quests,
        PaletteGroup.maps,
        PaletteGroup.commands,
      ]);
    },
  );

  test('Blank search lists commands in control order only', () {
    final model = PaletteResults()
      ..refresh({
        PaletteGroup.items: _source([('map', 'Map item', null)]),
        PaletteGroup.maps: _source([], status: PaletteSourceStatus.loading),
        PaletteGroup.commands: _source([
          ('start', 'Show Map', null),
          ('end', 'Add pin', null),
        ]),
      })
      ..setQuery(' ');
    expect(model.runnable.map((row) => row.id.value), ['start', 'end']);
    expect(model[PaletteGroup.maps].loading, isFalse);
  });

  test(
    'Expansion selects row nine, caps at 200 and resets on query change',
    () {
      final candidates = List.generate(303, (i) {
        final id = i.toString().padLeft(3, '0');
        return (id, 'Cable $id', null);
      });
      final model = PaletteResults()
        ..refresh({PaletteGroup.items: _source(candidates.reversed)})
        ..setQuery('cable');
      expect(model[PaletteGroup.items].matchCount, 303);
      expect(
        model[PaletteGroup.items].rows.last.id.role,
        PaletteRowRole.showAll,
      );
      expect(model[PaletteGroup.items].rows, hasLength(9));
      model.expand(PaletteGroup.items);
      expect(model[PaletteGroup.items].rows, hasLength(200));
      expect(model[PaletteGroup.items].rows.last.id.value, '199');
      expect(model[PaletteGroup.items].refine, isTrue);
      expect(model.active?.value, '008');
      model.setQuery('cable 0');
      expect(model[PaletteGroup.items].matchCount, 100);
      expect(
        model[PaletteGroup.items].rows.last.id.role,
        PaletteRowRole.showAll,
      );
      expect(model[PaletteGroup.items].rows, hasLength(9));
    },
  );

  test(
    'Re-ranking keeps the same result or falls back to the first runnable row',
    () {
      final model = PaletteResults()..setQuery('part');
      void publish(List<_Row> values) => model.refresh({
        PaletteGroup.items: _source(values, mode: GameMode.pvp),
      });
      publish([('a', 'Part alpha', null), ('b', 'Part beta', null)]);
      model.move(1);
      final selected = model.active;
      expect(selected?.value, 'b');
      publish([('a', 'Part zinc', null), ('b', 'Part beta', null)]);
      expect(model.active, selected);
      expect(model.runnable.first.id, selected);
      model.move(-1);
      expect(model.active?.value, 'a');
      model.move(1);
      expect(model.active, selected);
      publish([('a', 'Part zinc', null)]);
      expect(model.active?.value, 'a');
      expect(model.lookup(selected!), isNull);
    },
  );

  test('Loading and failure rows give way to usable data without reviving old mode IDs', () {
    final model = PaletteResults()..setQuery('cable');
    final maps = _source([('map', 'Cable junction', null)]);
    model.refresh({
      PaletteGroup.items: _source(
        [],
        mode: GameMode.pvp,
        status: PaletteSourceStatus.loading,
      ),
      PaletteGroup.maps: maps,
    });
    expect(model[PaletteGroup.items].loading, isTrue);
    expect(model.active?.group, PaletteGroup.maps);
    model.refresh({
      PaletteGroup.items: _source(
        [],
        mode: GameMode.pvp,
        status: PaletteSourceStatus.failed,
      ),
      PaletteGroup.maps: maps,
    });
    expect(
      model[PaletteGroup.items].rows.single.id.role,
      PaletteRowRole.recover,
    );
    expect(model.active?.group, PaletteGroup.maps);
    model.refresh({
      PaletteGroup.items: _source(
        [('c', 'Cable', null)],
        mode: GameMode.pvp,
        status: PaletteSourceStatus.failed,
      ),
      PaletteGroup.maps: maps,
    });
    final before = model[PaletteGroup.items].rows.single.id;
    model.highlight(before);
    model.refresh({
      PaletteGroup.items: _source([('c', 'Cable', null)], mode: GameMode.pve),
      PaletteGroup.maps: maps,
    });
    expect(model.lookup(before), isNull);
    expect(model.active?.mode, GameMode.pve);
    expect(model.query, 'cable');
  });
}
