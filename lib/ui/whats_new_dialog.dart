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
  bool _indexFailed = false;

  Future<void> _openPage([String? tag]) async {
    if (_opening || (tag != null && widget.releases.availableTag != tag)) {
      return;
    }
    setState(() {
      _opening = true;
      if (tag == null) {
        _indexFailed = false;
      } else {
        _failedTag = null;
      }
    });
    final opened = await (tag == null
        ? openReleaseIndex()
        : openReleasePage(tag));
    if (!mounted) return;
    setState(() {
      _opening = false;
      if (!opened) {
        if (tag == null) {
          _indexFailed = true;
        } else {
          _failedTag = tag;
        }
      }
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
      final version = releases.installedVersion;
      final ink = context.ember;
      final body = EmberType.body.copyWith(color: ink.ink);
      return Focus(
        canRequestFocus: false,
        onKeyEvent: _key,
        child: AlertDialog(
          key: const Key('whats-new-dialog'),
          title: Text(
            version == null ? "What's New" : "What's new in $version",
          ),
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
                  _ReleaseNotesBody(notes: notes)
                else if (releases.notesLoaded)
                  Text(
                    'Release notes are not available for this build.',
                    style: body,
                  ),
              ],
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _opening ? null : _openPage,
                        child: const Text('All release notes'),
                      ),
                      if (_indexFailed)
                        Text(
                          "Couldn't open all release notes.",
                          style: body.copyWith(color: ink.errInk),
                        ),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('whats-new-close'),
                  autofocus: true,
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

final _noteHeading = RegExp(r'^(?:#{1,3} )?(Added|Changed|Fixed|Removed):?$');
final _noteInline = RegExp(
  r'\*\*([^*]+)\*\*|`([^`]+)`|\[([^\]]+)\]\([^\s)]+\)',
);

class _ReleaseNotesBody extends StatelessWidget {
  const _ReleaseNotesBody({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final ink = context.ember;
    final body = EmberType.body.copyWith(color: ink.ink);
    return Column(
      spacing: EmberSpace.sm,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final raw in notes.trim().split('\n'))
          if (raw.trim() case final line when line.isNotEmpty)
            if (_noteHeading.firstMatch(line) case final heading?)
              Semantics(
                header: true,
                child: Text(
                  heading[1]!,
                  style: EmberType.uiHeading.copyWith(color: ink.ink),
                ),
              )
            else if (line.startsWith('- '))
              Row(
                spacing: EmberSpace.sm,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      '•',
                      style: body.copyWith(color: ink.inkTertiary),
                    ),
                  ),
                  Expanded(child: _inline(line.substring(2), body)),
                ],
              )
            else
              _inline(line, body),
      ],
    );
  }

  Widget _inline(String text, TextStyle body) {
    final spans = <TextSpan>[];
    var offset = 0;
    for (final mark in _noteInline.allMatches(text)) {
      if (mark.start > offset) {
        spans.add(TextSpan(text: text.substring(offset, mark.start)));
      }
      spans.add(switch ((mark[1], mark[2], mark[3])) {
        (final bold?, _, _) => TextSpan(
          text: bold,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        (_, final code?, _) => TextSpan(
          text: code,
          style: TextStyle(
            fontFamily: EmberType.mono.fontFamily,
            fontFamilyFallback: EmberType.mono.fontFamilyFallback,
          ),
        ),
        (_, _, final label) => TextSpan(text: label),
      });
      offset = mark.end;
    }
    if (spans.isEmpty) return Text(text, style: body);
    if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
    return Text.rich(TextSpan(children: spans), style: body);
  }
}
