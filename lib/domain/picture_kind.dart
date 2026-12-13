/// The catalog record that supplies a picture.
enum PictureKind {
  /// An item's icon. Its filename form predates the shared picture cache.
  itemIcon(256 * 1024, ''),

  /// A trader portrait from the mode catalog.
  traderPortrait(256 * 1024, 'trader-'),

  /// A quest picture from the mode catalog.
  questPicture(256 * 1024, 'quest-');

  const PictureKind(this.maxBytes, this.filePrefix);

  /// The maximum decoded HTTP body in bytes for this picture kind.
  final int maxBytes;

  /// The prefix used before the two hashed filename segments.
  final String filePrefix;
}

/// The identity shared by a picture's leases, cache rows and requests.
typedef PictureKey = ({PictureKind kind, String id});
