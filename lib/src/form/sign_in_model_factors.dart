part of 'sign_in_model.dart';

// What follows a first sign-in step: answering the second-factor challenge,
// setting up a second factor, and the recovery codes of one just set up.

/// [value] without surrounding spaces, or `null` when nothing is left.
String? _named(String value) {
  final trimmed = value.trim();

  return trimmed.isEmpty ? null : trimmed;
}

/// The actions of the second factor.
extension SignInModelFactors on SignInModel {
  /// The name a factor set up with [factor] is given unless the person
  /// changes it.
  String defaultFactorLabel(MfaEnrollmentFactor factor) =>
      words?.get(
        factor == MfaEnrollmentFactor.totp
            ? WordingKey.mfaEnrollTotpDefaultName
            : WordingKey.mfaEnrollWebauthnDefaultName,
      ) ??
      '';

  // The second factor

  /// Shows another factor's panel on the challenge.
  void chooseFactor(MfaFactor factor) {
    final page = state?.page;

    if (page is! MfaChallengePage || busy || !page.factors.contains(factor)) {
      return;
    }

    _fields = fields.copyWith(code: '');
    go(
      SignInState(
        page.copyWith(active: factor, fieldError: false, webauthnFailed: false),
      ),
      redrawn: false,
    );
  }

  /// The challenge refused, as `#mfaChallenge` shows it: locked or expired
  /// ends it; otherwise [refused], with the refusal in the alert unless
  /// [alert] is false.
  void _challengeRefused(
    Object error,
    MfaChallengePage page,
    MfaChallengePage refused, {
    bool alert = true,
  }) {
    final flow = this.flow;

    if (flow == null) {
      return;
    }

    go(
      flow.challengeEnded(error, page) ??
          SignInState(refused, alert: alert ? flow.refusal(error) : null),
    );
  }

  /// Answers the challenge with the code typed for the factor shown: the
  /// authenticator app's, a recovery code, or the emailed one.
  Future<void> verifyMfaCode() async {
    final page = state?.page;

    if (page is! MfaChallengePage || page.ended) {
      return;
    }

    final CanopyMfaCodeFactor factor;

    switch (page.active) {
      case MfaFactor.totp:
        factor = CanopyMfaCodeFactor.totp;
      case MfaFactor.recoveryCode:
        factor = CanopyMfaCodeFactor.recoveryCode;
      case MfaFactor.emailOtp when page.emailOtpSent:
        factor = CanopyMfaCodeFactor.emailOtp;
      default:
        return;
    }

    final code = fields.code;
    final remember = fields.rememberDevice;

    if (!inputsPass(FormCommand.verifyMfaCode)) {
      return;
    }

    await act(FormCommand.verifyMfaCode, () async {
      try {
        final step = await client.verifyMfaCode(
          challengeToken: page.challengeToken,
          factor: factor,
          code: code,
          rememberDevice: remember ? true : null,
        );

        await _applyStep(afterStep(step, null));
      } on Exception catch (error) {
        _challengeRefused(error, page, page.copyWith(fieldError: true));
      }
    });
  }

  /// Emails a code for the challenge, or again.
  Future<void> sendMfaEmailCode() async {
    final page = state?.page;

    if (page is! MfaChallengePage ||
        page.ended ||
        page.active != MfaFactor.emailOtp) {
      return;
    }

    final action = page.emailOtpSent
        ? FormCommand.resendMfaEmailCode
        : FormCommand.sendMfaEmailCode;

    await act(action, () async {
      try {
        await client.sendMfaEmailCode(
          challengeToken: page.challengeToken,
          language: language,
        );
        go(
          SignInState(page.copyWith(emailOtpSent: true, fieldError: false)),
          redrawn: false,
        );
      } on Exception catch (error) {
        _challengeRefused(error, page, page);
      }
    });
  }

  /// Answers the challenge with a security key or passkey: the system asks
  /// for one.
  Future<void> verifyMfaWebAuthn() async {
    final page = state?.page;

    if (page is! MfaChallengePage ||
        page.ended ||
        page.active != MfaFactor.webauthn) {
      return;
    }

    final remember = fields.rememberDevice;

    await act(FormCommand.verifyMfaWebAuthn, () async {
      try {
        final step = await client.verifyMfaWebAuthn(
          challengeToken: page.challengeToken,
          rememberDevice: remember ? true : null,
        );

        await _applyStep(afterStep(step, null));
      } on Exception catch (error) {
        if (withdrawPasskeysIfUnavailable(error)) {
          _challengeKeyWithdrawn(error, page);

          return;
        }

        _challengeRefused(
          error,
          page,
          page.copyWith(webauthnFailed: true),
          alert: false,
        );
      }
    });
  }

  /// The challenge after `auth.native_passkeys_unavailable`: the key is no
  /// longer offered; another factor is shown with the refusal, or only the
  /// way back when none is left.
  void _challengeKeyWithdrawn(Object error, MfaChallengePage page) {
    final flow = this.flow;

    if (flow == null) {
      return;
    }

    final factors = [
      for (final factor in page.factors)
        if (factor != MfaFactor.webauthn) factor,
    ];
    final other = factors.firstOrNull;
    final shown = page.copyWith(
      factors: factors,
      active: other ?? page.active,
      webauthnFailed: false,
      ended: other == null,
    );

    go(SignInState(shown, alert: flow.refusal(error)));
  }

  // Setting up a second factor

  /// Shows the other way to set up a factor.
  void chooseEnrollFactor(MfaEnrollmentFactor factor) {
    final page = state?.page;

    if (page is! MfaEnrollPage || busy || !page.factors.contains(factor)) {
      return;
    }

    _fields = fields.copyWith(
      factorLabel: defaultFactorLabel(factor),
      code: '',
    );
    go(
      SignInState(page.copyWith(active: factor, webauthnFailed: false)),
      redrawn: false,
    );
  }

  /// Opens the authenticator app with the factor's `otpauth://` link; when
  /// nothing opens it, the screen says so, with the key to type.
  Future<void> openAuthenticator(String url) async {
    final opened = await system?.openUrl(url) ?? false;

    authenticatorOpened(opened: opened);
  }

  /// The authenticator link was tried: when no app opened it, the screen
  /// says so.
  void authenticatorOpened({required bool opened}) {
    final current = state;
    final page = current?.page;

    if (current == null || page is! MfaEnrollPage) {
      return;
    }

    if (page.appNotOpened != opened) {
      return;
    }

    go(
      SignInState(page.copyWith(appNotOpened: !opened), alert: current.alert),
      redrawn: false,
    );
  }

  /// The setup refused, as `#mfaEnroll` shows it: an expired setup ends it;
  /// a refused key says so in its panel; a refused code shows the refusal and
  /// keeps the same key.
  void _enrollRefused(Object error, MfaEnrollPage page, {required bool key}) {
    final flow = this.flow;

    if (flow == null) {
      return;
    }

    if (error is CanopyException &&
        error.code == 'mfa.enrollment_token_invalid') {
      go(SignInState(page.copyWith(expired: true)));
    } else if (key) {
      go(SignInState(page.copyWith(webauthnFailed: true)), redrawn: false);
    } else {
      go(SignInState(page, alert: flow.refusal(error)), redrawn: false);
    }
  }

  /// Sets up the authenticator app with the first code it shows.
  Future<void> enrollTotp() async {
    final page = state?.page;

    if (page is! MfaEnrollPage || page.expired || page.totp == null) {
      return;
    }

    final label = fields.factorLabel;
    final code = fields.code;

    if (!inputsPass(FormCommand.enrollTotp)) {
      return;
    }

    await act(FormCommand.enrollTotp, () async {
      try {
        final step = await client.enrollTotp(
          enrollmentToken: page.enrollmentToken,
          code: code,
          label: _named(label),
        );

        await _applyStep(afterStep(step, null));
      } on Exception catch (error) {
        _enrollRefused(error, page, key: false);
      }
    });
  }

  /// Sets up a security key or passkey: the system asks the person to
  /// create one.
  Future<void> enrollWebAuthn() async {
    final page = state?.page;

    if (page is! MfaEnrollPage ||
        page.expired ||
        !page.factors.contains(MfaEnrollmentFactor.webauthn)) {
      return;
    }

    final label =
        _named(fields.factorLabel) ??
        defaultFactorLabel(MfaEnrollmentFactor.webauthn);

    await act(FormCommand.enrollWebAuthn, () async {
      try {
        final step = await client.enrollWebAuthn(
          enrollmentToken: page.enrollmentToken,
          label: _named(label),
        );

        await _applyStep(afterStep(step, null));
      } on Exception catch (error) {
        if (withdrawPasskeysIfUnavailable(error)) {
          _enrollKeyWithdrawn(error, page);

          return;
        }

        _enrollRefused(error, page, key: true);
      }
    });
  }

  /// The setup after `auth.native_passkeys_unavailable`: the key is no
  /// longer offered and the authenticator app is shown, when the Environment
  /// offers it, with the refusal.
  void _enrollKeyWithdrawn(Object error, MfaEnrollPage page) {
    final flow = this.flow;

    if (flow == null) {
      return;
    }

    final active = page.factors.contains(MfaEnrollmentFactor.totp)
        ? MfaEnrollmentFactor.totp
        : page.active;

    go(
      SignInState(
        page.copyWith(active: active, webauthnFailed: false),
        alert: flow.refusal(error),
      ),
    );
  }

  // Recovery codes

  /// Continues past the recovery codes: only once the box says they were
  /// saved; then the answers still owed, or signed in.
  Future<void> acknowledgeRecoveryCodes() async {
    final page = state?.page;

    if (page is! MfaEnrollmentCodesPage || busy) {
      return;
    }

    if (!fields.acknowledged) {
      go(
        SignInState(
          MfaEnrollmentCodesPage(
            page.next,
            verify: page.verify,
            ackError: true,
          ),
        ),
        redrawn: false,
      );

      return;
    }

    switch (page.next) {
      case AfterCodesProfile(:final hold):
        go(
          SignInState(
            FinishProfilePage(hold.withoutCodes(), verify: page.verify),
          ),
        );
      case AfterCodesSignedIn(:final step):
        await apply(
          FlowStep(
            SignInState(SignedInPage(step.identity)),
            ReportSignedIn(step),
          ),
        );
    }
  }
}
