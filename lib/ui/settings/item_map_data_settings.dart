import 'package:material_ui/material_ui.dart';

import '../../application/catalog_controller.dart';
import '../../application/live_map_data_controller.dart';
import '../../domain/catalog.dart';
import '../age_tick.dart';
import '../catalog_failure_banner.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../ember/view_states.dart';
import '../labels.dart';

/// Whether a current item or marker data problem should mark Settings.
bool itemMapDataNeedsAttention(
  CatalogController catalog,
  LiveMapDataState map,
) =>
    (catalog.mode != GameMode.unknown &&
        (catalog.status == CatalogStatus.stale || catalog.error != null)) ||
    (map.mode != GameMode.unknown && !map.refreshing && map.failure != null);

/// The age and source of item and marker data, with their refresh actions.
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
    builder: (context, _) => AgeTick(
      clock: DateTime.now,
      period: const Duration(minutes: 1),
      enabled: catalog.snapshot != null || map.state.checkedAt != null,
      builder: (context, now) => _table(context, now),
    ),
  );

  Widget _table(BuildContext context, DateTime now) {
    final state = map.state;
    final known = catalog.mode != GameMode.unknown;
    final mapAvailable = state.source != LiveMapDataSource.unavailable;
    final itemFailure = catalog.error != null;
    final item = catalog.snapshot;
    final ember = context.ember;
    final muted = EmberType.label.copyWith(color: ember.inkTertiary);
    final problems = [
      for (final failure in item?.localizationErrors ?? const [])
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
    final mapLine = switch (state) {
      _ when state.mode == GameMode.unknown =>
        'Choose a game mode in the top bar.',
      LiveMapDataState(refreshing: true) => 'Refreshing map data…',
      LiveMapDataState(source: LiveMapDataSource.unavailable) =>
        'No map data is available.',
      LiveMapDataState(checkedAt: null) => 'Not checked yet.',
      LiveMapDataState(:final checkedAt?) =>
        'Checked ${checkedTimeLabel(checkedAt, now: now)}.',
    };
    Widget cell(Widget child, {bool right = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Align(
        alignment: right ? Alignment.centerRight : Alignment.centerLeft,
        child: child,
      ),
    );
    Widget label(String text) => cell(Text(text, style: muted));
    Widget name(String text, String detail) => cell(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: EmberType.control.copyWith(color: ember.ink)),
          Text(detail, style: muted),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: EmberSpace.sm,
      children: [
        if (itemFailure) CatalogFailureBanner(catalog: catalog),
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
        Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          columnWidths: const {
            0: FlexColumnWidth(2),
            1: FlexColumnWidth(),
            2: FlexColumnWidth(1.3),
            3: FlexColumnWidth(1.8),
          },
          border: TableBorder(
            horizontalInside: BorderSide(color: ember.hairline),
            bottom: BorderSide(color: ember.hairline),
          ),
          children: [
            TableRow(
              children: [
                label('Data'),
                label('Age'),
                label('Source'),
                const SizedBox.shrink(),
              ],
            ),
            TableRow(
              children: [
                name('Item data', itemLine),
                label(item == null ? '–' : settingsAge(item.observedAt, now)),
                label(item?.source ?? '–'),
                cell(
                  itemFailure
                      ? const SizedBox.shrink()
                      : OutlinedButton(
                          onPressed: known && !catalog.loading
                              ? catalog.refresh
                              : null,
                          child: const Text(
                            'Refresh item data',
                            textAlign: TextAlign.center,
                          ),
                        ),
                  right: true,
                ),
              ],
            ),
            TableRow(
              children: [
                name('Map data', mapLine),
                label(switch (state.checkedAt) {
                  final checked? => settingsAge(checked, now),
                  null => '–',
                }),
                label(switch (state.source) {
                  LiveMapDataSource.bundled => 'Bundled',
                  LiveMapDataSource.cached ||
                  LiveMapDataSource.refreshed => 'json.tarkov.dev',
                  LiveMapDataSource.unavailable => '–',
                }),
                cell(
                  OutlinedButton(
                    onPressed:
                        state.refreshing ||
                            !mapAvailable ||
                            state.mode == GameMode.unknown
                        ? null
                        : map.refresh,
                    child: Text(
                      state.refreshing
                          ? 'Refreshing map data…'
                          : 'Refresh map data',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  right: true,
                ),
              ],
            ),
          ],
        ),
        if (problems.isNotEmpty)
          Text(problems.join('\n'), style: muted.copyWith(color: ember.errInk)),
        if (state.mode != GameMode.unknown &&
            !mapAvailable &&
            state.failure == null)
          Text('Check Maps in Settings.', style: muted),
      ],
    );
  }
}

String _capitalized(String label) =>
    '${label[0].toUpperCase()}${label.substring(1)}';
