# Canopy SDK for Flutter

The official Flutter plugin for [Canopy](https://canopy-io.com), hierarchical identity and access management for B2B SaaS, on iOS and Android.

## Status

In development, and not yet ready for production use. Versions stay below 1.0 while the SDK takes shape, and a minor version may change what callers write.

What exists today is the plugin itself: the `canopy_flutter` package, whose only public declaration is `canopySdkVersion`, with its iOS and Android sides built on Canopy's native SDKs. Signing a person in, holding their session and checking their permissions are not built yet. Version 0.1.0 on pub.dev is that skeleton.

## Requirements

- Flutter 3.50.1 or later (Dart 3.14)
- Android 7.0 (API level 24) or later, with the app compiled against API level 37 or later
- iOS 15 or later, with Swift Package Manager turned on

The plugin builds on Canopy's native SDKs, each pinned to one exact version: [canopy-android](https://central.sonatype.com/artifact/com.canopy-io/canopy-android) 0.2.0 from Maven Central, and the Swift package [canopy-ios](https://github.com/canopy-identity/canopy-ios) 0.2.1. Installing the plugin adds those, and what they depend on, to your app. The Dart package itself depends on nothing beyond the Flutter SDK.

## Installation

Add it from pub.dev, naming an exact version, since a minor version may change what callers write while the SDK is below 1.0:

```yaml
dependencies:
  canopy_flutter: 0.1.0
```

Then make the two changes below.

### Android

In `android/app/build.gradle.kts`, compile against API level 37 (the Android SDK's own requirement; it changes neither your `minSdk` nor your `targetSdk`), and set the `canopyRedirectScheme` manifest placeholder:

```kotlin
android {
    compileSdk = 37

    defaultConfig {
        // The scheme of the redirect address you register: com.example.app
        // for com.example.app:/callback.
        manifestPlaceholders["canopyRedirectScheme"] = "com.example.app"
    }
}
```

The Android SDK's manifest, merged into your app's, declares the activity that receives every address on that scheme. Your build fails at manifest merging if the placeholder is not set. Choose a scheme that is yours alone, such as your application id, so no other app receives the answer.

### iOS

The iOS side is built only through Swift Package Manager: the Canopy SDK for iOS is a Swift package and is not published to CocoaPods, so the plugin has no CocoaPods spec.

- Swift Package Manager is on by default since Flutter 3.44, so an app that has never turned it off needs nothing more. If you turned it off, turn it on again with `flutter config --enable-swift-package-manager`, and remove any `enable-swift-package-manager: false` under `flutter: config:` in your `pubspec.yaml`.
- Your app's minimum deployment target must be iOS 15.0 or later (**Minimum Deployments** on the Runner target in Xcode).

The first build fetches `canopy-ios` from GitHub; Xcode records the resolved version in your workspace's `Package.resolved`.

## Developing

```bash
flutter test
cd example && flutter build apk --debug && flutter build ios --simulator --debug
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full set of checks and releasing.

## License

MIT © Canopy IO
