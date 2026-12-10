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
- Dart and the native sides talk through the Pigeon channel defined in
  `pigeons/messages.dart`. Never edit a `*.g.dart`, `*.g.kt` or `*.g.swift`
  file: change the definition and run `dart run tool/generate_messages.dart`.
  CI fails when the committed files are stale.
- The session and its tokens stay in the native SDK. Never send the refresh
  token or the ID token to Dart, never log a token, and never add a cache,
  timer or request on the Dart side: the native SDK is the only source of
  answers.
- Never add code to the package that exists only for tests, such as a way to
  inject tokens. The Dart tests replace `CanopyPlatform.instance` with a fake;
  the native tests reach the native SDK through its public API.
- The iOS side is built through Swift Package Manager only. Do not add a
  CocoaPods spec: the Canopy SDK for iOS is not on CocoaPods.
- The sign-in and account forms live in `lib/src/form/`: their models (the
  `*_screen.dart`, `*_screens.dart`, `screens.dart`, `sign_in_model*.dart`
  and `account_model*.dart` files) describe each screen as blocks, and the
  views (`*_views.dart`, `screen_view.dart`) draw them, the same views for
  both forms. A piece one form names after itself is renamed to a generic
  name when the other reuses it, never copied; `form_host.dart` holds what
  both widgets do around their screens. Every
  measurement the views use comes from `stylesheet.dart` or the Environment's
  theme, read through `resolved_theme.dart`, never a number written in a
  view; the space between blocks is decided only in `screen_view.dart` and
  `block_view.dart`. Marks are drawn in code (`marks.dart`): the form ships
  no image or font.
- The form takes its look from the Environment's theme and the app's
  `CanopyFormAppearance` (the widget's, then the nearest
  `CanopyFormAppearanceScope`'s), never from the app's Material or Cupertino
  theme: its public API carries no Material or Cupertino type.
- `package:flutter/material.dart` and `package:flutter/cupertino.dart` are
  deprecated in favour of packages that would be dependencies. Only
  `field_views.dart` imports them, with `// ignore: deprecated_member_use`
  and a comment saying why: the text field, its selection handles, its
  magnifier and its copy and paste menu are Material's, because the widgets
  layer draws no handle, no magnifier and no menu on Android. The field
  supplies the Material ancestor and localizations it needs. That is the one
  rule silenced, and only on those imports; every other file in `lib/`
  imports the widgets layer only.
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
