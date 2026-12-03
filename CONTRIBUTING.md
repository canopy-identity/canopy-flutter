# Contributing

Run every check before every push, not the pieces: CI runs the same steps in
the same order (`.github/workflows/ci.yml`), and skipping one locally is how a
pull request goes red on the first run.

```bash
flutter pub get --directory example --enforce-lockfile
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
dart pub publish --dry-run
(cd example && flutter build apk --debug)
(cd example && flutter build ios --simulator --debug)
```

The checks need Flutter 3.50.1 exactly, the release CI pins. The Android build
needs a JDK 17 or later (`JAVA_HOME`; the one bundled with Android Studio
works) and the Android SDK (`ANDROID_HOME`) with the Android 37 platform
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
4. **Tag the merge commit on `main` and push the tag:**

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
