import 'package:flutter/foundation.dart';

import '../data/database.dart';
import '../domain/catalog.dart';
import '../domain/decision.dart';
import '../domain/settings.dart';

class HistoryController extends ChangeNotifier {
  HistoryController(this.database);
  final BlackgridDatabase database;
  List<ItemActivity> _rows = const [];
  List<ItemActivity> get rows => _rows;
  bool _readFinished = false;
  String? _readError;
  String? _readWarning;
  String? _recordError;

  /// Whether the first history read has returned, including failure.
  bool get readFinished => _readFinished;

  /// Why the last read failed. Previously read rows remain available.
  String? get readError => _readError;

  /// The count of unreadable entries omitted from the latest usable read.
  String? get readWarning => _readWarning;

  /// Feedback for the latest failed record write, separate from read feedback.
  String? get recordError => _recordError;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    try {
      final read = await database.readActivity();
      if (_disposed) return;
      _rows = List<ItemActivity>.unmodifiable(read.rows);
      _readError = null;
      _readWarning = switch (read.skipped) {
        0 => null,
        1 => '1 history entry could not be read and is not shown.',
        final n => '$n history entries could not be read and are not shown.',
      };
    } catch (_) {
      if (_disposed) return;
      _readError = 'History could not be loaded.';
    }
    _readFinished = true;
    _notify();
  }

  /// Records an observation of [itemId] in [mode] from [source].
  ///
  /// Returns whether the write succeeded. On failure [recordError] names the
  /// [source] and listeners are notified, unless this controller was disposed.
  /// [verdict] is the advice displayed at observation time, if available.
  Future<bool> record(
    String itemId,
    GameMode mode,
    DateTime now, {
    ActivitySource source = ActivitySource.manual,
    Recommendation? verdict,
  }) async {
    try {
      await database.recordActivity(
        itemId,
        mode,
        now,
        source: source,
        verdict: verdict,
      );
      if (_disposed) return true;
      _recordError = null;
      await load();
      return true;
    } catch (_) {
      if (_disposed) return false;
      _recordError = source == ActivitySource.scan
          ? 'The accepted scan was not recorded in history.'
          : 'The item you looked up was not recorded in history.';
      _notify();
      return false;
    }
  }
}
