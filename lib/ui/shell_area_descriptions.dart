part of 'shell.dart';

enum _RailItem {
  map(Icons.map_outlined, areaKey: AreaKey.map),
  scanner(Icons.center_focus_weak, areaKey: AreaKey.scanner),
  market(Icons.storefront_outlined, areaKey: AreaKey.market, comingLater: true),
  quests(Icons.account_tree_outlined, areaKey: AreaKey.quests),
  hideout(Icons.house_outlined, areaKey: AreaKey.hideout, comingLater: true),
  loadout(Icons.backpack_outlined, areaKey: AreaKey.loadout, comingLater: true),
  stats(Icons.bar_chart, text: 'Stats', showUtility: _showStats),
  import(Icons.file_open_outlined, text: 'Import', showUtility: _showImport),
  whatsNew(
    Icons.new_releases_outlined,
    text: 'New',
    tooltipOverride: "What's new",
    showUtility: _showNews,
  ),
  settings(Icons.settings_outlined, text: 'Settings', shortcut: ',');

  const _RailItem(
    this.icon, {
    this.areaKey,
    this.text,
    this.tooltipOverride,
    this.shortcut,
    this.comingLater = false,
    this.showUtility,
  });

  final IconData icon;
  final AreaKey? areaKey;
  final String? text;
  final String? tooltipOverride;
  final String? shortcut;
  final bool comingLater;
  final void Function(_BlackgridShellState, FocusNode)? showUtility;

  String get label => areaKey?.label ?? text!;
  String? get keycap => areaKey?.key ?? shortcut;
  bool get inPalette => !comingLater && this != whatsNew;
  String get tooltip =>
      tooltipOverride ??
      (comingLater
          ? '$label, coming later'
          : keycap == null
          ? label
          : '$label ($keycap)');

  static _RailItem? forKey(LogicalKeyboardKey key) {
    for (final item in values) {
      if (item.keycap?.codeUnitAt(0) == key.keyId) return item;
    }
    return null;
  }
}

// A workspace must supply its content, inspector, and focus/menu behavior.
// Rail-only destinations cannot be selected as mounted workspaces.
enum _Workspace {
  map(
    _RailItem.map,
    _mapContent,
    _mapPanel,
    _mapMenu,
    _mapPanelFocus,
    hasViews: false,
  ),
  scanner(
    _RailItem.scanner,
    _scannerContent,
    _scannerPanel,
    _noMenu,
    _noPanelFocus,
    hasViews: false,
  ),
  quests(
    _RailItem.quests,
    _questsContent,
    _questsPanel,
    _questsMenu,
    _noPanelFocus,
    hasViews: true,
  );

  const _Workspace(
    this.rail,
    this.content,
    this.inspector,
    this.menuOpen,
    this.inspectorFocus, {
    required this.hasViews,
  });

  final _RailItem rail;
  final Widget Function(_BlackgridShellState) content;
  final Widget Function(_BlackgridShellState, BuildContext, bool) inspector;
  final bool Function(_BlackgridShellState) menuOpen;
  final FocusNode? Function(_BlackgridShellState) inspectorFocus;
  final bool hasViews;

  FocusScopeNode defaultFocus(_BlackgridShellState shell) =>
      shell._areaScopes[this]!;

  static _Workspace forRail(_RailItem item) =>
      values.firstWhere((area) => area.rail == item);
}

void _showStats(_BlackgridShellState shell, FocusNode opener) => unawaited(
  shell._openUtility(
    () => showStats(shell.context, shell.widget.services.localStats),
    opener,
  ),
);

void _showImport(_BlackgridShellState shell, FocusNode opener) => unawaited(
  shell._openUtility(
    () => showLegacyImport(shell.context, shell.widget.services),
    opener,
  ),
);

void _showNews(_BlackgridShellState shell, FocusNode opener) {
  if (!shell._canOpenFloat) return;
  unawaited(
    shell._openUtility(
      () => showWhatsNew(shell.context, shell.widget.services.releaseAwareness),
      opener,
      restoreInSettings: true,
    ),
  );
}

bool _mapMenu(_BlackgridShellState shell) =>
    shell._mapWorkspace.currentState?.menuOpen == true;
bool _questsMenu(_BlackgridShellState shell) =>
    shell._questScreen.currentState?.menuOpen == true;
bool _noMenu(_BlackgridShellState shell) => false;
FocusNode? _mapPanelFocus(_BlackgridShellState shell) =>
    shell._mapTabFocus[shell._mapInspector.value.tab];
FocusNode? _noPanelFocus(_BlackgridShellState shell) => null;

Widget _mapContent(_BlackgridShellState shell) => MapScreen(
  key: const PageStorageKey('map'),
  services: shell.widget.services,
  onOpenMapsSettings: () => shell._openSettings(section: SettingsSection.maps),
  onShowFilters: shell._showMapFilters,
  onOpenScanner: () => shell._selectArea(_Workspace.scanner),
  showAnswer: !shell._utilityDialogOpen,
  onMarkerWithoutBubble: shell._reportMarkerWithoutBubble,
  canvasFocus: shell._mapCanvasFocus,
  hasViewFocus: () => shell._windowFocused,
  workspaceKey: shell._mapWorkspace,
);

Widget _scannerContent(_BlackgridShellState shell) => ScannerScreen(
  key: const PageStorageKey('scanner'),
  services: shell.widget.services,
  showAnswer: !shell._utilityDialogOpen,
);

Widget _questsContent(_BlackgridShellState shell) => QuestsScreen(
  key: shell._questScreen,
  controller: shell.widget.services.questTree,
  list: shell._questList,
  pictures: shell.widget.services.pictures,
  view: shell._questView,
  onRequestView: shell._selectQuestView,
  onOpenItemData: () => shell._openSettings(section: SettingsSection.itemData),
  onOpenMap: (map) => unawaited(shell._openPreparedMap(map)),
  onShowDetails: shell._showQuestDetails,
);

Widget _mapPanel(
  _BlackgridShellState shell,
  BuildContext context,
  bool covered,
) => ValueListenableBuilder(
  valueListenable: shell._mapInspector,
  builder: (context, use, _) => MapInspector(
    services: shell.widget.services,
    tab: use.tab,
    onTab: (tab) => shell._mapInspector.value = (tab: tab, marker: use.marker),
    markerWithoutBubble: use.marker,
    markerSearchFocus: shell._markerSearchFocus,
    tabFocus: shell._mapTabFocus,
    onExtractRevealed: shell._mapExtractRevealed,
  ),
);

Widget _scannerPanel(
  _BlackgridShellState shell,
  BuildContext context,
  bool covered,
) => ScannerInspector(services: shell.widget.services);

Widget _questsPanel(
  _BlackgridShellState shell,
  BuildContext context,
  bool covered,
) => Material(
  color: context.ember.panel,
  child: QuestInspector(
    session: shell._questList,
    view: shell._questView,
    pictures: shell.widget.services.pictures,
    onOpenMap: (map) => unawaited(shell._openPreparedMap(map)),
    onOpenInList: shell._openQuestInList,
    onOpenOwningTrader: (id) {
      if (covered) shell._setInspectorOpen(false);
      shell._questScreen.currentState?.openQuest(id, owningTrader: true);
      if (covered) shell._restoreFocus(null, quest: id);
    },
    onOpenQuest: (id) {
      if (covered) shell._setInspectorOpen(false);
      shell._questScreen.currentState?.openQuest(id);
      if (covered) shell._restoreFocus(null, quest: id);
    },
  ),
);
