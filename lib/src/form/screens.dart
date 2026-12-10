import '../direct_api_types.dart';
import '../errors.dart';
import 'accept_invite_screen.dart';
import 'blocks.dart';
import 'fields.dart';
import 'footer.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'form_state.dart';
import 'form_value.dart';
import 'formats.dart';
import 'input_checks.dart';
import 'login_screen.dart';
import 'mfa_screens.dart';
import 'screen_content.dart';
import 'sign_in_flow.dart';
import 'sign_up_screens.dart';
import 'wording_key.dart';
import 'words.dart';

/// What every describer shares: the words, the request out, and the field,
/// button and link builders that read them.
abstract mixin class Describing {
  /// The words shown.
  Words get words;

  /// The request out, if any.
  Activity? get activity;

  /// The device's own formats for lists, numbers and dates, if given.
  FormLocaleFormats? get localeFormats;

  /// What the button for [action] says while it is busy, when it says more
  /// than a spinner.
  String? busyLabel(FormAction action);

  /// Lists, numbers and dates in the language shown.
  ValueFormats get formats => ValueFormats(words.text.language, localeFormats);

  /// The text for [key], with [vars] filled in.
  String t(WordingKey key, [WordVars vars = const {}]) => words.get(key, vars);

  /// A text or code field, disabled while a request is out, read aloud by its
  /// label and described by its error and its lines.
  FieldBlock field(
    FieldKey key,
    FieldRole role,
    String label, {
    String? placeholder,
    String? hint,
    String? note,
    String? error,
    String? optional,
    bool readOnly = false,
    int? maxLength,
    LinkBlock? under,
    FormAction? submit,
    bool code = false,
  }) => FieldBlock(
    key: key,
    role: role,
    label: label,
    placeholder: placeholder,
    hint: hint,
    note: note,
    error: error,
    optional: optional,
    readOnly: readOnly,
    disabled: activity != null,
    maxLength: maxLength,
    reveal: role.secure
        ? RevealControl(t(WordingKey.shellShow), t(WordingKey.shellHide))
        : null,
    under: under,
    submit: submit,
    accessibilityLabel: Screens.spoken(label, optional),
    accessibilityHint: Screens.described([error, hint, note]),
    code: code,
  );

  /// A button: busy when it is the one pressed, and, like every button, not
  /// pressable while a request is out.
  ButtonBlock button(
    String label,
    FormAction action, {
    FormButtonStyle style = FormButtonStyle.primary,
    bool isMain = true,
    ProviderMark? mark,
    FormIcon? icon,
  }) {
    final busy = activity?.action == action;

    return ButtonBlock(
      label: label,
      action: action,
      style: style,
      isMain: isMain,
      mark: mark,
      icon: icon,
      busy: busy,
      busyLabel: busy ? busyLabel(action) : null,
      disabled: activity != null,
      accessibilityLabel: label,
    );
  }

  /// A link. Links stay live while a request is out, as the hosted page's do;
  /// one pressed then does nothing, as every action does.
  LinkBlock link(String label, FormAction action, {bool back = false}) =>
      LinkBlock(
        label: label,
        action: action,
        back: back,
        accessibilityLabel: label,
      );
}

/// The describers: one pure function per screen, from the state, the
/// configuration, the words, what has been typed and what the device and the
/// app allow, to the [ScreenContent] the views draw. Each mirrors the web
/// form's function of the same name.
class Screens with Describing {
  /// The describers over [flow] and what was typed in [fields].
  Screens(
    this.flow,
    this.fields, {
    this.activity,
    this.showsCancel = false,
    this.signedInEmail,
    DateTime? now,
    this.localeFormats,
  }) : now = now ?? DateTime.now();

  /// The form's rules over the configuration and the words.
  final SignInFlow flow;

  /// What has been typed.
  final FormFields fields;

  @override
  final Activity? activity;

  /// The app asked for a Cancel control.
  final bool showsCancel;

  /// Who the client holds a session for now, which an invitation for someone
  /// else names.
  final String? signedInEmail;

  /// The time now, which decides whether an invitation's access has started.
  final DateTime now;

  @override
  final FormLocaleFormats? localeFormats;

  @override
  Words get words => flow.words;

  /// The Environment's configuration.
  CanopyDirectAuthConfig get config => flow.config;

  /// The ways in this device and app can offer.
  SignInWays get ways => flow.ways;

  /// The screen for [state].
  ScreenContent describe(SignInState state) {
    final alert = state.alert;
    final content = switch (state.page) {
      final LoginPage page => login(page, alert),
      final RegisterPage page => register(page, alert),
      final VerifyFirstPage page => verifyFirst(page, alert),
      final VerifyEmailPage page => verifyEmail(page, alert),
      ForgotPasswordPage() => forgotPassword(alert),
      final ResetPasswordPage page => resetPassword(page, alert),
      final ResetPasswordCodePage page => resetPasswordCode(page, alert),
      final FinishProfilePage page => finishProfile(page, alert),
      final AcceptInvitePage page => acceptInvite(page, alert),
      SignedInPage(:final identity) => _signedIn(identity),
      final MfaChallengePage page => mfaChallenge(page, alert),
      final MfaEnrollPage page => mfaEnroll(page, alert),
      final MfaEnrollmentCodesPage page => recoveryCodes(page, alert),
    };

    return marked(words, content, state.invalid).copyWith(
      cancel: cancel(t(WordingKey.commonCancel)),
      footer: FormFooter.of(config.branding, words),
    );
  }

  /// The signed-in screen, from the last step until the app moves on.
  ScreenContent _signedIn(CanopyDirectIdentity identity) => ScreenContent(
    heading: t(WordingKey.profileSignedInAs, {
      'email': WordValue.of(identity.email),
    }),
    mark: const ScreenMark(FormIcon.success, MarkTone.success),
  );

  /// The Cancel control, when the app asked for one.
  LinkBlock? cancel(String label) =>
      showsCancel ? link(label, FormCommand.cancel) : null;

  /// What a busy button says: the CAPTCHA being solved, or the address being
  /// checked.
  @override
  String? busyLabel(FormAction action) {
    if (activity?.solvingCaptcha ?? false) {
      return t(WordingKey.captchaVerifying);
    }

    return switch (action) {
      FormCommand.continueWithSso => t(WordingKey.loginCheckingEmail),
      FormCommand.verifyMfaWebAuthn => t(
        WordingKey.mfaChallengeWebauthnWaiting,
      ),
      FormCommand.enrollWebAuthn => t(WordingKey.mfaEnrollWebauthnWaiting),
      _ => null,
    };
  }

  /// A label as a screen reader says it, with the word that marks it
  /// optional.
  static String spoken(String label, String? optional) =>
      optional == null ? label : '$label, $optional';

  /// The lines that describe a control, error first, as one hint.
  static String? described(List<String?> lines) {
    final said = [
      for (final line in lines)
        if (line != null && line.isNotEmpty) line,
    ];

    return said.isEmpty ? null : said.join(' ');
  }
}

/// The form before it has a screen: its first load failed.
class LoadFailure extends FormValue {
  /// A failure with [error], drawn with these words.
  const LoadFailure({
    required this.error,
    required this.message,
    required this.retry,
    required this.cancel,
    this.footer,
  });

  /// Why the form could not load.
  final CanopyException error;

  /// The sentence that says so.
  final String message;

  /// What the button that loads the form again says.
  final String retry;

  /// What the Cancel control says.
  final String cancel;

  /// What is drawn under the card.
  final FormFooter? footer;

  /// The failed-load screen: the sentence, Try again, Cancel when asked, and
  /// the footer.
  ScreenContent content({required bool showsCancel}) => ScreenContent(
    heading: null,
    // The sentence is a paragraph of its own above the part that holds the
    // button.
    sections: [
      [ParagraphBlock(message)],
      [
        ButtonBlock(
          label: retry,
          action: FormCommand.retryLoad,
          style: FormButtonStyle.secondary,
          isMain: true,
          accessibilityLabel: retry,
        ),
      ],
    ],
    cancel: showsCancel
        ? LinkBlock(
            label: cancel,
            action: FormCommand.cancel,
            accessibilityLabel: cancel,
          )
        : null,
    footer: footer,
  );

  @override
  List<Object?> get props => [error, message, retry, cancel, footer];
}
