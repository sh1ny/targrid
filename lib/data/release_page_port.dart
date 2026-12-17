import 'package:flutter/services.dart';

import '../domain/semver.dart';

const _channel = MethodChannel('blackgrid/release_page');

/// Asks Windows to open a verified stable tag's Targrid release page.
///
/// Only version components cross the channel. The runner constructs the URL.
Future<bool> openReleasePage(String tag) async {
  final version = SemVer.tryParseStableTag(tag);
  if (version == null) return false;
  return _open('openReleasePage', [
    version.major,
    version.minor,
    version.patch,
  ]);
}

/// Asks Windows to open the fixed Targrid releases index.
Future<bool> openReleaseIndex() => _open('openReleaseIndex');

Future<bool> _open(String method, [List<int>? arguments]) async {
  try {
    await _channel.invokeMethod<void>(method, arguments);
    return true;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
