import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models/autocomplete_prediction.dart';
import 'models/lat_lng.dart';
import 'models/lat_lng_bounds.dart';
import 'models/place.dart';
import 'models/place_field.dart';
import 'models/places_exception.dart';

/// Client for the native Google Places SDK (iOS GMSPlacesClient /
/// Android Places SDK) backed by the **Places API (New)** product.
///
/// Unlike REST-based alternatives, this wrapper routes requests through
/// the native SDKs so API keys restricted by iOS bundle identifier or
/// Android SHA-1 fingerprint work without a server proxy.
///
/// ```dart
/// final places = FlutterPlacesSdk(dotenv.env['GOOGLE_PLACES_API_KEY']!);
/// final predictions = await places.findAutocompletePredictions('221B Baker');
/// ```
class FlutterPlacesSdk {
  FlutterPlacesSdk(this.apiKey, {@visibleForTesting MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('flutter_places_sdk');

  /// Google Cloud API key. The key must have **Places API (New)**
  /// enabled and may be restricted by iOS bundle ID / Android package
  /// name + SHA-1 fingerprint.
  final String apiKey;

  final MethodChannel _channel;
  Future<void>? _initializationFuture;

  /// Returns `true` after the first successful native initialisation.
  /// Exposed mostly for diagnostics — callers should invoke
  /// [findAutocompletePredictions] / [fetchPlace] directly; initialisation
  /// is transparent.
  Future<bool> isInitialized() async {
    final result = await _channel.invokeMethod<bool>('isInitialized');
    return result ?? false;
  }

  /// Autocomplete predictions for [query].
  ///
  /// * [countries] — restrict results to 2-letter ISO country codes
  ///   (e.g. `['US']`).
  /// * [origin] — bias ranking toward a specific point and populate the
  ///   `distanceMeters` field on each prediction.
  /// * [locationBias] — soft bias: predictions near the box rank higher.
  /// * [locationRestriction] — hard limit: only predictions inside the
  ///   box are returned.
  Future<List<AutocompletePrediction>> findAutocompletePredictions(
    String query, {
    List<String>? countries,
    LatLng? origin,
    LatLngBounds? locationBias,
    LatLngBounds? locationRestriction,
    String? sessionToken,
  }) async {
    await _ensureInitialized();
    try {
      final raw = await _channel.invokeListMethod<Object?>(
        'findAutocompletePredictions',
        <String, Object?>{
          'query': query,
          if (countries != null) 'countries': countries,
          if (origin != null) 'origin': origin.toMap(),
          if (locationBias != null) 'locationBias': locationBias.toMap(),
          if (locationRestriction != null)
            'locationRestriction': locationRestriction.toMap(),
          if (sessionToken != null) 'sessionToken': sessionToken,
        },
      );
      if (raw == null) return const [];
      return raw
          .cast<Map<Object?, Object?>>()
          .map(AutocompletePrediction.fromMap)
          .toList(growable: false);
    } on PlatformException catch (e) {
      throw PlacesException(code: e.code, message: e.message ?? '');
    }
  }

  /// Fetches details for a single place.
  ///
  /// Only the requested [fields] are populated in the returned [Place].
  /// Each field is billed separately by Google, so request exactly what
  /// the UI needs.
  Future<Place?> fetchPlace(
    String placeId, {
    required List<PlaceField> fields,
  }) async {
    await _ensureInitialized();
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'fetchPlace',
        <String, Object?>{
          'placeId': placeId,
          'fields': fields.map((f) => f.wireName).toList(growable: false),
        },
      );
      if (raw == null) return null;
      return Place.fromMap(raw);
    } on PlatformException catch (e) {
      throw PlacesException(code: e.code, message: e.message ?? '');
    }
  }

  Future<void> _ensureInitialized() {
    return _initializationFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _channel.invokeMethod<void>('initialize', {'apiKey': apiKey});
    } on PlatformException catch (e) {
      _initializationFuture = null;
      throw PlacesException(code: e.code, message: e.message ?? '');
    }
  }
}

