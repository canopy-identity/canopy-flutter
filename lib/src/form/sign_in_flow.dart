import '../direct_api_types.dart';
import '../direct_types.dart';
import '../errors.dart';
import 'form_state.dart';
import 'form_value.dart';
import 'sign_in_types.dart';
import 'wording_key.dart';
import 'words.dart';

/// What the device and the app let the form offer, beyond what the
/// Environment turns on.
class FormPlatform extends FormValue {
  /// A device that can run [passkeys] and [webAuthn] or not.
  const FormPlatform({required this.passkeys, required this.webAuthn});

  /// A device that can run a passkey ceremony when [supported], as
  /// `CanopyDirectClient.deviceSupportsPasskeys` answers.
  const FormPlatform.of({required bool supported})
    : passkeys = supported,
      webAuthn = supported;

  /// The device can sign in with a passkey.
  final bool passkeys;

  /// The device can answer a second factor with a security key or passkey.
  final bool webAuthn;

  /// What the form may offer in the Environment [config] describes: no
  /// passkey or security key prompt while it cannot run one for a phone app,
  /// as every such call is then refused.
  FormPlatform allowing(CanopyDirectAuthConfig config) =>
      config.nativePasskeysAvailable
      ? this
      : const FormPlatform(passkeys: false, webAuthn: false);

  @override
  List<Object?> get props => [passkeys, webAuthn];
}

/// The ways in the sign-in screen can offer on this device, for this app.
class SignInWays extends FormValue {
  /// Ways with these switches.
  const SignInWays({
    required this.password,
    required this.emailCode,
    required this.passkey,
    required this.sso,
    required this.social,
  });

  /// A password.
  final bool password;

  /// An emailed code.
  final bool emailCode;

  /// A passkey.
  final bool passkey;

  /// Single sign-on, which needs the app's return address.
  final bool sso;

  /// Social sign-in, which needs the app's return address.
  final bool social;

  /// Nothing to sign in with.
  bool get none => !password && !emailCode && !passkey && !sso && !social;

  @override
  List<Object?> get props => [password, emailCode, passkey, sso, social];
}

/// What the model does besides moving to the next state.
sealed class FlowEffect extends FormValue {
  const FlowEffect();
}

/// Nothing besides.
final class NoEffect extends FlowEffect {
  /// Nothing besides.
  const NoEffect();

  @override
  List<Object?> get props => const [];
}

/// Email a fresh verification code to [email] before showing the screen that
/// takes it.
final class ResendVerification extends FlowEffect {
  /// Resend to [email].
  const ResendVerification(this.email);

  /// The address.
  final String email;

  @override
  List<Object?> get props => [email];
}

/// The person is signed in: tell the app.
final class ReportSignedIn extends FlowEffect {
  /// Signed in with [step].
  const ReportSignedIn(this.step);

  /// The session.
  final SignedInStep step;

  @override
  List<Object?> get props => [step];
}

/// Where the form goes next, and what it does on the way.
class FlowStep extends FormValue {
  /// To [state], doing [effect] on the way.
  const FlowStep(this.state, [this.effect = const NoEffect()]);

  /// The state it leads to.
  final SignInState state;

  /// What is done on the way.
  final FlowEffect effect;

  @override
  List<Object?> get props => [state, effect];
}

/// The form's rules as pure functions over the Environment's configuration,
/// its words and what the device and the app allow: which screen opens, where
/// each sign-in step leads, and how each refusal is shown. No client and no
/// view.
class SignInFlow {
  /// The rules for [config], in [words], on [platform].
  SignInFlow(
    this.config,
    this.words,
    FormPlatform platform, {
    required this.hasReturnUrl,
  }) : platform = platform.allowing(config);

  /// The Environment's configuration.
  final CanopyDirectAuthConfig config;

  /// The words shown.
  final Words words;

  /// What the device and the Environment let the form offer.
  final FormPlatform platform;

  /// Whether the app gave a return address, which social and single sign-on
  /// need.
  final bool hasReturnUrl;

  /// The email verification link refusals, by the API's code.
  static const Map<String, VerifyOutcome> verifyRefusals = {
    'auth.invalid_verification_token': VerifyOutcome.invalid,
    'auth.verification_token_expired': VerifyOutcome.expired,
    'auth.verification_token_replaced': VerifyOutcome.replaced,
  };

  /// The password reset link refusals, by the API's code.
  static const Map<String, LinkRefusal> resetRefusals = {
    'auth.invalid_reset_token': LinkRefusal.invalid,
    'auth.reset_token_expired': LinkRefusal.expired,
    'auth.reset_token_used': LinkRefusal.used,
    'auth.reset_token_replaced': LinkRefusal.replaced,
  };

  /// The refusal each invitation error answers with, as the hosted page maps
  /// them.
  static const Map<String, InviteRefusal> inviteRefusals = {
    'invite.invalid': InviteRefusal.invalid,
    'invite.expired': InviteRefusal.expired,
    'invite.revoked': InviteRefusal.revoked,
    'invite.accepted': InviteRefusal.accepted,
    'invite.superseded': InviteRefusal.superseded,
    'invite.window_ended': InviteRefusal.windowEnded,
    'invite.role_not_assignable': InviteRefusal.unavailable,
    'invite.sender_unauthorized': InviteRefusal.unavailable,
    'invite.identity_inactive': InviteRefusal.inactive,
  };

  /// The refusals an invitation's password field answers for.
  static const Set<String> invitePasswordRefusals = {
    'auth.password_length',
    'auth.password_breached',
    'invite.add_to_app_password_mismatch',
    'invite.grant_password_mismatch',
  };

  /// The second factors, in the order the hosted challenge lists them.
  static const List<MfaFactor> factorOrder = [
    MfaFactor.webauthn,
    MfaFactor.totp,
    MfaFactor.emailOtp,
    MfaFactor.recoveryCode,
  ];

  /// Whether the sign-in standing at [state] has shown a second-factor or
  /// setup screen: it is on one, or came from one to the screen it is on.
  static bool verifyShown(SignInState? state) => switch (state?.page) {
    MfaChallengePage() || MfaEnrollPage() => true,
    MfaEnrollmentCodesPage(:final verify) => verify,
    FinishProfilePage(:final verify) => verify,
    _ => false,
  };

  /// Whether the sign-in screen offers a passkey: the Environment signs in
  /// with passkeys, its relying party names this app, and the device can use
  /// one. The one gate on passkeys: every screen that offers one reads it
  /// here.
  bool get passkeyOffered => config.passkeyLoginEnabled && platform.passkeys;

  /// The ways in this device and app can offer.
  SignInWays get ways => SignInWays(
    password: config.passwordLoginEnabled,
    emailCode: config.emailOtpLoginEnabled,
    passkey: passkeyOffered,
    sso: config.ssoLoginEnabled && hasReturnUrl,
    social: config.socialProviders.isNotEmpty && hasReturnUrl,
  );

  /// The opening screen for signing in or signing up.
  SignInState opening(CanopySignInStart start) {
    final passwordless = !config.passwordLoginEnabled;

    if (start == CanopySignInStart.signUp) {
      if (!config.allowSelfSignup) {
        return const SignInState(RegisterPage(unavailable: true));
      }

      if (passwordless && config.emailOtpLoginEnabled) {
        return const SignInState(LoginPage(LoginView.code, signupView: true));
      }

      if (!passwordless) {
        return const SignInState(RegisterPage());
      }
    }

    return SignInState(LoginPage(openingView()));
  }

  /// The way in the sign-in screen opens on, as the hosted page picks it.
  LoginView openingView() {
    final ways = this.ways;

    if (ways.password) {
      return LoginView.password;
    }

    if (ways.emailCode) {
      return LoginView.code;
    }

    if (!ways.sso && (ways.social || ways.passkey)) {
      return LoginView.providers;
    }

    return LoginView.sso;
  }

  /// The screen a sign-in step leads to, and what to do on the way.
  ///
  /// [email] is the address the step was answered for, where the step does
  /// not name one; [fromSignUp] says the step answers a sign-up;
  /// [verifyShown] says this sign-in has shown a second-factor or setup
  /// screen.
  FlowStep afterStep(
    CanopySignInStep step,
    String? email, {
    required bool fromSignUp,
    required bool verifyShown,
  }) {
    switch (step) {
      case CanopySignedInStep():
        final signedIn = SignedInStep(
          step.identity,
          step.mfaEnrollmentPending,
          step.recoveryCodes,
          step.deviceRemembered,
        );
        final codes = step.recoveryCodes;

        if (codes != null && codes.isNotEmpty) {
          return FlowStep(
            SignInState(
              MfaEnrollmentCodesPage(
                AfterCodesSignedIn(signedIn),
                verify: verifyShown,
              ),
            ),
          );
        }

        return FlowStep(
          SignInState(SignedInPage(step.identity)),
          ReportSignedIn(signedIn),
        );
      case CanopyMfaRequiredStep():
        final factors = [
          for (final factor in factorOrder)
            if (step.factors.contains(factor.rawValue) &&
                (factor != MfaFactor.webauthn || platform.webAuthn))
              factor,
        ];
        final active =
            factors.where((it) => it != MfaFactor.webauthn).firstOrNull ??
            factors.firstOrNull ??
            MfaFactor.totp;

        return FlowStep(
          SignInState(MfaChallengePage(step.challengeToken, factors, active)),
        );
      case CanopyProfileCompletionRequiredStep():
        final hold = ProfileHold(
          step.completionToken,
          step.fields,
          step.expiresAt,
          step.identity,
          step.recoveryCodes,
        );
        final codes = step.recoveryCodes;

        // The codes of a factor enrolled on the way here are shown once, so
        // before the answers are asked, while the person still has them.
        if (codes != null && codes.isNotEmpty) {
          return FlowStep(
            SignInState(
              MfaEnrollmentCodesPage(
                AfterCodesProfile(hold),
                verify: verifyShown,
              ),
            ),
          );
        }

        return FlowStep(
          SignInState(FinishProfilePage(hold, verify: verifyShown)),
        );
      case CanopyMfaEnrollmentRequiredStep():
        final known = [
          for (final name in step.factors) ?MfaEnrollmentFactor.of(name),
        ];
        final usable = [
          for (final factor in known)
            if (factor != MfaEnrollmentFactor.webauthn || platform.webAuthn)
              factor,
        ];
        final factors = usable.isEmpty ? known : usable;
        final active = usable.contains(MfaEnrollmentFactor.totp)
            ? MfaEnrollmentFactor.totp
            : MfaEnrollmentFactor.webauthn;

        return FlowStep(
          SignInState(
            MfaEnrollPage(step.enrollmentToken, factors, step.totp, active),
          ),
        );
      case CanopyVerifyEmailStep():
        final address = step.email ?? email;

        if (address == null) {
          return FlowStep(
            opening(CanopySignInStart.signIn).copyWith(alert: refusal(null)),
          );
        }

        final reason = fromSignUp ? VerifyReason.signUp : VerifyReason.signIn;

        // An unverified sign-in lands where the hosted page sends a fresh
        // link; through the Direct API that is a fresh code for the screen to
        // take.
        return FlowStep(
          SignInState(VerifyFirstPage(address, reason)),
          fromSignUp ? const NoEffect() : ResendVerification(address),
        );
    }
  }

  /// The screen an answer from a social or single sign-on return leads to. A
  /// return the person closed without finishing throws
  /// [CanopyCancelledException] instead, and they stay where they were.
  FlowStep afterResult(
    CanopyDirectSignInResult result, {
    required bool verifyShown,
  }) => switch (result) {
    CanopyDirectSignInStep(:final step) => afterStep(
      step,
      null,
      fromSignUp: false,
      verifyShown: verifyShown,
    ),
    CanopyDirectSignInFailed(:final error) => FlowStep(
      opening(CanopySignInStart.signIn).copyWith(alert: refusal(error)),
    ),
    CanopyDirectSignedOut() ||
    CanopyDirectLinked() => FlowStep(opening(CanopySignInStart.signIn)),
  };

  /// What the form says for [error]: a request that got no answer says the
  /// person is offline; anything else as [Words.refusal] words it, and no
  /// error at all is the generic sentence.
  FormMessage refusal(Object? error) {
    if (error == null) {
      return FormMessage(
        MessageTone.error,
        words.get(WordingKey.commonGenericError),
      );
    }

    if (error is CanopyUnreachableException) {
      return FormMessage(
        MessageTone.error,
        words.get(WordingKey.commonOffline),
      );
    }

    return words.refusal(error);
  }

  /// The sign-in screen after a refusal: on the single sign-on step with the
  /// address when its organization requires single sign-on, else where it
  /// was with the refusal's sentence.
  SignInState loginRefused(Object error, String email, LoginView view) {
    if (error is CanopyException && error.code == 'organization.sso_required') {
      return SignInState(LoginPage(LoginView.sso, ssoEmail: email));
    }

    return SignInState(LoginPage(view), alert: refusal(error));
  }

  /// The sign-in screen after a refused passkey, as the hosted page words it.
  SignInState passkeyRefused(Object error) {
    final code = error is CanopyException ? error.code : null;
    final alert =
        code == 'auth.invalid_credentials' || code == 'passkey_cancelled'
        ? FormMessage(
            MessageTone.error,
            words.get(WordingKey.refusalsPasskeyFailed),
          )
        : refusal(error);

    return SignInState(LoginPage(openingView()), alert: alert);
  }

  /// The challenge after a refusal that ends it: locked, or expired. `null`
  /// for any other refusal, which leaves the challenge open.
  SignInState? challengeEnded(Object error, MfaChallengePage page) {
    final ended = page.copyWith(ended: true);
    final code = error is CanopyException ? error.code : null;

    return switch (code) {
      'mfa.challenge_locked' => SignInState(
        ended,
        alert: FormMessage(
          MessageTone.error,
          words.get(WordingKey.mfaChallengeLocked),
        ),
      ),
      'mfa.challenge_invalid' => SignInState(
        ended,
        alert: FormMessage(
          MessageTone.error,
          words.get(WordingKey.mfaChallengeExpired),
        ),
      ),
      _ => null,
    };
  }
}
