/// Flutter plugin for the native Google Places SDK — iOS & Android —
/// backed by the **Places API (New)** product in Google Cloud.
///
/// Works with API keys restricted by iOS bundle identifier or Android
/// package name + SHA-1 fingerprint, unlike REST-based clients which
/// cannot carry platform attestation.
library;

export 'src/flutter_places_sdk.dart';
export 'src/models/autocomplete_prediction.dart';
export 'src/models/lat_lng.dart';
export 'src/models/lat_lng_bounds.dart';
export 'src/models/place.dart';
export 'src/models/place_field.dart';
export 'src/models/places_exception.dart';
