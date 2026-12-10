import 'package:flutter/foundation.dart';

import 'direct_api_types.dart';
import 'errors.dart';
import 'messages.g.dart';
import 'types.dart';

/// Where a sign-in stands after a call of `CanopyDirectClient` that answers
/// one. Times are as the API sends them: ISO 8601 strings in UTC.
@immutable
sealed class CanopySignInStep {
  const CanopySignInStep();
}

/// A session is open.
final class CanopySignedInStep extends CanopySignInStep {
  /// A session opened for [identity].
  const CanopySignedInStep({
    required this.identity,
    this.mfaEnrollmentPending,
    this.recoveryCodes,
    this.deviceRemembered,
  });

  /// The signed-in person.
  final CanopyDirectIdentity identity;

  /// The end of the grace period, while the Environment requires a second
  /// factor the person has not enrolled yet; else `null`.
  final String? mfaEnrollmentPending;

  /// The recovery codes of a first factor enrolled on the way; show them once.
  final List<String>? recoveryCodes;

  /// The answer to a challenge that asked to remember the device.
  final bool? deviceRemembered;

  @override
  bool operator ==(Object other) =>
      other is CanopySignedInStep &&
      other.identity == identity &&
      other.mfaEnrollmentPending == mfaEnrollmentPending &&
      listEquals(other.recoveryCodes, recoveryCodes) &&
      other.deviceRemembered == deviceRemembered;

  @override
  int get hashCode => Object.hash(
    identity,
    mfaEnrollmentPending,
    recoveryCodes == null ? null : Object.hashAll(recoveryCodes!),
    deviceRemembered,
  );
}

/// The credentials were right and a second factor is due. [factors] names the
/// ones the person has (`totp`, `email_otp`, `recovery_code`, `webauthn`);
/// answer one with [challengeToken] before [expiresAt]: a code through
/// `CanopyDirectClient.verifyMfaCode`, a security key or passkey through
/// `CanopyDirectClient.verifyMfaWebAuthn`. No session yet.
final class CanopyMfaRequiredStep extends CanopySignInStep {
  /// A challenge with these fields.
  const CanopyMfaRequiredStep({
    required this.challengeToken,
    required this.factors,
    required this.expiresAt,
    required this.identity,
  });

  /// The token that answers the challenge.
  final String challengeToken;

  /// The second factors the person has.
  final List<String> factors;

  /// When the challenge expires.
  final String expiresAt;

  /// The person signing in.
  final CanopyDirectIdentity identity;

  @override
  bool operator ==(Object other) =>
      other is CanopyMfaRequiredStep &&
      other.challengeToken == challengeToken &&
      listEquals(other.factors, factors) &&
      other.expiresAt == expiresAt &&
      other.identity == identity;

  @override
  int get hashCode =>
      Object.hash(challengeToken, Object.hashAll(factors), expiresAt, identity);
}

/// A second factor is required and the person has none: enroll one of
/// [factors] with [enrollmentToken]. [totp] carries the authenticator app's
/// secret when one is offered; finish with `CanopyDirectClient.enrollTotp`, or
/// with `CanopyDirectClient.enrollWebAuthn` for a new security key or passkey.
/// No session yet.
final class CanopyMfaEnrollmentRequiredStep extends CanopySignInStep {
  /// An enrollment with these fields.
  const CanopyMfaEnrollmentRequiredStep({
    required this.enrollmentToken,
    required this.factors,
    required this.identity,
    this.totp,
  });

  /// The token that finishes the enrollment.
  final String enrollmentToken;

  /// The second factors the person may enroll.
  final List<String> factors;

  /// The authenticator app's secret, when one is offered.
  final CanopyMfaEnrollmentTotp? totp;

  /// The person signing in.
  final CanopyDirectIdentity identity;

  @override
  bool operator ==(Object other) =>
      other is CanopyMfaEnrollmentRequiredStep &&
      other.enrollmentToken == enrollmentToken &&
      listEquals(other.factors, factors) &&
      other.totp == totp &&
      other.identity == identity;

  @override
  int get hashCode =>
      Object.hash(enrollmentToken, Object.hashAll(factors), totp, identity);
}

/// Every factor has cleared, but the person owes answers to the required
/// sign-up [fields]: send them with [completionToken] before [expiresAt],
/// through `CanopyDirectClient.completeProfile`. No session yet.
final class CanopyProfileCompletionRequiredStep extends CanopySignInStep {
  /// A completion with these fields.
  const CanopyProfileCompletionRequiredStep({
    required this.completionToken,
    required this.fields,
    required this.expiresAt,
    required this.identity,
    this.recoveryCodes,
  });

  /// The token that finishes the sign-in.
  final String completionToken;

  /// The sign-up fields the person owes answers to.
  final List<CanopySignupField> fields;

  /// When the token expires.
  final String expiresAt;

  /// The person signing in.
  final CanopyDirectIdentity identity;

  /// The recovery codes of a first factor enrolled on the way; show them once.
  final List<String>? recoveryCodes;

  @override
  bool operator ==(Object other) =>
      other is CanopyProfileCompletionRequiredStep &&
      other.completionToken == completionToken &&
      listEquals(other.fields, fields) &&
      other.expiresAt == expiresAt &&
      other.identity == identity &&
      listEquals(other.recoveryCodes, recoveryCodes);

  @override
  int get hashCode => Object.hash(
    completionToken,
    Object.hashAll(fields),
    expiresAt,
    identity,
    recoveryCodes == null ? null : Object.hashAll(recoveryCodes!),
  );
}

/// The address is not verified yet: ask the person to follow the link or enter
/// the code the verification email carries, then sign in again. Also what a
/// sign-up the API accepts answers.
final class CanopyVerifyEmailStep extends CanopySignInStep {
  /// A step for [email].
  const CanopyVerifyEmailStep({this.email});

  /// The address the call named, or `null` when it named none (a passkey
  /// sign-in).
  final String? email;

  @override
  bool operator ==(Object other) =>
      other is CanopyVerifyEmailStep && other.email == email;

  @override
  int get hashCode => email.hashCode;
}

/// What `CanopyDirectClient.start` and the single sign-on and social sign-in
/// calls end in.
@immutable
sealed class CanopyDirectSignInResult {
  const CanopyDirectSignInResult();
}

/// A sign-in step: signed in, or the next step it asks for.
final class CanopyDirectSignInStep extends CanopyDirectSignInResult {
  /// The result [step].
  const CanopyDirectSignInStep(this.step);

  /// The step.
  final CanopySignInStep step;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectSignInStep && other.step == step;

  @override
  int get hashCode => step.hashCode;
}

/// Nobody is signed in.
final class CanopyDirectSignedOut extends CanopyDirectSignInResult {
  /// Nobody is signed in.
  const CanopyDirectSignedOut();

  @override
  bool operator ==(Object other) => other is CanopyDirectSignedOut;

  @override
  int get hashCode => (CanopyDirectSignedOut).hashCode;
}

/// The social account a link started is now linked to the signed-in person.
final class CanopyDirectLinked extends CanopyDirectSignInResult {
  /// The result of linking [account].
  const CanopyDirectLinked(this.account);

  /// The account linked.
  final CanopyLinkedAccount account;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectLinked && other.account == account;

  @override
  int get hashCode => account.hashCode;
}

/// The return signed nobody in, or linked nothing: the provider or Canopy
/// refused it, or its `state` answers no sign-in this client started (the code
/// `state_mismatch`). The session is as it was.
final class CanopyDirectSignInFailed extends CanopyDirectSignInResult {
  /// A failure, with [error].
  const CanopyDirectSignInFailed(this.error);

  /// Why.
  final CanopyException error;
}

/// An answer to one of the Environment's own sign-up fields: text for a short
/// or long text field, a choice's `value` for a dropdown, a number for a number
/// field, and a Boolean for a checkbox.
@immutable
sealed class CanopySignupAnswer {
  const CanopySignupAnswer();
}

/// A text answer, or a dropdown's chosen `value`.
final class CanopySignupText extends CanopySignupAnswer {
  /// The answer [value].
  const CanopySignupText(this.value);

  /// The text.
  final String value;

  @override
  bool operator ==(Object other) =>
      other is CanopySignupText && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A number field's answer.
final class CanopySignupNumber extends CanopySignupAnswer {
  /// The answer [value].
  const CanopySignupNumber(this.value);

  /// The number.
  final double value;

  @override
  bool operator ==(Object other) =>
      other is CanopySignupNumber && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A checkbox's answer.
final class CanopySignupFlag extends CanopySignupAnswer {
  /// The answer [value].
  const CanopySignupFlag(this.value);

  /// Whether the box is ticked.
  final bool value;

  @override
  bool operator ==(Object other) =>
      other is CanopySignupFlag && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A code that answers a second-factor challenge.
enum CanopyMfaCodeFactor {
  /// The code the authenticator app shows.
  totp,

  /// One of the person's recovery codes.
  recoveryCode,

  /// The code `CanopyDirectClient.sendMfaEmailCode` emailed.
  emailOtp,
}

/// The kind of an organization's single sign-on connection, as
/// [CanopySsoRoute.type] names it.
enum CanopySsoType {
  /// A SAML identity provider.
  saml,

  /// An OpenID Connect identity provider.
  oidc,
}

/// An embedded form, by the name the API reads its words under. An open set: a
/// form no constant below names is asked for by its name.
extension type const CanopyEmbeddedForm(String rawValue) implements Object {
  /// Signing in and signing up.
  static const CanopyEmbeddedForm signIn = CanopyEmbeddedForm('sign-in');

  /// The signed-in person's own account.
  static const CanopyEmbeddedForm account = CanopyEmbeddedForm('account');
}

/// The session of a `CanopyDirectClient` as an app renders it.
/// `CanopyDirectClient.snapshot` holds the latest one, and
/// `CanopyDirectClient.changes` delivers each new one.
@immutable
class CanopyDirectSessionSnapshot {
  /// A snapshot with [status], and the [identity] and [error] it carries.
  const CanopyDirectSessionSnapshot({
    required this.status,
    this.identity,
    this.error,
  });

  /// The snapshot before the native side has said anything.
  static const CanopyDirectSessionSnapshot loading =
      CanopyDirectSessionSnapshot(status: CanopySessionStatus.loading);

  /// Where the session stands. [CanopySessionStatus.loading] until
  /// `CanopyDirectClient.start` has traded the stored refresh token.
  final CanopySessionStatus status;

  /// The signed-in person while signed in, else `null`.
  final CanopyDirectIdentity? identity;

  /// Why the session ended on its own, or `null`.
  final CanopyException? error;

  /// Whether a session is held.
  bool get isSignedIn => status == CanopySessionStatus.signedIn;
}

// Conversions between the channel's messages and the types above.

/// The step a message describes.
CanopySignInStep signInStepOf(SignInStepMessage message) {
  CanopyDirectIdentity identity() => directIdentityOf(message.identity!);

  return switch (message.kind) {
    SignInStepKind.signedIn => CanopySignedInStep(
      identity: identity(),
      mfaEnrollmentPending: message.mfaEnrollmentPending,
      recoveryCodes: message.recoveryCodes,
      deviceRemembered: message.deviceRemembered,
    ),
    SignInStepKind.mfaRequired => CanopyMfaRequiredStep(
      challengeToken: message.challengeToken!,
      factors: message.factors ?? const [],
      expiresAt: message.expiresAt!,
      identity: identity(),
    ),
    SignInStepKind.mfaEnrollmentRequired => CanopyMfaEnrollmentRequiredStep(
      enrollmentToken: message.enrollmentToken!,
      factors: message.factors ?? const [],
      totp: switch (message.totp) {
        final totp? => mfaEnrollmentTotpOf(totp),
        null => null,
      },
      identity: identity(),
    ),
    SignInStepKind.profileCompletionRequired =>
      CanopyProfileCompletionRequiredStep(
        completionToken: message.completionToken!,
        fields: [
          for (final field in message.fields ?? <SignupFieldMessage>[])
            signupFieldOf(field),
        ],
        expiresAt: message.expiresAt!,
        identity: identity(),
        recoveryCodes: message.recoveryCodes,
      ),
    SignInStepKind.verifyEmail => CanopyVerifyEmailStep(email: message.email),
  };
}

/// The result a message describes.
CanopyDirectSignInResult directSignInResultOf(
  DirectSignInResultMessage message,
) => switch (message.kind) {
  DirectSignInResultKind.step => CanopyDirectSignInStep(
    signInStepOf(message.step!),
  ),
  DirectSignInResultKind.signedOut => const CanopyDirectSignedOut(),
  DirectSignInResultKind.linked => CanopyDirectLinked(
    linkedAccountOf(message.account!),
  ),
  DirectSignInResultKind.error => CanopyDirectSignInFailed(
    switch (message.error) {
      final error? => exceptionOf(error),
      null => const CanopyRefusedException(code: 'server_error'),
    },
  ),
};

/// The snapshot a message describes.
CanopyDirectSessionSnapshot directSnapshotOf(DirectSnapshotMessage message) {
  final identity = message.identity;
  final error = message.error;

  return CanopyDirectSessionSnapshot(
    status: switch (message.status) {
      StatusMessage.loading => CanopySessionStatus.loading,
      StatusMessage.signedIn => CanopySessionStatus.signedIn,
      StatusMessage.signedOut => CanopySessionStatus.signedOut,
    },
    identity: identity == null ? null : directIdentityOf(identity),
    error: error == null ? null : exceptionOf(error),
  );
}

/// The answers as the channel carries them.
Map<String, SignupAnswerMessage>? signupAnswerMessages(
  Map<String, CanopySignupAnswer>? answers,
) => answers?.map((key, answer) => MapEntry(key, signupAnswerMessage(answer)));

/// The answers as the channel carries them, a `null` answer as `null`.
Map<String, SignupAnswerMessage?>? signupAnswerUpdateMessages(
  Map<String, CanopySignupAnswer?>? answers,
) => answers?.map(
  (key, answer) =>
      MapEntry(key, answer == null ? null : signupAnswerMessage(answer)),
);

/// The answer as the channel carries it.
SignupAnswerMessage signupAnswerMessage(CanopySignupAnswer answer) =>
    switch (answer) {
      CanopySignupText(:final value) => SignupAnswerMessage(text: value),
      CanopySignupNumber(:final value) => SignupAnswerMessage(number: value),
      CanopySignupFlag(:final value) => SignupAnswerMessage(flag: value),
    };

/// The answer a message carries: the native side sets exactly one of its
/// three values.
CanopySignupAnswer signupAnswerOf(SignupAnswerMessage message) {
  final text = message.text;
  final number = message.number;

  if (text != null) {
    return CanopySignupText(text);
  }

  if (number != null) {
    return CanopySignupNumber(number);
  }

  return CanopySignupFlag(message.flag!);
}

/// The factor as the channel carries it.
MfaCodeFactorMessage mfaCodeFactorMessage(CanopyMfaCodeFactor factor) =>
    switch (factor) {
      CanopyMfaCodeFactor.totp => MfaCodeFactorMessage.totp,
      CanopyMfaCodeFactor.recoveryCode => MfaCodeFactorMessage.recoveryCode,
      CanopyMfaCodeFactor.emailOtp => MfaCodeFactorMessage.emailOtp,
    };

/// The connection type as the channel carries it.
SsoTypeMessage ssoTypeMessage(CanopySsoType type) => switch (type) {
  CanopySsoType.saml => SsoTypeMessage.saml,
  CanopySsoType.oidc => SsoTypeMessage.oidc,
};
