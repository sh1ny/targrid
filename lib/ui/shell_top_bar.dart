part of 'shell.dart';

const _barGap = 10.0;
const _searchIconSize = 30.0;
const _fullSearch = 'Search items, quests, maps and commands';
final _wordmarkStyle = EmberType.uiHeading.copyWith(
  letterSpacing: EmberType.uiHeading.fontSize! * .16,
);

// Measure the same labels, styles, icons and gaps used by the controls below.
class _BarMetrics {
  _BarMetrics(BuildContext context)
    : _direction = Directionality.of(context),
      _scaler = MediaQuery.textScalerOf(context);

  final TextDirection _direction;
  final TextScaler _scaler;

  double text(String label, TextStyle style) =>
      span(TextSpan(text: label, style: style)).ceilToDouble();

  double span(TextSpan text) {
    final p = TextPainter(
      text: text,
      textDirection: _direction,
      textScaler: _scaler,
      maxLines: 1,
    )..layout();
    final width = p.width;
    p.dispose();
    return width;
  }

  double get rowHeight =>
      EmberSize.topBar + (_scaler.scale(14) - 14).clamp(0, double.infinity);
  double get searchHeight =>
      _searchIconSize + (_scaler.scale(14) - 14).clamp(0, double.infinity);
  double get inspector => 20 + 16 + 6 + text('Inspector', EmberType.control);
  double mode(String label) => 20 + 6 + 6 + text(label, EmberType.label);
  double area(String label) => text(label, EmberType.uiHeading);
  double get wordmark => text('TARGRID', _wordmarkStyle);
  double get fullSearch =>
      16 +
      14 +
      16 +
      10 +
      text('Ctrl K', EmberType.label.copyWith(fontSize: 11)) +
      text(_fullSearch, EmberType.control);
  double get questTabs {
    var width = EmberSegments.inset * 2 - EmberSegments.gap;
    for (final view in QuestView.values) {
      width +=
          EmberSegments.optionPadding * 2 +
          EmberSegments.gap +
          12 +
          5 +
          text(view.label, EmberType.control.copyWith(letterSpacing: 0));
    }
    return width;
  }

  double questMenu(String label) =>
      16 + 16 + 4 + text(label, EmberType.control);
}

class _ShellTopBar extends StatelessWidget {
  const _ShellTopBar({
    required this.services,
    required this.area,
    required this.hasViews,
    required this.questView,
    required this.onQuestView,
    required this.searchOpener,
    required this.onSearch,
    required this.onOpenTimers,
    required this.showInspector,
    required this.inspectorFocus,
    required this.inspectorOpen,
    required this.onInspector,
  });

  final AppServices services;
  final String area;
  final bool hasViews;
  final QuestView questView;
  final ValueChanged<QuestView> onQuestView;
  final FocusNode searchOpener;
  final VoidCallback onSearch;
  final VoidCallback onOpenTimers;
  final bool showInspector;
  final FocusNode inspectorFocus;
  final bool inspectorOpen;
  final VoidCallback? onInspector;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      services.raidTimers,
      services.catalog,
      services.mapSession,
    ]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) => _layout(context, constraints.maxWidth),
    ),
  );

  Widget _layout(BuildContext context, double width) {
    final metrics = _BarMetrics(context);
    late final questTabsWidth = metrics.questTabs;
    late final questMenuWidth = metrics.questMenu(questView.label);
    final mode = services.catalog.mode;
    final modeLabelText = modeLabel(mode);
    final entries = services.raidTimers.view.entries;
    final allWidth = width - _barGap;
    var wordmark = true;
    var compactSearch = false;
    var compactQuest = false;
    var twoRows = false;
    var timerDensity = _ClockDensity.full;
    var searchWidth = 480.0;
    double fixed() =>
        _railWidth +
        (wordmark ? _barGap + metrics.wordmark : 0) +
        _barGap +
        (!hasViews
            ? metrics.area(area)
            : compactQuest
            ? questMenuWidth
            : questTabsWidth) +
        _barGap +
        (entries.isEmpty
            ? 0
            : _barGap + _ClockChip.width(metrics, entries, timerDensity)) +
        _barGap +
        metrics.mode(modeLabelText) +
        (showInspector ? _barGap + metrics.inspector : 0);

    if (fixed() + searchWidth > allWidth) {
      wordmark = false;
      searchWidth = (allWidth - fixed()).clamp(160, 480);
    }
    if (fixed() + searchWidth > allWidth) timerDensity = _ClockDensity.shortRun;
    if (fixed() + searchWidth > allWidth) {
      timerDensity = _ClockDensity.shortRaid;
    }
    if (fixed() + searchWidth > allWidth) {
      searchWidth = _searchIconSize;
      compactSearch = true;
    }
    if (fixed() + searchWidth > allWidth) compactQuest = hasViews;
    if (fixed() + searchWidth > allWidth) timerDensity = _ClockDensity.icon;
    if (fixed() + searchWidth > allWidth) twoRows = true;

    Widget cell(Widget child, {double? width}) => SizedBox(
      width: width,
      height: metrics.rowHeight,
      child: Align(alignment: Alignment.center, child: child),
    );
    final clock = entries.isEmpty
        ? null
        : cell(
            _ClockChip(
              entries: entries,
              density: timerDensity,
              onPressed: onOpenTimers,
            ),
            width: _ClockChip.width(metrics, entries, timerDensity),
          );
    final modeChip = cell(
      _GameModeChip(services: services, mode: mode),
      width: metrics.mode(modeLabelText),
    );
    final inspector = !showInspector
        ? null
        : cell(
            _InspectorButton(
              focusNode: inspectorFocus,
              open: inspectorOpen,
              onPressed: onInspector,
            ),
            width: metrics.inspector,
          );
    final left = [
      cell(const AppLogo(), width: _railWidth),
      if (wordmark)
        cell(
          _heading(context, 'TARGRID', style: _wordmarkStyle),
          width: metrics.wordmark,
        ),
      if (hasViews)
        cell(
          QuestViewTabs(
            selected: questView,
            onChanged: onQuestView,
            compact: compactQuest,
          ),
          width: compactQuest ? questMenuWidth : questTabsWidth,
        )
      else
        cell(_heading(context, area), width: metrics.area(area)),
      cell(
        Tooltip(
          message: 'Search (Ctrl K)',
          excludeFromSemantics: true,
          child: MergeSemantics(
            child: Semantics(
              label: 'Search',
              child: compactSearch
                  ? IconButton(
                      key: const Key('top-search-opener'),
                      focusNode: searchOpener,
                      onPressed: onSearch,
                      style: IconButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                      ),
                      icon: const EmberIcon(EmberGlyph.search, size: 14),
                    )
                  : SizedBox(
                      height: metrics.searchHeight,
                      width: searchWidth,
                      child: OutlinedButton(
                        key: const Key('top-search-opener'),
                        focusNode: searchOpener,
                        onPressed: onSearch,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: context.ember.raised,
                          foregroundColor: context.ember.inkSecondary,
                          side: BorderSide(color: context.ember.hairlineStrong),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(EmberRadius.m),
                          ),
                        ),
                        child: ExcludeSemantics(
                          child: Row(
                            spacing: 8,
                            children: [
                              EmberIcon(
                                EmberGlyph.search,
                                size: 14,
                                color: context.ember.inkSecondary,
                              ),
                              Expanded(
                                child: Text(
                                  searchWidth >= metrics.fullSearch
                                      ? _fullSearch
                                      : 'Search',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const KeyCap('Ctrl K'),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        width: searchWidth,
      ),
    ];
    const gap = SizedBox(width: _barGap);
    return Container(
      key: const Key('shell-top-bar'),
      width: double.infinity,
      padding: const EdgeInsets.only(right: _barGap),
      foregroundDecoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.ember.hairline)),
      ),
      color: context.ember.canvas,
      child: twoRows
          ? Column(
              key: const Key('shell-top-stacked'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(spacing: _barGap, children: [...left, ?inspector]),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (clock != null) ...[clock, gap],
                    modeChip,
                  ],
                ),
              ],
            )
          : Row(
              children: [
                for (final (i, child) in left.indexed) ...[
                  if (i > 0) gap,
                  child,
                ],
                const Spacer(),
                if (clock != null) ...[gap, clock],
                gap,
                modeChip,
                if (inspector != null) ...[gap, inspector],
              ],
            ),
    );
  }

  Widget _heading(BuildContext context, String label, {TextStyle? style}) =>
      Text(
        label,
        style: (style ?? EmberType.uiHeading).copyWith(
          inherit: false,
          color: context.ember.ink,
        ),
      );
}

class _GameModeChip extends StatelessWidget {
  const _GameModeChip({required this.services, required this.mode});
  final AppServices services;
  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: ember.hairlineStrong),
        borderRadius: BorderRadius.circular(EmberRadius.pill),
      ),
      child: PopupMenuButton<GameMode>(
        key: const Key('top-game-mode'),
        position: PopupMenuPosition.under,
        tooltip: switch ((services.mapSession.state.modeFromLog, mode)) {
          (true, _) => 'Mode from game log. Choose a different mode.',
          (false, GameMode.unknown) =>
            'No mode reported or chosen. Choose a mode.',
          (false, _) => 'Mode chosen by you. It stays until the game reports its mode again.',
        },
        onSelected: services.mapSession.chooseMode,
        itemBuilder: (context) => [
          EmberPopupMenuItem(
            value: GameMode.unknown,
            enabled: services.settings.settings.mode != GameMode.unknown,
            child: const Padding(
              padding: EdgeInsets.only(left: EmberSize.icon + EmberSpace.sm),
              child: Text('Use game log'),
            ),
          ),
          for (final choice in [GameMode.pvp, GameMode.pve, GameMode.seasonal])
            EmberPopupMenuItem(
              value: choice,
              selected: choice == mode,
              child: Row(
                children: [
                  SizedBox(
                    width: EmberSize.icon,
                    child: choice == mode
                        ? const EmberIcon(
                            EmberGlyph.check,
                            size: EmberSize.icon,
                          )
                        : null,
                  ),
                  const SizedBox(width: EmberSpace.sm),
                  Text(modeLabel(choice)),
                ],
              ),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: mode == GameMode.unknown
                      ? ember.inkTertiary
                      : ember.ink,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                modeLabel(mode),
                style: EmberType.label.copyWith(
                  inherit: false,
                  color: ember.ink,
                ),
                semanticsLabel: 'Game mode ${modeLabel(mode)}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InspectorButton extends StatelessWidget {
  const _InspectorButton({
    required this.focusNode,
    required this.open,
    required this.onPressed,
  });
  final FocusNode focusNode;
  final bool open;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: onPressed == null
        ? 'Inspector unavailable in Settings'
        : 'Inspector (I)',
    child: Semantics(
      toggled: open && onPressed != null,
      child: OutlinedButton(
        key: const Key('inspector-toggle'),
        focusNode: focusNode,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: open && onPressed != null
              ? context.ember.hover
              : null,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: const Size(0, EmberSize.control),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: EmberType.control,
          visualDensity: VisualDensity.standard,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmberIcon(
              EmberGlyph.panel,
              color: onPressed == null
                  ? context.ember.inkTertiary
                  : context.ember.ink,
            ),
            const SizedBox(width: 6),
            Text(
              'Inspector',
              style: EmberType.control.copyWith(
                inherit: false,
                color: onPressed == null
                    ? context.ember.inkTertiary
                    : context.ember.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
