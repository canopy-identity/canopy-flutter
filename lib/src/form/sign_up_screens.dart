import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_state.dart';
import 'login_screen.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'signup_fields.dart';
import 'wording_key.dart';
import 'words.dart';

/// How many digits an emailed code holds.
const int codeLength = 6;

/// The mark each refused link wears.
FormIcon refusalIcon(LinkRefusal refusal) => switch (refusal) {
  LinkRefusal.invalid || LinkRefusal.used => FormIcon.lock,
  LinkRefusal.expired => FormIcon.clock,
  LinkRefusal.replaced => FormIcon.mail,
};

/// The describers of signing up, verifying an address, resetting a password
/// and finishing a profile.
extension SignUpScreens on Screens {
  /// The sign-up screen, as `#register`: the provider buttons above, then
  /// the Environment's sign-up fields in its order with the email and
  /// password where it places them, and the way back to signing in.
  ScreenContent register(RegisterPage page, FormMessage? alert) {
    if (page.unavailable) {
      return ScreenContent(
        heading: t(WordingKey.registerHeading),
        subtitle: t(WordingKey.registerSubtitle),
        alert: FormMessage(
          MessageTone.error,
          t(WordingKey.registerUnavailable),
        ),
        sections: [
          [
            LinksBlock([
              link(
                t(WordingKey.registerBackToSignIn),
                FormCommand.openSignIn,
                back: true,
              ),
            ]),
          ],
        ],
      );
    }

    const submit = FormCommand.submitSignUp;
    final email = field(
      FieldName.email,
      FieldRole.email,
      t(WordingKey.registerEmailLabel),
      submit: submit,
    );
    final password = field(
      FieldName.password,
      FieldRole.newPassword,
      t(WordingKey.registerPasswordLabel),
      note: t(WordingKey.registerPolicyHint, policy()),
      submit: submit,
    );
    final asked = askFields(
      config.signupFields,
      page.problems,
      t(WordingKey.registerFirstNameLabel),
      t(WordingKey.registerLastNameLabel),
      email: email,
      password: password,
      submit: submit,
    );
    final providers = ways.social ? providerButtons(true)?.$1 : null;
    final summary = asked.summary;

    return ScreenContent(
      heading: t(WordingKey.registerHeading),
      subtitle: t(WordingKey.registerSubtitle),
      alert: asked.stray ? genericError() : alert,
      focus: asked.focus,
      sections: [
        if (providers != null) ...[
          [providers],
          [DividerBlock(t(WordingKey.loginOr))],
        ],
        [
          ?summary,
          ...asked.blocks,
          button(t(WordingKey.registerCreateAccountButton), submit),
        ],
        [
          FootnoteBlock(
            t(WordingKey.registerHaveAccount),
            link(t(WordingKey.registerSignInLink), FormCommand.openSignIn),
          ),
        ],
      ],
    );
  }

  /// "Check your email", for an address waiting to be verified, as
  /// `#verifyFirst`: the API emails a six-digit code, and beside it a link
  /// to the customer's site when the Environment's links point there, so the
  /// screen says which the email holds and takes the code.
  ScreenContent verifyFirst(VerifyFirstPage page, FormMessage? alert) {
    final withLink = config.authLinksBaseUrl != null;
    final code = field(
      FieldName.code,
      FieldRole.oneTimeCode,
      t(WordingKey.formVerifyCodeLabel),
      maxLength: codeLength,
      submit: FormCommand.verifyEmailCode,
      code: true,
    );

    return ScreenContent(
      heading: t(
        page.reason == VerifyReason.signUp
            ? WordingKey.formVerifySignUpHeading
            : WordingKey.formVerifySignInHeading,
      ),
      subtitle: t(
        withLink
            ? WordingKey.formVerifyCodeAndLinkBody
            : WordingKey.formVerifyCodeBody,
        {'email': WordValue.of(page.email)},
      ),
      alert: alert,
      focus: const FieldFocus(FieldName.code),
      sections: [
        [
          code,
          button(t(WordingKey.formVerifyVerify), FormCommand.verifyEmailCode),
        ],
        [
          button(
            t(WordingKey.formVerifyResend),
            FormCommand.resendVerificationCode,
            style: FormButtonStyle.secondary,
            isMain: false,
          ),
        ],
        [backToSignIn()],
      ],
    );
  }

  /// An email verification link the app was opened with, as `#verifyEmail`:
  /// a button to verify rather than verifying on arrival, so a mail scanner
  /// that opens the link does not spend it; then what became of it.
  ScreenContent verifyEmail(VerifyEmailPage page, FormMessage? alert) {
    final signIn = LinksBlock([
      link(t(WordingKey.commonSignIn), FormCommand.openSignIn),
    ]);

    switch (page.outcome) {
      case VerifyOutcome.resent:
        return ScreenContent(
          heading: t(WordingKey.verifyEmailResentTitle),
          subtitle:
              '${t(WordingKey.verifyEmailResentBody)} '
              '${t(WordingKey.deliveryTip)}',
          mark: const ScreenMark(FormIcon.mail),
        );
      case VerifyOutcome.verified || VerifyOutcome.already:
        return ScreenContent(
          heading: t(
            page.outcome == VerifyOutcome.already
                ? WordingKey.verifyEmailAlreadyVerifiedTitle
                : WordingKey.verifyEmailSuccessTitle,
          ),
          alert: FormMessage(
            MessageTone.success,
            t(WordingKey.verifyEmailSuccess),
          ),
          sections: [
            [signIn],
          ],
        );
      case VerifyOutcome.invalid ||
          VerifyOutcome.expired ||
          VerifyOutcome.replaced:
        final refusal = switch (page.outcome) {
          VerifyOutcome.expired => LinkRefusal.expired,
          VerifyOutcome.replaced => LinkRefusal.replaced,
          _ => LinkRefusal.invalid,
        };
        final (title, body) = switch (refusal) {
          LinkRefusal.expired => (
            WordingKey.verifyEmailRefusedExpiredTitle,
            WordingKey.verifyEmailRefusedExpiredBody,
          ),
          LinkRefusal.replaced => (
            WordingKey.verifyEmailRefusedReplacedTitle,
            WordingKey.verifyEmailRefusedReplacedBody,
          ),
          _ => (
            WordingKey.verifyEmailRefusedInvalidTitle,
            WordingKey.verifyEmailRefusedInvalidBody,
          ),
        };

        // An expired or replaced link still names its address, so the screen
        // offers a fresh one in one press. An invalid link names nobody:
        // signing in is the way to a new one.
        return ScreenContent(
          heading: t(title),
          subtitle: t(body),
          mark: ScreenMark(refusalIcon(refusal), MarkTone.quiet),
          alert: alert,
          sections: [
            [
              if (refusal == LinkRefusal.invalid)
                signIn
              else
                button(
                  t(WordingKey.verifyEmailResendButton),
                  FormCommand.resendVerificationLink,
                ),
            ],
          ],
        );
      case null:
        return ScreenContent(
          heading: t(WordingKey.verifyEmailTitle),
          subtitle: t(WordingKey.verifyEmailBody),
          mark: const ScreenMark(FormIcon.mail),
          alert: alert,
          focus: const ButtonFocus(FormCommand.verifyEmailLink),
          sections: [
            [
              button(
                t(WordingKey.verifyEmailVerify),
                FormCommand.verifyEmailLink,
              ),
            ],
          ],
        );
    }
  }

  /// Asking for a password reset, as `#forgotPassword`, by an emailed code:
  /// a reset link lands on Canopy's hosted page when the Environment's links
  /// are not the app's, which a phone app cannot return from.
  ScreenContent forgotPassword(FormMessage? alert) {
    final email = field(
      FieldName.email,
      FieldRole.email,
      t(WordingKey.forgotPasswordEmailLabel),
      submit: FormCommand.requestPasswordReset,
    );

    return ScreenContent(
      heading: t(WordingKey.forgotPasswordTitle),
      subtitle: t(WordingKey.formResetSubtitle),
      alert: alert,
      focus: const FieldFocus(FieldName.email),
      sections: [
        [
          email,
          button(t(WordingKey.formResetSend), FormCommand.requestPasswordReset),
        ],
        [backToSignIn()],
      ],
    );
  }

  /// The password updated, by a code or a link: said, with the way to sign
  /// in.
  ScreenContent _passwordUpdated() => ScreenContent(
    heading: t(WordingKey.resetPasswordSuccessTitle),
    alert: FormMessage(MessageTone.success, t(WordingKey.resetPasswordSuccess)),
    sections: [
      [
        LinksBlock([link(t(WordingKey.commonSignIn), FormCommand.openSignIn)]),
      ],
    ],
  );

  /// A new password with the code emailed to the address, as
  /// `#resetPassword` draws the new password, with the code before it; then
  /// the password updated.
  ScreenContent resetPasswordCode(
    ResetPasswordCodePage page,
    FormMessage? alert,
  ) {
    if (page.updated) {
      return _passwordUpdated();
    }

    const submit = FormCommand.resetPasswordWithCode;
    final code = field(
      FieldName.code,
      FieldRole.oneTimeCode,
      t(WordingKey.formResetCodeLabel),
      maxLength: codeLength,
      submit: submit,
      code: true,
    );
    final (password, confirm) = newPasswordFields(
      page.errorField == ResetCodeField.password,
      page.errorField == ResetCodeField.confirmPassword,
      submit,
    );
    // Two passwords that did not match are both asked again, from the first,
    // as the hosted reset page focuses it.
    final focus = switch (page.errorField) {
      ResetCodeField.password ||
      ResetCodeField.confirmPassword => FieldName.password,
      _ => FieldName.code,
    };

    return ScreenContent(
      heading: t(WordingKey.resetPasswordTitle),
      subtitle: t(WordingKey.formResetCodeBody, {
        'email': WordValue.of(page.email),
      }),
      alert: alert,
      focus: FieldFocus(focus),
      sections: [
        [
          code,
          password,
          confirm,
          button(t(WordingKey.resetPasswordSubmit), submit),
        ],
        [
          button(
            t(WordingKey.formResetResend),
            FormCommand.resendPasswordResetCode,
            style: FormButtonStyle.secondary,
            isMain: false,
          ),
        ],
        [backToSignIn()],
      ],
    );
  }

  /// A password reset link the app was opened with, as `#resetPassword`:
  /// the new password twice, then the password updated, or why the link can
  /// no longer be used.
  ScreenContent resetPassword(ResetPasswordPage page, FormMessage? alert) {
    switch (page.outcome) {
      case ResetUpdated():
        return _passwordUpdated();
      case ResetRefused(:final refusal):
        final (title, body) = switch (refusal) {
          LinkRefusal.invalid => (
            WordingKey.resetPasswordRefusedInvalidTitle,
            WordingKey.resetPasswordRefusedInvalidBody,
          ),
          LinkRefusal.expired => (
            WordingKey.resetPasswordRefusedExpiredTitle,
            WordingKey.resetPasswordRefusedExpiredBody,
          ),
          LinkRefusal.used => (
            WordingKey.resetPasswordRefusedUsedTitle,
            WordingKey.resetPasswordRefusedUsedBody,
          ),
          LinkRefusal.replaced => (
            WordingKey.resetPasswordRefusedReplacedTitle,
            WordingKey.resetPasswordRefusedReplacedBody,
          ),
        };

        return ScreenContent(
          heading: t(title),
          subtitle: t(body),
          mark: ScreenMark(refusalIcon(refusal), MarkTone.quiet),
          sections: [
            [
              LinksBlock([
                link(
                  t(WordingKey.resetPasswordRequestNewLink),
                  FormCommand.showForgotPassword,
                ),
              ]),
            ],
          ],
        );
      case null:
        const submit = FormCommand.resetPasswordWithLink;
        final (password, confirm) = newPasswordFields(
          page.errorField == PasswordField.password,
          page.errorField == PasswordField.confirmPassword,
          submit,
        );

        return ScreenContent(
          heading: t(WordingKey.resetPasswordTitle),
          subtitle: t(WordingKey.resetPasswordSubtitle),
          alert: alert,
          focus: FieldFocus(
            page.errorField == PasswordField.confirmPassword
                ? FieldName.confirmPassword
                : FieldName.password,
          ),
          sections: [
            [
              password,
              confirm,
              button(t(WordingKey.resetPasswordSubmit), submit),
            ],
            [backToSignIn()],
          ],
        );
    }
  }

  /// The new password, twice: "Choose a different password." beside the
  /// first after a breach, "Enter the same password in both fields." beside
  /// the second after a mismatch, and the policy under the second.
  (FieldBlock, FieldBlock) newPasswordFields(
    bool passwordError,
    bool confirmError,
    FormAction submit,
  ) => (
    field(
      FieldName.password,
      FieldRole.newPassword,
      t(WordingKey.resetPasswordPasswordLabel),
      error: passwordError ? t(WordingKey.resetPasswordChooseDifferent) : null,
      submit: submit,
    ),
    field(
      FieldName.confirmPassword,
      FieldRole.newPassword,
      t(WordingKey.resetPasswordConfirmLabel),
      note: t(WordingKey.resetPasswordPolicyHint, policy()),
      error: confirmError ? t(WordingKey.resetPasswordEnterSameTwice) : null,
      submit: submit,
    ),
  );

  /// "Finish your profile", as `#finishProfile`: every factor has cleared and
  /// the person owes answers to required sign-up fields. It asks only those,
  /// drawn as sign-up draws them, with one way on (Continue) and one way out
  /// (Sign out), which leaves the held sign-in to lapse.
  ScreenContent finishProfile(FinishProfilePage page, FormMessage? alert) {
    final hold = page.hold;
    final asked = askFields(
      hold.fields,
      page.problems,
      t(WordingKey.registerFirstNameLabel),
      t(WordingKey.registerLastNameLabel),
      email: null,
      password: null,
      submit: FormCommand.completeProfile,
    );
    final summary = asked.summary;
    final answers = <Block>[
      ?summary,
      ...asked.blocks,
      button(t(WordingKey.acceptInviteContinue), FormCommand.completeProfile),
    ];
    // Who is signed in, with the way out, stands apart from the answers, as
    // its own part.
    final who = WhoLineBlock(
      t(WordingKey.profileSignedInAs, {
        'email': WordValue.of(hold.identity.email),
      }),
      FormIcon.user,
      ok: false,
      link: link(
        t(WordingKey.acceptInviteSignOut),
        FormCommand.signOutOfProfile,
      ),
    );

    return ScreenContent(
      heading: t(WordingKey.profileTitle),
      subtitle: t(
        hold.fields.length == 1
            ? WordingKey.profileSubtitleOne
            : WordingKey.profileSubtitleMany,
        {'app': WordValue.of(config.productDisplayName)},
      ),
      alert: asked.stray ? genericError() : alert,
      progress: profileProgress(verify: page.verify),
      focus: asked.focus,
      sections: [
        answers,
        [who],
      ],
    );
  }

  /// The steps this sign-in showed, as `#profileProgress` names them:
  /// signing in, a second factor where one was asked, and this screen, the
  /// last.
  StepProgress profileProgress({required bool verify}) {
    final titles = [
      t(WordingKey.commonSignIn),
      if (verify) t(WordingKey.mfaEnrollVerifyStep),
      t(WordingKey.profileStepLabel),
    ];

    return StepProgress(
      steps: [
        for (final (index, title) in titles.indexed)
          index < titles.length - 1
              ? ProgressStep(
                  title,
                  ProgressStatus.done,
                  t(WordingKey.stepsDone, {'step': WordValue.of(title)}),
                )
              : ProgressStep(title, ProgressStatus.current, title),
      ],
      count: t(WordingKey.stepsCount, {
        'n': WordValue.ofInt(titles.length),
        'total': WordValue.ofInt(titles.length),
      }),
      accessibilityLabel: t(WordingKey.stepsProgress),
    );
  }

  /// The way back to signing in, with the back arrow.
  Block backToSignIn() => LinksBlock([
    link(t(WordingKey.commonBack), FormCommand.openSignIn, back: true),
  ]);

  /// The sentence for a refusal the form cannot place beside a field.
  FormMessage genericError() =>
      FormMessage(MessageTone.error, t(WordingKey.commonGenericError));

  /// The password policy's bounds, as its hint names them.
  WordVars policy() => {
    'min': WordValue.ofInt(config.passwordPolicy.minLength),
    'max': WordValue.ofInt(config.passwordPolicy.maxLength),
  };
}
