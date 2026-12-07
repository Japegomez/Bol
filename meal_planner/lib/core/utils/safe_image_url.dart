/// Validation for image references that other users can store in the database.
///
/// `recipes.photo_url` and `profiles.avatar_url` are user-writable text. Only
/// storage paths (signed by the app) and Google profile pictures imported at
/// sign-in are legitimate. Any other absolute URL would make this device
/// contact an arbitrary host (IP leak, tracking), so it is never fetched.
library;

final RegExp _googleAvatarHost = RegExp(
  r'^[a-z0-9-]+\.googleusercontent\.com$',
);

/// True when [value] looks like an absolute URL (any scheme) rather than a
/// storage object path.
bool looksLikeAbsoluteUrl(String value) =>
    RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(value);

/// Returns [value] only if it is an `https` URL on a trusted avatar host.
String? allowedExternalAvatarUrl(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https') return null;
  return _googleAvatarHost.hasMatch(uri.host.toLowerCase()) ? value : null;
}
