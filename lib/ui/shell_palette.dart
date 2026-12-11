part of 'shell.dart';

extension _PaletteFrame on _BlackgridShellState {
  bool get _frameRouteCurrent => ModalRoute.of(context)?.isCurrent ?? true;

  bool get _frameMenuOpen =>
      (_area == 0 && _mapWorkspace.currentState?.menuOpen == true) ||
      (_area == _BlackgridShellState._questsArea &&
          _questScreen.currentState?.menuOpen == true);

  bool get _canOpenFloat =>
      _windowFocused &&
      !_x22Open &&
      !_utilityDialogOpen &&
      _frameRouteCurrent &&
      !_frameMenuOpen;

  bool get _uncoveredArea =>
      _settings == null && !(_inspectorOpen && _isOverlay);

  List<PaletteCommand> _paletteCommands() {
    final map = _mapWorkspace.currentState;
    final bindings = widget.services.settings.settings.mapShortcuts;
    return [
      for (final item in _RailItem.values)
        if (!item.comingLater &&
            item != _RailItem.whatsNew &&
            !(item == _RailItem.settings && _settings != null))
          (
            id: item.name,
            label: item.label,
            keycap: switch (item) {
              _RailItem.map => '1',
              _RailItem.scanner => '2',
              _RailItem.quests => '4',
              _RailItem.settings => ',',
              _ => null,
            },
            area: switch (item) {
              _RailItem.stats || _RailItem.import =>
                _settings == null ? _areaName(_area) : 'Settings',
              _ => null,
            },
          ),
      if (_settings == null)
        (id: 'inspector', label: 'Inspector', keycap: 'I', area: null),
      if (_uncoveredArea &&
          _area == _BlackgridShellState._questsArea &&
          widget.services.questTree.areaState is QuestReady)
        (
          id: 'questSearch',
          label: 'Find in Quests',
          keycap: 'Ctrl F',
          area: null,
        ),
      if (_uncoveredArea && _area == 0 && map != null)
        for (final action in MapCanvasCommand.values)
          if (map.canRun(action))
            (
              id: 'map-${action.name}',
              label: action.label,
              area: null,
              keycap: action.keyFor(bindings),
            ),
    ];
  }

  bool _admitsPaletteRow(PaletteId id) {
    final services = widget.services;
    if (id.role == PaletteRowRole.recover) return true;
    return switch (id.group) {
      PaletteGroup.items =>
        id.mode == services.catalog.mode &&
            services.catalog.snapshot?.items.containsKey(id.value) == true,
      PaletteGroup.quests =>
        id.mode == services.questTree.mode &&
            services.questTree.task(id.value) != null,
      PaletteGroup.maps =>
        !services.settings.busy &&
            services.maps.pack?.byId.containsKey(id.value) == true,
      PaletteGroup.commands => _paletteCommands().any((c) => c.id == id.value),
    };
  }

  Future<void> _openPalette({FocusNode? opener}) async {
    if (!_canOpenFloat) return;
    final origin = opener ?? FocusManager.instance.primaryFocus;
    _x22Open = true;
    ++_navigationRevision;
    final exit = await showGeneralDialog<PaletteExit>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close search',
      barrierColor: context.ember.scrim,
      transitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => CommandPalette(
        services: widget.services,
        commands: _paletteCommands,
        hasViewFocus: () => _windowFocused,
        admits: _admitsPaletteRow,
      ),
    );
    if (!mounted) return;
    _x22Open = false;
    switch (exit) {
      case PaletteOpenShortcuts():
        await _openShortcuts(origin);
      case PaletteConfirmation(:final id) when _admitsPaletteRow(id):
        await _runPaletteRow(id, origin);
      default:
        _restoreFocus(origin, inSettings: true);
    }
  }

  Future<void> _openShortcuts(FocusNode? opener) async {
    if (!_canOpenFloat) return;
    _x22Open = true;
    ++_navigationRevision;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close shortcuts',
      barrierColor: context.ember.scrim,
      transitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => ShortcutsSheet(
        settings: widget.services.settings,
        hasViewFocus: () => _windowFocused,
      ),
    );
    if (!mounted) return;
    _x22Open = false;
    _restoreFocus(opener, inSettings: true);
  }

  Future<void> _runPaletteRow(PaletteId id, FocusNode? opener) async {
    if (id.role == PaletteRowRole.recover) {
      _openSettings(section: SettingsSection.itemData, opener: opener);
      return;
    }
    final services = widget.services;
    switch (id.group) {
      case PaletteGroup.items:
        final item = services.catalog.snapshot!.items[id.value]!;
        if (_settings != null || _area != 0) _selectArea(1);
        _restoreFocus(opener);
        unawaited(services.selection.selectManual(item));
      case PaletteGroup.quests:
        _selectArea(_BlackgridShellState._questsArea);
        _questScreen.currentState?.openQuest(id.value);
        if (_isOverlay && _inspectorOpen) _setInspectorOpen(false);
        _restoreFocus(null, quest: id.value);
      case PaletteGroup.maps:
        FocusNode? returnTarget;
        _restoreFocus(
          opener,
          inSettings: true,
          onTarget: (target) => returnTarget = target,
        );
        final revision = _navigationRevision;
        final saved = await services.settings.setMap(id.value);
        if (!mounted) return;
        if (!saved) {
          if (services.settings.error case final message?) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          }
          return;
        }
        if (revision != _navigationRevision ||
            !_windowFocused ||
            !_frameRouteCurrent ||
            returnTarget?.hasFocus == false) {
          return;
        }
        _selectArea(0);
        if (_isOverlay && _inspectorOpen) _setInspectorOpen(false);
        _restoreFocus(null, destination: _mapCanvasFocus);
      case PaletteGroup.commands:
        _runPaletteCommand(id.value, opener);
    }
  }

  void _runPaletteCommand(String id, FocusNode? opener) {
    if (id == 'inspector') {
      _toggleInspector();
      if (!_isOverlay) _restoreFocus(opener);
    } else if (id == 'questSearch') {
      _questScreen.currentState?.focusSearch();
    } else if (id.startsWith('map-')) {
      final command = MapCanvasCommand.values.byName(id.substring(4));
      _mapWorkspace.currentState?.runCommand(command);
      if (command != MapCanvasCommand.focusFloors) _restoreFocus(opener);
    } else {
      final rail = _RailItem.values.byName(id);
      _railAction(rail, opener ?? _searchOpener);
      if (rail != _RailItem.stats && rail != _RailItem.import) {
        _restoreFocus(opener, inSettings: true);
      }
    }
  }
}
