import 'lat_lng.dart';

/// Details of a single place returned by [FlutterPlacesSdk.fetchPlace].
///
/// All fields are nullable because the native SDKs only populate the
/// fields explicitly requested in the corresponding `PlaceField` list.
class Place {
  const Place({
    this.id,
    this.name,
    this.formattedAddress,
    this.latLng,
    this.types = const [],
  });

  /// Canonical Google Place ID.
  final String? id;

  /// Human-readable display name.
  final String? name;

  /// Fully-formatted single-line address.
  final String? formattedAddress;

  /// Geographic centre of the place.
  final LatLng? latLng;

  /// Business / feature types.
  final List<String> types;

  factory Place.fromMap(Map<Object?, Object?> map) => Place(
    id: map['id'] as String?,
    name: map['name'] as String?,
    formattedAddress: map['formattedAddress'] as String?,
    latLng: map['latLng'] == null
        ? null
        : LatLng.fromMap((map['latLng']! as Map).cast<Object?, Object?>()),
    types: (map['types'] as List?)?.cast<String>() ?? const [],
  );

  @override
  String toString() => 'Place($id, "$name", "$formattedAddress", $latLng)';
}
