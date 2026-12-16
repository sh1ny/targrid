import 'package:material_ui/material_ui.dart';

import '../application/catalog_controller.dart';
import '../data/catalog_client.dart';
import '../domain/catalog.dart';
import 'ember/view_states.dart';

/// Explains a current-mode item data failure without starting a refresh.
///
/// The enclosing view listens to [catalog] and decides whether that mode's
/// failure applies to the content it is showing.
class CatalogFailureBanner extends StatelessWidget {
  /// Creates the banner over the current catalog publication.
  const CatalogFailureBanner({super.key, required this.catalog});

  /// The data owner, which supplies the original message and manual refresh.
  final CatalogController catalog;

  @override
  Widget build(BuildContext context) {
    final message = catalog.error;
    if (message == null) return const SizedBox.shrink();
    final kept = catalog.snapshot != null;
    return EmberStateBanner(
      title: kept ? 'Item data out of date' : 'No item data yet',
      message: message,
      connectionFailure: catalog.failure == CatalogFailure.transport,
      tone: catalog.failure == CatalogFailure.transport
          ? EmberBannerTone.neutral
          : kept
          ? EmberBannerTone.warning
          : EmberBannerTone.error,
      action: OutlinedButton(
        onPressed: catalog.mode == GameMode.unknown || catalog.loading
            ? null
            : catalog.refresh,
        child: const Text('Refresh'),
      ),
    );
  }
}
