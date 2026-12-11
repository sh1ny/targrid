import 'dart:async';

import 'package:targrid/data/database.dart';
import 'package:targrid/domain/settings.dart';

/// A database whose settings writes can be held at [saveGate].
class GatedDatabase extends BlackgridDatabase {
  GatedDatabase(super.executor);

  /// When set, settings writes wait for it before writing.
  Completer<void>? saveGate;

  /// Completes when a held settings write starts waiting.
  final Completer<void> saveEntered = Completer<void>();

  /// Values committed successfully, in write order.
  final saved = <AppSettings>[];

  @override
  Future<AppSettings> saveSettings(
    AppSettings settings, {
    bool? updateConsent,
  }) async {
    final gate = saveGate;
    if (gate != null) {
      if (!saveEntered.isCompleted) saveEntered.complete();
      await gate.future;
    }
    final value = await super.saveSettings(
      settings,
      updateConsent: updateConsent,
    );
    saved.add(value);
    return value;
  }
}
