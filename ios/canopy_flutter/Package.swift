// swift-tools-version: 5.9

import PackageDescription

// The iOS side of the plugin, built through Swift Package Manager only: the
// Canopy SDK for iOS is a Swift package and has no CocoaPods spec, so the
// plugin has none either (README.md, "Requirements").
let package = Package(
  name: "canopy_flutter",
  platforms: [
    // The Canopy SDK for iOS's own minimum.
    .iOS("15.0")
  ],
  products: [
    .library(name: "canopy-flutter", targets: ["canopy_flutter"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework"),
    // Exact, never a range: an app resolves the native SDK this plugin was
    // built and tested against. Raised on purpose, with a changelog entry.
    .package(url: "https://github.com/canopy-identity/canopy-ios", exact: "0.2.1"),
  ],
  targets: [
    .target(
      name: "canopy_flutter",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework"),
        .product(name: "Canopy", package: "canopy-ios"),
      ],
      resources: [
        .process("PrivacyInfo.xcprivacy")
      ]
    )
  ]
)
