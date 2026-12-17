import 'package:material_ui/material_ui.dart';

import '../application/app_services.dart';
import '../application/quest_list_session.dart';
import '../maps/marker_presentation.dart';
import 'ember/theme_access.dart';
import 'map_workspace.dart';

/// The Map screen: the map takes the whole main column.
///
/// The map's controls are drawn over the map by [MapWorkspace], and the
/// shell's inspector holds the working lists. The only text below the map is a
/// settings save failure or load notice the player has to act on; debug
/// status lives in Settings under Diagnostics.
class MapScreen extends StatelessWidget {
  /// Creates the screen for [services].
  const MapScreen({
    super.key,
    required this.services,
    this.onOpenMapsSettings,
    this.onShowFilters,
    this.onOpenScanner,
    this.showAnswer = true,
    this.onMarkerWithoutBubble,
    this.canvasFocus,
    this.hasViewFocus,
    this.workspaceKey,
    this.questList,
    this.onBrowserSelection,
  });

  /// The services whose map and settings the screen shows.
  final AppServices services;

  /// Opens the settings that can download a missing map.
  final VoidCallback? onOpenMapsSettings;

  /// Opens Markers, remembering the note action that opened it.
  final ValueChanged<FocusNode>? onShowFilters;

  /// Switches to Scanner without selecting or editing the current inspection.
  final VoidCallback? onOpenScanner;

  /// Whether the answer floats can be shown outside utility dialogs.
  final bool showAnswer;

  /// Receives the read-only summary when the selected marker has no room.
  final ValueChanged<MarkerPresentation?>? onMarkerWithoutBubble;

  /// Optional destination for a shell command that moves focus to the canvas.
  final FocusNode? canvasFocus;

  /// Reads the frame's window focus when handling a shortcut.
  final bool Function()? hasViewFocus;

  /// References the mounted canvas for frame commands.
  final GlobalKey<MapWorkspaceState>? workspaceKey;

  /// Supplies next-raid totals to the map picker.
  final QuestListSession? questList;

  /// Restores canvas focus after a successful marker browser selection.
  final VoidCallback? onBrowserSelection;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        // One semantic region: the controls, marker targets and popup are
        // updated together. Without the boundary, closing the marker popup
        // with Escape tripped a Flutter semantics assertion once the rail no
        // longer sat beside the map (map_viewport_test).
        child: Semantics(
          container: true,
          child: MapWorkspace(
            key: workspaceKey,
            services: services,
            onOpenMapsSettings: onOpenMapsSettings,
            onShowFilters: onShowFilters,
            onOpenScanner: onOpenScanner,
            showAnswer: showAnswer,
            onMarkerWithoutBubble: onMarkerWithoutBubble,
            canvasFocus: canvasFocus,
            hasViewFocus: hasViewFocus,
            questList: questList,
            onBrowserSelection: onBrowserSelection,
          ),
        ),
      ),
      ListenableBuilder(
        listenable: services.settings,
        builder: (context, _) {
          final style = TextStyle(color: context.ember.errInk);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (services.settings.error != null)
                Text(services.settings.error!, style: style),
              if (services.settings.loadNotice != null)
                Text(services.settings.loadNotice!, style: style),
            ],
          );
        },
      ),
    ],
  );
}
