part of 'shell.dart';

enum _ClockDensity { full, shortRun, shortRaid, icon }

class _ClockChip extends StatelessWidget {
  const _ClockChip({
    required this.entries,
    required this.density,
    required this.onPressed,
  });
  final List<RaidTimerEntry> entries;
  final _ClockDensity density;
  final VoidCallback onPressed;

  static EdgeInsets _padding(_ClockDensity density) =>
      density == _ClockDensity.icon
      ? const EdgeInsets.all(4)
      : const EdgeInsets.symmetric(horizontal: 10, vertical: 4);
  static const _gap = 10.0;
  static const _icon = 14.0;
  static const _labelStyle = EmberType.label;
  static final _valueStyle = EmberType.body.copyWith(
    fontWeight: FontWeight.w600,
    inherit: false,
  );

  static String _label(RaidTimerEntry entry, _ClockDensity density) {
    if (density == _ClockDensity.full) return entry.label;
    if (entry.kind == RaidTimerKind.runThrough) return 'Run';
    if (density == _ClockDensity.shortRaid &&
        entry.kind == RaidTimerKind.inRaid) {
      return entry.label == 'Last raid' ? 'Last' : 'Raid';
    }
    return entry.label;
  }

  static double width(
    _BarMetrics metrics,
    List<RaidTimerEntry> entries,
    _ClockDensity density,
  ) {
    final base = _padding(density).horizontal + _icon;
    if (density == _ClockDensity.icon) return base;
    var result = base;
    for (final entry in entries) {
      result +=
          _gap +
          metrics.span(
            TextSpan(style: _valueStyle, children: _entrySpans(entry, density)),
          );
    }
    return result;
  }

  static List<TextSpan> _entrySpans(
    RaidTimerEntry entry,
    _ClockDensity density, {
    Color? labelColor,
    Color? valueColor,
  }) => [
    TextSpan(
      text: '${_label(entry, density)} ',
      style: _labelStyle.copyWith(color: labelColor),
    ),
    TextSpan(
      text: entry.value,
      style: TextStyle(color: valueColor),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final accessible = entries
        .map((entry) => [entry.text, ?entry.tooltip].join(' · '))
        .join('\n');
    final round = BorderRadius.circular(EmberRadius.pill);
    return Tooltip(
      message: accessible,
      excludeFromSemantics: true,
      child: Semantics(
        label: accessible,
        child: OutlinedButton(
          key: const Key('raid-timer-strip'),
          style: OutlinedButton.styleFrom(
            padding: _padding(density),
            minimumSize: const Size(0, 30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            backgroundColor: ember.panel,
            side: BorderSide(color: ember.hairlineStrong),
            shape: RoundedRectangleBorder(borderRadius: round),
          ),
          onPressed: onPressed,
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                EmberIcon(EmberGlyph.clock, size: _icon, color: ember.ink),
                if (density != _ClockDensity.icon)
                  for (final entry in entries) ...[
                    const SizedBox(width: _gap),
                    Text.rich(
                      TextSpan(
                        children: _entrySpans(
                          entry,
                          density,
                          labelColor: ember.inkTertiary,
                          valueColor:
                              entry.kind == RaidTimerKind.runThrough &&
                                  entry.value.contains(':')
                              ? ember.warnInk
                              : ember.ink,
                        ),
                      ),
                      style: _valueStyle,
                      maxLines: 1,
                    ),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
