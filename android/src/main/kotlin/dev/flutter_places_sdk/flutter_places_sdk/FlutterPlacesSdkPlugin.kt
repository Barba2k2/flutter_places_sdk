package dev.flutter_places_sdk.flutter_places_sdk

import com.google.android.gms.maps.model.LatLng
import com.google.android.libraries.places.api.Places
import com.google.android.libraries.places.api.model.Place
import com.google.android.libraries.places.api.model.RectangularBounds
import com.google.android.libraries.places.api.net.FetchPlaceRequest
import com.google.android.libraries.places.api.net.FindAutocompletePredictionsRequest
import com.google.android.libraries.places.api.net.PlacesClient
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class FlutterPlacesSdkPlugin : FlutterPlugin, MethodCallHandler {

    private lateinit var channel: MethodChannel
    private var applicationContext: android.content.Context? = null
    private var placesClient: PlacesClient? = null
    private var initialized = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "flutter_places_sdk")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        applicationContext = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "initialize" -> handleInitialize(call, result)
            "isInitialized" -> result.success(initialized)
            "findAutocompletePredictions" -> handleAutocomplete(call, result)
            "fetchPlace" -> handleFetchPlace(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleInitialize(call: MethodCall, result: Result) {
        val apiKey = call.argument<String>("apiKey")?.trim()
        val context = applicationContext
        if (apiKey.isNullOrEmpty()) {
            result.error("INVALID_ARGUMENTS", "apiKey is required", null)
            return
        }
        if (context == null) {
            result.error("NOT_ATTACHED", "Plugin not attached to a Flutter engine", null)
            return
        }
        try {
            if (!Places.isInitialized()) {
                Places.initializeWithNewPlacesApiEnabled(context, apiKey)
            }
            if (placesClient == null) {
                placesClient = Places.createClient(context)
            }
            initialized = true
            result.success(null)
        } catch (e: Exception) {
            result.error("INIT_ERROR", e.message ?: "Unknown initialisation error", null)
        }
    }

    private fun handleAutocomplete(call: MethodCall, result: Result) {
        val client = placesClient ?: run {
            result.error("NOT_INITIALIZED", "Places SDK not initialised", null)
            return
        }
        val query = call.argument<String>("query")?.trim()
        if (query.isNullOrEmpty()) {
            result.success(emptyList<Map<String, Any?>>())
            return
        }

        // Session tokens are managed by the SDK internally on Android — we
        // ignore any caller-provided `sessionToken` string (API parity only).
        val builder = FindAutocompletePredictionsRequest.builder().setQuery(query)
        call.argument<List<String>>("countries")?.let {
            if (it.isNotEmpty()) builder.setCountries(it)
        }
        call.argument<Map<String, Any>>("locationBias")?.let { map ->
            rectangularBounds(map)?.let { builder.setLocationBias(it) }
        }
        call.argument<Map<String, Any>>("locationRestriction")?.let { map ->
            rectangularBounds(map)?.let { builder.setLocationRestriction(it) }
        }
        call.argument<Map<String, Any>>("origin")?.let { map ->
            latLng(map)?.let { builder.setOrigin(it) }
        }

        client.findAutocompletePredictions(builder.build())
            .addOnSuccessListener { response ->
                val predictions = response?.autocompletePredictions.orEmpty().map { prediction ->
                    mapOf<String, Any?>(
                        "placeId" to prediction.placeId,
                        "primaryText" to prediction.getPrimaryText(null).toString(),
                        "secondaryText" to prediction.getSecondaryText(null).toString(),
                        "fullText" to prediction.getFullText(null).toString(),
                        "distanceMeters" to prediction.distanceMeters,
                        "types" to prediction.placeTypes.map { it.toString() },
                    )
                }
                result.success(predictions)
            }
            .addOnFailureListener { error ->
                result.error(
                    "AUTOCOMPLETE_ERROR",
                    error.message ?: "Autocomplete request failed",
                    null
                )
            }
    }

    private fun handleFetchPlace(call: MethodCall, result: Result) {
        val client = placesClient ?: run {
            result.error("NOT_INITIALIZED", "Places SDK not initialised", null)
            return
        }
        val placeId = call.argument<String>("placeId")
        val wire = call.argument<List<String>>("fields").orEmpty()
        if (placeId.isNullOrBlank()) {
            result.error("INVALID_ARGUMENTS", "placeId is required", null)
            return
        }

        val placeFields = wire.mapNotNull(::placeField)
        val request = FetchPlaceRequest.builder(placeId, placeFields).build()
        client.fetchPlace(request)
            .addOnSuccessListener { response ->
                val place = response?.place
                if (place == null) {
                    result.success(null)
                    return@addOnSuccessListener
                }
                val payload = mutableMapOf<String, Any?>()
                if (wire.contains("id")) payload["id"] = place.id
                if (wire.contains("name")) payload["name"] = place.displayName
                if (wire.contains("address")) payload["formattedAddress"] = place.formattedAddress
                if (wire.contains("location")) {
                    place.location?.let { loc ->
                        payload["latLng"] = mapOf("lat" to loc.latitude, "lng" to loc.longitude)
                    }
                }
                if (wire.contains("types")) {
                    payload["types"] = place.placeTypes?.map { it.toString() }.orEmpty()
                }
                result.success(payload)
            }
            .addOnFailureListener { error ->
                result.error(
                    "FETCH_PLACE_ERROR",
                    error.message ?: "Fetch place request failed",
                    null
                )
            }
    }

    // ─── Helpers ────────────────────────────────────────────────────────────

    private fun rectangularBounds(map: Map<String, Any>): RectangularBounds? {
        val sw = map["southwest"] as? Map<*, *> ?: return null
        val ne = map["northeast"] as? Map<*, *> ?: return null
        val swLat = (sw["lat"] as? Number)?.toDouble() ?: return null
        val swLng = (sw["lng"] as? Number)?.toDouble() ?: return null
        val neLat = (ne["lat"] as? Number)?.toDouble() ?: return null
        val neLng = (ne["lng"] as? Number)?.toDouble() ?: return null
        return RectangularBounds.newInstance(
            LatLng(swLat, swLng),
            LatLng(neLat, neLng)
        )
    }

    private fun latLng(map: Map<String, Any>): LatLng? {
        val lat = (map["lat"] as? Number)?.toDouble() ?: return null
        val lng = (map["lng"] as? Number)?.toDouble() ?: return null
        return LatLng(lat, lng)
    }

    private fun placeField(wireName: String): Place.Field? = when (wireName) {
        "id" -> Place.Field.ID
        "name" -> Place.Field.DISPLAY_NAME
        "address" -> Place.Field.FORMATTED_ADDRESS
        "location" -> Place.Field.LOCATION
        "types" -> Place.Field.TYPES
        else -> null
    }
}
