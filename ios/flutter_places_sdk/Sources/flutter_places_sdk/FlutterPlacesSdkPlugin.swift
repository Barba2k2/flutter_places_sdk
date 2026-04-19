import CoreLocation
import Flutter
import Foundation
import GooglePlaces
import UIKit

public class FlutterPlacesSdkPlugin: NSObject, FlutterPlugin {
  private var client: GMSPlacesClient?
  private var initialized = false

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "flutter_places_sdk",
      binaryMessenger: registrar.messenger()
    )
    let instance = FlutterPlacesSdkPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "initialize":
      handleInitialize(call: call, result: result)
    case "isInitialized":
      result(initialized)
    case "findAutocompletePredictions":
      handleAutocomplete(call: call, result: result)
    case "fetchPlace":
      handleFetchPlace(call: call, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Initialize

  private func handleInitialize(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard
      let args = call.arguments as? [String: Any],
      let apiKey = args["apiKey"] as? String
    else {
      result(FlutterError(code: "INVALID_ARGUMENTS", message: "apiKey is required", details: nil))
      return
    }

    let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
      result(FlutterError(code: "INVALID_ARGUMENTS", message: "apiKey is empty", details: nil))
      return
    }

    if !initialized {
      let didProvide = GMSPlacesClient.provideAPIKey(trimmed)
      if !didProvide {
        result(FlutterError(
          code: "INIT_ERROR",
          message: "GMSPlacesClient rejected the API key",
          details: nil
        ))
        return
      }
      client = GMSPlacesClient.shared()
      initialized = true
    }

    result(nil)
  }

  // MARK: - Autocomplete

  private func handleAutocomplete(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let client = client else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Places SDK not initialised", details: nil))
      return
    }

    guard
      let args = call.arguments as? [String: Any],
      let query = args["query"] as? String
    else {
      result(FlutterError(code: "INVALID_ARGUMENTS", message: "query is required", details: nil))
      return
    }

    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
      result([])
      return
    }

    let filter = GMSAutocompleteFilter()
    if let countries = args["countries"] as? [String], !countries.isEmpty {
      filter.countries = countries
    }
    if let biasMap = args["locationBias"] as? [String: Any],
       let region = Self.rectangularRegion(from: biasMap) {
      filter.locationBias = GMSPlaceRectangularLocationOption(region.ne, region.sw)
    }
    if let restrictMap = args["locationRestriction"] as? [String: Any],
       let region = Self.rectangularRegion(from: restrictMap) {
      filter.locationRestriction = GMSPlaceRectangularLocationOption(region.ne, region.sw)
    }
    if let origin = args["origin"] as? [String: Any],
       let lat = (origin["lat"] as? NSNumber)?.doubleValue,
       let lng = (origin["lng"] as? NSNumber)?.doubleValue {
      filter.origin = CLLocation(latitude: lat, longitude: lng)
    }

    let request = GMSAutocompleteRequest(query: trimmed)
    request.filter = filter

    client.fetchAutocompleteSuggestions(from: request) { suggestions, error in
      if let error = error {
        result(FlutterError(
          code: "AUTOCOMPLETE_ERROR",
          message: error.localizedDescription,
          details: nil
        ))
        return
      }
      let mapped: [[String: Any?]] = (suggestions ?? []).compactMap { suggestion in
        guard let placeSuggestion = suggestion.placeSuggestion else { return nil }
        let fullText = placeSuggestion.attributedFullText.string
        let primary = placeSuggestion.attributedPrimaryText.string
        let secondary = placeSuggestion.attributedSecondaryText?.string ?? ""
        var entry: [String: Any?] = [
          "placeId": placeSuggestion.placeID,
          "primaryText": primary,
          "secondaryText": secondary,
          "fullText": fullText,
          "types": placeSuggestion.types,
        ]
        if let distance = placeSuggestion.distanceMeters {
          entry["distanceMeters"] = distance.intValue
        }
        return entry
      }
      result(mapped)
    }
  }

  // MARK: - Fetch place

  private func handleFetchPlace(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let client = client else {
      result(FlutterError(code: "NOT_INITIALIZED", message: "Places SDK not initialised", details: nil))
      return
    }

    guard
      let args = call.arguments as? [String: Any],
      let placeId = args["placeId"] as? String
    else {
      result(FlutterError(code: "INVALID_ARGUMENTS", message: "placeId is required", details: nil))
      return
    }

    let wire = (args["fields"] as? [String]) ?? []
    let properties: [String] = wire.compactMap(Self.gmsProperty(for:))

    let request = GMSFetchPlaceRequest(
      placeID: placeId,
      placeProperties: properties,
      sessionToken: nil
    )

    client.fetchPlace(with: request) { place, error in
      if let error = error {
        result(FlutterError(
          code: "FETCH_PLACE_ERROR",
          message: error.localizedDescription,
          details: nil
        ))
        return
      }
      guard let place = place else {
        result(nil)
        return
      }
      var payload: [String: Any?] = [:]
      if wire.contains("id") { payload["id"] = place.placeID }
      if wire.contains("name") { payload["name"] = place.name }
      if wire.contains("address") { payload["formattedAddress"] = place.formattedAddress }
      if wire.contains("location") {
        payload["latLng"] = [
          "lat": place.coordinate.latitude,
          "lng": place.coordinate.longitude,
        ]
      }
      if wire.contains("types") { payload["types"] = place.types }
      result(payload)
    }
  }

  // MARK: - Helpers

  private struct Rectangle {
    let ne: CLLocationCoordinate2D
    let sw: CLLocationCoordinate2D
  }

  private static func rectangularRegion(from map: [String: Any]) -> Rectangle? {
    guard
      let sw = map["southwest"] as? [String: Any],
      let ne = map["northeast"] as? [String: Any],
      let swLat = (sw["lat"] as? NSNumber)?.doubleValue,
      let swLng = (sw["lng"] as? NSNumber)?.doubleValue,
      let neLat = (ne["lat"] as? NSNumber)?.doubleValue,
      let neLng = (ne["lng"] as? NSNumber)?.doubleValue
    else {
      return nil
    }
    return Rectangle(
      ne: CLLocationCoordinate2D(latitude: neLat, longitude: neLng),
      sw: CLLocationCoordinate2D(latitude: swLat, longitude: swLng)
    )
  }

  private static func gmsProperty(for wireName: String) -> String? {
    switch wireName {
    case "id": return GMSPlaceProperty.placeID.rawValue
    case "name": return GMSPlaceProperty.name.rawValue
    case "address": return GMSPlaceProperty.formattedAddress.rawValue
    case "location": return GMSPlaceProperty.coordinate.rawValue
    case "types": return GMSPlaceProperty.types.rawValue
    default: return nil
    }
  }
}
