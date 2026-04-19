/// A geographic coordinate pair expressed in decimal degrees (WGS-84).
///
/// Mirrors `com.google.android.gms.maps.model.LatLng` on Android and
/// `CLLocationCoordinate2D` on iOS.
class LatLng {
  const LatLng({required this.lat, required this.lng});

  final double lat;
  final double lng;

  Map<String, dynamic> toMap() => {'lat': lat, 'lng': lng};

  factory LatLng.fromMap(Map<Object?, Object?> map) => LatLng(
    lat: (map['lat'] as num).toDouble(),
    lng: (map['lng'] as num).toDouble(),
  );

  @override
  String toString() => 'LatLng($lat, $lng)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LatLng && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}
