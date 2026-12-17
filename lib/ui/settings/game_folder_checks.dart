import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../application/map_session_controller.dart';
import '../../data/game_folder_probe.dart';

/// The effective folder path and its last visible check.
typedef GameFolderView = ({String? path, GameFolderCheck check});

/// Checks the current Map input bindings while Settings is mounted.
final class GameFolderChecks extends ChangeNotifier {
  /// Watches the Map session; [check] reads metadata for a resolved binding.
  GameFolderChecks(this.session, {GameFolderProbe check = checkGameFolder})
    : _check = check {
    session.addListener(_sync);
    _sync();
  }

  final MapSessionController session;
  final GameFolderProbe _check;
  final _logs = _Slot(GameFolderKind.logs);
  final _screenshots = _Slot(GameFolderKind.screenshots);
  Timer? _timer;
  bool _closed = false;

  /// The current status for [kind]. Reading it never starts a filesystem check.
  GameFolderView view(GameFolderKind kind) => switch (kind) {
    GameFolderKind.logs => _logs.view,
    GameFolderKind.screenshots => _screenshots.view,
  };

  /// Whether any effective folder needs the player's attention.
  bool get needsAttention => [_logs, _screenshots].any(
    (slot) => switch (slot.view.check.status) {
      GameFolderStatus.missing || GameFolderStatus.unreadable => true,
      _ => false,
    },
  );

  void _sync() {
    final logsChanged = _update(_logs, session.logFolder);
    final shotsChanged = _update(_screenshots, session.screenshotFolder);
    if (!logsChanged && !shotsChanged) return;
    final hasPath =
        (_logs.binding?.path?.isNotEmpty ?? false) ||
        (_screenshots.binding?.path?.isNotEmpty ?? false);
    if (hasPath) {
      _timer ??= Timer.periodic(const Duration(minutes: 1), (_) {
        _start(_logs);
        _start(_screenshots);
        notifyListeners();
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
    notifyListeners();
  }

  bool _update(_Slot slot, GameFolderBinding binding) {
    if (slot.binding == binding) return false;
    if (slot.running case final running?) {
      running.cancelled = true;
      slot.running = null;
    }
    slot.binding = binding;
    slot.view = (
      path: binding.path,
      check: (
        status: binding.failed
            ? GameFolderStatus.unreadable
            : binding.path == ''
            ? GameFolderStatus.missing
            : GameFolderStatus.checking,
        newest: null,
      ),
    );
    _start(slot);
    return true;
  }

  void _start(_Slot slot) {
    final binding = slot.binding;
    final path = binding?.path;
    if (_closed ||
        path == null ||
        path.isEmpty ||
        binding!.failed ||
        slot.running != null ||
        slot.inFlight == 2) {
      return;
    }
    final scan = _Scan();
    slot.running = scan;
    slot.inFlight++;
    unawaited(_run(slot, scan, path));
  }

  Future<void> _run(_Slot slot, _Scan scan, String path) async {
    final result = await _check(path, slot.kind, () => scan.cancelled);
    slot.inFlight--;
    if (_closed) return;
    if (scan.cancelled) {
      _start(slot);
      return;
    }
    slot.running = null;
    slot.view = (path: path, check: result);
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    session.removeListener(_sync);
    _logs.running?.cancelled = true;
    _screenshots.running?.cancelled = true;
    super.dispose();
  }
}

final class _Slot {
  _Slot(this.kind);

  final GameFolderKind kind;
  GameFolderBinding? binding;
  GameFolderView view = (
    path: null,
    check: (status: GameFolderStatus.checking, newest: null),
  );
  _Scan? running;
  int inFlight = 0;
}

final class _Scan {
  bool cancelled = false;
}
