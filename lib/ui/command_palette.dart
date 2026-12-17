import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../application/app_services.dart';
import '../application/command_palette_results.dart';
import '../application/command_palette_sources.dart';
import '../application/picture_cache.dart';
import '../domain/compact_item_quote.dart';
import 'ember/ember_icon.dart';
import 'ember/ember_tokens.dart';
import 'ember/key_cap.dart';
import 'ember/theme_access.dart';
import 'item_icon.dart';
import 'trader_badge.dart';
import 'verdict_plate.dart';

/// How the palette closed; a dismissed route returns null instead.
sealed class PaletteExit {
  const PaletteExit();
}

/// A confirmed, still-listed result.
final class PaletteConfirmation extends PaletteExit {
  const PaletteConfirmation(this.id);

  /// The identity for the frame to resolve at admission.
  final PaletteId id;
}

/// Replace the palette with the Shortcuts sheet.
final class PaletteOpenShortcuts extends PaletteExit {
  const PaletteOpenShortcuts();
}

/// The X22 query, bounded result viewport and two-stop keyboard loop.
class CommandPalette extends StatefulWidget {
  const CommandPalette({
    super.key,
    required this.services,
    required this.commands,
    required this.admits,
    required this.hasViewFocus,
  });

  /// Current data owners, used read-only while browsing.
  final AppServices services;

  /// Reads the enabled frame actions, in control order.
  final List<PaletteCommand> Function() commands;

  /// Confirms that the frame can run the exact row before leaving the palette.
  final bool Function(PaletteId) admits;

  /// Whether this frame currently owns window-local keys.
  final bool Function() hasViewFocus;

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final _model = PaletteResults();
  final _input = FocusNode(debugLabel: 'Command palette query');
  final _all = FocusNode(debugLabel: 'All shortcuts');
  final _text = TextEditingController();
  final _scroll = ScrollController();
  late final Listenable _publications;
  Object? _stamp;
  List<PaletteCommand>? _commands;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    final s = widget.services;
    _publications = Listenable.merge([
      s.catalog,
      s.questTree,
      s.maps,
      s.selection,
      s.settings,
    ]);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _text.dispose();
    _input.dispose();
    _all.dispose();
    super.dispose();
  }

  void _pullSources() {
    final s = widget.services;
    final stamp = (
      s.catalog.mode,
      s.catalog.snapshot,
      s.catalog.status,
      s.questTree.mode,
      s.questTree.catalogIdentity,
      s.questTree.areaState.runtimeType,
      s.maps.pack,
      s.maps.inventoryLoading,
      s.maps.packLoadFailure,
    );
    final commands = widget.commands();
    if (stamp == _stamp && listEquals(commands, _commands)) return;
    _stamp = stamp;
    _commands = commands;
    _model.refresh(paletteSources(s, commands));
    _reveal();
  }

  void _queryChanged(String query) {
    setState(() => _model.setQuery(query));
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _reveal();
  }

  void _dismiss([PaletteExit? exit]) {
    if (_closing || !widget.hasViewFocus()) return;
    _closing = true;
    Navigator.of(context).pop(exit);
  }

  void _activate(PaletteId? id) {
    if (_closing || id == null || !widget.hasViewFocus()) return;
    _pullSources();
    if (_model.lookup(id) == null) return;
    if (id.role == PaletteRowRole.showAll) {
      setState(() => _model.expand(id.group));
      _input.requestFocus();
      _reveal();
      return;
    }
    if (!widget.admits(id)) return;
    _dismiss(PaletteConfirmation(id));
  }

  void _tab({required bool backwards}) {
    final groups = [
      for (final group in PaletteGroup.values)
        if (_model[group].rows.isNotEmpty) group,
    ];
    if (_all.hasPrimaryFocus) {
      if (groups.isNotEmpty) {
        final group = backwards ? groups.last : groups.first;
        setState(() => _model.highlight(_model[group].rows.first.id));
        _reveal();
      }
      _input.requestFocus();
      return;
    }
    final current = groups.indexOf(
      _model.active?.group ?? PaletteGroup.commands,
    );
    final next = current + (backwards ? -1 : 1);
    if (next < 0 || next >= groups.length) {
      _all.requestFocus();
      return;
    }
    setState(() => _model.highlight(_model[groups[next]].rows.first.id));
    _reveal();
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || !widget.hasViewFocus()) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    switch (key) {
      case LogicalKeyboardKey.escape:
        if (event is KeyDownEvent) _dismiss();
      case LogicalKeyboardKey.tab:
        if (event is KeyDownEvent) _tab(backwards: keyboard.isShiftPressed);
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowUp
          when !keyboard.isShiftPressed:
        setState(
          () => _model.move(key == LogicalKeyboardKey.arrowDown ? 1 : -1),
        );
        _input.requestFocus();
        _reveal();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when _input.hasFocus:
        if (event is KeyDownEvent) _activate(_model.active);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  double get _rowHeight =>
      math.max(38, MediaQuery.textScalerOf(context).scale(16) + 10);
  double get _headingHeight => MediaQuery.textScalerOf(context).scale(14) + 16;

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final active = _model.active;
      if (active == null) return;
      final position = _scroll.position;
      var start = 4.0;
      for (final group in PaletteGroup.values) {
        final page = _model[group];
        if (!page.loading && page.rows.isEmpty) continue;
        start += _headingHeight;
        if (group == active.group) {
          final index = page.rows.indexWhere((row) => row.id == active);
          if (index < 0) return;
          start += index * _rowHeight;
          final end = start + _rowHeight;
          final target = start < position.pixels
              ? start
              : end > position.pixels + position.viewportDimension
              ? end - position.viewportDimension
              : position.pixels;
          if (target != position.pixels) {
            position.jumpTo(
              target.clamp(0, position.maxScrollExtent).toDouble(),
            );
          }
          return;
        }
        start +=
            _rowHeight *
            (page.rows.length + (page.loading || page.refine ? 1 : 0));
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _publications,
    builder: (context, _) {
      _pullSources();
      final ember = context.ember;
      final brightness = Theme.of(context).brightness;
      final screen = MediaQuery.sizeOf(context);
      final inputHeight = math.max(
        48.0,
        MediaQuery.textScalerOf(context).scale(26) + 12,
      );
      final top = math.min(72.0, screen.height / 5);
      final resultsHeight = (screen.height - top - inputHeight - 80).clamp(
        0.0,
        470.0,
      );
      final width = (screen.width - 32).clamp(0.0, 640.0);
      final radius = BorderRadius.circular(12);
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: top),
          child: Semantics(
            namesRoute: true,
            scopesRoute: true,
            explicitChildNodes: true,
            label: 'Command palette',
            child: Focus(
              canRequestFocus: false,
              onKeyEvent: _key,
              child: DecoratedBox(
                key: const Key('command-palette'),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: brightness == Brightness.dark
                      ? EmberShadows.floatDark
                      : EmberShadows.floatLight,
                ),
                child: Material(
                  color: ember.raised,
                  shape: RoundedRectangleBorder(
                    borderRadius: radius,
                    side: BorderSide(color: ember.hairlineStrong),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _inputRow(inputHeight),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: resultsHeight),
                          child: _results(),
                        ),
                        _footer(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _inputRow(double height) => Container(
    key: const Key('palette-input'),
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.ember.hairline)),
    ),
    child: Row(
      children: [
        EmberIcon(EmberGlyph.search, color: context.ember.inkTertiary),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            key: const Key('palette-query'),
            autofocus: true,
            focusNode: _input,
            controller: _text,
            style: EmberType.body.copyWith(color: context.ember.ink),
            cursorColor: context.ember.focus,
            cursorWidth: 1.5,
            decoration: const InputDecoration(
              hintText: 'Search items, quests, maps, commands…',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.symmetric(vertical: 6),
              isDense: true,
            ),
            onChanged: _queryChanged,
            onSubmitted: (_) => _activate(_model.active),
          ),
        ),
        const SizedBox(width: 8),
        const KeyCap('Esc'),
      ],
    ),
  );

  Widget _results() {
    final groups = [
      for (final group in PaletteGroup.values)
        if (_model[group].loading || _model[group].rows.isNotEmpty) group,
    ];
    final notes = EmberType.label.copyWith(color: context.ember.inkTertiary);
    Widget note(String text) => SizedBox(
      height: _rowHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: notes,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
    return CustomScrollView(
      key: const Key('palette-scroll'),
      controller: _scroll,
      shrinkWrap: true,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
          sliver: SliverMainAxisGroup(
            slivers: [
              if (groups.isEmpty && _model.needle.isNotEmpty)
                SliverToBoxAdapter(
                  child: note('Nothing matches “${_model.query.trim()}”'),
                ),
              for (final group in groups) ...[
                SliverToBoxAdapter(
                  child: SizedBox(
                    key: ValueKey('palette-group-${group.name}'),
                    height: _headingHeight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                      child: Text(group.label, style: notes),
                    ),
                  ),
                ),
                if (_model[group].loading)
                  SliverToBoxAdapter(child: note('${group.label} are loading'))
                else
                  SliverFixedExtentList.builder(
                    itemExtent: _rowHeight,
                    itemCount: _model[group].rows.length,
                    itemBuilder: (_, i) => _row(_model[group].rows[i]),
                  ),
                if (_model[group].refine)
                  SliverToBoxAdapter(
                    child: note('Refine the search to see more'),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(PaletteRow row) {
    final ember = context.ember;
    final active = row.id == _model.active;
    final match = row.id.role == PaletteRowRole.match;
    final services = widget.services;
    final group = row.id.group;
    final item = match && group == PaletteGroup.items
        ? services.catalog.snapshot?.items[row.id.value]
        : null;
    final decision = item == null
        ? null
        : services.selection.previewManual(item.id);
    final price = decision == null
        ? null
        : CompactItemQuote.fromDecision(decision);
    final kind = EmberType.label.copyWith(color: ember.inkTertiary);
    final secondary = match && group == PaletteGroup.quests
        ? row.secondary ?? 'Other'
        : row.secondary;
    return Semantics(
      key: ValueKey(
        'palette-row-${group.name}-${match ? row.id.value : row.id.role.name}',
      ),
      button: true,
      selected: active,
      child: Material(
        color: active ? ember.hover : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          canRequestFocus: false,
          onTap: () => _activate(row.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              spacing: 10,
              children: [
                if (match || row.id.role == PaletteRowRole.recover)
                  _badge(
                    row,
                    item == null
                        ? null
                        : services.pictures.peek(item.id, item.iconLink),
                  ),
                Expanded(
                  child: secondary != null
                      ? LayoutBuilder(
                          builder: (context, constraints) {
                            const gap = 8.0;
                            final labelWidth = math.min(
                              112.0,
                              math.max(0.0, constraints.maxWidth - gap) / 2,
                            );
                            return Row(
                              spacing: gap,
                              children: [
                                Flexible(child: _label(row)),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: labelWidth,
                                  ),
                                  child: Text(
                                    secondary,
                                    style: kind,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            );
                          },
                        )
                      : _label(row),
                ),
                if (row.detail case final detail?)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 112),
                    child: Text(
                      detail,
                      style: kind,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                if (row.keycap case final binding?) KeyCap(binding),
                if (price != null)
                  Text(
                    price.label,
                    style: EmberType.control.copyWith(
                      color: price.amount == null
                          ? ember.inkTertiary
                          : ember.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                if (decision != null)
                  VerdictPlate(decision: decision, compact: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(PaletteRow row) {
    final ember = context.ember;
    final text = row.label;
    final start = row.matchStart;
    final end = start + _model.needle.length;
    final style = EmberType.control.copyWith(color: ember.inkSecondary);
    if (start < 0 || end > text.length) {
      return Text(
        text,
        style: style,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, start)),
          TextSpan(
            text: text.substring(start, end),
            style: TextStyle(color: ember.ink, fontWeight: FontWeight.w600),
          ),
          TextSpan(text: text.substring(end)),
        ],
      ),
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _badge(PaletteRow row, PictureView? view) {
    final ember = context.ember;
    if (row.id.group == PaletteGroup.items &&
        row.id.role == PaletteRowRole.match) {
      Widget generic() => Center(
        child: EmberIcon(
          EmberGlyph.box,
          key: genericItemIconKey,
          size: 18,
          color: ember.inkTertiary,
        ),
      );
      return Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          border: Border.all(color: ember.hairline),
          borderRadius: BorderRadius.circular(6),
        ),
        child: switch (view) {
          ReadyPicture(:final file) => Image.file(
            file,
            fit: BoxFit.contain,
            cacheWidth: (30 * MediaQuery.devicePixelRatioOf(context)).round(),
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => generic(),
            frameBuilder: (_, child, frame, _) => frame == null
                ? generic()
                : KeyedSubtree(key: readyItemIconKey, child: child),
          ),
          _ => generic(),
        },
      );
    }
    if (row.id.group == PaletteGroup.quests &&
        row.id.role == PaletteRowRole.match) {
      final trader = row.secondary;
      return trader == null
          ? const SizedBox.square(dimension: 28)
          : TraderBadge(name: trader);
    }
    final glyph = row.id.role == PaletteRowRole.recover
        ? EmberGlyph.error
        : switch (row.id.group) {
            PaletteGroup.maps => EmberGlyph.map,
            _ => EmberGlyph.right,
          };
    return EmberIcon(glyph, size: 14, color: ember.inkTertiary);
  }

  Widget _footer() {
    final ember = context.ember;
    final hintStyle = EmberType.label.copyWith(color: ember.inkTertiary);
    return Container(
      key: const Key('palette-footer'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ember.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                for (final (key, hint) in [
                  ('↑ ↓', 'move'),
                  ('Enter', 'open'),
                  ('Tab', 'next group'),
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      KeyCap(key),
                      Flexible(child: Text(hint, style: hintStyle)),
                    ],
                  ),
              ],
            ),
          ),
          TextButton(
            key: const Key('palette-all-shortcuts'),
            focusNode: _all,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => _dismiss(const PaletteOpenShortcuts()),
            child: const Text('All shortcuts'),
          ),
        ],
      ),
    );
  }
}
