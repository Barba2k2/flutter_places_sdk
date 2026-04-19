import 'lat_lng.dart';

/// A rectangular geographic region, used to bias or restrict autocomplete
/// predictions to a specific area of the map.
class LatLngBounds {
  const LatLngBounds({required this.southwest, required this.northeast});

  final LatLng southwest;
  final LatLng northeast;

  Map<String, dynamic> toMap() => {
    'southwest': southwest.toMap(),
    'northeast': northeast.toMap(),
  };

  @override
  String toString() => 'LatLngBounds($southwest, $northeast)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LatLngBounds &&
          other.southwest == southwest &&
          other.northeast == northeast;

  @override
  int get hashCode => Object.hash(southwest, northeast);
}
