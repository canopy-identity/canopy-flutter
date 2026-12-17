import 'package:flutter/foundation.dart';

import '../direct_api_types.dart';
import '../errors.dart';

/// Where the sign-in form opens: [signIn], [signUp], or [link] for an emailed
/// link the app was opened with.
@immutable
sealed class CanopySignInStart {
  const CanopySignInStart();

  /// On signing in.
  static const CanopySignInStart signIn = CanopySignInStartSignIn();

  /// On signing up.
  static const CanopySignInStart signUp = CanopySignInStartSignUp();

  /// On the emailed link [url].
  static CanopySignInStart link(String url) => CanopySignInStartLink(url);
}

/// The form opens on signing in.
final class CanopySignInStartSignIn extends CanopySignInStart {
  /// On signing in.
  const CanopySignInStartSignIn();

  @override
  bool operator ==(Object other) => other is CanopySignInStartSignIn;

  @override
  int get hashCode => (CanopySignInStartSignIn).hashCode;
}

/// The form opens on signing up.
final class CanopySignInStartSignUp extends CanopySignInStart {
  /// On signing up.
  const CanopySignInStartSignUp();

  @override
  bool operator ==(Object other) => other is CanopySignInStartSignUp;

  @override
  int get hashCode => (CanopySignInStartSignUp).hashCode;
}

/// The form opens on an emailed link the app was opened with: an email
/// verification, password reset or invitation link, told apart by its path's
/// last segment (`verify-email`, `reset-password`, `accept-invite`) and read
/// from its `token` query parameter.
final class CanopySignInStartLink extends CanopySignInStart {
  /// On the link [url].
  const CanopySignInStartLink(this.url);

  /// The link as the app received it.
  final String url;

  @override
  bool operator ==(Object other) =>
      other is CanopySignInStartLink && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// How the sign-in form signs people in, beyond what the Environment sets.
@immutable
class CanopySignInOptions {
  /// Options with these values.
  const CanopySignInOptions({
    this.language,
    this.organization,
    this.returnUrl,
    this.showsCancel = false,
    this.onScreenChange,
  });

  /// The language to show when the Environment offers it; else the device's
  /// first language that it offers; else its default language.
  final String? language;

  /// Sign straight into this organization (its id), on every way in that
  /// takes one.
  final String? organization;

  /// Where a social or single sign-on sign-in comes back: one of the
  /// Environment's SSO return URLs, such as `com.example.app:/sso`. Social
  /// and single sign-on buttons are absent without it. An `https` address on
  /// a domain verified for your app (an Android App Link, an iOS universal
  /// link) is the stronger return: another app can claim a custom scheme,
  /// though not sign in with what it receives.
  final String? returnUrl;

  /// Draw a Cancel control that reports [CanopySignInOutcomeCancelled], for
  /// a form the app presents over itself.
  final bool showsCancel;

  /// Called each time the form moves to another screen.
  final void Function(CanopySignInScreen screen)? onScreenChange;
}

/// What the sign-in form reports to the app.
@immutable
sealed class CanopySignInOutcome {
  const CanopySignInOutcome();
}

/// The person is signed in. The client holds the session, so there is nothing
/// for the app to store.
final class CanopySignInOutcomeSignedIn extends CanopySignInOutcome {
  /// Signed in as [identity].
  const CanopySignInOutcomeSignedIn(this.identity, this.mfaEnrollmentPending);

  /// The signed-in person.
  final CanopyDirectIdentity identity;

  /// The end of the grace period while the Environment requires a second
  /// factor the person has not enrolled yet; else `null`.
  final String? mfaEnrollmentPending;

  @override
  bool operator ==(Object other) =>
      other is CanopySignInOutcomeSignedIn &&
      other.identity == identity &&
      other.mfaEnrollmentPending == mfaEnrollmentPending;

  @override
  int get hashCode => Object.hash(identity, mfaEnrollmentPending);
}

/// The person pressed Cancel, which the form draws only with
/// [CanopySignInOptions.showsCancel].
final class CanopySignInOutcomeCancelled extends CanopySignInOutcome {
  /// The person cancelled.
  const CanopySignInOutcomeCancelled();

  @override
  bool operator ==(Object other) => other is CanopySignInOutcomeCancelled;

  @override
  int get hashCode => (CanopySignInOutcomeCancelled).hashCode;
}

/// The form could not load its configuration, wording or look. It shows a way
/// to try again; every later refusal stays inside the form.
final class CanopySignInOutcomeFailed extends CanopySignInOutcome {
  /// The load failed with [error].
  const CanopySignInOutcomeFailed(this.error);

  /// Why the form could not load.
  final CanopyException error;
}

/// The screen the sign-in form shows.
enum CanopySignInScreen {
  /// Signing in, by password, emailed code, single sign-on or another
  /// account.
  login,

  /// Signing up.
  register,

  /// The emailed code that verifies an address before signing in.
  verifyFirst,

  /// An email verification link the app was opened with.
  verifyEmail,

  /// Asking for a password reset.
  forgotPassword,

  /// Choosing a new password.
  resetPassword,

  /// Answering a second-factor challenge.
  mfaChallenge,

  /// Setting up a second factor.
  mfaEnroll,

  /// The recovery codes of a second factor just set up.
  mfaEnrollmentCodes,

  /// Answering the sign-up fields the person still owes.
  finishProfile,

  /// An invitation link the app was opened with.
  acceptInvite,

  /// Signed in, until the app moves on.
  signedIn,
}
