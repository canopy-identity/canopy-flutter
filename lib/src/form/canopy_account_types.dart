import 'package:flutter/foundation.dart';

/// The screen the account form opens on.
enum CanopyAccountStart {
  /// The security settings.
  security,

  /// The profile.
  profile,
}

/// How the account form is shown, beyond what the Environment sets.
@immutable
class CanopyAccountOptions {
  /// Options with these values.
  const CanopyAccountOptions({
    this.language,
    this.initialScreen = CanopyAccountStart.security,
    this.returnUrl,
    this.onScreenChange,
  });

  /// The language to show when the Environment offers it; else the device's
  /// first language that it offers; else its default language. Emails the
  /// form sends are written in the language shown.
  final String? language;

  /// The screen the form opens on: the security settings, or the profile.
  final CanopyAccountStart initialScreen;

  /// Where linking a social account comes back: one of the Environment's SSO
  /// return URLs, such as `com.example.app:/sso`. The providers to link are
  /// absent without it. An `https` address on a domain verified for your app
  /// (an Android App Link, an iOS universal link) is the stronger return:
  /// another app can claim a custom scheme.
  final String? returnUrl;

  /// Called each time the form moves to another screen.
  final void Function(CanopyAccountScreen screen)? onScreenChange;
}

/// Why the account form stopped. The form shows that it stopped and goes
/// nowhere; the app decides where to send the person.
enum CanopyAccountOutcome {
  /// There was no session to show, or it ended while the form was open.
  sessionEnded('ended'),

  /// The person signed out everywhere, this device included.
  signedOutEverywhere('signed-out-everywhere');

  const CanopyAccountOutcome(this.rawValue);

  /// The outcome's name, as the web account form gives it.
  final String rawValue;
}

/// The screen the account form shows, by the web account form's names.
enum CanopyAccountScreen {
  /// The security settings.
  security('security'),

  /// The profile.
  profile('profile'),

  /// Changing the password.
  changePassword('change-password'),

  /// Setting a first password.
  setPassword('set-password'),

  /// Changing the address.
  changeEmail('change-email'),

  /// The code emailed to the new address.
  confirmEmail('confirm-email'),

  /// Linking a social account.
  linkAccount('link-account'),

  /// Unlinking a social account.
  unlinkAccount('unlink-account'),

  /// Proving who you are before adding a method.
  verify('verify'),

  /// Choosing a method to add.
  addMethod('add-method'),

  /// Setting up an authenticator app.
  addAuthenticator('add-authenticator'),

  /// Adding a security key.
  addSecurityKey('add-security-key'),

  /// Adding a passkey to sign in with.
  addPasskey('add-passkey'),

  /// The recovery codes, shown once.
  recoveryCodes('recovery-codes'),

  /// Removing a method.
  removeMethod('remove-method'),

  /// Making new recovery codes.
  regenerateCodes('regenerate-codes'),

  /// Confirming signing out everywhere else.
  signOutEverywhere('sign-out-everywhere'),

  /// Confirming no longer trusting any device.
  stopTrustingDevices('stop-trusting-devices'),

  /// The session ended.
  sessionEnded('session-ended'),

  /// The person signed out everywhere.
  signedOutEverywhere('signed-out-everywhere');

  const CanopyAccountScreen(this.rawValue);

  /// The screen's name, as the web account form gives it.
  final String rawValue;
}
