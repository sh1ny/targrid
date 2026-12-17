import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import '../../application/app_services.dart';
import '../../application/alerts_controller.dart';
import '../../application/app_version.dart' as app_version;
import '../../application/screenshot_cleanup_controller.dart';
import 'game_folder_checks.dart';
import '../ember/ember_icon.dart';
import '../ember/ember_tokens.dart';
import '../ember/theme_access.dart';
import '../evidence_panels.dart';
import '../map_diagnostics.dart';
import '../panels.dart';
import '../scan_evidence_panel.dart';
import 'alerts_settings.dart';
import 'commit_field.dart';
import 'game_files_settings.dart';
import 'general_settings.dart';
import 'item_map_data_settings.dart';
import 'live_scan_settings.dart';
import 'local_progress_settings.dart';
import 'maps_settings.dart';
import 'raid_timers_settings.dart';
import 'settings_diagnostics_body.dart';
import 'settings_section.dart';
import 'shortcuts_settings.dart';

/// The Settings page: a sidebar of sections beside one scrolling column of
/// rows.
///
/// Every setting saves as it is changed, with no Save button. Text fields save
/// on Enter, and when they lose focus. A section that a link names is scrolled into view and its title takes
/// keyboard focus. The page keeps only view state: which sections are expanded
/// and what the player has typed. Saved settings belong to
/// [AppServices.settings].
class SettingsPage extends StatefulWidget {
  /// Creates the page over [services].
  ///
  /// [backLabel] names the area Back returns to, and [onBack] closes the page.
  /// While [section] is not `null`, the page scrolls to that section and
  /// focuses its title on mount and whenever [request] or [section] changes, so
  /// asking again for the same section with a higher [request] scrolls again.
  /// Without a section, the page title takes focus on mount. [flush] commits
  /// pending text edits for a caller that is about to unmount the page.
  const SettingsPage({
    super.key,
    required this.services,
    required this.backLabel,
    required this.onBack,
    required this.flush,
    this.section,
    this.request = 0,
    this.version = app_version.appVersion,
    this.alerts,
    this.screenshotCleanup,
  });

  /// The services the sections read and change.
  final AppServices services;

  /// The label of the Back button, such as "Back to Map".
  final String backLabel;

  /// Called when the Back button is pressed.
  final VoidCallback onBack;

  /// The controller that commits every pending text edit on the page.
  final SettingsFlushController flush;

  /// The section to scroll into view and focus, or `null` for none.
  final SettingsSection? section;

  /// The number of the latest request for [section].
  final int request;

  /// The app version shown in General.
  final String version;

  /// The controller behind the Alerts section's test, preview, voice and file
  /// buttons, or `null` while none is wired.
  ///
  /// Without it the section still shows and saves the switches, voice, speed
  /// and volume, but its test, preview, "Get more voices" and file buttons are
  /// disabled.
  final AlertsController? alerts;

  /// The app-scoped screenshot cleanup result shown in Game files.
  final ScreenshotCleanupController? screenshotCleanup;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _titleKeys = {
    for (final section in SettingsSection.values) section: GlobalKey(),
  };
  final _titleFocus = {
    for (final section in SettingsSection.values) section: FocusNode(),
  };
  final _pageTitleFocus = FocusNode();
  final _scroll = ScrollController();
  SettingsSection _currentSection = SettingsSection.general;
  int _revealRequest = 0;
  bool _revealing = false;

  /// Whether Diagnostics is expanded. It is page state, so each mount starts
  /// collapsed.
  bool _diagnosticsExpanded = false;

  AppServices get _services => widget.services;

  late GameFolderChecks _folderChecks;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_trackSection);
    _folderChecks = GameFolderChecks(_services.mapSession);
    _target();
  }

  @override
  void didUpdateWidget(SettingsPage old) {
    super.didUpdateWidget(old);
    if (old.services.mapSession != _services.mapSession) {
      _folderChecks.dispose();
      _folderChecks = GameFolderChecks(_services.mapSession);
    }
    if (old.request != widget.request || old.section != widget.section) {
      _target();
    }
  }

  @override
  void dispose() {
    for (final focus in _titleFocus.values) {
      focus.dispose();
    }
    _pageTitleFocus.dispose();
    _scroll.dispose();
    _folderChecks.dispose();
    super.dispose();
  }

  /// Brings the requested section into view, or focuses the page title when
  /// there is none.
  void _target() {
    final section = widget.section;
    if (section == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pageTitleFocus.requestFocus();
      });
      return;
    }
    _reveal(section);
  }

  /// Scrolls [section] into view and moves focus to its title after the next
  /// frame. Diagnostics is expanded first. A section whose title is not built
  /// leaves the page where it is.
  ///
  /// It changes view state without rebuilding, so call it from a lifecycle
  /// method or inside [setState].
  void _reveal(SettingsSection section) {
    _currentSection = section;
    if (section == SettingsSection.diagnostics) _diagnosticsExpanded = true;
    final request = ++_revealRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || request != _revealRequest) return;
      final target = _titleKeys[section]!.currentContext;
      if (target == null) return;
      _revealing = true;
      Scrollable.ensureVisible(target);
      _titleFocus[section]!.requestFocus();
      _revealing = false;
    });
  }

  void _trackSection() {
    if (_revealing) return;
    final position = _scroll.position;
    if (!position.hasContentDimensions) return;
    var current = SettingsSection.general;
    if (position.pixels > position.minScrollExtent &&
        position.pixels >= position.maxScrollExtent) {
      current = SettingsSection.values.last;
    } else {
      for (final section in SettingsSection.values) {
        final title = _titleKeys[section]!.currentContext?.findRenderObject();
        if (title == null || !title.attached) continue;
        final viewport = RenderAbstractViewport.maybeOf(title);
        if (viewport != null &&
            viewport.getOffsetToReveal(title, 0).offset <= position.pixels) {
          current = section;
        }
      }
    }
    if (current != _currentSection) setState(() => _currentSection = current);
  }

  @override
  Widget build(BuildContext context) {
    final ember = context.ember;
    return SettingsFlushScope(
      controller: widget.flush,
      child: Material(
        color: ember.canvas,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final body = _settingsBody(context);
            if (constraints.maxWidth < 640) {
              return Column(
                children: [
                  SizedBox(
                    height: 104,
                    width: double.infinity,
                    child: _sidebar(context, width: double.infinity),
                  ),
                  Expanded(child: body),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sidebar(context),
                Expanded(child: body),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _settingsBody(BuildContext context) => SingleChildScrollView(
    key: const Key('settings-content-scroll'),
    controller: _scroll,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        key: const Key('settings-column'),
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: EmberSpace.xl,
            vertical: EmberSpace.xxl,
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge([
              _services.settings,
              _services.catalog,
              _services.mapSession,
            ]),
            builder: (context, _) => _column(context),
          ),
        ),
      ),
    ),
  );

  Widget _sidebar(BuildContext context, {double width = 220}) {
    final ember = context.ember;
    return Container(
      key: const Key('settings-sidebar'),
      width: width,
      padding: const EdgeInsets.all(EmberSpace.md),
      decoration: BoxDecoration(
        color: ember.panel,
        border: Border(right: BorderSide(color: ember.hairline)),
      ),
      child: ListView(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onBack,
              icon: const EmberIcon(EmberGlyph.left),
              label: Text(widget.backLabel),
            ),
          ),
          const SizedBox(height: EmberSpace.sm),
          for (final section in SettingsSection.values)
            Semantics(
              key: Key('settings-nav-${section.name}'),
              selected: section == _currentSection,
              child: Material(
                type: section == _currentSection
                    ? MaterialType.canvas
                    : MaterialType.transparency,
                color: section == _currentSection ? ember.segmentOn : null,
                borderRadius: BorderRadius.circular(EmberRadius.m),
                child: InkWell(
                  borderRadius: BorderRadius.circular(EmberRadius.m),
                  onTap: () => setState(() => _reveal(section)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 32),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      child: Row(
                        spacing: 10,
                        children: [
                          EmberIcon(
                            _sectionGlyph(section),
                            size: 14,
                            color: ember.inkSecondary,
                          ),
                          Expanded(
                            child: Text(
                              section.title,
                              style: EmberType.control.copyWith(
                                color: section == _currentSection
                                    ? ember.ink
                                    : ember.inkSecondary,
                              ),
                            ),
                          ),
                          if (section == SettingsSection.gameFiles ||
                              section == SettingsSection.itemData)
                            ListenableBuilder(
                              listenable: section == SettingsSection.gameFiles
                                  ? _folderChecks
                                  : Listenable.merge([
                                      _services.catalog,
                                      _services.mapData,
                                    ]),
                              builder: (context, _) {
                                final attention =
                                    section == SettingsSection.gameFiles
                                    ? _folderChecks.needsAttention
                                    : itemMapDataNeedsAttention(
                                        _services.catalog,
                                        _services.mapData.state,
                                      );
                                return attention
                                    ? Semantics(
                                        label: 'Needs attention',
                                        child: DecoratedBox(
                                          key: Key(
                                            'settings-attention-${section.name}',
                                          ),
                                          decoration: BoxDecoration(
                                            color: ember.warnInk,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const SizedBox.square(
                                            dimension: 6,
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _column(BuildContext context) {
    final ember = context.ember;
    final settings = _services.settings;
    final problem = TextStyle(
      fontFamily: EmberType.body.fontFamily,
      fontSize: EmberType.body.fontSize,
      color: ember.errInk,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          focusNode: _pageTitleFocus,
          child: Semantics(
            header: true,
            child: Text(
              'Settings',
              key: const Key('settings-page-title'),
              style: EmberType.display.copyWith(color: ember.ink),
            ),
          ),
        ),
        if (settings.loadNotice case final notice?)
          Padding(
            key: const ValueKey('settings-load-notice-row'),
            padding: const EdgeInsets.only(top: EmberSpace.md),
            child: Text(
              notice,
              key: const Key('settings-load-notice'),
              style: problem,
            ),
          ),
        if (settings.error case final error?)
          Padding(
            key: const ValueKey('settings-error-row'),
            padding: const EdgeInsets.only(top: EmberSpace.md),
            child: Text(
              error,
              key: const Key('settings-error'),
              style: problem,
            ),
          ),
        _section(
          context,
          SettingsSection.general,
          GeneralSettings(
            theme: settings.settings.themeMode,
            mode: _services.mapSession.effectiveMode,
            savedMode: settings.settings.mode,
            version: widget.version,
            setTheme: settings.setThemeChoice,
            setMode: _services.mapSession.chooseMode,
            checkForUpdates: settings.settings.checkForUpdates,
            setCheckForUpdates: settings.setCheckForUpdates,
          ),
        ),
        _section(
          context,
          SettingsSection.liveScan,
          LiveScanSettings(
            scanner: _services.scanner,
            timingLog: _services.scanTimingLog,
          ),
          contentKey: const Key('settings-live-scan'),
        ),
        _section(
          context,
          SettingsSection.itemData,
          ItemMapDataSettings(
            catalog: _services.catalog,
            map: _services.mapData,
          ),
          contentKey: const Key('settings-item-data'),
        ),
        _section(
          context,
          SettingsSection.localProgress,
          LocalProgressSettings(
            controller: _services.localProgress,
            manualProgress: _services.manualProgress,
          ),
          contentKey: const Key('settings-local-progress'),
        ),
        _section(
          context,
          SettingsSection.gameFiles,
          GameFilesSettings(
            checks: _folderChecks,
            logs: settings.settings.gameLogDirectory,
            screenshots: settings.settings.screenshotDirectory,
            readLogs: () => settings.settings.gameLogDirectory,
            readScreenshots: () => settings.settings.screenshotDirectory,
            followLogs: settings.settings.followGameLogs,
            cleanUp: settings.settings.cleanUpRaidScreenshots,
            setLogs: (path) => settings.setMapInputs(gameLogDirectory: path),
            setScreenshots: (path) =>
                settings.setMapInputs(screenshotDirectory: path),
            setFollowLogs: (follow) =>
                settings.setMapInputs(followGameLogs: follow),
            setCleanUp: settings.setCleanUpRaidScreenshots,
            cleanup: widget.screenshotCleanup,
          ),
        ),
        _section(
          context,
          SettingsSection.raidTimers,
          RaidTimersSettings(
            timers: settings.raidTimers,
            mode: _services.catalog.mode,
            editTimers: settings.setRaidTimers,
            setReputation: settings.setFenceReputation,
          ),
        ),
        _section(
          context,
          SettingsSection.alerts,
          AlertsSettings(
            preferences: settings.alerts,
            setOn: settings.setAlertOn,
            setSound: settings.setAlertSound,
            setVoice: settings.setAlertVoice,
            setSpeed: settings.setAlertSpeed,
            setVolume: settings.setAlertVolume,
            alerts: widget.alerts,
          ),
          contentKey: const Key('settings-alerts'),
        ),
        _section(
          context,
          SettingsSection.maps,
          MapsSettings(
            saveMarkerFilters: settings.settings.saveMarkerFilters,
            setSaveMarkerFilters: (save) => settings.save(
              (current) => current.copyWith(saveMarkerFilters: save),
            ),
            artwork: _services.artwork,
          ),
        ),
        _section(
          context,
          SettingsSection.shortcuts,
          ShortcutsSettings(
            bindings: settings.settings.mapShortcuts,
            save: (action, key) => settings.setMapShortcut(
              action,
              key,
              scanHolds: _services.scanner.holdsScanKey,
            ),
          ),
        ),
        _section(
          context,
          SettingsSection.diagnostics,
          CollapsibleGridPanel(
            title: 'Technical detail',
            icon: Icons.folder_open_outlined,
            expanded: _diagnosticsExpanded,
            onExpandedChanged: (value) =>
                setState(() => _diagnosticsExpanded = value),
            toggleKey: const Key('settings-diagnostics-toggle'),
            child: SettingsDiagnosticsBody(
              mapInputs: MapDiagnostics(
                key: const Key('map-input-status'),
                services: _services,
              ),
              scans: ScanDiagnostics(
                scanner: _services.scanner,
                catalog: _services.catalog,
              ),
              dataSources: DataSourceDiagnostics(services: _services),
            ),
          ),
        ),
      ],
    );
  }

  EmberGlyph _sectionGlyph(SettingsSection section) => switch (section) {
    SettingsSection.general => EmberGlyph.settings,
    SettingsSection.liveScan => EmberGlyph.scanner,
    SettingsSection.itemData => EmberGlyph.download,
    SettingsSection.localProgress => EmberGlyph.user,
    SettingsSection.gameFiles => EmberGlyph.folder,
    SettingsSection.raidTimers => EmberGlyph.clock,
    SettingsSection.alerts => EmberGlyph.bolt,
    SettingsSection.maps => EmberGlyph.map,
    SettingsSection.shortcuts => EmberGlyph.keyb,
    SettingsSection.diagnostics => EmberGlyph.help,
  };

  String? _sectionIntroduction(SettingsSection section) => switch (section) {
    SettingsSection.gameFiles =>
      'Folder checks only read the folders Targrid uses.',
    SettingsSection.itemData =>
      'See how old your saved item and map data is, and refresh it here.',
    SettingsSection.shortcuts => 'Single keys work when no text field has focus. Press ? to see the shortcuts.',
    SettingsSection.alerts =>
      'Choose when Targrid plays an alert and how it sounds.',
    _ => null,
  };

  /// A titled section. Its title is the target of links and of the sidebar.
  Widget _section(
    BuildContext context,
    SettingsSection section,
    Widget content, {
    Key? contentKey,
  }) {
    final ember = context.ember;
    // A key per section keeps its fields when a notice or an error above it
    // appears or goes, which would otherwise shift every section by one.
    return Padding(
      key: ValueKey('settings-section-${section.name}'),
      padding: const EdgeInsets.only(top: EmberSpace.xxl),
      child: Column(
        key: contentKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Focus(
            key: _titleKeys[section],
            focusNode: _titleFocus[section],
            child: Semantics(
              header: true,
              child: Text(
                section.title,
                key: Key('settings-title-${section.name}'),
                style: EmberType.title.copyWith(color: ember.ink),
              ),
            ),
          ),
          if (_sectionIntroduction(section) case final introduction?)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 12),
              child: Text(
                introduction,
                style: EmberType.control.copyWith(color: ember.inkTertiary),
              ),
            )
          else
            const SizedBox(height: EmberSpace.sm),
          content,
        ],
      ),
    );
  }
}
