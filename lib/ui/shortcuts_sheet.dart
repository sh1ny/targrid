import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../application/settings_controller.dart';
import '../domain/map_shortcuts.dart';
import 'ember/ember_tokens.dart';
import 'ember/key_cap.dart';
import 'ember/theme_access.dart';

/// The window-local binding reference opened from the frame or palette.
class ShortcutsSheet extends StatelessWidget {
  const ShortcutsSheet({
    super.key,
    required this.settings,
    required this.hasViewFocus,
  });

  /// Publishes committed settings; pending dropdown values are not listed.
  final SettingsController settings;

  /// Whether this window may handle Escape.
  final bool Function() hasViewFocus;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) {
      final keys = settings.settings.mapShortcuts;
      final colors = context.ember;
      final screen = MediaQuery.sizeOf(context);
      final radius = BorderRadius.circular(12);
      return Center(
        child: DecoratedBox(
          key: const Key('shortcuts-sheet'),
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? EmberShadows.floatDark
                : EmberShadows.floatLight,
          ),
          child: Material(
            color: colors.raised,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(color: colors.hairlineStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(640, screen.width - 32),
                maxHeight: screen.height - 32,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            namesRoute: true,
                            child: Text(
                              'Shortcuts',
                              style: EmberType.headline.copyWith(
                                color: colors.ink,
                              ),
                            ),
                          ),
                        ),
                        const KeyCap('Esc'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: Focus(
                        debugLabel: 'Shortcut list',
                        autofocus: true,
                        onKeyEvent: (_, event) {
                          if (event.logicalKey != LogicalKeyboardKey.escape ||
                              !hasViewFocus() ||
                              event is KeyUpEvent) {
                            return KeyEventResult.ignored;
                          }
                          if (event is KeyDownEvent) {
                            Navigator.of(context).pop();
                          }
                          return KeyEventResult.handled;
                        },
                        child: SingleChildScrollView(
                          key: const Key('shortcuts-list'),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final frame = _group(context, 'Window', const [
                                ('Search', 'Ctrl K'),
                                ('Map', '1'),
                                ('Scanner', '2'),
                                ('Quests', '4'),
                                ('Settings', ','),
                                ('Inspector', 'I'),
                                ('Shortcuts', '?'),
                                ('Find in Quests', 'Ctrl F'),
                              ]);
                              final map = Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _group(context, 'Map canvas', [
                                    ('Pan map', '↑ ↓ ← →'),
                                    ('Zoom in or out', '+ / −'),
                                    ('Browse markers', 'Enter'),
                                    ('Delete selected pin', 'Delete'),
                                    ('Close details', 'Esc'),
                                    ('Add a pin', 'N'),
                                    for (final action in [
                                      MapShortcut.jumpToPlayer,
                                      MapShortcut.fitMap,
                                    ])
                                      (action.label, keys[action]),
                                  ]),
                                  const SizedBox(height: 12),
                                  _group(context, 'Map canvas and floor rail', [
                                    for (final action in [
                                      MapShortcut.floorUp,
                                      MapShortcut.floorDown,
                                      MapShortcut.toggleAutoFloor,
                                      MapShortcut.focusFloorRail,
                                    ])
                                      (action.label, keys[action]),
                                  ]),
                                ],
                              );
                              return constraints.maxWidth <
                                      420 *
                                          MediaQuery.textScalerOf(context)
                                              .scale(1)
                                  ? Column(
                                      children: [
                                        frame,
                                        const SizedBox(height: 12),
                                        map,
                                      ],
                                    )
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      spacing: 22,
                                      children: [
                                        Expanded(child: frame),
                                        Expanded(child: map),
                                      ],
                                    );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Single keys work when no text field has focus. Change them in Settings.',
                      style: EmberType.label.copyWith(
                        color: colors.inkTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _group(
    BuildContext context,
    String label,
    List<(String, String)> entries,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: EmberType.label.copyWith(color: context.ember.inkTertiary),
      ),
      const SizedBox(height: 4),
      for (final (action, key) in entries)
        Container(
          key: ValueKey('shortcut-sheet-$action'),
          constraints: const BoxConstraints(minHeight: 28),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  action,
                  style: EmberType.control.copyWith(
                    color: context.ember.inkSecondary,
                  ),
                ),
              ),
              KeyCap(key),
            ],
          ),
        ),
    ],
  );
}
