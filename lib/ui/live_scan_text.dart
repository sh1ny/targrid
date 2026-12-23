import '../application/scan_coordinator.dart';
import '../domain/settings.dart';

/// The plain-language lines that describe live scan, shared by the Settings
/// page and the work screens.
abstract final class LiveScanLines {
  /// The hotkey line: the state the pipeline published, or the saved binding
  /// while no hotkey is registered.
  static String hotkeyText(ScanCoordinator scanner) {
    final saved = scanner.settings.settings.scanHotkey;
    return switch (scanner.hotkeyState) {
      ScanHotkeyRegistered(:final key) => '${key.label} scans at the cursor',
      ScanHotkeyUnavailable(:final key, :final reason) =>
        '${key.label} unavailable: $reason (mouse scans still work)',
      ScanHotkeyDisabled() => 'Scan hotkey off',
      ScanHotkeyInactive() when saved == ScanHotkey.off => 'Scan hotkey off',
      ScanHotkeyInactive() => '${saved.label} is used while live scan is on',
    };
  }

  /// The live scan status line for [status].
  static String statusText(LiveScanStatus status) => switch (status.state) {
    LiveScanState.off => 'Live scan is off',
    LiveScanState.starting => 'Live scan is starting…',
    LiveScanState.ready => 'Live scan is ready',
    LiveScanState.stopping => 'Live scan is stopping…',
    LiveScanState.unavailable =>
      'Live scan unavailable: ${status.reason ?? 'unknown reason'}',
  };
}
