/// Fields that can be requested for a [Place] via
/// [FlutterPlacesSdk.fetchPlace].
///
/// Each additional field is billed separately under the Places API (New)
/// pricing, so request only what you need.
enum PlaceField {
  /// The canonical Place ID.
  id('id'),

  /// The human-readable display name.
  name('name'),

  /// The fully-formatted address string.
  address('address'),

  /// Latitude / longitude of the place.
  location('location'),

  /// Business types, e.g. `restaurant`, `street_address`.
  types('types');

  const PlaceField(this.wireName);

  /// Identifier used on the method channel — must match the enum names
  /// expected by the native plugin implementations.
  final String wireName;
}
