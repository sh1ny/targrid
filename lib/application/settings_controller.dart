import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/database.dart';
import '../domain/alerts.dart';
import '../domain/catalog.dart';
import '../domain/import_preview.dart';
import '../domain/map_shortcuts.dart';
import '../domain/settings.dart';
import 'alerts_controller.dart' show AlertSettingsSource;
import 'raid_timers_controller.dart';

class SettingsController extends ChangeNotifier
    implements RaidTimerSettingsSource, AlertSettingsSource {
  SettingsController(this.database);
  final BlackgridDatabase database;
  AppSettings _settings = AppSettings();
  List<CustomPin> _pins = const [];
  AppSettings get settings => _settings;
  List<CustomPin> get pins => _pins;

  @override
  AlertSettings get alerts => _settings.alerts;

  @override
  RaidTimerSettings get raidTimers => _settings.raidTimers;

  static const _saveError =
      'Settings could not be saved. Your previous settings are kept.';

  String? error;
  bool busy = false;
  bool _settingsUnreadable = false;
  bool _loaded = false;
  bool _reloadNeeded = false;
  bool _closing = false;
  bool _cooldownQueued = false;
  Future<void>? _tail;
  final Map<GameMode, DateTime> _pendingStarts = {};
  int _pinsSkipped = 0;

  /// What the last load could not read, or `null` when everything was readable.
  ///
  /// Joins a sentence about the settings record, recomputed by every [load]
  /// and cleared by a successful [save], with a sentence counting the saved
  /// pins that were skipped, recomputed after every pin read. It is separate
  /// from [error], which only reports failed saves.
  String? get loadNotice {
    final parts = [
      if (_settingsUnreadable)
        'Your saved settings could not be read. '
            'Default settings are in use until you change one.',
      if (_pinsSkipped == 1)
        '1 saved pin could not be read and is not shown.'
      else if (_pinsSkipped > 1)
        '$_pinsSkipped saved pins could not be read and are not shown.',
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  Future<void> load() async {
    await _readSettings();
    await _readPins();
    notifyListeners();
  }

  Future<void> _readSettings() async {
    final stored = await database.readSettings();
    final saved = stored.settings;
    _settings = saved.saveMarkerFilters
        ? saved
        : saved.copyWith(markerFilters: const {}, showAllQuests: false);
    _settingsUnreadable = stored.unreadable;
    _loaded = true;
    _reloadNeeded = false;
  }

  Future<void> _readPins() async {
    final read = await database.readPins();
    _pins = List.unmodifiable(read.pins);
    _pinsSkipped = read.skipped;
  }

  /// The cooldown starts the timers use: the stored starts max-merged with
  /// the starts still waiting for a successful save.
  @override
  Map<GameMode, DateTime> get effectiveScavCooldownStarts => Map.unmodifiable(
    _maxMerge(_settings.raidTimers.scavCooldownStarts, _pendingStarts),
  );

  static Map<GameMode, DateTime> _maxMerge(
    Map<GameMode, DateTime> a,
    Map<GameMode, DateTime> b,
  ) {
    final merged = {...a};
    for (final MapEntry(:key, :value) in b.entries) {
      final current = merged[key];
      if (current == null || value.isAfter(current)) merged[key] = value;
    }
    return merged;
  }

  /// Records the start of [mode]'s scav cooldown without ever moving it back.
  ///
  /// Newer starts merge into at most one automatic write waiting behind edits
  /// already submitted. Before a readable load, or if import readback failed,
  /// only a later allowed user save can write the pending starts.
  @override
  Future<void> recordScavCooldownStart(GameMode mode, DateTime start) async {
    if (_closing) return;
    final current = effectiveScavCooldownStarts[mode];
    if (current != null && !start.isAfter(current)) return;
    _pendingStarts[mode] = start;
    notifyListeners();
    if (_cooldownQueued || !_canSaveCooldown) return;
    final waiting = _tail != null;
    _cooldownQueued = true;
    final flush = _enqueue(() async {
      _cooldownQueued = false;
      if (_canSaveCooldown && _pendingStarts.isNotEmpty) {
        await _write(_settings);
      }
    });
    if (!waiting) await flush;
  }

  bool get _canSaveCooldown =>
      _loaded && !_settingsUnreadable && !_reloadNeeded;

  Future<T> _enqueue<T>(Future<T> Function() operation) async {
    final previous = _tail;
    final finished = Completer<void>();
    _tail = finished.future;
    if (previous == null) {
      busy = true;
      error = null;
      notifyListeners();
    }
    try {
      if (previous != null) await previous;
      return await operation();
    } finally {
      if (identical(_tail, finished.future)) {
        _tail = null;
        busy = false;
        notifyListeners();
      }
      finished.complete();
    }
  }

  /// Completes when admitted preference and pin writes finish.
  Future<void> get writesSettled async {
    for (var tail = _tail; tail != null; tail = _tail) {
      await tail;
    }
  }

  /// Stops new writes and waits for admitted work before disposal.
  Future<void> closeWrites() {
    _closing = true;
    return writesSettled;
  }

  /// Writes [value] with every start max-merged with the stored and pending
  /// ones, so no caller can move a cooldown start back.
  Future<bool> _write(
    AppSettings value, {
    bool? updateConsent,
    VoidCallback? onCommitted,
  }) async {
    final sent = _pendingStarts.isEmpty
        ? const <GameMode, DateTime>{}
        : Map.of(_pendingStarts);
    final storedStarts = _settings.raidTimers.scavCooldownStarts;
    final nextStarts = value.raidTimers.scavCooldownStarts;
    final merged = identical(storedStarts, nextStarts) && sent.isEmpty
        ? value
        : value.copyWith(
            raidTimers: value.raidTimers.copyWith(
              scavCooldownStarts: _maxMerge(
                identical(storedStarts, nextStarts)
                    ? storedStarts
                    : _maxMerge(nextStarts, storedStarts),
                sent,
              ),
            ),
          );
    try {
      _settings = await database.saveSettings(
        merged,
        updateConsent: updateConsent,
      );
      _settingsUnreadable = false;
      for (final MapEntry(:key, :value) in sent.entries) {
        final pending = _pendingStarts[key];
        if (pending != null && !pending.isAfter(value)) {
          _pendingStarts.remove(key);
        }
      }
      onCommitted?.call();
      return true;
    } catch (_) {
      error = _saveError;
      return false;
    } finally {
      notifyListeners();
    }
  }

  /// Saves only the changes [edit] makes to the last successfully saved value.
  ///
  /// The callback runs when this edit reaches the front of the queue, not at
  /// submission. Each call completes with its own save result.
  Future<bool> save(AppSettings Function(AppSettings) edit) =>
      _admitPreference(() => _write(edit(_settings)), false);

  /// Saves the update choice through the same queue as other settings.
  Future<bool> setCheckForUpdates(bool enabled) =>
      _admitPreference(() => _write(_settings, updateConsent: enabled), false);

  Future<T> _admitPreference<T>(Future<T> Function() edit, T failure) async {
    if (_closing) return failure;
    return _enqueue(() async {
      if (_reloadNeeded) {
        try {
          await _readSettings();
        } catch (_) {
          error = _saveError;
          notifyListeners();
          return failure;
        }
      }
      return edit();
    });
  }

  /// Saves one app binding against the preferences at the head of the queue.
  ///
  /// [scanHolds] also checks for a native registration that a failed rollback
  /// left in place. Returns the row's error, or null if the binding is saved.
  Future<String?> setMapShortcut(
    MapShortcut action,
    String key, {
    required bool Function(String key) scanHolds,
  }) => _admitPreference<String?>(() async {
    if (!MapShortcuts.choices.contains(key)) {
      return 'Choose a key from the list.';
    }
    final bindings = _settings.mapShortcuts;
    final conflict =
        bindings.conflict(action, key, scanKey: _settings.scanHotkey.stored) ??
        (scanHolds(key) ? 'Scan key' : null);
    if (conflict != null) return '$key is already used by $conflict.';
    if (bindings[action] == key) return null;
    final next = _settings.copyWith(mapShortcuts: bindings.bind(action, key));
    return await _write(next) ? null : _saveError;
  }, _saveError);

  /// Holds the preference writer's turn while Scan checks and rebinds [key].
  ///
  /// [rebind] receives an overlapping app action, if any, and a commit
  /// callback for this turn. It retains responsibility for the native result
  /// and any rollback. Null means the settings writer was unavailable.
  Future<T?> rebindScanKey<T extends Object>(
    ScanHotkey key,
    Future<T> Function(String? conflict, Future<bool> Function() commit) rebind,
  ) => _admitPreference<T?>(
    () => rebind(
      _settings.mapShortcuts.ownerOf(key.stored)?.label,
      () => _write(_settings.copyWith(scanHotkey: key)),
    ),
    null,
  );

  /// Commits the import and reloads settings and pins before another write.
  ///
  /// An import failure throws. A failed readback after a committed import
  /// returns `false`; an ordinary edit must read preferences before it writes.
  Future<bool> commitImport(
    ImportPreview preview, {
    required bool replaceExisting,
  }) async {
    if (_closing) throw StateError('Settings is closing.');
    return _enqueue(() async {
      await database.commitImport(preview, replaceExisting: replaceExisting);
      _reloadNeeded = true;
      try {
        await load();
        return true;
      } catch (_) {
        notifyListeners();
        return false;
      }
    });
  }

  /// Applies [edit] to the timer preferences when this save runs.
  Future<bool> setRaidTimers(
    RaidTimerSettings Function(RaidTimerSettings) edit,
  ) =>
      save((current) => current.copyWith(raidTimers: edit(current.raidTimers)));

  /// Sets [mode]'s Fence reputation, rounded to two decimals.
  Future<bool> setFenceReputation(GameMode mode, double value) => setRaidTimers(
    (timers) => timers.copyWith(
      fenceReputation: {
        ...timers.fenceReputation,
        mode: (value * 100).round() / 100,
      },
    ),
  );

  /// Saves the chosen theme through [save].
  Future<bool> setThemeChoice(ThemeChoice choice) =>
      save((current) => current.copyWith(themeMode: choice));

  Future<bool> _saveAlerts(AlertSettings Function(AlertSettings) edit) =>
      save((current) => current.copyWith(alerts: edit(current.alerts)));

  /// Switches the [kind] alert on or off through [save].
  Future<bool> setAlertOn(AlertKind kind, bool on) => _saveAlerts(
    (alerts) => alerts.withItem(kind, alerts.itemFor(kind).copyWith(on: on)),
  );

  /// Sets the sound of the [kind] alert.
  ///
  /// Returns `null` when the sound was saved, or a plain message when it was
  /// refused or not saved. A file that is not WAV or MP3 is refused, and in
  /// every failure the previous sound stays.
  @override
  Future<String?> setAlertSound(AlertKind kind, AlertSound sound) async {
    if (sound is FileSound && !sound.isSupported) {
      return 'Only WAV and MP3 files can be used as an alert sound.';
    }
    final saved = await _saveAlerts(
      (alerts) =>
          alerts.withItem(kind, alerts.itemFor(kind).copyWith(sound: sound)),
    );
    return saved ? null : _saveError;
  }

  /// Sets the voice of every spoken alert; `null` is the Windows default.
  Future<bool> setAlertVoice(String? voice) =>
      _saveAlerts((alerts) => alerts.copyWith(voice: voice));

  /// Sets the speech speed, clamped to -5 through 5.
  Future<bool> setAlertSpeed(int speed) =>
      _saveAlerts((alerts) => alerts.copyWith(speed: speed));

  /// Sets the volume in percent, clamped to 0 through 100.
  Future<bool> setAlertVolume(int volume) =>
      _saveAlerts((alerts) => alerts.copyWith(volume: volume));

  /// Commits the chosen mode and its time together; a null time is a fallback.
  Future<bool> setMode(
    GameMode mode, {
    DateTime? pickedAt,
    VoidCallback? onCommitted,
  }) => _admitPreference(
    () => _write(
      _settings.copyWith(mode: mode, modePickedAt: pickedAt),
      onCommitted: onCommitted,
    ),
    false,
  );
  Future<bool> setMap(String map) => save(
    (current) => current.copyWith(selectedMap: map, followGameLogs: false),
  );

  Future<bool> setMapInputs({
    String? gameLogDirectory,
    String? screenshotDirectory,
    bool? followGameLogs,
  }) => save(
    (current) => current.copyWith(
      gameLogDirectory: gameLogDirectory,
      screenshotDirectory: screenshotDirectory,
      followGameLogs: followGameLogs,
    ),
  );

  /// Saves whether raid screenshots are recycled after a raid ends.
  Future<bool> setCleanUpRaidScreenshots(bool value) =>
      save((current) => current.copyWith(cleanUpRaidScreenshots: value));

  Future<bool> setMarker(String key, bool value) => save(
    (current) =>
        current.copyWith(markerFilters: {...current.markerFilters, key: value}),
  );

  /// Saves whether the map shows every quest's markers through [save].
  Future<bool> setShowAllQuests(bool value) =>
      save((current) => current.copyWith(showAllQuests: value));

  Future<bool> savePin(CustomPin pin) => _mutatePin(
    () => database.savePin(pin),
    'Pin could not be saved. Check its position.',
  );

  Future<bool> removePin(CustomPin pin) => _mutatePin(
    () => database.removePin(pin),
    'Pin could not be removed. The pin is kept.',
  );

  Future<bool> _mutatePin(Future<void> Function() write, String failure) async {
    if (_closing || busy) return false;
    return _enqueue(() async {
      try {
        await write();
        await _readPins();
        return true;
      } catch (_) {
        error = failure;
        return false;
      } finally {
        notifyListeners();
      }
    });
  }
}
