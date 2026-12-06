import 'package:material_ui/material_ui.dart';

import '../../application/runtime_map_artwork_controller.dart';
import 'map_artwork_settings.dart';
import 'preference_control.dart';

/// Map preferences and the existing artwork installation panel.
class MapsSettings extends StatelessWidget {
  const MapsSettings({
    super.key,
    required this.saveMarkerFilters,
    required this.setSaveMarkerFilters,
    this.artwork,
  });

  final bool saveMarkerFilters;
  final Future<bool> Function(bool) setSaveMarkerFilters;
  final RuntimeMapArtworkController? artwork;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PreferenceToggle(
        name: 'Save marker filters',
        explanation:
            'Keep which marker types are shown the next time Targrid starts.',
        saved: saveMarkerFilters,
        onSave: setSaveMarkerFilters,
      ),
      if (artwork case final installation?)
        MapArtworkSettings(artwork: installation),
    ],
  );
}
