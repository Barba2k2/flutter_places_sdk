// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
  name: "flutter_places_sdk",
  platforms: [.iOS("16.0")],
  products: [
    .library(name: "flutter-places-sdk", targets: ["flutter_places_sdk"]),
  ],
  dependencies: [
    .package(
      url: "https://github.com/googlemaps/ios-places-sdk.git",
      from: "10.12.0"
    ),
  ],
  targets: [
    .target(
      name: "flutter_places_sdk",
      dependencies: [
        .product(name: "GooglePlaces", package: "ios-places-sdk"),
      ]
    ),
  ]
)
