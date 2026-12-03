# AGENTS.md

Guidance for AI coding agents.

## Working in this repository

- One Flutter plugin package, `canopy_flutter`, at the repository root, for
  iOS and Android, with its example app in `example/`. `CONTRIBUTING.md`
  covers the checks and releasing. Run every check it lists before calling a
  change done.
- The Dart package depends on nothing beyond the Flutter SDK. Never add a
  dependency without asking.
- Each native side depends on Canopy's native SDK at one exact version:
  `com.canopy-io:canopy-android` in `android/build.gradle.kts`, and the Swift
  package `canopy-ios` in `ios/canopy_flutter/Package.swift`. Never use a
  range, `latest` or `+`, and never raise either without asking.
- The iOS side is built through Swift Package Manager only. Do not add a
  CocoaPods spec: the Canopy SDK for iOS is not on CocoaPods.
- Formatting is `dart format`; CI runs
  `dart format --output=none --set-exit-if-changed .`. `flutter analyze` fails
  on any issue, an info included; fix the cause rather than silencing a rule.
- Every tool version CI uses is pinned exactly (Flutter, Xcode, the JDK, every
  action); a published package's own dependencies use caret ranges, as pub
  expects.
- Every change that reaches an app installing the SDK adds an entry under
  "Unreleased" in `CHANGELOG.md`.
- `version` in `pubspec.yaml` and `canopySdkVersion` in `lib/src/version.dart`
  are the released version and the version published to pub.dev; they change
  together, only when a release is prepared. A test fails when they differ, and
  the release workflow refuses a tag that differs from either.
