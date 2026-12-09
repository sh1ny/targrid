part of 'shell.dart';

enum _StatusDot { ink, quiet, warning, error }

typedef _StatusCopy = ({String words, _StatusDot dot, String? hint});

_StatusCopy _screenshotCopy(ScreenshotInputReport input, DateTime now) {
  final (words, dot, hint) = switch (input.status) {
    MapInputStatus.disabled => (
      'Not watching screenshots',
      _StatusDot.quiet,
      'Choose a screenshot folder in Game files.',
    ),
    MapInputStatus.missing => (
      'Screenshot folder not found',
      _StatusDot.warning,
      'Check the screenshot folder in Game files.',
    ),
    MapInputStatus.empty => (
      'Watching screenshots · none yet',
      _StatusDot.ink,
      'Save a screenshot to the watched folder.',
    ),
    MapInputStatus.watching => (
      switch (input.lastReadAt) {
        null => 'Watching screenshots',
        final at => _lastScreenshot(at, now),
      },
      _StatusDot.ink,
      'Open Game files in Settings.',
    ),
    MapInputStatus.reading => (
      'Reading screenshot',
      _StatusDot.ink,
      'Wait for the read to finish.',
    ),
    MapInputStatus.unavailable => (
      'Latest screenshot not ready',
      _StatusDot.quiet,
      'Wait for the file to finish saving, then try again.',
    ),
    MapInputStatus.error => switch (input.failure) {
      ScreenshotInputFailure.folder || null => (
        "Can't open the screenshot folder",
        _StatusDot.error,
        'Check access to the folder in Game files.',
      ),
      ScreenshotInputFailure.read => (
        "Last screenshot couldn't be read",
        _StatusDot.warning,
        'Save a new screenshot or try reading the latest one again.',
      ),
      ScreenshotInputFailure.tooLarge => (
        'Last screenshot too large to read',
        _StatusDot.warning,
        'Save a smaller screenshot.',
      ),
      ScreenshotInputFailure.check => (
        "Couldn't check the screenshot folder",
        _StatusDot.warning,
        'Check access and see Diagnostics for details.',
      ),
    },
  };
  if (!input.polling) return (words: words, dot: dot, hint: hint);
  final showPolling =
      input.status != MapInputStatus.missing &&
      input.status != MapInputStatus.error;
  return (
    words: showPolling ? '$words · polling' : words,
    dot: showPolling ? _StatusDot.warning : dot,
    hint: '$hint Targrid checks the folder periodically.',
  );
}

String _lastScreenshot(DateTime at, DateTime now) {
  final age = relativeAgeLabel(at, now);
  return age == 'just now'
      ? 'Screenshots · last read just now'
      : 'Screenshots · last $age ago';
}

typedef _LiveScanCopy = ({
  String base,
  String? reason,
  bool parenthetical,
  _StatusDot dot,
});

_LiveScanCopy _liveScanCopy(ScanCoordinator scanner) =>
    switch (scanner.status.state) {
      LiveScanState.off => (
        base: 'Live scan off · no capture',
        reason: null,
        parenthetical: false,
        dot: _StatusDot.quiet,
      ),
      LiveScanState.starting => (
        base: 'Live scan starting',
        reason: null,
        parenthetical: false,
        dot: _StatusDot.quiet,
      ),
      LiveScanState.ready => switch (scanner.hotkeyState) {
        ScanHotkeyRegistered(:final key) => (
          base: 'Live scan on · ${key.label} or click',
          reason: null,
          parenthetical: false,
          dot: _StatusDot.ink,
        ),
        ScanHotkeyUnavailable(:final reason) => (
          base: 'Live scan on · click',
          reason: reason,
          parenthetical: true,
          dot: _StatusDot.warning,
        ),
        _ => (
          base: 'Live scan on · click',
          reason: null,
          parenthetical: false,
          dot: _StatusDot.ink,
        ),
      },
      LiveScanState.stopping => (
        base: 'Live scan stopping',
        reason: null,
        parenthetical: false,
        dot: _StatusDot.quiet,
      ),
      LiveScanState.unavailable => (
        base: 'Live scan unavailable · ',
        reason: scanner.status.reason ?? 'reason unknown',
        parenthetical: false,
        dot: _StatusDot.error,
      ),
    };

String _liveWords(_LiveScanCopy copy, {bool compact = false}) {
  final reason = copy.reason;
  if (reason == null) return copy.base;
  final shortened = compact && reason.length > 24
      ? '${reason.substring(0, 23)}…'
      : reason;
  return copy.parenthetical
      ? '${copy.base} ($shortened)'
      : '${copy.base}$shortened';
}

class _ShellStatusBar extends StatefulWidget {
  const _ShellStatusBar({required this.services, required this.openSettings});
  final AppServices services;
  final ValueChanged<SettingsSection> openSettings;

  @override
  State<_ShellStatusBar> createState() => _ShellStatusBarState();
}

class _ShellStatusBarState extends State<_ShellStatusBar> {
  AppServices get services => widget.services;
  Timer? _ageRefresh;

  @override
  void dispose() {
    _ageRefresh?.cancel();
    super.dispose();
  }

  void _scheduleAgeRefresh(
    DateTime now,
    DateTime? screenshotAt,
    DateTime? catalogAt,
  ) {
    _ageRefresh?.cancel();
    final screenshot = screenshotAt == null
        ? null
        : relativeAgeRefreshDelay(screenshotAt, now);
    final catalog = catalogAt == null
        ? null
        : relativeAgeRefreshDelay(catalogAt, now);
    final delay = screenshot == null
        ? catalog
        : catalog == null || screenshot < catalog
        ? screenshot
        : catalog;
    if (delay == null) return;
    // Timer can round to milliseconds; don't schedule before the words change.
    final ms = Duration.microsecondsPerMillisecond;
    _ageRefresh = Timer(
      Duration(milliseconds: (delay.inMicroseconds + ms - 1) ~/ ms),
      () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      services.mapSession,
      services.catalog,
      services.mapData,
      services.progress,
      services.scanner,
    ]),
    builder: (context, _) => _buildAt(context, services.clock()),
  );

  Widget _buildAt(BuildContext context, DateTime now) {
    final session = services.mapSession.state;
    final screenshot = _screenshotCopy(session.screenshot, now);
    final scan = _liveScanCopy(services.scanner);
    final modeData = services.mapData.state;
    final catalog = services.catalog;
    final dataAge = catalog.snapshot?.observedAt;
    final currentDataAt = catalog.status == CatalogStatus.current
        ? dataAge
        : null;
    _scheduleAgeRefresh(
      now,
      session.screenshot.status == MapInputStatus.watching
          ? session.screenshot.lastReadAt
          : null,
      currentDataAt,
    );
    final dataWords = currentDataAt != null
        ? switch (relativeAgeLabel(currentDataAt, now)) {
            'just now' => 'Item data just updated',
            final age => 'Item data $age old',
          }
        : 'Item data ${catalogStatusLabel(catalog.status, downloadFailed: catalog.failure != null)}';
    final progress = services.progress.status;
    final items = [
      _StatusItem(
        'screenshots',
        screenshot.words,
        () => widget.openSettings(SettingsSection.gameFiles),
        dot: screenshot.dot,
        hint: screenshot.hint,
      ),
      _StatusItem(
        'logs',
        'Logs ${mapInputStatusLabel(session.logStatus)}',
        () => widget.openSettings(SettingsSection.gameFiles),
        dot: switch (session.logStatus) {
          MapInputStatus.watching || MapInputStatus.reading => _StatusDot.ink,
          MapInputStatus.missing ||
          MapInputStatus.unavailable => _StatusDot.warning,
          MapInputStatus.error => _StatusDot.error,
          _ => _StatusDot.quiet,
        },
      ),
      _StatusItem('live-scan', _liveWords(scan), () {
        final scanner = services.scanner;
        unawaited(scanner.setLiveScan(!scanner.switchOn));
      }, dot: scan.dot),
      _StatusItem(
        'item-data',
        dataWords,
        () => widget.openSettings(SettingsSection.itemData),
      ),
      _StatusItem(
        'map-data',
        modeData.refreshing
            ? 'Map data refreshing'
            : 'Map data ${liveMapDataSourceLabel(modeData.source)}',
        () => widget.openSettings(SettingsSection.itemData),
        dot: switch (modeData.source) {
          LiveMapDataSource.unavailable => _StatusDot.warning,
          _ => _StatusDot.ink,
        },
      ),
      _StatusItem(
        'progress',
        'Progress ${progressStatusLabel(progress)}',
        () => widget.openSettings(SettingsSection.localProgress),
        dot: switch (progress) {
          ProgressAuthorityStatus.local => _StatusDot.ink,
          ProgressAuthorityStatus.loading => _StatusDot.quiet,
          ProgressAuthorityStatus.unavailable => _StatusDot.warning,
        },
      ),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Container(
      key: const Key('shell-status-bar'),
      height: EmberSize.statusBar + (scale - 1).clamp(0, double.infinity) * 14,
      foregroundDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.ember.hairline)),
      ),
      child: Material(
        color: context.ember.canvas,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _fit(context, constraints.maxWidth, items, scan),
          ),
        ),
      ),
    );
  }

  Widget _fit(
    BuildContext context,
    double width,
    List<_StatusItem> items,
    _LiveScanCopy scan,
  ) {
    const pad = 12.0;
    const dotWidth = 6.0;
    const gap = 6.0;
    final metrics = _BarMetrics(context);
    double fullWidth(_StatusItem item, String words) =>
        pad +
        (item.dot == null ? 0 : dotWidth + (words.isEmpty ? 0 : gap)) +
        (words.isEmpty ? 0 : metrics.text(words, EmberType.label));
    final words = items.map((item) => item.words).toList();
    final widths = [
      for (final (i, item) in items.indexed) fullWidth(item, words[i]),
    ];
    var excess = widths.fold<double>(
      gap * (items.length - 1) - width,
      (sum, value) => sum + value,
    );
    for (final i in [1, 4, 5]) {
      if (excess <= 0) break;
      final reduction = excess.clamp(0, widths[i] - fullWidth(items[i], '…'));
      widths[i] -= reduction;
      excess -= reduction;
    }
    if (excess > 0) {
      words[2] = _liveWords(scan, compact: true);
      final shortened = fullWidth(items[2], words[2]);
      excess -= widths[2] - shortened;
      widths[2] = shortened;
    }
    for (final i in [0, 2]) {
      if (excess <= 0) break;
      words[i] = '';
      final dotOnly = fullWidth(items[i], '');
      excess -= widths[i] - dotOnly;
      widths[i] = dotOnly;
    }
    final scroll = excess > 0;
    final row = Row(
      mainAxisSize: scroll ? MainAxisSize.min : MainAxisSize.max,
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i != 0) const SizedBox(width: gap),
          if (i == 3 && !scroll) const Spacer(),
          SizedBox(
            width: widths[i],
            child: _StatusAction(item: item, visibleWords: words[i]),
          ),
        ],
      ],
    );
    return scroll
        ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: row)
        : row;
  }
}

class _StatusItem {
  const _StatusItem(this.id, this.words, this.activate, {this.dot, this.hint});
  final String id;
  final String words;
  final VoidCallback activate;
  final _StatusDot? dot;
  final String? hint;
}

class _StatusAction extends StatelessWidget {
  const _StatusAction({required this.item, required this.visibleWords});
  final _StatusItem item;
  final String visibleWords;

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    final color = switch (item.dot) {
      _StatusDot.ink => ember.ink,
      _StatusDot.quiet => ember.inkTertiary,
      _StatusDot.warning => ember.warnInk,
      _StatusDot.error => ember.errInk,
      null => null,
    };
    const radius = BorderRadius.all(Radius.circular(EmberRadius.s));
    return Tooltip(
      message: [item.words, ?item.hint].join('\n'),
      excludeFromSemantics: true,
      child: Semantics(
        label: item.words,
        hint: item.hint,
        button: true,
        child: InkWell(
          key: Key('status-${item.id}'),
          onTap: item.activate,
          borderRadius: radius,
          hoverColor: ember.hover,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: visibleWords.isEmpty
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  if (color != null) ...[
                    Container(
                      key: item.id == 'live-scan'
                          ? const Key('live-scan-state-dot')
                          : null,
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (visibleWords.isNotEmpty) const SizedBox(width: 6),
                  ],
                  if (visibleWords.isNotEmpty)
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          visibleWords,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EmberType.label.copyWith(
                            inherit: false,
                            color: item.dot == _StatusDot.error
                                ? ember.errInk
                                : ember.inkTertiary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
