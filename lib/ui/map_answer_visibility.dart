/// The independent floating answers in the Map viewport.
enum MapAnswerFloat { item, review }

/// The Map's dismissed identities and the order its visible answers appeared.
///
/// This model knows nothing about prices, scans or keyboard focus nodes.
/// Callers pass an inspection only when both an item and a decision exist.
class MapAnswerVisibility {
  int? _item;
  int? _review;
  int? _dismissedItem;
  int? _dismissedReview;
  MapAnswerFloat? _newest;

  /// Whether this inspection has an answer that hasn't been dismissed.
  bool get showsItem => _item != null;

  /// Whether the current offer has a notice that hasn't been dismissed.
  bool get showsReview => _review != null;

  /// Updates the two independently visible identities.
  void update({required int? inspection, required int? offer}) {
    final item = inspection == _dismissedItem ? null : inspection;
    final review = offer == _dismissedReview ? null : offer;
    if (item != null && item != _item) _newest = MapAnswerFloat.item;
    // When both arrive together, the notice is last in the display order.
    if (review != null && review != _review) _newest = MapAnswerFloat.review;
    _item = item;
    _review = review;
  }

  /// Records a dismissal of only the shown identity, not of its item ID.
  void dismiss(MapAnswerFloat target) {
    switch (target) {
      case MapAnswerFloat.item:
        if (_item == null) return;
        _dismissedItem = _item;
        _item = null;
      case MapAnswerFloat.review:
        if (_review == null) return;
        _dismissedReview = _review;
        _review = null;
    }
  }

  /// Chooses the focused visible float, else the last visible one shown.
  /// Held keys and floats displaced by the marker bubble do not dismiss it.
  MapAnswerFloat? escapeTarget({
    MapAnswerFloat? focused,
    bool repeated = false,
    bool covered = false,
  }) {
    if (repeated || covered) return null;
    if (!showsItem) return showsReview ? MapAnswerFloat.review : null;
    if (!showsReview) return MapAnswerFloat.item;
    return focused ?? _newest;
  }
}
