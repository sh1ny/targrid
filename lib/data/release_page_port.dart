import 'package:flutter/services.dart';

import '../domain/semver.dart';

const _channel = MethodChannel('blackgrid/release_page');

/// Asks Windows to open a verified stable tag's Targrid release page.
///
/// Only version components cross the channel. The runner constructs the URL.
Future<bool> openReleasePage(String tag) async {
  final version = SemVer.tryParseStableTag(tag);
  if (version == null) return false;
  try {
    await _channel.invokeMethod<void>('openReleasePage', [
      version.major,
      version.minor,
      version.patch,
    ]);
    return true;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
