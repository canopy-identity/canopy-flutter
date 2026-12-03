# Canopy SDK for Flutter

The official Flutter plugin for [Canopy](https://canopy-io.com), hierarchical identity and access management for B2B SaaS, on iOS and Android.

## Status

In development, and not yet ready for production use. Versions stay below 1.0 while the SDK takes shape, and a minor version may change what callers write.

## What it does

`CanopyClient` signs a person in to your app through Canopy's hosted login and holds their session. Underneath, it is Canopy's native SDK for the platform: [canopy-ios](https://github.com/canopy-identity/canopy-ios) on iOS and [canopy-android](https://central.sonatype.com/artifact/com.canopy-io/canopy-android) on Android. Everything below is what those SDKs do; the plugin carries it to Dart.

- **Sign-in** opens the hosted pages in the system browser sheet on iOS and a Custom Tab on Android, as a public OAuth client with PKCE: no client secret ships in the app. The answer's `state` and the ID token's issuer, audience, nonce and expiry are checked before anything is kept.
- **The session** is kept by the native SDK: in the Keychain on iOS, and on Android in a file in the app's private, no-backup storage, encrypted under a key held in the Android Keystore. The access token is refreshed when it is within 60 seconds of expiring, and the session ends on its own only when Canopy refuses a refresh; `onSessionEnd` tells you when it does.
- **Tokens stay native.** Dart receives the access token only when you ask for it with `getAccessToken()`. The refresh token and the ID token never leave the native SDK; Dart sees the ID token's claims.
- **Sign-out** forgets the session, revokes its refresh token, and ends the person's Canopy session in the browser, so the next sign-in asks for them again.
- **Permission checks** answer whether the person holds a permission, at a node or anywhere, from the access token when it can say and otherwise from Canopy's API. The checks one frame asks for cross to the native SDK in one message, and the native SDK sends them in one request. The plugin keeps no cache and runs no timer of its own: what the native SDK holds is the answer. Checks decide what a screen shows; your API still authorizes every request.
- **Organizations** lists the organizations the person belongs to, for a switcher; signing in again with one switches to it.

## Requirements

- Flutter 3.50.1 or later (Dart 3.14)
- Android 7.0 (API level 24) or later, with the app compiled against API level 37 or later
- iOS 15 or later, with Swift Package Manager turned on

The plugin builds on Canopy's native SDKs, each pinned to one exact version: canopy-android 0.2.0 from Maven Central, and the Swift package canopy-ios 0.2.1. Installing the plugin adds those, and what they depend on, to your app. The Dart package itself depends on nothing beyond the Flutter SDK.

## Installation

Add it from pub.dev, naming an exact version, since a minor version may change what callers write while the SDK is below 1.0:

```yaml
dependencies:
  canopy_flutter: 0.2.0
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

The Android SDK's manifest, merged into your app's, declares the activity that receives every address on that scheme. Your build fails at manifest merging if the placeholder is not set. Choose a scheme that is yours alone, such as your application id, so no other app receives the answer. To redirect through an `https` App Link instead, follow [the Android SDK's README](https://github.com/canopy-identity/canopy-android#redirecting-through-an-app-link).

### iOS

The iOS side is built only through Swift Package Manager: the Canopy SDK for iOS is a Swift package and is not published to CocoaPods, so the plugin has no CocoaPods spec.

- Swift Package Manager is on by default since Flutter 3.44, so an app that has never turned it off needs nothing more. If you turned it off, turn it on again with `flutter config --enable-swift-package-manager`, and remove any `enable-swift-package-manager: false` under `flutter: config:` in your `pubspec.yaml`.
- Your app's minimum deployment target must be iOS 15.0 or later (**Minimum Deployments** on the Runner target in Xcode).

A private-use scheme redirect needs no registration on iOS: the browser sheet receives the answer itself. The first build fetches `canopy-ios` from GitHub; Xcode records the resolved version in your workspace's `Package.resolved`.

## Usage

Register a public OAuth client in the Developer Console with your redirect address, then create one client for the app and hand it down the tree:

```dart
import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final canopy = CanopyClient(
    issuer: 'https://<your auth domain>/environments/<environment-id>',
    clientId: '<client-id>',
    redirectUri: 'com.example.app:/callback',
    postLogoutRedirectUri: 'com.example.app:/signed-out',
    onSessionEnd: (error) {
      // The session ended on its own: show the sign-in screen.
    },
  );

  runApp(CanopyScope(client: canopy, child: const App()));
}
```

Create it once, for the life of the app: each `CanopyClient` opens the native client for its configuration, and two Dart clients with the same configuration share one native client and one session.

Then:

```dart
final canopy = CanopyScope.of(context);

// At launch: read the session kept from the last run.
await canopy.restoreSession();

// Sign in. Throws CanopyCancelledException if the person closes the sheet.
try {
  await canopy.signIn();
} on CanopyCancelledException {
  // Show the sign-in button again.
}

// Show the form even when the browser holds a session, or sign in to an
// organization; signing in again with another organization switches to it.
await canopy.signIn(prompt: CanopyPrompt.login);
await canopy.signIn(organization: '<organization-id>');

// Call your API with a current access token; null when nobody is signed in.
final token = await canopy.getAccessToken();

// Decide what to show.
final canEdit = await canopy.checkPermission(
  'projects.edit',
  nodeId: '<node-id>',
);

// Re-render when the session or an answer changes. `snapshot` is the latest
// the native SDK reported; `changes` yields each new one.
canopy.changes.listen((snapshot) {
  print(snapshot.status);
  print(snapshot.claims?.email);
});

await canopy.signOut();
```

`getPermissionState` and `getOrganizationsState` answer at once from what the native SDK holds, without asking Canopy, for rendering between changes. `listOrganizations` asks for the organizations when none are held.

## Widgets

```dart
CanopySignedOut(child: SignInButton()),
CanopySignedIn(
  child: CanopyCan(
    permission: 'projects.edit',
    nodeId: project.nodeId,
    fallback: const Text('Read only'),
    child: EditButton(project: project),
  ),
),
```

- `CanopyScope` hands the client to the widgets below it; `CanopyScope.of(context)` reads it.
- `CanopySignedIn` and `CanopySignedOut` show their `child` while the session has that status, and their `fallback` (nothing, by default) otherwise, including while the session is still being read. They ask the native side nothing.
- `CanopyCan` shows its `child` once the person is known to hold the permission, and its `fallback` before that and when they do not, or when the check failed. It asks when it is first built, when its permission or node changes, and when the session changes; a rebuild asks nothing. Every gate built in the same frame crosses to the native SDK in one message.

## Errors

Every failure is a `CanopyException`, carrying the same error codes as Canopy's other SDKs:

- `CanopyRefusedException`: Canopy answered and refused, or the client refused what it was handed. Branch on `code`: an OAuth `error` (`invalid_grant`, `login_required`), the API's `error.code` (`request.rate_limited`), or the client's own (`state_mismatch`, `invalid_token`, `invalid_issuer`, `server_error`, `session_changed`). `status` and `retryAfterSeconds` come from the response. `needsSignIn` is true when the person has to sign in through the hosted pages.
- `CanopyUnreachableException`: no answer could be read. `url` names what was asked.
- `CanopyCancelledException`: the person closed the sign-in without finishing. Nothing changed.
- `CanopyUnsupportedRedirectException`: the redirect or post-logout address cannot receive an answer on this platform (an `http` address on Android, for example).

## The example app

[`example/`](example) signs a person in, shows their email and organization, one permission gate and their organizations, and signs them out. Point it at your Environment:

```bash
cd example
flutter run \
  --dart-define=CANOPY_ISSUER=https://<your auth domain>/environments/<environment-id> \
  --dart-define=CANOPY_CLIENT_ID=<client-id> \
  --dart-define=CANOPY_PERMISSION=<a permission key>
```

Register `com.canopyio.flutter.example:/callback` as a redirect address and `com.canopyio.flutter.example:/signed-out` as a post-logout redirect address on the client, or pass your own with `CANOPY_REDIRECT_URI` and `CANOPY_POST_LOGOUT_REDIRECT_URI` (on Android, the scheme must match `canopyRedirectScheme` in `example/android/app/build.gradle.kts`). The example allows plain `http` to `localhost` only, so it can reach a Canopy API on the development machine; your app should not.

## Developing

```bash
flutter test
cd example && flutter test integration_test
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full set of checks, regenerating the channel code, and releasing.

## License

MIT © Canopy IO
