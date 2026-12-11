part of 'shell.dart';

const _railWidth = 64.0;

enum _RailItem {
  map('Map', Icons.map_outlined, 'Map (1)'),
  scanner('Scanner', Icons.center_focus_weak, 'Scanner (2)'),
  market('Market', Icons.storefront_outlined, 'Market, coming later'),
  quests('Quests', Icons.account_tree_outlined, 'Quests (4)'),
  hideout('Hideout', Icons.house_outlined, 'Hideout, coming later'),
  loadout('Loadout', Icons.backpack_outlined, 'Loadout, coming later'),
  stats('Stats', Icons.bar_chart, 'Stats'),
  import('Import', Icons.file_open_outlined, 'Import'),
  whatsNew('New', Icons.new_releases_outlined, "What's new"),
  settings('Settings', Icons.settings_outlined, 'Settings (,)');

  const _RailItem(this.label, this.icon, this.tooltip);
  final String label;
  final IconData icon;
  final String tooltip;

  bool get comingLater => switch (this) {
    market || hideout || loadout => true,
    _ => false,
  };
}

class _ShellRail extends StatefulWidget {
  const _ShellRail({
    required this.current,
    required this.activate,
    required this.unreadNews,
  });

  final _RailItem current;
  final void Function(_RailItem, FocusNode) activate;
  final bool unreadNews;

  @override
  State<_ShellRail> createState() => _ShellRailState();
}

class _ShellRailState extends State<_ShellRail> {
  final _nodes = [
    for (final item in _RailItem.values)
      FocusNode(debugLabel: item.label, skipTraversal: item != _RailItem.map),
  ];
  var _active = _RailItem.map.index;

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _focus(int index) {
    if (index != _active) {
      _nodes[_active].skipTraversal = true;
      _active = index;
      _nodes[_active].skipTraversal = false;
    }
    final node = _nodes[index];
    node.requestFocus();
    if (node.context case final context?) {
      unawaited(Scrollable.ensureVisible(context));
    }
  }

  void _activate(_RailItem item) {
    if (item == _RailItem.settings && widget.current == item) return;
    _focus(item.index);
    if (!item.comingLater) widget.activate(item, _nodes[item.index]);
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final next = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => (_active + 1).clamp(0, _nodes.length - 1),
      LogicalKeyboardKey.arrowUp => (_active - 1).clamp(0, _nodes.length - 1),
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => _nodes.length - 1,
      _ => null,
    };
    if (next != null) {
      _focus(next);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) _activate(_RailItem.values[_active]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('shell-rail'),
    width: _railWidth,
    padding: const EdgeInsets.symmetric(vertical: 8),
    foregroundDecoration: BoxDecoration(
      border: Border(right: BorderSide(color: context.ember.hairline)),
    ),
    decoration: BoxDecoration(color: context.ember.canvas),
    child: Focus(
      canRequestFocus: false,
      onKeyEvent: _key,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final item in _RailItem.values.take(
                    _RailItem.stats.index,
                  ))
                    _button(item),
                  Container(
                    width: 28,
                    height: 1,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    color: context.ember.hairline,
                  ),
                  _button(_RailItem.stats),
                  _button(_RailItem.import),
                ],
              ),
            ),
          ),
          _button(_RailItem.whatsNew),
          _button(_RailItem.settings),
        ],
      ),
    ),
  );

  Widget _button(_RailItem item) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: _RailButton(
      item: item,
      selected: item == widget.current,
      node: _nodes[item.index],
      unread: item == _RailItem.whatsNew && widget.unreadNews,
      onTap: () => _activate(item),
    ),
  );
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.item,
    required this.selected,
    required this.node,
    required this.unread,
    required this.onTap,
  });

  final _RailItem item;
  final bool selected;
  final FocusNode node;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    const shape = BorderRadius.all(Radius.circular(EmberRadius.m));
    final label = Padding(
      padding: const EdgeInsets.only(top: 7, bottom: 5),
      child: Column(
        children: [
          Icon(
            item.icon,
            size: 18,
            color: selected ? ember.accentText : ember.inkSecondary,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              item.label,
              maxLines: 1,
              style: EmberType.label.copyWith(
                color: selected ? ember.accentText : ember.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
    return Tooltip(
      message: item.tooltip,
      excludeFromSemantics: true,
      child: Focus(
        focusNode: node,
        includeSemantics: false,
        child: ListenableBuilder(
          listenable: node,
          builder: (context, child) => Semantics(
            key: Key('nav-${item.name}'),
            container: true,
            button: true,
            selected: selected,
            enabled: !item.comingLater,
            focusable: true,
            focused: node.hasFocus,
            onTap: item.comingLater ? null : onTap,
            label: item.tooltip,
            value: unread ? 'Unread release notes' : null,
            excludeSemantics: true,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: shape,
                border: node.hasFocus
                    ? Border.all(color: ember.focus, width: 2)
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Opacity(
                  opacity: item.comingLater ? .45 : 1,
                  child: Material(
                    color: selected ? ember.accentSoft : ember.canvas,
                    borderRadius: shape,
                    child: InkWell(
                      onTap: onTap,
                      canRequestFocus: false,
                      borderRadius: shape,
                      hoverColor: ember.hover,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
          child: SizedBox(
            width: 56,
            child: unread
                ? Stack(
                    fit: StackFit.passthrough,
                    children: [
                      label,
                      Positioned(
                        top: 3,
                        right: 4,
                        child: SizedBox.square(
                          dimension: 6,
                          child: DecoratedBox(
                            key: const Key('whats-new-unread'),
                            decoration: BoxDecoration(
                              color: ember.ink,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : label,
          ),
        ),
      ),
    );
  }
}
