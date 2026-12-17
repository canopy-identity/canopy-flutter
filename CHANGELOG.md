# Changelog

Every change to the `canopy_flutter` package that reaches an app installing it
is recorded here, in the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
style. Versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html);
while the major version is 0, a minor version may change what callers write.

Each released version's section is the body of its GitHub Release, verbatim.

## [Unreleased]

## [0.4.0] - 2026-12-17

### Changed

- The Android side now builds on `canopy-android` 0.4.0 and the iOS side on
  `canopy-ios` 0.5.0. The minimum Android and iOS versions are unchanged.
- No request follows a redirect. When Canopy's address answers with one, the
  call throws `CanopyUnreachableException`, whose `reason` names the origin
  the redirect pointed to (never its path or query). Before, a redirect was
  followed, and a request's body and headers, such as a refresh token, went
  to the address it named. A refresh that meets a redirect keeps the
  session. If your `issuer` or `baseUrl` is an address that redirects, set it
  to the final address.
- `CanopyClient.signOut()` forgets the session first. With no network the
  person is now signed out of the app; before, `signOut()` threw before
  forgetting anything and the person stayed signed in. It throws
  `CanopyUnreachableException` when the discovery document cannot be read,
  or when the revocation got no answer and the browser was closed before it
  came back on `postLogoutRedirectUri`, as the session may still stand at
  Canopy. Without a `postLogoutRedirectUri`, closing the browser is how it
  ends, so the app cannot be told whether Canopy ended the session. A
  refresh still under way when the person signs out has the refresh token
  it was issued revoked, and on `CanopyDirectClient` its session ended.
- `signOut()` on either client signs the person out even when the store
  cannot delete the session (the Keychain on iOS, the session file on
  Android): the next launch starts signed out. `signOut()` then throws
  `CanopyRefusedException` with the code `server_error` once every other
  step is done; its `description` names the store's error by its type, with
  the Keychain's status on iOS. Before, the failure was silent and the next
  launch restored the session.
- `CanopyCan` shows its `fallback` from the moment the client, the
  permission, the node, or whose session it is changes (signed in or out,
  another person, another organization) until the new answer arrives.
  Before, the child the last answer allowed stayed until then. A token
  refresh of the same person in the same organization still keeps the
  child, and its state. Nothing you write changes.

### Fixed

- A failure on the device that is not Canopy's reaches Dart as
  `server_error` named by its type alone, such as
  `Failed with java.io.IOException.`, and no longer carries its message,
  which can hold what it was reading. On iOS a Keychain failure keeps its
  status.
- `CanopyDirectClient`'s single sign-on and social sign-in are bound to the
  app that started them. Each start carries a PKCE challenge, and only the
  verifier the native client keeps with it can finish the sign-in, so
  another app that claims the same custom URL scheme and receives the
  return cannot sign in with it. Nothing you write changes. A sign-in
  started by an earlier version and still waiting for its return when the
  app updates is answered with `state_mismatch`; the person starts it
  again. The README no longer says a scheme of your own keeps the answer
  from other apps, and recommends an `https` App Link or universal link as
  the stronger return address, with the setup for each platform.
- A session that ends while a client is still opening calls `onSessionEnd`,
  and the session changes reported in that time reach `changes`, in order,
  once the client is open. Before, they were dropped.
- A `Retry-After` of more than a day is read as one day, and one that is no
  number as none. A huge value, such as `1e300`, no longer stops the app
  when the sign-in form says how many minutes to wait.
- In `CanopySignIn` and `CanopyAccount`, recovery codes and an
  authenticator app's key are hidden while the app is not active, so the
  picture the system keeps for the app switcher no longer shows them. The
  screen does not move when they are hidden, and screenshots still show
  them. On iOS the form is covered as the app enters the background, and on
  Android 13 and later Recents takes no picture of the app while one shows.
- In `CanopySignIn` and `CanopyAccount` on iOS, **Copy** puts recovery codes
  and an authenticator app's key on this device's pasteboard only, so they
  no longer reach the person's other devices through Universal Clipboard,
  and the pasteboard forgets them after ten minutes.
- `CanopyAccount` stays on the screen saying the session ended. Before, a
  request still out when it ended, such as new recovery codes, could show
  the signed-out person's account again when it answered, and keep it for
  state restoration.

## [0.3.1] - 2026-12-16

### Changed

- The Android side now builds on `canopy-android` 0.3.1 and the iOS side on
  `canopy-ios` 0.4.1. The minimum Android and iOS versions are unchanged, and
  nothing you write changes.

### Fixed

- An alert's title, its message and the message's wrapped lines are evenly
  spaced, and so are the title and description of each way to verify a
  sign-in. Before, the second text sat closer to the title than its own lines
  did to each other.
- Text in the embedded forms on iPhone is spaced as the system spaces its own
  font, at the size the reader's text size draws it, so lines are as wide and
  wrap where they do in a native app. Before, every line in the system font
  ran slightly wider, and a sentence near the edge took an extra line.
  Headings and codes keep the theme's spacing on top, and text in a serif or
  monospaced font, and every text on Android, is drawn as before.
- The account form names a new authenticator app **Authenticator app** and a
  new security key **Security key** in **Name this method**, in the language
  shown, as setting one up during sign-in does, so the person may keep the
  name or change it. A passkey's name still starts empty.
- The account form's **Discard** and **Save** stay in reach while **Profile**
  has changes to save: where the save bar's place is below the room the
  screen shows, the bar is drawn at the foot of that room, above the keyboard
  while it is up, with the focused field above it, and goes back to its place
  once the changes are saved or discarded. Where the bar would take more than
  half the room, as in landscape on a small phone, it stays in its place and
  is reached by scrolling.
- The sign-in form no longer puts focus in **Work email** when it opens the
  single sign-on step with the address already filled in, as it does when
  leaving **Email** finds an organization that signs in with single sign-on
  only. No field takes the keyboard then, so a password typed straight after
  the address is never entered, and shown, in that plain-text field.
- The embedded forms keep the field being typed in above the keyboard as the
  native forms do: its label, box and error, and the button that submits it
  when it is the last field. Where the room above the keyboard cannot hold
  all of it, as in landscape on a small phone, the box and its error stay in
  view. Focus moving to the first refused field after a submit no longer
  leaves its label at the screen's edge, and turning the phone or changing
  the text size keeps the focused field in view.
- Turning the phone no longer draws the form anew: what is typed, where it
  is scrolled and the field that has focus stay as they were.
- A tap anywhere in a text area's box, such as **What will you use it for?**,
  focuses it, not only a tap on its first line.
- A number field, such as **Seats**, opens the number pad on iOS, as the
  native form's does, rather than the full keyboard. On iOS a drag lowers the
  keyboard, since a number pad has no key that does.
- **Save your recovery codes**: the error under the box goes as soon as the
  box is ticked.
- `CanopyDirectClient`'s `listSessions`, `revokeOtherSessions`,
  `revokeAllSessions`, `listTrustedDevices` and `revokeAllTrustedDevices` are
  described as covering the person's sessions and remembered devices in the
  client's Environment, as Canopy does; their sessions in the Account's other
  Environments go on.

## [0.3.0] - 2026-12-09

### Added

- `CanopyDirectClient`, for an app that draws its own sign-in form and signs
  people in through Canopy's Direct API with a publishable key marked native.
  It reaches the Direct API client of `canopy-android` and `canopy-ios`, which
  keep the session as the hosted client's does: the refresh token never
  reaches Dart, and the access token only through `getAccessToken`. It covers
  starting and restoring a session, the Environment's configuration, words and
  theme, CAPTCHA, password, emailed-code, passkey and SSO recovery-code
  sign-in, sign-up, second-factor challenges and enrollment, profile
  completion, organizations, email verification, password reset, invitations,
  single sign-on and social sign-in, the session, and permission checks, with
  each step a `CanopySignInStep` and each failure a `CanopyException`.
- `CanopyException.signupFieldProblems`: the sign-up fields a refusal names,
  each with why it was refused.
- `CanopyException.effectiveTo`: when the access an invitation offered ended,
  as an ISO 8601 time, for an invitation refused with `invite.window_ended`.
- `CanopyDirectClient.deviceSupportsPasskeys()`: whether this device can run
  a passkey (Android 9 and later, iOS 16 and later). Show a passkey control
  only when it and `nativePasskeysAvailable` are both `true`.
- `CanopySignIn`, Canopy's sign-in form drawn as Flutter widgets in the
  app's own screen over a `CanopyDirectClient`, in the Environment's look and
  languages: password, emailed-code, passkey, social and single sign-on
  sign-in, sign-up with the Environment's own fields, email verification,
  password reset, second factors and their set-up, profile completion and
  invitations. It reports how it ended to `onOutcome`
  (`CanopySignInOutcomeSignedIn`, `CanopySignInOutcomeCancelled` or
  `CanopySignInOutcomeFailed`), opens where `CanopySignInStart` says, and
  takes `CanopySignInOptions`. It keeps its screen across rebuilds, rotation
  and the background, and with a `restorationId` across the end of the app's
  process. It works in a `MaterialApp`, a `CupertinoApp` or a `WidgetsApp`.
- `CanopyFormAppearance` and `CanopyColorPair`: the app's colors, radii, fonts
  and logo laid over the Environment's look, value by value, from the
  widget's `appearance`, then from the nearest `CanopyFormAppearanceScope`,
  which sets one for every form below it. The form never reads the app's
  Material or Cupertino theme, so it takes the same appearance in any kind of
  app; an app that wants its theme's colors fills the appearance from it.
  Light or dark follows the appearance, then the Environment, then the
  device's setting. A button's, a method row's, a link's or a heading's words
  wrap only between words: at the largest text sizes a word too wide for its
  space is drawn smaller rather than broken. A tab's label stays whole on its one
  line, drawn as much smaller as it must be to fit, never cut short.
- `CanopyFormLayout`: a form as a card, with no card, or as the width
  decides.
- `CanopyDirectClient`'s account calls, for the signed-in person's own
  account, through the Direct API client of `canopy-android` and
  `canopy-ios`: the profile (`getProfile`, `updateProfile` with the version
  read), what the account allows (`getSecurity`), the password and the email
  address, sessions and trusted devices, second factors, security keys and
  sign-in passkeys, recovery codes, step-up (`stepUpWithPasskey`,
  `stepUpWithTotp`, `stepUpWithRecoveryCode`, `stepUpWithPassword`,
  `sendStepUpEmailCode` and `stepUpWithEmailCode`, the proof held natively
  and sent with each change) and linked social accounts. Each read is a
  value class (`CanopyAccountProfile`, `CanopyAccountSecurity`,
  `CanopyAccountSessionPage`, `CanopyAccountFactor`, `CanopyTrustedDevice`
  and the rest).
- `CanopyVersionMismatchException`: a `CanopyRefusedException` with the code
  `version_mismatch`, thrown when a save is made over a record that changed
  since it was read.
- `CanopyAccount`, Canopy's account form drawn as Flutter widgets in the
  app's own screen over a signed-in `CanopyDirectClient`, in the
  Environment's look and wording: the address, the password, passkeys,
  linked social accounts, two-step verification, recovery codes, signed-in
  and trusted devices, and the profile. A change that needs fresh proof asks
  for it on the form, then carries on; a profile save sends the version read
  and, when someone else saved first, shows the current values with a
  notice. It takes `CanopyAccountOptions`, opens on the tab
  `CanopyAccountStart` names, tells `onOutcome` a `CanopyAccountOutcome`,
  reports each `CanopyAccountScreen`, and keeps its tab and the profile's
  unsaved edits through state restoration, never a password or a code.
- On Android, the system's back goes back inside `CanopySignIn` and
  `CanopyAccount` on a screen that shows a way back, doing what that link
  does: a change screen goes back to the security settings, and a sign-in
  screen with a back link goes back to signing in. An open menu closes first;
  while a request is out back does nothing, as the link does. On a screen
  with no way back, and with only Cancel, back is the app's. The iPhone's
  back is unchanged.

### Changed

- The Android side now builds on `canopy-android` 0.3.0 and the iOS side on
  `canopy-ios` 0.4.0, the releases that carry their Direct API clients. The
  minimum Android and iOS versions are unchanged. On Android, 0.3.0 adds
  AndroidX Credential Manager 1.6.0 (`androidx.credentials:credentials` and
  `androidx.credentials:credentials-play-services-auth`) to your app for the
  passkey prompts, which raises `androidx.core` to 1.15.0 and
  `androidx.tracing` to 1.2.0. On iOS, every request now carries a
  `User-Agent` naming the app, the device and the SDK, so the sessions and
  remembered devices a sign-in opens are named for the device. Nothing you
  write changes.

## [0.2.2] - 2026-12-05

### Changed

- An app compiled against API level 36 can install the plugin on Android. The
  Android side now builds on `canopy-android` 0.2.1, which asks for API level
  36 where 0.2.0 asked for 37, and the plugin itself compiles against 36. An
  app already compiling against 37 builds as before.
- The iOS side now builds on `canopy-ios` 0.3.0, which renamed the option
  behind `CanopyPrompt.none`. Nothing you write changes: `CanopyPrompt.none`
  still sends `prompt=none` on both platforms.

## [0.2.1] - 2026-12-04

### Fixed

- On iOS, a refusal's `description` reads as Canopy wrote it. The iOS side now
  builds on `canopy-ios` 0.2.2, which decodes the sign-in answer's form
  encoding: the text kept a `+` for every space ("Scope+not+allowed"). Android
  was not affected and stays on `canopy-android` 0.2.0. Nothing you write
  changes.

## [0.2.0] - 2026-12-03

### Added

- `CanopyClient`: sign people in through Canopy's hosted login and keep their
  session, from Dart, on iOS and Android. The client is the Canopy SDK for the
  platform underneath (`canopy-ios` 0.2.1, `canopy-android` 0.2.0), so the
  session, its refresh and its storage (the Keychain, the Android Keystore)
  are the native SDK's, and the refresh token and ID token never reach Dart.
  - `restoreSession()` at launch, `signIn()` (with `prompt: CanopyPrompt.login`
    to show the form even with a session in the browser, `organization:` to
    sign in to a named organization, `loginHint:` and `uiLocales:`), and
    `signOut()`.
  - `snapshot`, `getSnapshot()` and the `changes` stream: the session's status
    and its ID token claims, pushed from the native SDK as they change.
  - `onSessionEnd`, called when Canopy refuses a refresh and the session ends
    on its own.
  - `getAccessToken()` for your own API calls, refreshed first when it is about
    to expire, and `refresh()` to refresh now.
  - `checkPermission()` at a node or anywhere in the Environment,
    `checkPermissions()`, `getPermissionState()` for what is known now without
    asking, and `listPermissions()`. Checks asked in the same frame cross to
    the native SDK in one message and leave the device in one request.
  - `listOrganizations()` and `getOrganizationsState()` for an organization
    switcher.
- Failures as one exception family, `CanopyException`:
  `CanopyRefusedException` (Canopy's `code`, `status` and
  `retryAfterSeconds`, and `needsSignIn`), `CanopyUnreachableException`,
  `CanopyCancelledException` when the person closes the sign-in, and
  `CanopyUnsupportedRedirectException`.
- Widgets: `CanopyScope` hands the client down the tree; `CanopySignedIn` and
  `CanopySignedOut` show their child for that session status;
  `CanopyCan` shows its child when the person holds a permission. A rebuild
  asks nothing; the gates ask again only when the session changes.
- The example app signs a person in, shows their email, their organization,
  one permission gate and their organizations, and signs them out. Point it at
  your Environment with `--dart-define`.

## [0.1.0] - 2026-12-03

### Added

- The plugin skeleton: the `canopy_flutter` package for iOS 15 and later and
  Android 7.0 (API level 24) and later, with `canopySdkVersion` as its only
  public declaration. Its Android side depends on `canopy-android` 0.2.0, and
  its iOS side, built through Swift Package Manager only, on `canopy-ios`
  0.2.1.
