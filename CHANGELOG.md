## 0.1.0

- Initial release.
- iOS via Swift Package Manager (GooglePlaces 10.12+, iOS 16+).
- Android via Kotlin (Places SDK 4.x, minSdk 23).
- Supports Places API (New): `findAutocompletePredictions`, `fetchPlace`.
- API keys restricted by iOS bundle ID / Android package + SHA-1
  work through the native SDKs — no server proxy required.
