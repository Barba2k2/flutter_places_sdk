/// A single autocomplete suggestion returned by
/// [FlutterPlacesSdk.findAutocompletePredictions].
class AutocompletePrediction {
  const AutocompletePrediction({
    required this.placeId,
    required this.primaryText,
    required this.secondaryText,
    required this.fullText,
    this.distanceMeters,
    this.types = const [],
  });

  /// Stable Google Place ID — use it with
  /// [FlutterPlacesSdk.fetchPlace] to retrieve full details.
  final String placeId;

  /// Bold top line, e.g. street + number.
  final String primaryText;

  /// Muted bottom line, e.g. city + region.
  final String secondaryText;

  /// Combined single-line description.
  final String fullText;

  /// Straight-line distance in metres from `origin`, if provided in the
  /// request. `null` when the request did not set an origin.
  final int? distanceMeters;

  /// Place type tags, e.g. `street_address`, `route`, `locality`.
  final List<String> types;

  factory AutocompletePrediction.fromMap(Map<Object?, Object?> map) =>
      AutocompletePrediction(
        placeId: map['placeId'] as String,
        primaryText: (map['primaryText'] as String?) ?? '',
        secondaryText: (map['secondaryText'] as String?) ?? '',
        fullText: (map['fullText'] as String?) ?? '',
        distanceMeters: (map['distanceMeters'] as num?)?.toInt(),
        types: (map['types'] as List?)?.cast<String>() ?? const [],
      );

  @override
  String toString() =>
      'AutocompletePrediction($placeId, "$primaryText" / "$secondaryText")';
}
