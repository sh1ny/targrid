import 'dart:async';

import '../support/frame_driving_binding.dart';

/// Runs every test file under `test/ui` with [FrameDrivingTestBinding].
///
/// Here `tester.runAsync` pumps frames while its callback waits, so a
/// callback can wait on work a mounted widget started in the test zone. The
/// plain `test` files here run with the
/// binding too, and with its `dart:io` HTTP override and its handler for the
/// `flutter/assets` channel. None of them opens a `dart:io` HTTP client or
/// reads through `rootBundle`, an `AssetBundle` or the messenger; reading a
/// file straight from disk is unaffected. A test that needs the stock HTTP or
/// asset-channel behaviour belongs outside `test/ui`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  FrameDrivingTestBinding();
  await testMain();
}
