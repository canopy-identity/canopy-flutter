import '../direct_api_types.dart';
import 'allowed_ways.dart';
import 'form_value.dart';
import 'input_checks.dart';
import 'sign_in_types.dart';
import 'words.dart';

/// Where the form stands: the screen, what that screen is showing, and the
/// message in its alert slot.
class SignInState extends FormValue {
  /// The form on [page], with [alert] in its alert slot.
  const SignInState(this.page, {this.alert, this.invalid = const []});

  /// The screen and what it is showing.
  final SignInPage page;

  /// The message in the alert slot.
  final FormMessage? alert;

  /// The inputs that stopped the last action before anything was sent, as
  /// the browser's own checks stop a form.
  final List<InvalidInput> invalid;

  /// The screen the app is told about.
  CanopySignInScreen get screen => page.screen;

  /// This state, with the parts given changed.
  SignInState copyWith({
    SignInPage? page,
    Object? alert = unset,
    List<InvalidInput>? invalid,
  }) => SignInState(
    page ?? this.page,
    alert: kept(alert, this.alert),
    invalid: invalid ?? this.invalid,
  );

  @override
  List<Object?> get props => [page, alert, invalid];

  @override
  String toString() => 'SignInState($page, $alert, $invalid)';
}

/// The way in the sign-in screen shows.
enum LoginView {
  /// The address and password.
  password('password'),

  /// An emailed code.
  code('code'),

  /// Single sign-on.
  sso('sso'),

  /// The passkey and provider buttons alone.
  providers('providers');

  /// A view named [rawValue].
  const LoginView(this.rawValue);

  /// The view's name, as the web form names it.
  final String rawValue;
}

/// Why an emailed link can no longer be used, as the hosted pages name it.
enum LinkRefusal {
  /// Nobody issued it.
  invalid('invalid'),

  /// It expired.
  expired('expired'),

  /// It was used.
  used('used'),

  /// A newer one replaced it.
  replaced('replaced');

  /// A refusal named [rawValue].
  const LinkRefusal(this.rawValue);

  /// The refusal's name.
  final String rawValue;
}

/// Why an invitation can no longer be accepted, as the hosted page names it.
enum InviteRefusal {
  /// Nobody issued it.
  invalid('invalid'),

  /// It expired.
  expired('expired'),

  /// It was revoked.
  revoked('revoked'),

  /// It was accepted already.
  accepted('accepted'),

  /// A newer one replaced it.
  superseded('superseded'),

  /// The access it offered has ended.
  windowEnded('windowEnded'),

  /// What it offers can no longer be given.
  unavailable('unavailable'),

  /// The invited person's account is not active.
  inactive('inactive');

  /// A refusal named [rawValue].
  const InviteRefusal(this.rawValue);

  /// The refusal's name.
  final String rawValue;
}

/// The password field a refusal or a mismatch is shown beside.
enum PasswordField {
  /// The new password.
  password,

  /// The new password again.
  confirmPassword,
}

/// A second factor a challenge can be answered with.
enum MfaFactor {
  /// A security key or passkey.
  webauthn('webauthn'),

  /// The authenticator app.
  totp('totp'),

  /// An emailed code.
  emailOtp('email_otp'),

  /// A recovery code.
  recoveryCode('recovery_code');

  /// A factor named [rawValue].
  const MfaFactor(this.rawValue);

  /// The factor's name, as the API names it.
  final String rawValue;
}

/// A second factor a person can set up.
enum MfaEnrollmentFactor {
  /// The authenticator app.
  totp('totp'),

  /// A security key or passkey.
  webauthn('webauthn');

  /// A factor named [rawValue].
  const MfaEnrollmentFactor(this.rawValue);

  /// The factor's name, as the API names it.
  final String rawValue;

  /// The factor named [rawValue], or `null` for one the form does not know.
  static MfaEnrollmentFactor? of(String rawValue) {
    for (final factor in values) {
      if (factor.rawValue == rawValue) {
        return factor;
      }
    }

    return null;
  }
}

/// A session that is open: what a signed-in step carries.
class SignedInStep extends FormValue {
  /// A session for [identity].
  const SignedInStep(
    this.identity,
    this.mfaEnrollmentPending,
    this.recoveryCodes,
    this.deviceRemembered,
  );

  /// The signed-in person.
  final CanopyDirectIdentity identity;

  /// The end of the grace period for a second factor still owed.
  final String? mfaEnrollmentPending;

  /// The recovery codes of a factor set up on the way.
  final List<String>? recoveryCodes;

  /// The answer to asking to remember the device.
  final bool? deviceRemembered;

  @override
  List<Object?> get props => [
    identity,
    mfaEnrollmentPending,
    recoveryCodes,
    deviceRemembered,
  ];
}

/// A sign-in held for the required sign-up fields the person still owes.
class ProfileHold extends FormValue {
  /// A hold with these parts.
  const ProfileHold(
    this.completionToken,
    this.fields,
    this.expiresAt,
    this.identity,
    this.recoveryCodes,
  );

  /// The token that finishes the sign-in.
  final String completionToken;

  /// The fields owed.
  final List<CanopySignupField> fields;

  /// When the token expires.
  final String expiresAt;

  /// The person signing in.
  final CanopyDirectIdentity identity;

  /// The recovery codes of a factor set up on the way.
  final List<String>? recoveryCodes;

  /// This hold without its recovery codes, once they were shown.
  ProfileHold withoutCodes() =>
      ProfileHold(completionToken, fields, expiresAt, identity, null);

  @override
  List<Object?> get props => [
    completionToken,
    fields,
    expiresAt,
    identity,
    recoveryCodes,
  ];
}

/// What follows the recovery codes of a factor set up on the way.
sealed class AfterCodes extends FormValue {
  const AfterCodes();
}

/// Signed in, once the codes are saved.
final class AfterCodesSignedIn extends AfterCodes {
  /// Signed in with [step].
  const AfterCodesSignedIn(this.step);

  /// The session.
  final SignedInStep step;

  @override
  List<Object?> get props => [step];
}

/// The answers still owed, once the codes are saved.
final class AfterCodesProfile extends AfterCodes {
  /// The answers [hold] owes.
  const AfterCodesProfile(this.hold);

  /// The held sign-in.
  final ProfileHold hold;

  @override
  List<Object?> get props => [hold];
}

/// Every screen the form can show, with what each is showing.
sealed class SignInPage extends FormValue {
  const SignInPage();

  /// The screen the app is told about.
  CanopySignInScreen get screen => switch (this) {
    LoginPage() => CanopySignInScreen.login,
    RegisterPage() => CanopySignInScreen.register,
    VerifyFirstPage() => CanopySignInScreen.verifyFirst,
    VerifyEmailPage() => CanopySignInScreen.verifyEmail,
    ForgotPasswordPage() => CanopySignInScreen.forgotPassword,
    ResetPasswordPage() ||
    ResetPasswordCodePage() => CanopySignInScreen.resetPassword,
    MfaChallengePage() => CanopySignInScreen.mfaChallenge,
    MfaEnrollPage() => CanopySignInScreen.mfaEnroll,
    MfaEnrollmentCodesPage() => CanopySignInScreen.mfaEnrollmentCodes,
    FinishProfilePage() => CanopySignInScreen.finishProfile,
    AcceptInvitePage() => CanopySignInScreen.acceptInvite,
    SignedInPage() => CanopySignInScreen.signedIn,
  };
}

/// The sign-in screen.
final class LoginPage extends SignInPage {
  /// The sign-in screen on [view].
  const LoginPage(
    this.view, {
    this.otpSent = false,
    this.signupView = false,
    this.ssoEmail,
    this.ssoNotFound = false,
    this.ssoRecoveryOpen = false,
    this.narrowing,
  });

  /// The way in shown.
  final LoginView view;

  /// The emailed code was sent: the screen takes the code.
  final bool otpSent;

  /// The passwordless sign-up the sign-in screen stands in for.
  final bool signupView;

  /// The address whose organization requires single sign-on.
  final String? ssoEmail;

  /// No single sign-on was found for the address.
  final bool ssoNotFound;

  /// The single sign-on recovery code is open.
  final bool ssoRecoveryOpen;

  /// The ways the typed address's organization allows, once the lookup
  /// answered.
  final Narrowing? narrowing;

  /// This screen, with the parts given changed.
  LoginPage copyWith({
    LoginView? view,
    bool? otpSent,
    bool? signupView,
    Object? ssoEmail = unset,
    bool? ssoNotFound,
    bool? ssoRecoveryOpen,
    Object? narrowing = unset,
  }) => LoginPage(
    view ?? this.view,
    otpSent: otpSent ?? this.otpSent,
    signupView: signupView ?? this.signupView,
    ssoEmail: kept(ssoEmail, this.ssoEmail),
    ssoNotFound: ssoNotFound ?? this.ssoNotFound,
    ssoRecoveryOpen: ssoRecoveryOpen ?? this.ssoRecoveryOpen,
    narrowing: kept(narrowing, this.narrowing),
  );

  @override
  List<Object?> get props => [
    view,
    otpSent,
    signupView,
    ssoEmail,
    ssoNotFound,
    ssoRecoveryOpen,
    narrowing,
  ];

  @override
  String toString() =>
      'LoginPage(${view.name}, otpSent: $otpSent, signupView: $signupView, '
      'ssoEmail: $ssoEmail, ssoNotFound: $ssoNotFound, '
      'ssoRecoveryOpen: $ssoRecoveryOpen, narrowing: $narrowing)';
}

/// The sign-up screen.
final class RegisterPage extends SignInPage {
  /// The sign-up screen.
  const RegisterPage({this.unavailable = false, this.problems = const []});

  /// Sign-up is not offered.
  final bool unavailable;

  /// The fields the last sign-up was refused for.
  final List<CanopySignupFieldProblem> problems;

  @override
  List<Object?> get props => [unavailable, problems];
}

/// Why an address is being verified.
enum VerifyReason {
  /// Signing in with it.
  signIn('sign_in'),

  /// Signing up with it.
  signUp('sign_up');

  /// A reason named [rawValue].
  const VerifyReason(this.rawValue);

  /// The reason's name.
  final String rawValue;
}

/// The screen that takes the code emailed to verify an address.
final class VerifyFirstPage extends SignInPage {
  /// The code for [email], verified for [reason].
  const VerifyFirstPage(this.email, this.reason);

  /// The address.
  final String email;

  /// Why it is being verified.
  final VerifyReason reason;

  @override
  List<Object?> get props => [email, reason];
}

/// What became of an email verification link.
enum VerifyOutcome {
  /// Verified now.
  verified('verified'),

  /// Verified already.
  already('already'),

  /// A new link was sent.
  resent('resent'),

  /// Nobody issued it.
  invalid('invalid'),

  /// It expired.
  expired('expired'),

  /// A newer one replaced it.
  replaced('replaced');

  /// An outcome named [rawValue].
  const VerifyOutcome(this.rawValue);

  /// The outcome's name.
  final String rawValue;
}

/// An email verification link the app was opened with.
final class VerifyEmailPage extends SignInPage {
  /// The link with [token], and what became of it.
  const VerifyEmailPage(this.token, [this.outcome]);

  /// The link's token.
  final String token;

  /// What became of it, or `null` while it waits to be used.
  final VerifyOutcome? outcome;

  /// This screen with [outcome].
  VerifyEmailPage withOutcome(VerifyOutcome? outcome) =>
      VerifyEmailPage(token, outcome);

  @override
  List<Object?> get props => [token, outcome];
}

/// Asking for a password reset.
final class ForgotPasswordPage extends SignInPage {
  /// Asking for a password reset.
  const ForgotPasswordPage();

  @override
  List<Object?> get props => const [];
}

/// What became of a password reset link.
sealed class ResetOutcome extends FormValue {
  const ResetOutcome();
}

/// The password was changed.
final class ResetUpdated extends ResetOutcome {
  /// The password was changed.
  const ResetUpdated();

  @override
  List<Object?> get props => const [];
}

/// The link can no longer be used, for [refusal].
final class ResetRefused extends ResetOutcome {
  /// Refused for [refusal].
  const ResetRefused(this.refusal);

  /// Why.
  final LinkRefusal refusal;

  @override
  List<Object?> get props => [refusal];
}

/// A password reset link the app was opened with.
final class ResetPasswordPage extends SignInPage {
  /// The link with [token].
  const ResetPasswordPage(this.token, [this.outcome, this.errorField]);

  /// The link's token.
  final String token;

  /// What became of it, or `null` while it waits to be used.
  final ResetOutcome? outcome;

  /// The field a refusal or a mismatch is shown beside.
  final PasswordField? errorField;

  @override
  List<Object?> get props => [token, outcome, errorField];
}

/// The field a refusal or a mismatch is shown beside, on a reset by code.
enum ResetCodeField {
  /// The code.
  code,

  /// The new password.
  password,

  /// The new password again.
  confirmPassword,
}

/// A password reset by the code emailed to [email]: the code and the new
/// password, twice.
final class ResetPasswordCodePage extends SignInPage {
  /// A reset of [email].
  const ResetPasswordCodePage(
    this.email, {
    this.updated = false,
    this.errorField,
  });

  /// The address the code went to.
  final String email;

  /// The password was changed.
  final bool updated;

  /// The field a refusal or a mismatch is shown beside.
  final ResetCodeField? errorField;

  @override
  List<Object?> get props => [email, updated, errorField];
}

/// A second-factor challenge.
final class MfaChallengePage extends SignInPage {
  /// A challenge answered with [challengeToken].
  const MfaChallengePage(
    this.challengeToken,
    this.factors,
    this.active, {
    this.emailOtpSent = false,
    this.fieldError = false,
    this.webauthnFailed = false,
    this.ended = false,
  });

  /// The token that answers it.
  final String challengeToken;

  /// The factors offered, in the order the hosted challenge lists them.
  final List<MfaFactor> factors;

  /// The factor shown.
  final MfaFactor active;

  /// The emailed code was sent.
  final bool emailOtpSent;

  /// The code typed was refused.
  final bool fieldError;

  /// The security key's answer was refused.
  final bool webauthnFailed;

  /// The challenge is locked or has expired: only the way back to sign in is
  /// left.
  final bool ended;

  /// This challenge, with the parts given changed.
  MfaChallengePage copyWith({
    List<MfaFactor>? factors,
    MfaFactor? active,
    bool? emailOtpSent,
    bool? fieldError,
    bool? webauthnFailed,
    bool? ended,
  }) => MfaChallengePage(
    challengeToken,
    factors ?? this.factors,
    active ?? this.active,
    emailOtpSent: emailOtpSent ?? this.emailOtpSent,
    fieldError: fieldError ?? this.fieldError,
    webauthnFailed: webauthnFailed ?? this.webauthnFailed,
    ended: ended ?? this.ended,
  );

  @override
  List<Object?> get props => [
    challengeToken,
    factors,
    active,
    emailOtpSent,
    fieldError,
    webauthnFailed,
    ended,
  ];
}

/// Setting up a second factor the Environment requires.
final class MfaEnrollPage extends SignInPage {
  /// A setup finished with [enrollmentToken].
  const MfaEnrollPage(
    this.enrollmentToken,
    this.factors,
    this.totp,
    this.active, {
    this.webauthnFailed = false,
    this.expired = false,
    this.appNotOpened = false,
  });

  /// The token that finishes it.
  final String enrollmentToken;

  /// The factors offered.
  final List<MfaEnrollmentFactor> factors;

  /// The authenticator app's secret, when one is offered.
  final CanopyMfaEnrollmentTotp? totp;

  /// The factor shown.
  final MfaEnrollmentFactor active;

  /// The security key was refused.
  final bool webauthnFailed;

  /// The setup expired: only the way back is left.
  final bool expired;

  /// The device opened no app for the authenticator link: the screen says
  /// so.
  final bool appNotOpened;

  /// This setup, with the parts given changed.
  MfaEnrollPage copyWith({
    MfaEnrollmentFactor? active,
    bool? webauthnFailed,
    bool? expired,
    bool? appNotOpened,
  }) => MfaEnrollPage(
    enrollmentToken,
    factors,
    totp,
    active ?? this.active,
    webauthnFailed: webauthnFailed ?? this.webauthnFailed,
    expired: expired ?? this.expired,
    appNotOpened: appNotOpened ?? this.appNotOpened,
  );

  @override
  List<Object?> get props => [
    enrollmentToken,
    factors,
    totp,
    active,
    webauthnFailed,
    expired,
    appNotOpened,
  ];
}

/// The recovery codes of a factor just set up, shown once.
final class MfaEnrollmentCodesPage extends SignInPage {
  /// The codes [next] carries.
  const MfaEnrollmentCodesPage(
    this.next, {
    required this.verify,
    this.ackError = false,
  });

  /// What follows the codes.
  final AfterCodes next;

  /// Whether this sign-in showed a second-factor or setup screen.
  final bool verify;

  /// The person continued without ticking the acknowledgement.
  final bool ackError;

  @override
  List<Object?> get props => [next, verify, ackError];
}

/// The required sign-up fields the person still owes.
final class FinishProfilePage extends SignInPage {
  /// The answers [hold] owes.
  const FinishProfilePage(
    this.hold, {
    required this.verify,
    this.problems = const [],
  });

  /// The held sign-in.
  final ProfileHold hold;

  /// Whether this sign-in showed a second-factor or setup screen on the way
  /// here, which the step indicator names between signing in and this
  /// screen.
  final bool verify;

  /// The fields the last answers were refused for.
  final List<CanopySignupFieldProblem> problems;

  /// This screen with [problems].
  FinishProfilePage withProblems(List<CanopySignupFieldProblem> problems) =>
      FinishProfilePage(hold, verify: verify, problems: problems);

  @override
  List<Object?> get props => [hold, verify, problems];
}

/// An invitation link the app was opened with.
final class AcceptInvitePage extends SignInPage {
  /// The invitation with [token].
  const AcceptInvitePage(
    this.token, {
    this.invite,
    this.refusal,
    this.endedAt,
    this.readAs,
    this.accepted,
    this.preferPassword = false,
    this.errorField,
    this.problems = const [],
  });

  /// The invitation's token.
  final String token;

  /// What the invitation offers; `null` when it was refused on opening.
  final CanopyInvitationInfo? invite;

  /// Why it can no longer be accepted.
  final InviteRefusal? refusal;

  /// When the access ended, for [InviteRefusal.windowEnded], as the refusal
  /// says it.
  final String? endedAt;

  /// Who was signed in here when the invitation was read.
  final String? readAs;

  /// What accepting did, once it is accepted.
  final CanopyAcceptedInvitation? accepted;

  /// "Use my password instead": the password form despite a session.
  final bool preferPassword;

  /// The password field a refusal or a mismatch is shown beside.
  final PasswordField? errorField;

  /// The fields the last acceptance was refused for.
  final List<CanopySignupFieldProblem> problems;

  /// This screen, with the parts given changed.
  AcceptInvitePage copyWith({
    bool? preferPassword,
    Object? errorField = unset,
    List<CanopySignupFieldProblem>? problems,
    Object? accepted = unset,
  }) => AcceptInvitePage(
    token,
    invite: invite,
    refusal: refusal,
    endedAt: endedAt,
    readAs: readAs,
    accepted: kept(accepted, this.accepted),
    preferPassword: preferPassword ?? this.preferPassword,
    errorField: kept(errorField, this.errorField),
    problems: problems ?? this.problems,
  );

  @override
  List<Object?> get props => [
    token,
    invite,
    refusal,
    endedAt,
    readAs,
    accepted,
    preferPassword,
    errorField,
    problems,
  ];
}

/// Signed in, from the last step until the app moves on.
final class SignedInPage extends SignInPage {
  /// Signed in as [identity].
  const SignedInPage(this.identity);

  /// The signed-in person.
  final CanopyDirectIdentity identity;

  @override
  List<Object?> get props => [identity];
}
