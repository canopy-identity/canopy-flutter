# Contributing

Run every check before every push, not the pieces: CI runs the same commands
(`.github/workflows/ci.yml`), and skipping one locally is how a pull request
goes red on the first run.

```bash
flutter pub get --directory example --enforce-lockfile
flutter pub get
dart run tool/generate_messages.dart
git diff --exit-code -- lib/src/messages.g.dart android/src/main/kotlin/com/canopyio/flutter/Messages.g.kt ios/canopy_flutter/Sources/canopy_flutter/Messages.g.swift
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
dart pub publish --dry-run
(cd example && flutter build apk --debug)
(cd example/android && ./gradlew :canopy_flutter:testDebugUnitTest)
(cd example && flutter build ios --simulator --debug --config-only -t integration_test/plugin_test.dart --dart-define=XCODE_TEST_RUNNER=true)
(cd example/ios && xcodebuild test -workspace Runner.xcworkspace -scheme Runner -destination 'platform=iOS Simulator,id=<simulator id>' -parallel-testing-enabled NO -only-testing:RunnerTests)
(cd example && flutter test integration_test -d <emulator id>)
```

CI runs every line but the last: the integration tests on an Android emulator
run locally only, since GitHub's runners would need an emulator action and
hardware acceleration this workflow does not set up. It runs the Android
lines and the iOS lines as two jobs side by side, and skips both for a pull
request that changes only Markdown or the license. The iOS lines need a
booted iOS simulator (`xcrun simctl boot <simulator id>`) and the last line a
running Android emulator (`adb devices` names it); `flutter devices` lists
both. Neither needs a Canopy server. Shut both down afterwards
(`xcrun simctl shutdown <simulator id>`, `adb emu kill`) and stop Gradle
(`./gradlew --stop` in `example/android`).

The two iOS lines are one build. The first writes the settings Xcode builds
the example app from, with the integration tests as the app's entry point,
and builds nothing. `xcodebuild test` then builds the app once and runs both
the native unit tests and the integration tests: Xcode starts the app, the
integration tests run inside it, and `example/ios/RunnerTests/IntegrationTests.m`
reports each one as a test of its own. `--dart-define=XCODE_TEST_RUNNER=true`
tells the integration tests they run that way: Xcode's test runner turns the
simulator's accessibility on as a run starts, and the first test waits for
that. Any later `flutter run` or `flutter build` in `example` points the app
back at `lib/main.dart`.

The checks need Flutter 3.50.1 exactly, the release CI pins. The Android build
needs a JDK 17 or later (`JAVA_HOME`; the one bundled with Android Studio
works) and the Android SDK (`ANDROID_HOME`) with the Android 36 platform
installed. Flutter writes `example/android/local.properties` and the Gradle
wrapper scripts on the first build; git ignores them. The iOS build needs
Xcode 26.6; Swift Package Manager fetches the Canopy SDK for iOS from
`github.com/canopy-identity/canopy-ios`.

`dart format .` fixes what the formatting check reports.

`flutter analyze` fails on any issue it reports, an info included: a
package's warnings become every app's warnings. It covers the example app as
well, which takes its rules from the package's `analysis_options.yaml`.

`dart pub publish --dry-run` exits non-zero on any warning, and also warns
about uncommitted changes to tracked files, so run it on a clean tree.

## The tests

- `flutter test` runs the Dart unit and widget tests in `test/`, against a
  fake platform (`test/support/fake_platform.dart`) that stands in for the
  native side. They prove what the Dart side sends and how it reads what comes
  back: the calls, the errors, the change stream, and that the checks one
  frame asks for cross in one message, for `CanopyClient` and
  `CanopyDirectClient` alike.
- The sign-in form's tests are in `test/form/`. The model's tests describe
  every screen from the Environment's configuration and words. The widget
  tests in `test/form/views/` draw each of the form's states
  (`test/support/form_catalog.dart`) and find every heading, field, button,
  link and line by its words or the name a screen reader hears; a dozen
  representative states again dark, right to left, with an app's brand, at
  twice the text size, on a narrow phone and with no card; and the menu, the
  actions row, the keyboard, the look's precedence, the three kinds of app,
  restoration and the hand-offs to the system. They compare no images: the
  screen snapshots below do, and are run by hand.
- The native unit tests prove that one message's checks leave the device in
  one evaluate request: Android in `android/src/test/`, run through the
  example's Gradle build; iOS in `example/ios/RunnerTests/`, run by
  `xcodebuild`. Each hands the real native SDK a stored session and an issuer
  on a loopback server, and counts the requests. The stored session is written
  in the native SDK's own storage format, which is not a published contract:
  when a native SDK changes it, these tests fail first, and are updated with
  the pin.
- The native unit tests also prove the Direct API side of the channel: each
  call of `DirectCalls`, on a real `CanopyDirectClient` made through its
  public constructor, crosses as the message Dart reads, and a failure as the
  channel error Dart reads (`DirectBridgeTest` and `DirectAccountBridgeTest`
  on Android, `DirectBridgeTests` and `DirectAccountBridgeTests` on iOS). They replay Canopy's Direct API conformance
  cases through the same calls, against a loopback server that checks each
  request and answers with the recorded response (`DirectConformanceTest` on
  Android, `DirectConformanceTests` on iOS). A case the bridge cannot reach is
  skipped with its reason: a capability the client lacks (cookies, a web
  form, a passkey ceremony, which runs through the platform's authenticator),
  or a clock the public constructor does not let a test
  move. On Android the tests run on the JVM, which cannot write the
  Keystore-sealed store that keeps a sign-in's pending `state` and the
  remembered device, and which drops the body of a 401 answer to a request
  that sends one, so the cases that need either are skipped there and run on
  iOS. The JVM also refuses a `PATCH`, so saving the profile is proved on
  Android by the integration tests.
- The native unit tests also prove the form's side of the channel: the
  device's formats for a language's numbers, days and lists
  (`FormHostTest` on Android, `FormHostTests` on iOS), and on Android that a
  copied value is marked with the system's own sensitive key.
- `example/integration_test/` runs the plugin on a device (through Xcode's
  test runner on iOS, `flutter test` on Android), against the native
  SDK, with no Canopy server: the plugin registers, a session restores as
  signed out, a check while signed out, an issuer that cannot be reached and
  one that refuses, and the change stream; and for the Direct API client,
  starting with nothing stored, a base URL that cannot be reached, a refused
  sign-up carrying its fields, and a sign-in, against a server on the
  device's loopback; and for the sign-in form, the device's formats, a
  link no app opens and a value copied to the clipboard.

## The screen snapshots

The screen snapshots draw every state the catalogs list
(`test/support/form_catalog.dart`, `test/support/account_catalog.dart`, and
the loading and failed-load states) with the real widgets, through the same
host as the form widgets, and compare each with its approved image, pixel by
pixel. Each state is drawn on a screen 375 wide and 667 tall at twice the
pixels, or as tall as its content where it scrolls further, five ways
(`SnapshotVariant` in `test/snapshots/screen_snapshots.dart`):

- `light` and `dark`;
- `largest-text`: light at the largest text size;
- `rtl`: light, with both forms' wording set right to left;
- `brand`: light, in a customized Environment's look, the theme and logo in
  the snapshots repository's `fixtures` folder.

Each is drawn in two looks:

- `flutter-android`: by the test renderer on this computer, as on an Android
  phone, at twice the text size for `largest-text`. The renderer has no
  system fonts, so the form's are drawn in fonts the Flutter SDK ships: the
  sans serif and the serif in Roboto, the monospace in Roboto Mono
  (`test/snapshots/flutter_android.dart`).
- `flutter-ios`: by the engine on an iPhone SE (3rd generation) simulator,
  in the phone's own fonts, with the simulator set to the largest
  accessibility text size (`example/integration_test/flutter_ios.dart`). It
  uses a simulator named `Canopy Snapshots` on the runtime the selected Xcode
  carries, and creates it when there is none.

`flutter test` runs neither: they live outside its `_test.dart` files and are
run by hand, and neither is in the published package.

The approved images live in their own repository,
[canopy-mobile-snapshots](https://github.com/canopy-identity/canopy-mobile-snapshots),
under `flutter-android/<variant>/<group>/<state>.png` and
`flutter-ios/<variant>/<group>/<state>.png`, and `test/snapshots/pin` names
the commit of it this repository is checked against:

```bash
test/snapshots/snapshots.sh check                  # both looks
test/snapshots/snapshots.sh check flutter-android  # one
```

A state that differs, a state with no approved image and an approved image of
no state each fail the check, named `<look>/<variant>/<group>/<state>` with
what differed. The drawn image, the approved one and their difference are
written to `build/snapshots/failures/<look>`, in the same `<variant>/<group>/`
layout, and each look's full output to `build/snapshots/<look>.log`.

To accept a changed image, or a new state's:

1. Draw every state into a checkout of the snapshots repository:
   `test/snapshots/snapshots.sh record <path to canopy-mobile-snapshots>`.
   It replaces the `flutter-android` and `flutter-ios` folders, so a removed
   state's images go with them, and writes `rendered-with.txt` in each.
2. Open a pull request there with the changed images.
3. Set `test/snapshots/pin` to that commit in the same pull request here.

`CANOPY_SNAPSHOTS_REFERENCE=<path> test/snapshots/snapshots.sh check` checks
against a local checkout instead of the pinned commit. When the approved images
were drawn with another Flutter or simulator runtime (`rendered-with.txt`),
`check` says so: text and controls differ between them, so check and record
with the versions that file names.

## The conformance cases

`test/resources/direct-conformance.json` holds Canopy's Direct API
conformance cases, the bundle the native SDKs replay. It is copied, never
edited by hand, from the `canopy-android` release the plugin builds on, and
copied again whenever that pin is raised:

```bash
cp <canopy-android checkout at the pinned tag>/canopy/src/test/resources/direct-conformance.json test/resources/
```

`canopy-ios` keeps the same file at
`Tests/CanopyTests/Resources/direct-conformance.json`; the two are identical
for releases built from the same Canopy API. The Android tests read it from
the test classpath (`android/build.gradle.kts` adds the directory), and the
iOS tests from its path in the checkout. It is not published:
`test/resources/.pubignore` names it, so `dart pub publish --dry-run` lists
no `direct-conformance.json` among the package's files.

## The channel

Dart and the native sides talk through one typed channel generated by
[Pigeon](https://pub.dev/packages/pigeon) from `pigeons/messages.dart`. The
generated files are committed:

- `lib/src/messages.g.dart`
- `android/src/main/kotlin/com/canopyio/flutter/Messages.g.kt`
- `ios/canopy_flutter/Sources/canopy_flutter/Messages.g.swift`

Never edit them by hand. Change `pigeons/messages.dart` and run
`dart run tool/generate_messages.dart`, which runs Pigeon and then removes the
generated Dart file's import of `package:meta`, so the published package keeps
no dependency beyond the Flutter SDK. The check list above regenerates the
files and fails when they differ from what is committed.

Pigeon is a development dependency pinned to one exact version, because its
output changes between releases; raising it regenerates the files in the same
pull request.

## Dependencies

The Dart package depends on nothing beyond the Flutter SDK. Anything it
depends on is resolved into every app that installs it, so a dependency is
added on purpose, or not at all. Development dependencies (`dev_dependencies`)
are not resolved into apps.

Each native side depends on Canopy's native SDK for its platform, pinned to
one exact version, never a range:

- Android: `com.canopy-io:canopy-android` in `android/build.gradle.kts`, from
  Maven Central.
- iOS: the Swift package `canopy-ios` in `ios/canopy_flutter/Package.swift`.

Raising either is its own pull request, with an entry under "Unreleased" in
`CHANGELOG.md`, and a change to the requirements in `README.md` if the native
SDK's own requirements moved. Each native plugin class names its SDK, so a
version that does not resolve fails the build.

The iOS side is built through Swift Package Manager only; there is no CocoaPods
spec, because the Canopy SDK for iOS is not published to CocoaPods.

The example app commits its `pubspec.lock` and its `Package.resolved` files,
as an application does; the package commits no lock file.

## Branches

Feature pull requests go into `development`. A release is a pull request from
`development` into `main`, merged with a merge commit, never a squash.

## Releasing

The SDK is published to pub.dev as `canopy_flutter`, by the verified publisher
`canopy-io.com`. A version is a plain `MAJOR.MINOR.PATCH` with no `v` prefix,
the same string for the tag, the GitHub Release and the pub.dev version, and
stays below 1.0 until the SDK is declared stable.

1. **Every pull request that changes what an app sees adds an entry under
   "Unreleased" in `CHANGELOG.md`.** Write it for someone deciding whether to
   take the version: what they gain, and whether anything they write changes.
2. **Prepare the release on a branch off `development`.** Set `version` in
   `pubspec.yaml` and `canopySdkVersion` in `lib/src/version.dart` to the new
   version (a patch when additive, a minor when a caller's code must change;
   `flutter test` fails when the two differ), and rename the "Unreleased"
   heading to `## [X.Y.Z] - YYYY-MM-DD` with a new empty "Unreleased" above it.
   Merge it into `development`.
3. **Open a `release:` pull request from `development` into `main` and merge
   it with a merge commit.**
4. **Walk the sandbox on the candidate before tagging.** In the `canopy`
   repository, Claude walks `runbooks/journeys/flutter_sandbox_test.md` Parts 0 to
   12 ("Agent walk" in that file says how), with the sandbox resolving a checkout of the merge commit on `main` (its Part 0 says how),
   and records the result with its screenshots on the release's OPS ticket.
   A failure is fixed by pull request and the walk repeated. Nothing is
   tagged until the walk passes: it is the only check that runs this SDK on
   a device.
5. **Tag the merge commit on `main` and push the tag:**

   ```bash
   git fetch origin
   git tag X.Y.Z origin/main
   git push origin X.Y.Z
   ```

The **Release** workflow (`.github/workflows/release.yml`) then runs every CI
check on the tagged commit, refuses the tag unless it is on `main`, equals the
version in `pubspec.yaml` and `canopySdkVersion`, and has a non-empty section
in `CHANGELOG.md`, publishes the package to pub.dev, and creates a GitHub
Release whose notes are that section.

Publishing to pub.dev is the irreversible step: once a version is published it
can never be replaced or deleted, and apps resolve it from then on. A mistake
in a published version is fixed only by publishing the next one. Everything
that can refuse a release therefore runs before the publish step, and none of
it can be skipped.

The repository's **Protect version tags** ruleset refuses to move or delete a
version tag, for everyone, so a tag always names the commit its version was
published from.

If the workflow refuses a tag before publishing, nothing was published, but
the tag is still there. A repository owner turns the **Protect version tags**
ruleset off (Settings, Rules, Rulesets), deletes the tag
(`git push origin :refs/tags/X.Y.Z` and `git tag -d X.Y.Z`), and turns the
ruleset back on. Then fix the cause on `main` by pull request and tag again.

If it failed after publishing, re-run it from the Actions tab: a version
already on pub.dev is not published again, and an existing GitHub Release is
left as it is.

The **Protect main and development** ruleset refuses to delete or force-push
either branch.

### How the release workflow publishes

pub.dev's
[automated publishing from GitHub Actions](https://dart.dev/tools/pub/automated-publishing):
the publish job asks GitHub for a short-lived OIDC token, and pub.dev accepts it
only from this repository, for a tag matching the package's tag pattern, in the
GitHub environment `pub.dev`. No pub.dev credential is stored in the repository
or its secrets. The job is the Dart team's reusable workflow
(`dart-lang/setup-dart/.github/workflows/publish.yml`), pinned to a release.

The package's settings on pub.dev (the **Admin** tab, **Automated
publishing**):

| Setting                                 | Value                              |
| --------------------------------------- | ---------------------------------- |
| Enable publishing from GitHub Actions   | on                                 |
| Repository                              | `canopy-identity/canopy-flutter`   |
| Tag pattern                             | `{{version}}`                      |
| Require GitHub Actions environment      | on                                 |
| Environment                             | `pub.dev`                          |

The repository's `pub.dev` environment (Settings, Environments) admits only
version tags matching `[0-9]*.[0-9]*.[0-9]*`, so no branch or other workflow
can publish.

### First release

pub.dev automates publishing only for a package that already exists, and a new
package cannot be published straight to a verified publisher. The owner
therefore publishes the first version by hand, then hands the package to the
publisher and turns on automated publishing. Once, for 0.1.0:

1. Merge the `release:` pull request into `main` as in step 3 above, but do
   not tag yet.
2. On a clean checkout of `main` with Flutter 3.50.1, run every check in the
   list at the top of this file, then publish:

   ```bash
   git switch main && git pull --ff-only
   dart pub publish
   ```

   `dart pub publish` opens a browser to sign in to pub.dev with a Google
   Account the first time; that account becomes the package's only uploader.
   Read the summary it prints and confirm with `y`.
3. Transfer the package to the publisher: sign in to pub.dev with that Google
   Account (it must also be an admin of the `canopy-io.com` publisher), open
   `https://pub.dev/packages/canopy_flutter/admin`, enter `canopy-io.com` as
   the publisher and click **Transfer to Publisher**. This cannot be undone.
4. On the same **Admin** tab, under **Automated publishing**, set the values
   in the table above and save.
5. In the repository, create the GitHub environment `pub.dev` (Settings,
   Environments) and restrict its deployment tags to `[0-9]*.[0-9]*.[0-9]*`.
6. Tag the merge commit on `main` and push the tag, as in step 4 above. The
   Release workflow finds 0.1.0 already on pub.dev, does not publish it again,
   and creates the GitHub Release.

From 0.1.1 or 0.2.0 on, every release is the four steps under "Releasing".

### After a release

- The Releases page shows the version, with its changelog section as the body.
- `https://pub.dev/packages/canopy_flutter` lists the version under the
  `canopy-io.com` publisher, and `flutter pub add canopy_flutter` resolves it.
