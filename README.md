# Canopy SDK for Flutter

Sign people in to a Flutter app on iOS and Android with [Canopy](https://canopy-io.com), through Canopy's hosted login in the system browser, over Canopy's native SDKs, and decide what each screen shows from the person's permissions.

## Which package

- **A native iPhone app:** the [iOS SDK](https://github.com/canopy-identity/canopy-ios), the Swift package `Canopy`.
- **A native Android app:** the [Android SDK](https://github.com/canopy-identity/canopy-android), `com.canopy-io:canopy-android`.
- **A Flutter app:** this package, `canopy_flutter`, which is built on the iOS and Android SDKs.
- **A web app:** [`@canopy-io/browser`](https://www.npmjs.com/package/@canopy-io/browser), whose README names the package for each kind of web app.

## Install

Add it from pub.dev at an exact version, in your `pubspec.yaml`:

```yaml
dependencies:
  canopy_flutter: 0.4.0
```

Flutter 3.50.1 or later (Dart 3.14); Android 7.0 (API level 24) or later, with the app compiled against API level 36 or later and built with Kotlin 2.3 or later; and iOS 15 or later, with Swift Package Manager turned on. The plugin pins each native SDK to one exact version, `canopy-android` 0.4.0 and `canopy-ios` 0.5.0, and installing it adds those to your app. On Android that brings in what `canopy-android` depends on, among them AndroidX Credential Manager 1.6.0 (`androidx.credentials:credentials` and `androidx.credentials:credentials-play-services-auth`) for the passkey prompts, which raises `androidx.core` to 1.15.0; [its `runtime-dependencies.txt`](https://github.com/canopy-identity/canopy-android/blob/0.4.0/canopy/runtime-dependencies.txt) lists every module. The Dart package itself depends on nothing beyond the Flutter SDK.

### Android

In `android/app/build.gradle.kts`, compile against API level 36 or later (the Android SDK's own requirement; it changes neither your `minSdk` nor your `targetSdk`), and name the scheme of your redirect address in the `canopyRedirectScheme` manifest placeholder:

```kotlin
android {
    compileSdk = 36

    defaultConfig {
        // The scheme of the redirect address you register: com.example.app
        // for com.example.app:/callback.
        manifestPlaceholders["canopyRedirectScheme"] = "com.example.app"
    }
}
```

The Android SDK's manifest, merged into your app's, declares the activity that receives every address on that scheme, and your build fails at manifest merging if the placeholder is not set. Use a scheme in your own reverse-domain form, such as your application id. It does not keep the answer from other apps: another app can declare the same scheme ([Return addresses](#return-addresses) says what that means and what is stronger).

### iOS

The plugin is built through Swift Package Manager only: the iOS SDK is a Swift package and is not published to CocoaPods.

- Swift Package Manager is on unless you turned it off. If you did, turn it on again with `flutter config --enable-swift-package-manager`, and remove any `enable-swift-package-manager: false` under `flutter: config:` in your `pubspec.yaml`.
- Your app's minimum deployment target must be iOS 15.0 or later (**Minimum Deployments** on the Runner target in Xcode).

A private-use scheme needs no registration on iOS: the browser sheet receives the answer itself. An `https` address on a domain associated with your app works too, on iOS 17.4 and later ([Return addresses](#return-addresses)). The first build fetches `canopy-ios` from GitHub.

### Return addresses

The address the browser comes back to, Hosted Login's `redirectUri` and the Direct API's `returnUrl` (single sign-on, social sign-in and linking a social account, in `CanopySignIn`, `CanopyAccount` and `CanopyDirectClient`), is either a private-use scheme or an `https` address.

- **A private-use scheme**, such as `com.example.app:/sso`, needs only the setup above. Neither Android nor iOS reserves a scheme for one app: another app on the device can declare the same scheme and receive the answer. Each sign-in is bound to the app that started it with PKCE, Hosted Login's and the Direct API's single sign-on and social sign-in alike: the address the browser opens carries a `code_challenge`, and only the verifier the native SDK keeps with the sign-in's `state` redeems the return. Another app that receives the return cannot sign in with it, though it can keep it from reaching your app. Linking a social account needs no challenge: its code is claimed only with the signed-in person's own session.
- **An `https` address on a domain verified for your app**, an App Link on Android and a universal link on iOS, cannot be claimed by another app, so it is the stronger return address. Register it as you would the scheme (the client's **Redirect URIs**, or the Environment's SSO return URLs), then verify it on each platform.

The address the person comes back to carries a single-use token. `signInWithSso`, `signInWithSocial` and `linkSocialAccount`, and the forms, receive it inside the browser sheet or Custom Tab and finish the sign-in themselves; an app that opens `ssoSignInUrl`, `socialSignInUrl` or `socialLinkUrl` itself passes the address it is opened with to `start(url:)` and never logs it.

**Android.** Verify your app for the host with [Digital Asset Links](https://developer.android.com/training/app-links/verify-android-applinks) (`https://app.example.com/.well-known/assetlinks.json`), and add the address to the Android SDK's redirect activity in `android/app/src/main/AndroidManifest.xml`; keep `canopyRedirectScheme` set to your application id:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">
    <application>
        <activity
            android:name="com.canopyio.CanopyRedirectActivity"
            tools:node="merge">
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data
                    android:scheme="https"
                    android:host="app.example.com"
                    android:path="/sso" />
            </intent-filter>
        </activity>
    </application>
</manifest>
```

[The Android SDK's README](https://github.com/canopy-identity/canopy-android#redirecting-through-an-app-link) has the same for Hosted Login's redirect.

**iOS.** The browser sheet ends on an `https` address on iOS 17.4 and later only. Before 17.4 a sign-in with an `https` return throws `CanopyUnsupportedRedirectException` without opening the sheet, so an app that runs on earlier versions keeps a private-use scheme for them. Add the domain to the Runner target's **Associated Domains** (**Signing & Capabilities** in Xcode), which writes `ios/Runner/Runner.entitlements`:

```xml
<key>com.apple.developer.associated-domains</key>
<array>
    <string>webcredentials:app.example.com</string>
    <string>applinks:app.example.com</string>
</array>
```

and serve `https://app.example.com/.well-known/apple-app-site-association` naming the app by its Team ID and bundle identifier:

```json
{
  "webcredentials": { "apps": ["ABCDE12345.com.example.app"] },
  "applinks": {
    "details": [
      { "appIDs": ["ABCDE12345.com.example.app"], "components": [{ "/": "/sso" }] }
    ]
  }
}
```

## Hosted Login

The person signs in on Canopy's hosted pages in the system browser, the browser sheet on iOS and a Custom Tab on Android, and comes back to your app. The app is a **public** OAuth client: it has a client ID and nothing else to keep, PKCE binds each sign-in to the app that started it, and the answer's `state` and the ID token's issuer, audience, nonce and expiry are checked before anything is kept. The session stays with the native SDK: in the Keychain on iOS, and on Android in the app's private, no-backup storage, encrypted under a key held in the Android Keystore. Dart receives the access token only when you ask for it with `getAccessToken()`; the refresh token and the ID token never leave the native SDK, and Dart sees the ID token's claims.

**Setup**

1. In the Developer Console, open **Access Control → Integrations → OAuth Clients** and click **Register OAuth Client**. Set **Client Type** to **Public**, give the client a **Name**, add your redirect address under **Redirect URIs** with **Add URI**, and click **Register**. Copy the **Client ID** the dialog shows; a public client has no secret.
2. Click the client's row to open its **OAuth Client Details** drawer, click **Edit client**, add your sign-out address under **Post-logout redirect URLs** with **Add URL**, and click **Save Changes**.
3. The drawer's **Credentials** show the **Issuer** to configure the app with. The native SDK reads every other endpoint from its discovery document.

Each address is matched exactly. Use a private-use scheme in reverse-domain form, such as `com.example.app:/callback` and `com.example.app:/signed-out`, whose scheme is the Android `canopyRedirectScheme` placeholder; the scheme takes letters, digits, `+`, `-` and `.` only, so leave an underscore out of it.

**Example**

Create one client for the life of the app and hand it down the tree in a `CanopyScope`:

```dart
import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final canopy = CanopyClient(
    issuer: 'https://auth.canopy-io.com/environments/<environment_id>',
    clientId: '<public client_id>',
    redirectUri: 'com.example.app:/callback',
    postLogoutRedirectUri: 'com.example.app:/signed-out',
    onSessionEnd: (error) {
      // The session ended on its own: show the sign-in screen.
    },
  );

  runApp(CanopyScope(client: canopy, child: const App()));
}
```

Then, below the scope:

```dart
final canopy = CanopyScope.of(context);

// At launch: read the session kept from the last run.
await canopy.restoreSession();

// From your sign-in button.
try {
  await canopy.signIn();
} on CanopyCancelledException {
  // The person closed the browser: show the sign-in button again.
}

// From your sign-out button.
await canopy.signOut();
```

Each `CanopyClient` opens the native client for its configuration, and two Dart clients with the same configuration share one native client and one session.

## API

**Client** (`CanopyClient`)

- `issuer` is the Environment's issuer, or your custom auth domain once one is active. It must be the address Canopy answers on: no request follows a redirect (see Errors). `clientId` is the public client's **Client ID**. `redirectUri` and `postLogoutRedirectUri` are addresses registered on the client; without a `postLogoutRedirectUri`, the person closes Canopy's signed-out page themselves.
- `scopes` is `openid`, `profile` and `email` when left out, and each must be registered on the client. Ask for `permissions` too once the client holds it (it is added to a client's scopes through the API), so the access token can answer permission checks itself.
- `onSessionEnd` is called once each time the session ends on its own: Canopy refused a refresh (the session's lifetime ran out or it was revoked) or answered one with tokens that fail their checks. A refresh that could not finish (no answer, a server fault, a rate limit) ends nothing.
- `CanopyScope.of(context)` reads the client anywhere below the scope.

**Session**

- `restoreSession()` reads the session kept from the last run. Until it, or the first call that needs a token, has read the store, the session's status is `loading`.
- `signIn()` opens the hosted sign-in. On iOS the system first asks the person to allow your app to use the sign-in host to sign in, naming both, and the browser sheet then opens over the app; on Android a Custom Tab opens over the app. Either closes by itself once the person has signed in. A sign-in replaces any session held.
- `signOut()` forgets the session, revokes its refresh token, then opens Canopy's end-session page in the browser, so the next sign-in asks for the person again. It comes back to the app by itself on `postLogoutRedirectUri`. The session is forgotten first, so the person is signed out of the app even with no network, and it stays forgotten whatever fails after. `signOut()` throws `CanopyUnreachableException` when the discovery document cannot be read, or when the revocation got no answer and the browser was closed before it came back on `postLogoutRedirectUri`: the session may still stand at Canopy. Without a `postLogoutRedirectUri`, closing the browser is how it ends, so the app cannot be told whether Canopy ended the session. A sign-in that finishes after a sign-out keeps nothing, and a refresh still under way keeps nothing and has the refresh token it was issued revoked.
- When the store cannot delete the session (the Keychain on iOS, the session file on Android), `signOut()` still signs the person out: the next launch starts signed out. It throws `CanopyRefusedException` with the code `server_error` once every other step is done. Its `description` names the store's error by its type, with the Keychain's status on iOS. `CanopyDirectClient.signOut()` does the same.
- `getAccessToken()` returns a current access token for your own API, or `null` when nobody is signed in. It is refreshed when a call needs one that is about to expire, not on a timer. A refresh that could not finish throws its error and keeps the session, so the next call tries again. Never log the token. `refresh()` trades the refresh token for new tokens now.
- `snapshot` is the latest session the native SDK reported, and `getSnapshot()` asks for it now: its `status` (`loading`, `signedIn` or `signedOut`), the ID token's `claims` while signed in, and the `error` that ended the last sign-in or the session. The `changes` stream carries the session each time it, a permission answer or the organizations change, so read what you render again when it emits.

```dart
canopy.changes.listen((snapshot) {
  // snapshot.status is loading, signedIn or signedOut, and
  // snapshot.claims?.email names the person who is signed in.
});

final token = await canopy.getAccessToken();
```

**Claims**

- `getClaims()` reads the ID token's claims (`email`, `name`, `organizationId` and the rest), and `getAccessTokenClaims()` the access token's (`permissions`, `organizationId`, `organizationPermissions` and the rest), for display and gating only.

**Organizations**

- `listOrganizations()` returns the organizations the signed-in person belongs to, for an organization switcher: each `CanopyOrganization` carries its `id`, `name` and `slug` and the person's `roles` there. The native SDK reads it once and holds it like a check, until the token is refreshed, the organization changes or the person signs out. `getOrganizationsState()` says what is held without asking.
- To switch, sign in again with the organization's id: the browser opens again, and the answer replaces the session with one acting in that organization.

```dart
final organizations = await canopy.listOrganizations();

// Switch to the organization the person picked.
await canopy.signIn(organization: organization.id);
```

**Sign-in options** (`signIn`)

- `prompt: CanopyPrompt.login` shows the form even when the browser holds a Canopy session.
- `prompt: CanopyPrompt.none` shows no sign-in page: it answers at once from the browser's Canopy session, or fails with an error whose `needsSignIn` is true, as it always does when an `organization` is given too.
- `organization` signs straight into an organization, by its id. `loginHint` is an email address to put in the form. `uiLocales` is the languages to show the hosted pages in, most preferred first (`"es fr"`).

```dart
await canopy.signIn(prompt: CanopyPrompt.login);
```

## Permissions

```dart
final canEdit = await canopy.checkPermission(
  'projects.edit',
  nodeId: project.nodeId,
);

// What the native SDK holds now, without asking Canopy.
final state = await canopy.getPermissionState(
  'projects.edit',
  nodeId: project.nodeId,
);
```

- `checkPermission(permission, nodeId:)` answers whether the signed-in person holds a permission at a node, walking its ancestors, or anywhere in the Environment without a node. `checkPermissions(checks)` asks several at once and answers in their order. With nobody signed in the answer is `false`.
- `getPermissionState(permission, nodeId:)` says what the native SDK holds without asking Canopy: `CanopyPermissionLoading`, `CanopyPermissionAllowed`, `CanopyPermissionDenied` or `CanopyPermissionFailed`. Show a gated control only when it is allowed.
- `listPermissions()` lists every key the person holds anywhere.

**How the checks are sent.** The plugin keeps no cache and runs no timer of its own: what the native SDK holds is the answer. The checks one frame asks for cross to the native SDK in one message, and the same check asked twice in it crosses once. The native SDK answers what it can from the access token at once, with no request: with the `permissions` scope the token carries what the person holds anywhere and, in a session inside an organization, what they hold at that organization. The rest go to Canopy's API, and the checks asked within 8 milliseconds of the first go together, up to 100 checks a request. Each answer is held until the access token is refreshed, the organization changes or the person signs out, a check already held is never sent again, and nothing is asked again on a timer. A failed check is held for 30 seconds, or longer when the answer's `Retry-After` asks for longer.

**A lazy list asks for its rows in one call.** A `ListView.builder` builds its rows as they scroll into view, on different frames, so rows that each ask for themselves cross in separate messages and can send a request each. When the list's data arrives, ask for every row with one `checkPermissions` call. A `CanopyCan` in each row then finds its answer held by the native SDK, and nothing more goes to Canopy.

```dart
final answers = await canopy.checkPermissions([
  for (final project in projects)
    CanopyPermissionCheck('projects.edit', nodeId: project.nodeId),
]);
```

These checks decide what a screen shows. Your API still verifies the access token and authorizes every request it receives.

## Widgets

The widgets read the client from the `CanopyScope` above them:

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

- `CanopySignedIn` and `CanopySignedOut` show their `child` while the session has that status, and their `fallback` (nothing, unless you give one) otherwise, including while the session is still being read. They ask the native side nothing.
- `CanopyCan` shows its `child` once the person is known to hold the permission, and its `fallback` before that, when they do not, and when the check failed. It asks when it is first built, when its permission or node changes, and each time the client's `changes` stream emits, and those asks are answered from what the native SDK holds. When the client, the permission, the node, or whose session it is (signed in or out, the person, the organization) changes, it shows the `fallback` until the new answer; a token refresh of the same person in the same organization keeps the `child`, and its state, while it asks again. A rebuild asks nothing, and every gate built in the same frame crosses to the native SDK in one message.

## Sign-in form

`CanopySignIn` is Canopy's sign-in form drawn as Flutter widgets in your own screen, in the Environment's look, over a `CanopyDirectClient`. It signs people in by password, emailed code, passkey, social and single sign-on, signs them up with the Environment's own fields, verifies their address, resets their password, asks for and sets up second factors, and accepts invitations, as the Environment allows each, in the Environment's languages. It draws its own background, scrolls, keeps its content clear of the system's bars and above the keyboard, and never closes itself: it tells `onOutcome` how it ended. On Android, on a screen that shows a way back to signing in, such as resetting a password, the system's back goes back to signing in as that link does; on any other screen, and with only Cancel, back is the app's, as it is on the iPhone.

```dart
import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/widgets.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key, required this.client, required this.onDone});

  final CanopyDirectClient client;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => CanopySignIn(
    client: client,
    restorationId: 'sign-in',
    options: const CanopySignInOptions(
      // One of the Environment's SSO return URLs. Without it the social and
      // single sign-on buttons are absent. An https App Link or universal
      // link is the stronger return (see Return addresses).
      returnUrl: 'com.example.app:/sso',
    ),
    onOutcome: (outcome) {
      switch (outcome) {
        case CanopySignInOutcomeSignedIn():
          onDone();
        case CanopySignInOutcomeCancelled():
        case CanopySignInOutcomeFailed():
          break;
      }
    },
  );
}
```

- `start` opens the form on sign-in (`CanopySignInStart.signIn`, the default), on sign-up (`CanopySignInStart.signUp`), or on the screen an emailed link leads to (`CanopySignInStart.link(url)`: email verification, a password reset or an invitation). A new `start` opens the form there anew.
- `options` sets the `language` to show where the Environment offers it (else the device's first language it offers, else its default), an `organization` to sign straight into, the `returnUrl`, `showsCancel` for a form the app presents over itself, and `onScreenChange`, told each screen the form moves to.
- `onOutcome` is told `CanopySignInOutcomeSignedIn` with the signed-in `identity` (the client already holds the session, so there is nothing to store), `CanopySignInOutcomeCancelled` after **Cancel**, or `CanopySignInOutcomeFailed` with the `error` when the form could not load. The form keeps showing a way to try again after a failed load, and every other refusal stays inside the form.
- `layout` is `CanopyFormLayout.automatic` (a card centred on the background, edge to edge below the Environment's breakpoint, as the hosted pages draw it), `CanopyFormLayout.card` (the card at every width) or `CanopyFormLayout.bare` (no card, for a form inside a frame of your own). Set `avoidsInsets: false` where your screen already keeps the form clear of the system's bars and the keyboard.
- The form keeps its screen, and what was typed, as the app rebuilds it, as the device turns and while the app is in the background. With a `restorationId`, under an app that restores its state (`restorationScopeId` on its `MaterialApp`, `CupertinoApp` or `WidgetsApp`), it also opens on the same screen, with the address and names typed, after the system ended the app's process. A password or a code is never kept.
- It works in a `MaterialApp`, a `CupertinoApp` or a bare `WidgetsApp`, and supplies what its text fields need where the app does not.

**Its look.** The Environment's branding sets the form's colors, fonts, radii, card and logo. `CanopyFormAppearance` lays your own over them: `colorScheme` (light, dark or the system's), `accent` (the button, links and focus ring), `buttonText`, `background`, `surface`, `text` (each a `CanopyColorPair` of a light and a dark color), `controlRadius`, `cardRadius`, `headingFontFamily`, `bodyFontFamily` and `logo`. Pass one to a single form as `appearance`, or set one for every form below a `CanopyFormAppearanceScope`. Each value is taken from the widget's `appearance` first, then from the nearest scope's, then from the Environment. The form never reads your app's theme: to draw it in your theme's colors, fill the appearance from your theme yourself.

```dart
import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/material.dart';

final light = ThemeData(colorSchemeSeed: Colors.teal);
final dark = ThemeData(
  colorSchemeSeed: Colors.teal,
  brightness: Brightness.dark,
);

MaterialApp(
  theme: light,
  darkTheme: dark,
  // Every sign-in form in the app, in your theme's colors.
  builder: (context, child) => CanopyFormAppearanceScope(
    appearance: CanopyFormAppearance(
      accent: CanopyColorPair(
        light: light.colorScheme.primary,
        dark: dark.colorScheme.primary,
      ),
      controlRadius: 8,
    ),
    child: child!,
  ),
  home: const HomeScreen(),
);
```

The form is drawn dark or light by the appearance's `colorScheme` (`system` follows the device even where the Environment fixes a scheme), else the Environment's fixed scheme, else the device's setting.

**What it hands to the system.** **Copy** puts a value on the clipboard: on Android marked sensitive, so the system does not show it in its preview, and on iOS on this device's pasteboard only, never on the person's other devices through Universal Clipboard, and the pasteboard forgets it after ten minutes: time to paste the codes into a password manager, or to switch to the authenticator app and type the key. On Android the system decides how long it stays: an app cannot read or reliably clear the clipboard once the person has left it. **Open authenticator app** opens the authenticator that takes the set-up link, and **Save or share** opens the share sheet. Lists, numbers and dates are written as the form's language writes them, by the device's own formatters.

**Secrets on the screen.** Recovery codes and an authenticator app's key fade out, in the same place, while the app is not active, and come back when the person returns, so the picture the system keeps for its app switcher does not show them. On iOS the form is also covered as the app enters the background, before iOS takes that picture, since the faded frame may not have reached the screen by then. On Android 13 and later Recents takes no picture of the app while one shows (`Activity.setRecentsScreenshotEnabled`), and takes them again once it is gone; on Android 12 and earlier the fade is all there is, and Recents may keep a picture taken before it was drawn. A screenshot or a screen recording the person makes still shows them.

**Accessibility.** Every control is named and announced as its kind, refusals are announced as they appear, the form follows the device's text size and mirrors in a right-to-left language, the fields carry autofill hints (addresses, new and current passwords, one-time codes from SMS or email), and Return moves to the next field or sends the screen.

## Account form

`CanopyAccount` is Canopy's account form drawn as Flutter widgets in your own screen, in the Environment's look and wording, for the person signed in on a `CanopyDirectClient`. Its **Security** tab manages the address, the password, passkeys, linked social accounts, two-step verification (authenticator apps, security keys and recovery codes), signed-in devices and trusted devices; its **Profile** tab edits the name and the Environment's own profile fields. A change that needs fresh proof asks for it on the form, with the person's passkey, authenticator, recovery code, password or an emailed code, then carries on. It draws its own background, scrolls, keeps its content clear of the system's bars and above the keyboard, and never closes itself: it tells `onOutcome` when there is no session to show. On Android, on a change screen the system's back goes back to the security settings, as **Back to Security settings** does; on the tabs, back is the app's, as it is on the iPhone.

```dart
import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/widgets.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.client, required this.onSignedOut});

  final CanopyDirectClient client;
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) => CanopyAccount(
    client: client,
    restorationId: 'account',
    options: const CanopyAccountOptions(
      // One of the Environment's SSO return URLs. Without it, linking a
      // social account is absent. An https App Link or universal link is the
      // stronger return (see Return addresses).
      returnUrl: 'com.example.app:/sso',
    ),
    onOutcome: (outcome) => onSignedOut(),
  );
}
```

- `options` sets the `language` to show where the Environment offers it (a new one shows the form's words in it, on the screen it is on), the tab it opens on (`initialScreen`: `CanopyAccountStart.security`, the default, or `CanopyAccountStart.profile`), the `returnUrl` linking comes back to, and `onScreenChange`, told each `CanopyAccountScreen` the form moves to.
- `onOutcome` is told, once, `CanopyAccountOutcome.sessionEnded` when there is no session, or it ends while the form is open, and `CanopyAccountOutcome.signedOutEverywhere` after **Sign out everywhere else** with **Sign out this device too** ticked. The form then shows that the person is signed out; the app moves on.
- A profile save sends the `version` it read. When someone else saved first, the form shows the current values with a notice saying so, and nothing is overwritten.
- Adding a passkey or a security key runs the system's own prompt. Both are absent where the device cannot run a passkey (`deviceSupportsPasskeys()`) or the Environment has native passkeys off.
- On a phone, a new address is confirmed by a code emailed to it; an authenticator is set up with **Open authenticator app** and a key to copy, with no QR code; new recovery codes offer **Copy** and **Save or share**. The codes and the key are kept out of the app switcher and copied as on the sign-in form.
- Once the session has ended, the form stays on the screen that says so: an answer to a request still out, such as new recovery codes or a refusal, changes nothing shown and nothing saved for restoration.
- `appearance`, `CanopyFormAppearanceScope`, `layout` and `avoidsInsets` work as they do for `CanopySignIn`.
- The form keeps its screen, and what was typed, as the app rebuilds it, as the device turns and while the app is in the background. With a `restorationId`, under an app that restores its state, it also opens on the same tab, with the profile's unsaved edits, after the system ended the app's process. A change screen reopens on the **Security** tab, as the proof it was opened behind is not kept, and a password or a code is never kept. Taken out of the tree for good, the form drops the proof the client holds.
- It works in a `MaterialApp`, a `CupertinoApp` or a bare `WidgetsApp`, and supplies what its text fields need where the app does not.

## Account

A signed-in `CanopyDirectClient` also manages the person's own account, through the Direct API client of `canopy-android` and `canopy-ios`. A call made while nobody is signed in throws `login_required` and sends nothing.

- **Profile.** `getProfile()` reads the name, address, profile answers and `version`. `updateProfile(version: ...)` saves only what it is given (a `null` answer clears that field) and throws `CanopyVersionMismatchException` when the profile changed since it was read: read it again and show the new values.
- **Security.** `getSecurity()` says what the person can do: add a second factor or a sign-in passkey, set or change a password, change the address, and which proofs a step-up takes (`stepUpProofs`). `changePassword`, `setPassword`, `requestEmailChange` and `confirmEmailChange` change the sign-in.
- **Sessions and devices.** `listSessions(page: ..., take: ...)`, `revokeSession(id)`, `revokeOtherSessions()` (it returns how many ended), `revokeAllSessions()` (it ends this one too), `listTrustedDevices()`, `revokeTrustedDevice(id)` and `revokeAllTrustedDevices()`.
- **Second factors and passkeys.** `listMfaFactors()`, `startTotpEnrollment()` then `verifyTotpEnrollment(...)`, `addSecurityKey(label: ...)`, `addSignInPasskey(label: ...)`, `removeMfaFactor(id: ...)` and `regenerateRecoveryCodes()`. The passkey prompt is the system's own.
- **Step-up.** A change that needs fresh proof throws `mfa.step_up_required`. Prove it with `stepUpWithPasskey()`, `stepUpWithTotp(code)`, `stepUpWithRecoveryCode(code)`, `stepUpWithPassword(password)`, or `sendStepUpEmailCode()` then `stepUpWithEmailCode(code)`, and make the change again: the native client holds the proof until `expiresAt` and sends it with each change. `hasStepUp()` says whether one is held, and `clearStepUp()` forgets it.
- **Linked accounts.** `listLinkedAccounts()`, `linkSocialAccount(provider: ..., returnUrl: ...)` (the browser opens over the app, as for social sign-in), and `unlinkSocialAccount(id: ...)`.

```dart
final profile = await client.getProfile();

try {
  await client.updateProfile(firstName: 'Ada', version: profile.version);
} on CanopyVersionMismatchException {
  // Someone else saved first: read the profile again.
}
```

## Errors

Every failure is a `CanopyException`, carrying the same error codes as Canopy's other SDKs. Branch on `code`, never on a message.

- `CanopyRefusedException`: Canopy answered and refused, or the client refused what it was handed. `code` is an OAuth error (`invalid_grant`, `login_required`), the API's error code (`request.rate_limited`), or the client's own (`state_mismatch`, `invalid_token`, `invalid_issuer`, `server_error`, `session_changed`). `status` and `retryAfterSeconds` come from the response (a wait longer than a day is read as a day), and `needsSignIn` is true when the person has to sign in through the hosted pages: show your sign-in button rather than trying again silently. `CanopyVersionMismatchException` is the refusal of a save made over a record that changed since it was read (`version_mismatch`).
- `CanopyUnreachableException`: no answer could be read. `url` names what was asked. No request follows a redirect: when the address answers with one, `reason` names the origin it pointed to, never its path or query. Set `issuer` or `baseUrl` to that final address.
- `CanopyCancelledException`: the person closed the sign-in without finishing. Nothing changed.
- `CanopyUnsupportedRedirectException`: the redirect or sign-out address cannot receive an answer on this platform, such as an `http` address on Android.

## Learn more

- [Native & Mobile Apps](https://canopy-io.com/docs/authentication/native-apps#flutter)
- [SDKs and Libraries](https://canopy-io.com/docs/sdks-and-libraries)
- [Canopy SDK for iOS](https://github.com/canopy-identity/canopy-ios) and [Canopy SDK for Android](https://github.com/canopy-identity/canopy-android), the native SDKs underneath

## Contributing

```bash
flutter test
cd example && flutter test integration_test
```

[CONTRIBUTING.md](CONTRIBUTING.md) has the full set of checks, regenerating the channel code, and releasing.

**The example app.** [`example/`](example) signs a person in, shows their email and organization, one permission gate and their organizations, and signs them out. Point it at your Environment:

```bash
cd example
flutter run \
  --dart-define=CANOPY_ISSUER=https://auth.canopy-io.com/environments/<environment_id> \
  --dart-define=CANOPY_CLIENT_ID=<public client_id> \
  --dart-define=CANOPY_PERMISSION=<a permission key>
```

Register `com.canopyio.flutter.example:/callback` as a redirect address and `com.canopyio.flutter.example:/signed-out` as a post-logout redirect address on the client, or pass your own with `CANOPY_REDIRECT_URI` and `CANOPY_POST_LOGOUT_REDIRECT_URI` (on Android, the scheme must match `canopyRedirectScheme` in `example/android/app/build.gradle.kts`). The example's application id on Android is `com.canopyio.flutter.example`, and its bundle identifier on iOS is `com.canopy-io.flutter.example`: an `https` return address's `assetlinks.json` and `apple-app-site-association` name it by those.

## License

MIT © Canopy IO
