part of 'sign_in_model.dart';

// Signing up, verifying an address, resetting a password, finishing a profile
// and accepting an invitation: the actions of the screens beyond signing in.
// Each checks the inputs its screen draws before anything is sent, and runs as
// the one request out.

String? _nonEmpty(String value) {
  final trimmed = value.trim();

  return trimmed.isEmpty ? null : trimmed;
}

bool _asks(List<CanopySignupField> list, String key) =>
    list.any((it) => it.key == key);

/// The actions of the screens beyond signing in.
extension SignInModelActions on SignInModel {
  /// Signs up with what the sign-up screen holds: each name and answer the
  /// Environment's list asks for, and nothing it does not, since the API
  /// refuses it.
  Future<void> submitSignUp() async {
    final page = state?.page;
    final list = config?.signupFields;

    if (page is! RegisterPage || list == null || page.unavailable) {
      return;
    }

    final typed = fields;
    final answers = signupAnswers(list, typed.profile);

    if (!inputsPass(FormCommand.submitSignUp)) {
      return;
    }

    await act(FormCommand.submitSignUp, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final step = await client.signUp(
          email: typed.email,
          password: typed.password,
          firstName: _asks(list, 'first_name')
              ? _nonEmpty(typed.firstName)
              : null,
          lastName: _asks(list, 'last_name') ? _nonEmpty(typed.lastName) : null,
          profile: answers.isEmpty ? null : answers,
          captchaToken: await captcha(signUp: true),
          language: language,
        );

        await _applyStep(afterStep(step, typed.email, fromSignUp: true));
      } on CanopyException catch (error) {
        final problems = error.signupFieldProblems;

        go(
          problems.isEmpty
              ? SignInState(const RegisterPage(), alert: flow.refusal(error))
              : SignInState(RegisterPage(problems: problems)),
        );
      }
    });
  }

  /// Verifies the address with the emailed code typed, then back to signing
  /// in with it filled in.
  Future<void> verifyEmailCode() async {
    final page = state?.page;

    if (page is! VerifyFirstPage) {
      return;
    }

    final code = fields.code;

    if (!inputsPass(FormCommand.verifyEmailCode)) {
      return;
    }

    await act(FormCommand.verifyEmailCode, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      final words = flow.words;

      try {
        await client.verifyEmailCode(email: page.email, code: code);
        _fields = fields.copyWith(email: page.email);
        go(
          SignInState(
            LoginPage(flow.openingView()),
            alert: FormMessage(
              MessageTone.success,
              words.get(WordingKey.verifyEmailSuccess),
            ),
          ),
        );
      } on CanopyException catch (error) {
        final invalid = error.code == 'auth.verification_code_invalid';

        go(
          SignInState(
            page,
            alert: invalid
                ? FormMessage(
                    MessageTone.error,
                    words.get(WordingKey.formVerifyCodeInvalid),
                  )
                : flow.refusal(error),
          ),
        );
      }
    });
  }

  /// Emails the address a new verification code.
  Future<void> resendVerificationCode() async {
    final page = state?.page;

    if (page is! VerifyFirstPage) {
      return;
    }

    await act(FormCommand.resendVerificationCode, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      final words = flow.words;

      try {
        await client.resendVerificationEmail(
          email: page.email,
          language: language,
        );

        final sent = words.get(
          flow.config.authLinksBaseUrl != null
              ? WordingKey.formVerifyCodeAndLinkResent
              : WordingKey.formVerifyCodeResent,
          {'email': WordValue.of(page.email)},
        );

        go(
          SignInState(
            page,
            alert: FormMessage(
              MessageTone.success,
              '$sent ${words.get(WordingKey.deliveryTip)}',
            ),
          ),
        );
      } on CanopyException catch (error) {
        go(SignInState(page, alert: flow.refusal(error)));
      }
    });
  }

  /// Verifies the address with the link the app was opened with.
  Future<void> verifyEmailLink() async {
    final page = state?.page;

    if (page is! VerifyEmailPage || page.outcome != null) {
      return;
    }

    await act(FormCommand.verifyEmailLink, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        await client.verifyEmail(page.token);
        go(SignInState(page.withOutcome(VerifyOutcome.verified)));
      } on CanopyException catch (error) {
        final refusal = SignInFlow.verifyRefusals[error.code];

        if (error.code == 'auth.email_already_verified' || refusal != null) {
          go(SignInState(page.withOutcome(refusal ?? VerifyOutcome.already)));
        } else {
          go(SignInState(page, alert: flow.refusal(error)));
        }
      }
    });
  }

  /// Emails a new verification link in place of the expired or replaced one.
  Future<void> resendVerificationLink() async {
    final page = state?.page;

    if (page is! VerifyEmailPage ||
        (page.outcome != VerifyOutcome.expired &&
            page.outcome != VerifyOutcome.replaced)) {
      return;
    }

    await act(FormCommand.resendVerificationLink, () async {
      await client.resendVerificationLink(
        token: page.token,
        language: language,
      );
      go(SignInState(page.withOutcome(VerifyOutcome.resent)));
    });
  }

  /// Asks for a password reset code for the address typed.
  Future<void> requestPasswordReset() async {
    if (state?.page is! ForgotPasswordPage) {
      return;
    }

    final address = fields.email;

    if (!inputsPass(FormCommand.requestPasswordReset)) {
      return;
    }

    await act(FormCommand.requestPasswordReset, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        await client.requestPasswordResetCode(
          email: address,
          language: language,
        );
        go(SignInState(ResetPasswordCodePage(address)));
      } on CanopyException catch (error) {
        go(SignInState(const ForgotPasswordPage(), alert: flow.refusal(error)));
      }
    });
  }

  /// Emails a new password reset code to the address the last one went to.
  /// The code typed goes with the passwords, as the web form's code fields
  /// start empty after every answer: the new code replaces the one typed.
  Future<void> resendPasswordResetCode() async {
    final page = state?.page;

    if (page is! ResetPasswordCodePage || page.updated) {
      return;
    }

    await act(FormCommand.resendPasswordResetCode, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      final words = flow.words;

      try {
        await client.requestPasswordResetCode(
          email: page.email,
          language: language,
        );

        final sent = words.get(WordingKey.formResetCodeResent, {
          'email': WordValue.of(page.email),
        });

        go(
          SignInState(
            ResetPasswordCodePage(page.email),
            alert: FormMessage(
              MessageTone.success,
              '$sent ${words.get(WordingKey.deliveryTip)}',
            ),
          ),
        );
      } on CanopyException catch (error) {
        go(
          SignInState(
            ResetPasswordCodePage(page.email),
            alert: flow.refusal(error),
          ),
        );
      }
    });
  }

  /// Sets the new password typed twice, with the emailed code typed.
  Future<void> resetPasswordWithCode() async {
    final page = state?.page;
    final words = this.words;

    if (page is! ResetPasswordCodePage ||
        words == null ||
        page.updated ||
        busy) {
      return;
    }

    final typed = fields;

    if (!inputsPass(FormCommand.resetPasswordWithCode)) {
      return;
    }

    if (typed.password != typed.confirmPassword) {
      go(
        SignInState(
          ResetPasswordCodePage(
            page.email,
            errorField: ResetCodeField.confirmPassword,
          ),
          alert: FormMessage(
            MessageTone.error,
            words.get(WordingKey.resetPasswordMismatch),
          ),
        ),
      );
      // Checked here, with nothing sent: only the two passwords are asked
      // again.
      _fields = fields.forgetPasswords();

      return;
    }

    // The code stands through every refusal but the one about the code.
    var codeStands = false;

    await act(FormCommand.resetPasswordWithCode, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        await client.resetPasswordWithCode(
          email: page.email,
          code: typed.code,
          password: typed.password,
        );
        go(SignInState(ResetPasswordCodePage(page.email, updated: true)));
      } on CanopyException catch (error) {
        ResetCodeField? errorField;
        var alert = flow.refusal(error);

        if (error.code == 'auth.reset_code_invalid') {
          errorField = ResetCodeField.code;
          alert = FormMessage(
            MessageTone.error,
            words.get(WordingKey.formResetCodeInvalid),
          );
        } else {
          codeStands = true;

          if (error.code == 'auth.password_breached') {
            errorField = ResetCodeField.password;
          }
        }

        go(
          SignInState(
            ResetPasswordCodePage(page.email, errorField: errorField),
            alert: alert,
          ),
        );
      }
    }, keepsCode: () => codeStands);
  }

  /// Sets the new password typed twice, with the reset link the app was
  /// opened with.
  Future<void> resetPasswordWithLink() async {
    final page = state?.page;
    final words = this.words;

    if (page is! ResetPasswordPage ||
        words == null ||
        page.outcome != null ||
        busy) {
      return;
    }

    final typed = fields;

    if (!inputsPass(FormCommand.resetPasswordWithLink)) {
      return;
    }

    if (typed.password != typed.confirmPassword) {
      go(
        SignInState(
          ResetPasswordPage(page.token, null, PasswordField.confirmPassword),
          alert: FormMessage(
            MessageTone.error,
            words.get(WordingKey.resetPasswordMismatch),
          ),
        ),
      );
      _fields = fields.forgetPasswords();

      return;
    }

    await act(FormCommand.resetPasswordWithLink, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        await client.resetPassword(token: page.token, password: typed.password);
        go(SignInState(ResetPasswordPage(page.token, const ResetUpdated())));
      } on CanopyException catch (error) {
        final refusal = SignInFlow.resetRefusals[error.code];

        if (refusal != null) {
          go(SignInState(ResetPasswordPage(page.token, ResetRefused(refusal))));
        } else {
          go(
            SignInState(
              ResetPasswordPage(
                page.token,
                null,
                error.code == 'auth.password_breached'
                    ? PasswordField.password
                    : null,
              ),
              alert: flow.refusal(error),
            ),
          );
        }
      }
    });
  }

  /// Answers the sign-up fields the held sign-in still owes.
  Future<void> completeProfile() async {
    final page = state?.page;

    if (page is! FinishProfilePage) {
      return;
    }

    final hold = page.hold;
    final typed = fields;
    final answers = signupAnswers(hold.fields, typed.profile);

    if (!inputsPass(FormCommand.completeProfile)) {
      return;
    }

    await act(FormCommand.completeProfile, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      final words = flow.words;

      try {
        final step = await client.completeProfile(
          completionToken: hold.completionToken,
          firstName: _asks(hold.fields, 'first_name')
              ? _nonEmpty(typed.firstName)
              : null,
          lastName: _asks(hold.fields, 'last_name')
              ? _nonEmpty(typed.lastName)
              : null,
          profile: answers.isEmpty ? null : answers,
        );

        await _applyStep(afterStep(step, hold.identity.email));
      } on CanopyException catch (error) {
        final problems = error.signupFieldProblems;

        if (problems.isNotEmpty) {
          go(SignInState(page.withProblems(problems)), redrawn: false);

          return;
        }

        // The hold expired, was used, or its person can no longer sign in:
        // signing in again is the way on.
        if (error.code == 'auth.profile_completion_invalid' ||
            error.code == 'auth.account_deactivated') {
          final alert = error.code == 'auth.account_deactivated'
              ? flow.refusal(error)
              : FormMessage(
                  MessageTone.error,
                  words.get(WordingKey.mfaChallengeExpired),
                );

          go(flow.opening(CanopySignInStart.signIn).copyWith(alert: alert));
          _fields = fields.copyWith(email: hold.identity.email);

          return;
        }

        go(
          SignInState(
            page.withProblems(const []),
            alert: error.code == 'version_mismatch'
                ? FormMessage(
                    MessageTone.error,
                    words.get(WordingKey.profileChanged),
                  )
                : flow.refusal(error),
          ),
          redrawn: false,
        );
      }
    });
  }

  /// Leaves the held sign-in to lapse and signs in again, with the address
  /// filled in.
  void signOutOfProfile() {
    final page = state?.page;
    final flow = this.flow;

    if (page is! FinishProfilePage || flow == null || busy) {
      return;
    }

    go(flow.opening(CanopySignInStart.signIn));
    _fields = fields.copyWith(email: page.hold.identity.email);
  }

  /// Accepts the invitation with what its screen holds: nothing while signed
  /// in here as the invited address, the person's own password, or a new
  /// person's names, answers and new password typed twice, which are
  /// compared before anything is sent.
  Future<void> acceptInvitation() async {
    final page = state?.page;
    final words = this.words;

    if (page is! AcceptInvitePage || words == null) {
      return;
    }

    final invite = page.invite;

    if (invite == null || page.refusal != null || page.accepted != null) {
      return;
    }

    final typed = fields;
    String? password;
    String? firstName;
    String? lastName;
    Map<String, CanopySignupAnswer>? profile;

    if (invite.intent == CanopyInvitationIntent.grant ||
        invite.intent == CanopyInvitationIntent.addToApp) {
      final invitee = page.preferPassword ? null : invite.signedInAsInvitee;

      if (invitee != true) {
        // Signed in as someone else, or with no password to give: the screen
        // has no Accept.
        if (invitee != null ||
            !invite.proofMethods.contains(
              CanopyInvitationProofMethod.password,
            ) ||
            !inputsPass(FormCommand.acceptInvitation)) {
          return;
        }

        password = typed.password;
      }
    } else {
      final list = invite.intent == CanopyInvitationIntent.activate
          ? invite.signupFields ?? const <CanopySignupField>[]
          : const <CanopySignupField>[];

      if (!inputsPass(FormCommand.acceptInvitation)) {
        return;
      }

      if (typed.password != typed.confirmPassword) {
        go(
          SignInState(
            page.copyWith(errorField: PasswordField.confirmPassword),
            alert: FormMessage(
              MessageTone.error,
              words.get(WordingKey.acceptInviteMismatch),
            ),
          ),
          redrawn: false,
        );
        _fields = fields.forgetSecrets();

        return;
      }

      password = typed.password;
      firstName = _asks(list, 'first_name') ? typed.firstName : null;
      lastName = _asks(list, 'last_name') ? typed.lastName : null;
      profile = list.any((it) => it.type != CanopySignupFieldType.builtIn)
          ? signupAnswers(list, typed.profile)
          : null;
    }

    final sent = password;

    await act(FormCommand.acceptInvitation, () async {
      final flow = this.flow;

      if (flow == null) {
        return;
      }

      try {
        final accepted = await client.acceptInvitation(
          token: page.token,
          firstName: firstName,
          lastName: lastName,
          profile: profile,
          password: sent,
          language: language,
        );

        go(
          SignInState(
            AcceptInvitePage(page.token, invite: invite, accepted: accepted),
          ),
        );
      } on CanopyException catch (error) {
        final code = error.code;
        final refusal = SignInFlow.inviteRefusals[code];

        if (refusal != null) {
          go(SignInModel.invitationRefused(page.token, invite, refusal, error));

          return;
        }

        final problems = error.signupFieldProblems;

        // A password that came in was the person choosing it: the password
        // form stays in front of them. Refused fields say so beside each.
        go(
          SignInState(
            AcceptInvitePage(
              page.token,
              invite: invite,
              readAs: page.readAs,
              preferPassword: sent != null,
              errorField: SignInFlow.invitePasswordRefusals.contains(code)
                  ? PasswordField.password
                  : null,
              problems: problems,
            ),
            alert: problems.isEmpty ? flow.refusal(error) : null,
          ),
          redrawn: false,
        );
      }
    });
  }

  /// "Use my password instead": the password form, despite the session held.
  void useInvitePassword() {
    final page = state?.page;

    if (page is! AcceptInvitePage || busy || page.invite == null) {
      return;
    }

    go(SignInState(page.copyWith(preferPassword: true)));
  }

  /// Ends the session of someone other than the invited person, and reads
  /// the invitation again with nobody signed in, as reopening the hosted page
  /// does.
  Future<void> signOutForInvitation() async {
    final page = state?.page;

    if (page is! AcceptInvitePage || page.invite == null) {
      return;
    }

    await act(FormCommand.signOutForInvitation, () async {
      await client.signOut();
      go(await readInvitation(page.token));
    });
  }

  /// Signing in, with the invited address filled in: accepting opens no
  /// session.
  void signInFromInvitation() {
    final page = state?.page;
    final flow = this.flow;

    if (page is! AcceptInvitePage || flow == null || busy) {
      return;
    }

    go(flow.opening(CanopySignInStart.signIn));

    final invite = page.invite;

    if (invite != null) {
      _fields = fields.copyWith(email: invite.email);
    }
  }
}
