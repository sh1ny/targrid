import 'package:targrid_progress/targrid_progress.dart' show CatalogTask;

import '../domain/catalog.dart';
import '../maps/prepared_map.dart';
import 'app_services.dart';
import 'catalog_controller.dart';
import 'command_palette_results.dart';
import 'quest_tree_controller.dart';

/// The visible name, binding or area of an enabled frame action.
typedef PaletteCommand = ({
  String id,
  String label,
  String? area,
  String? keycap,
});

/// Borrows the current owner publications without starting a load or refresh.
Map<PaletteGroup, PaletteSource<Object?>> paletteSources(
  AppServices services,
  Iterable<PaletteCommand> commands,
) {
  final catalog = services.catalog;
  final snapshot = catalog.snapshot;
  final quests = services.questTree;
  final questState = quests.areaState;
  final maps = services.maps;
  final pack = maps.pack;
  return {
    PaletteGroup.items: PaletteSource<CatalogItem>(
      snapshot?.items.values ?? const [],
      idOf: (item) => item.id,
      labelOf: (item) =>
          item.name == item.id ? item.shortName ?? '' : item.name,
      aliasOf: (item) => item.shortName,
      alsoMatches: (item, needle) =>
          item.normalizedName.toLowerCase().contains(needle),
      secondaryOf: (_) => 'Item',
      mode: catalog.mode,
      status: snapshot == null
          ? _catalogStatus(catalog.status)
          : PaletteSourceStatus.ready,
    ),
    PaletteGroup.quests: PaletteSource<CatalogTask>(
      questState is QuestReady
          ? quests.catalogIdentity!.tasksById.values
          : const [],
      idOf: (task) => task.id,
      labelOf: (task) => task.name == task.id ? '' : task.name,
      aliasOf: (task) => task.normalizedName,
      secondaryOf: (task) {
        final trader = quests.owningTrader(task);
        return trader == null || trader.name == trader.id
            ? 'Other'
            : trader.name;
      },
      detailOf: (task) => _mapLabel(pack, task.mapId),
      mode: quests.mode,
      status: switch (questState) {
        QuestLoading() => PaletteSourceStatus.loading,
        QuestInvalid() => PaletteSourceStatus.failed,
        QuestNoData() => _catalogStatus(catalog.status),
        _ => PaletteSourceStatus.ready,
      },
    ),
    PaletteGroup.maps: PaletteSource<PreparedMap>(
      maps.maps,
      idOf: (map) => map.id,
      labelOf: (map) => map.name,
      aliasOf: (map) => map.sourceKey,
      secondaryOf: (_) => 'Map',
      status: pack != null
          ? PaletteSourceStatus.ready
          : maps.inventoryLoading
          ? PaletteSourceStatus.loading
          : maps.packLoadFailure != null
          ? PaletteSourceStatus.failed
          : PaletteSourceStatus.ready,
    ),
    PaletteGroup.commands: PaletteSource<PaletteCommand>(
      commands,
      idOf: (command) => command.id,
      labelOf: (command) => command.label,
      secondaryOf: (command) => command.area,
      keycapOf: (command) => command.keycap,
    ),
  };
}

PaletteSourceStatus _catalogStatus(CatalogStatus status) => switch (status) {
  CatalogStatus.loading => PaletteSourceStatus.loading,
  CatalogStatus.failed => PaletteSourceStatus.failed,
  _ => PaletteSourceStatus.ready,
};

String? _mapLabel(PreparedMapPack? pack, String? id) {
  if (pack == null || id == null) return null;
  final direct = pack.byId[id];
  if (direct != null) return direct.name;
  for (final map in pack.maps) {
    if (map.sourceKey == id) return map.name;
  }
  return null;
}
