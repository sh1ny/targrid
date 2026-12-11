import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../application/release_awareness.dart';
import '../data/release_page_port.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';

/// Opens the installed notes inside the current app window.
Future<void> showWhatsNew(BuildContext context, ReleaseAwareness releases) =>
    showDialog<void>(
      context: context,
      animationStyle: AnimationStyle.noAnimation,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      builder: (context) => _WhatsNewDialog(releases),
    );

class _WhatsNewDialog extends StatefulWidget {
  const _WhatsNewDialog(this.releases);

  final ReleaseAwareness releases;

  @override
  State<_WhatsNewDialog> createState() => _WhatsNewDialogState();
}

class _WhatsNewDialogState extends State<_WhatsNewDialog> {
  bool _notedDisplay = false;
  bool _opening = false;
  String? _failedTag;

  Future<void> _openPage(String tag) async {
    if (_opening || widget.releases.availableTag != tag) return;
    setState(() {
      _opening = true;
      _failedTag = null;
    });
    final opened = await openReleasePage(tag);
    if (!mounted) return;
    setState(() {
      _opening = false;
      if (!opened) _failedTag = tag;
    });
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) Navigator.of(context).pop();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.releases,
    builder: (context, _) {
      final releases = widget.releases;
      final notes = releases.notes;
      if (notes != null && !_notedDisplay) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              _notedDisplay ||
              ModalRoute.of(context)?.isCurrent != true) {
            return;
          }
          _notedDisplay = true;
          releases.notesShown();
        });
      }
      final tag = releases.availableTag;
      final ink = context.ember;
      final body = EmberType.body.copyWith(color: ink.ink);
      return Focus(
        canRequestFocus: false,
        onKeyEvent: _key,
        child: AlertDialog(
          key: const Key('whats-new-dialog'),
          title: const Text("What's New"),
          scrollable: true,
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tag != null) ...[
                  Wrap(
                    spacing: EmberSpace.md,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Version ${tag.substring(1)} is available',
                        style: body,
                      ),
                      TextButton(
                        onPressed: _opening ? null : () => _openPage(tag),
                        child: const Text('Open release page'),
                      ),
                    ],
                  ),
                  if (_failedTag == tag)
                    Text(
                      "Couldn't open the release page.",
                      style: body.copyWith(color: ink.errInk),
                    ),
                  const SizedBox(height: EmberSpace.md),
                ],
                if (notes != null)
                  Text(notes.trim(), style: body)
                else if (releases.notesLoaded)
                  Text(
                    'Release notes are not available for this build.',
                    style: body,
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const Key('whats-new-close'),
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    },
  );
}
