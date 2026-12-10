part of 'sign_in_model.dart';

// Signing in on the sign-in screen: with a password, an emailed code, a
// single sign-on recovery code, a passkey, or in the system browser with a
// social provider or single sign-on.

/// The actions of the sign-in screen.
extension SignInModelSignIn on SignInModel {
  /// Signs in with the address and password typed.
  Future<void> signInWithPassword() async {
    if (state?.page is! LoginPage) {
      return;
    }

    final address = fields.email;
    final password = fields.password;

    if (!inputsPass(FormCommand.signInWithPassword)) {
      return;
    }

    await act(FormCommand.signInWithPassword, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final step = await client.signInWithPassword(
          email: address,
          password: password,
          captchaToken: await captcha(),
          organization: options.organization,
        );

        await _applyStep(afterStep(step, address));
      } on Exception catch (error) {
        go(flow.loginRefused(error, address, LoginView.password));
      }
    });
  }

  Future<void> _applyStep(FlowStep? step) async {
    if (step != null) {
      await apply(step);
    }
  }

  /// Emails a sign-in code, or the code again.
  Future<void> requestCode() async {
    final page = state?.page;

    if (page is! LoginPage) {
      return;
    }

    final address = fields.email;

    // Sending the code again is a form with only its button.
    if (!page.otpSent && !inputsPass(FormCommand.requestCode)) {
      return;
    }

    await act(
      page.otpSent ? FormCommand.resendCode : FormCommand.requestCode,
      () async {
        final flow = this.flow;

        if (flow == null) {
          return;
        }

        try {
          await client.requestEmailCode(
            email: address,
            captchaToken: await captcha(),
            language: language,
          );
          go(SignInState(page.copyWith(otpSent: true)));
        } on Exception catch (error) {
          go(flow.loginRefused(error, address, LoginView.code));
        }
      },
    );
  }

  /// Signs in with the emailed code typed.
  Future<void> submitCode() async {
    final page = state?.page;

    if (page is! LoginPage || !page.otpSent) {
      return;
    }

    final address = fields.email;
    final code = fields.code;

    if (!inputsPass(FormCommand.submitCode)) {
      return;
    }

    await act(FormCommand.submitCode, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final step = await client.signInWithEmailCode(
          email: address,
          code: code,
          organization: options.organization,
        );

        await _applyStep(afterStep(step, address));
      } on Exception catch (error) {
        var next = flow.loginRefused(error, address, LoginView.code);
        final refused = next.page;

        // A refused code leaves the screen taking a code, as sent.
        if (refused is LoginPage && refused.view == LoginView.code) {
          next = next.copyWith(page: refused.copyWith(otpSent: true));
        }

        go(next);
      }
    });
  }

  /// Looks the work email up and continues with single sign-on.
  Future<void> continueWithSso() async {
    final page = state?.page;

    if (page is! LoginPage || page.view != LoginView.sso) {
      return;
    }

    final typed = fields.email;

    if (!inputsPass(FormCommand.continueWithSso)) {
      return;
    }

    await act(FormCommand.continueWithSso, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final route = await client.resolveSso(typed);
        final connectionId = route.connectionId;
        final type = route.type;

        if (route.ssoAvailable && connectionId != null && type != null) {
          // A connection of a kind this client cannot open says what any
          // failure the form has no sentence for says.
          final kind = CanopySsoType.values
              .where((it) => it.name == type)
              .firstOrNull;

          if (kind == null) {
            go(
              SignInState(
                page.copyWith(ssoNotFound: false),
                alert: flow.refusal(null),
              ),
            );

            return;
          }

          await _signInWithSso(connectionId, kind, typed);

          return;
        }

        go(SignInState(page.copyWith(ssoNotFound: true)));
      } on Exception catch (error) {
        go(
          SignInState(
            page.copyWith(ssoNotFound: false),
            alert: flow.refusal(error),
          ),
        );
      }
    });
  }

  /// Signs in with a single sign-on recovery code.
  Future<void> signInWithSsoRecoveryCode() async {
    final page = state?.page;

    if (page is! LoginPage || page.view != LoginView.sso) {
      return;
    }

    final address = fields.email;
    final code = fields.code;

    if (!inputsPass(FormCommand.signInWithSsoRecoveryCode)) {
      return;
    }

    await act(FormCommand.signInWithSsoRecoveryCode, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final step = await client.signInWithSsoRecoveryCode(
          email: address,
          code: code,
        );

        await _applyStep(afterStep(step, address));
      } on Exception catch (error) {
        go(
          SignInState(
            page.copyWith(ssoNotFound: false, ssoRecoveryOpen: true),
            alert: flow.refusal(error),
          ),
        );
      }
    });
  }

  // Hand-offs: passkeys, social and single sign-on

  /// Signs in with a passkey.
  Future<void> signInWithPasskey() async {
    if (state?.page is! LoginPage) {
      return;
    }

    await act(FormCommand.signInWithPasskey, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final step = await client.signInWithPasskey(
          organization: options.organization,
        );

        await _applyStep(afterStep(step, null));
      } on Exception catch (error) {
        withdrawPasskeysIfUnavailable(error);
        go(flow.passkeyRefused(error));
      }
    });
  }

  /// Whether [error] says the Environment cannot run passkeys for this app;
  /// if so, the passkey button is withdrawn from every screen.
  bool withdrawPasskeysIfUnavailable(Object error) {
    if (error is! CanopyException ||
        error.code != SignInModel.passkeysUnavailable) {
      return false;
    }

    _platform = const FormPlatform(passkeys: false, webAuthn: false);

    return true;
  }

  /// Signs in with the social provider [slug], in the system browser.
  Future<void> signInWithProvider(String slug) async {
    final returnUrl = options.returnUrl;

    if (returnUrl == null || state?.page is! LoginPage) {
      return;
    }

    await act(SignInWithProvider(slug), () async {
      try {
        await _finish(
          await client.signInWithSocial(
            provider: slug,
            returnUrl: returnUrl,
            organization: options.organization,
            language: language,
          ),
          null,
        );
      } on CanopyCancelledException {
        // The person closed the browser: they stay where they were.
      }
    });
  }

  Future<void> _signInWithSso(
    String connectionId,
    CanopySsoType type,
    String email,
  ) async {
    final returnUrl = options.returnUrl;

    if (returnUrl == null) {
      return;
    }

    try {
      await _finish(
        await client.signInWithSso(
          connectionId: connectionId,
          type: type,
          returnUrl: returnUrl,
          organization: options.organization,
          language: language,
        ),
        email,
      );
    } on CanopyCancelledException {
      // The person closed the browser: they stay where they were.
    }
  }

  Future<void> _finish(CanopyDirectSignInResult result, String? email) async {
    switch (result) {
      case CanopyDirectSignInStep(:final step):
        await _applyStep(afterStep(step, email));
      case CanopyDirectSignInFailed(:final error):
        throw error;
      case CanopyDirectSignedOut() || CanopyDirectLinked():
        break;
    }
  }
}
