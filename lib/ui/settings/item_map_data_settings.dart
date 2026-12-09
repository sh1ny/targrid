import 'package:material_ui/material_ui.dart';

import '../../application/catalog_controller.dart';
import '../../application/live_map_data_controller.dart';
import '../../domain/catalog.dart';
import '../catalog_failure_banner.dart';
import '../ember/view_states.dart';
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
        _ when state.mode == GameMode.unknown =>
          'Choose a game mode in the top bar.',
        LiveMapDataState(refreshing: true) => 'Refreshing map data…',
        LiveMapDataState(source: LiveMapDataSource.unavailable) =>
          'No map data is available.',
        LiveMapDataState(checkedAt: null) => 'Not checked yet.',
        LiveMapDataState(:final checkedAt?) =>
          'Checked ${checkedTimeLabel(checkedAt, now: DateTime.now())}.',
      };
      final itemFailure = catalog.error != null;
      final mapAvailable = state.source != LiveMapDataSource.unavailable;
      final problems = [
        for (final failure in catalog.snapshot?.localizationErrors ?? const [])
          'Some item names could not be loaded: $failure',
        ...catalog.questCorrectionDiagnostics,
      ];
      final itemLine = switch (catalog.status) {
        _ when !known => 'Choose a game mode in the top bar.',
        CatalogStatus.stale =>
          itemFailure ? 'Out of date' : 'Item data out of date',
        final status => _capitalized(
          catalogStatusLabel(status, downloadFailed: catalog.failure != null),
        ),
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (itemFailure) CatalogFailureBanner(catalog: catalog),
          SettingsRow(
            name: 'Item data',
            explanation: itemLine,
            message: problems.isEmpty ? null : problems.join('\n'),
            trailing: itemFailure
                ? null
                : OutlinedButton(
                    onPressed: known && !catalog.loading
                        ? catalog.refresh
                        : null,
                    child: const Text('Refresh item data'),
                  ),
          ),
          if (!state.refreshing && state.failure != null)
            EmberStateBanner(
              title: mapAvailable
                  ? 'Map data refresh failed'
                  : 'Map data could not be opened',
              message: mapAvailable
                  ? 'The map keeps the data it had. Use Refresh map data to try again.'
                  : 'Restart Targrid to try again.',
              tone: mapAvailable
                  ? EmberBannerTone.warning
                  : EmberBannerTone.error,
            ),
          SettingsRow(
            name: 'Map data',
            explanation: mapLine,
            message:
                state.mode != GameMode.unknown &&
                    !mapAvailable &&
                    state.failure == null
                ? 'Check Maps in Settings.'
                : null,
            trailing: OutlinedButton(
              onPressed:
                  state.refreshing ||
                      state.mode == GameMode.unknown ||
                      !mapAvailable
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

String _capitalized(String label) =>
    '${label[0].toUpperCase()}${label.substring(1)}';
