import 'package:material_ui/material_ui.dart';

import '../../application/catalog_controller.dart';
import '../../application/live_map_data_controller.dart';
import '../../domain/catalog.dart';
import '../labels.dart';
import 'settings_row.dart';

/// Item and map data status and their separate refresh actions.
class ItemMapDataSettings extends StatelessWidget {
  const ItemMapDataSettings({
    super.key,
    required this.catalog,
    required this.map,
  });

  final CatalogController catalog;
  final LiveMapDataController map;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([catalog, map]),
    builder: (context, _) {
      final state = map.state;
      final known = catalog.mode != GameMode.unknown;
      final mapLine = switch (state) {
        _ when state.mode == GameMode.unknown => 'Choose a game mode first.',
        LiveMapDataState(refreshing: true) => 'Refreshing map data…',
        LiveMapDataState(source: LiveMapDataSource.unavailable) =>
          'No map data is available.',
        LiveMapDataState(checkedAt: null) => 'Not checked yet.',
        LiveMapDataState(:final checkedAt?) =>
          'Checked ${checkedTimeLabel(checkedAt, now: DateTime.now())}.',
      };
      final problems = [
        ?catalog.error,
        for (final failure in catalog.snapshot?.localizationErrors ?? const [])
          'Some item names could not be loaded: $failure',
        ...catalog.questCorrectionDiagnostics,
      ];
      final label = catalogStatusLabel(catalog.status);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsRow(
            name: 'Item data',
            explanation: label.isEmpty
                ? label
                : '${label[0].toUpperCase()}${label.substring(1)}',
            message: problems.isEmpty ? null : problems.join('\n'),
            trailing: OutlinedButton(
              onPressed: known && !catalog.loading ? catalog.refresh : null,
              child: const Text('Refresh item data'),
            ),
          ),
          SettingsRow(
            name: 'Map data',
            explanation: mapLine,
            message:
                state.failure != null &&
                    state.source != LiveMapDataSource.unavailable
                ? 'Map data refresh failed. The map keeps the data it had.'
                : null,
            trailing: OutlinedButton(
              onPressed:
                  state.refreshing ||
                      state.mode == GameMode.unknown ||
                      state.source == LiveMapDataSource.unavailable
                  ? null
                  : map.refresh,
              child: Text(
                state.refreshing ? 'Refreshing map data…' : 'Refresh map data',
              ),
            ),
          ),
        ],
      );
    },
  );
}
