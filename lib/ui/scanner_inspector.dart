import 'package:material_ui/material_ui.dart';

import '../application/app_services.dart';
import 'evidence_panels.dart';

/// The Scanner's inspector: Recent items filling the inspector height.
///
/// Nothing between the history rows and their scroll view fixes a height, so
/// no row is clipped.
class ScannerInspector extends StatelessWidget {
  /// Creates the inspector over [services].
  const ScannerInspector({super.key, required this.services});

  /// The services whose history the inspector shows.
  final AppServices services;

  @override
  Widget build(BuildContext context) => HistoryPanel(services: services);
}
