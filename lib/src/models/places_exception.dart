/// Thrown by [FlutterPlacesSdk] when the native Places SDK surfaces an
/// error (invalid API key, network failure, not-initialised, etc).
class PlacesException implements Exception {
  const PlacesException({required this.code, required this.message});

  /// Short error identifier propagated from the native layer, e.g.
  /// `NOT_INITIALIZED`, `API_ERROR`, `AUTOCOMPLETE_ERROR`.
  final String code;

  /// Human-readable message from the native SDK. May contain
  /// SDK-specific details useful for debugging but not for end users.
  final String message;

  @override
  String toString() => 'PlacesException($code): $message';
}
