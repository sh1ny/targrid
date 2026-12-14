import 'dart:convert';

import 'package:targrid/application/picture_cache.dart';
import 'package:flutter/foundation.dart';
import 'package:targrid_progress/targrid_progress.dart';

/// A 1x1 lossless WebP.
final Uint8List tinyWebp = base64Decode(
  'UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==',
);

/// A 1x1 PNG.
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// A lease the test drives by hand.
class FakeLease extends ChangeNotifier implements PictureLease {
  /// Creates a generic lease for [pictureId].
  FakeLease(this.pictureId);

  @override
  final String pictureId;

  PictureView _view = const MissingPicture();

  /// Whether [release] was called.
  bool released = false;

  @override
  PictureView get value => _view;

  set value(PictureView view) {
    _view = view;
    notifyListeners();
  }

  @override
  void release() => released = true;
}

/// An [PictureCache] that records every acquire and hands out [FakeLease]s.
class FakeItemIconCache implements PictureCache {
  /// Every lease handed out, in order.
  final List<FakeLease> leases = [];

  /// Every `(itemId, iconLink)` pair that was acquired, in order.
  final List<(String, String?)> acquires = [];

  /// Every trader ID and portrait link acquired, in order.
  final traderAcquires = <(String, String?)>[];

  /// Every inspector quest picture requested from the cache.
  final questAcquires = <(String, String?)>[];

  /// Stored views returned without holding a lease.
  final cached = <(String, String?), PictureView>{};

  @override
  PictureView peek(String itemId, String? iconLink) =>
      cached[(itemId, iconLink)] ?? const MissingPicture();

  /// Runs inside [acquire], before the new lease is returned, like the real
  /// cache publishing to the item's other leases.
  void Function(String itemId)? onAcquire;

  /// The leases handed out for [itemId].
  List<FakeLease> leasesFor(String itemId) =>
      leases.where((l) => l.pictureId == itemId).toList();

  @override
  PictureLease acquire(String itemId, String? iconLink) {
    acquires.add((itemId, iconLink));
    onAcquire?.call(itemId);
    final lease = FakeLease(itemId);
    leases.add(lease);
    return lease;
  }

  @override
  PictureLease acquireTrader(CatalogTraderLevels trader) {
    traderAcquires.add((trader.id, trader.portraitLink));
    final lease = FakeLease(trader.id);
    leases.add(lease);
    return lease;
  }

  @override
  PictureLease acquireQuest(CatalogTask quest) {
    questAcquires.add((quest.id, quest.pictureLink));
    final lease = FakeLease(quest.id);
    leases.add(lease);
    return lease;
  }

  @override
  Future<void> open() async {}

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
