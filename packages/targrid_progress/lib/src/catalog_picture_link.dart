/// Returns the accepted asset URL, or null when the picture is unavailable.
///
/// Both downloaded and stored catalog data must name an HTTPS asset on
/// `assets.tarkov.dev`, without a port, user info, query or fragment. The
/// unknown-item placeholder is not a picture.
String? acceptedCatalogPictureLink(Object? value) {
  // Uri drops an explicit default port, so require the exact raw authority.
  if (value is! String || !value.startsWith('https://assets.tarkov.dev/')) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host != 'assets.tarkov.dev' ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.path == '/unknown-item-icon.jpg') {
    return null;
  }
  return value;
}
