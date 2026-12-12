import '../direct_api_types.dart';
import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_state.dart';
import 'form_value.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'wording_key.dart';
import 'words.dart';

/// One part of the sign-in screen before the dividers are tidied: blocks that
/// offer the ways in named ([LoginBlocks]), or an "or" divider between two of
/// them ([LoginOr]).
sealed class LoginPiece extends FormValue {
  const LoginPiece();
}

/// Blocks that offer the [ways] named (none for a part that offers no way),
/// drawn as one part of the screen.
final class LoginBlocks extends LoginPiece {
  /// [blocks] offering [ways].
  const LoginBlocks(this.blocks, this.ways);

  /// What the part holds.
  final List<Block> blocks;

  /// The sign-in methods it offers.
  final List<String> ways;

  @override
  List<Object?> get props => [blocks, ways];
}

/// An "or" divider between two parts, drawn as a part of its own, or, when it
/// is a [heading] of the next part, as that part's first block.
final class LoginOr extends LoginPiece {
  /// The [divider], heading the next part or not.
  const LoginOr(this.divider, {this.heading = false});

  /// The divider.
  final Block divider;

  /// It heads the next part, the other ways' links.
  final bool heading;

  @override
  List<Object?> get props => [divider, heading];
}

typedef _Way = List<LoginPiece> Function(List<Block> blocks, String name);

/// The sign-in screen's describers.
extension LoginScreen on Screens {
  /// The sign-in screen, as the web form's `#login` draws it: the opening
  /// view the configuration picks (password, emailed code, single sign-on or
  /// the providers), the passkey and provider buttons above it on the view it
  /// opens on, the other ways in as links, and the sign-up footnote.
  ScreenContent login(LoginPage page, FormMessage? alert) {
    final passwordlessSignup = !config.passwordLoginEnabled && page.signupView;
    final (pieces, focus) = loginPieces(page);
    var shown = alert;

    if (ways.none) {
      shown = FormMessage(MessageTone.error, t(WordingKey.loginUnavailable));
    } else if (shown == null && page.otpSent) {
      shown = FormMessage(MessageTone.success, t(WordingKey.loginCodeSent));
    }

    return ScreenContent(
      heading: t(
        passwordlessSignup
            ? WordingKey.loginSignupHeading
            : WordingKey.loginSignInHeading,
      ),
      subtitle: t(
        passwordlessSignup
            ? WordingKey.loginSignupSubtitle
            : WordingKey.loginSignInSubtitle,
      ),
      alert: shown,
      focus: focus,
      sections: tidy(pieces),
    );
  }

  /// The sign-in screen's parts, each way the organization rules out left
  /// out, and what takes focus.
  (List<LoginPiece>, FocusTarget?) loginPieces(LoginPage page) {
    final passwordless = !config.passwordLoginEnabled;
    final passwordlessSignup = passwordless && page.signupView;
    final narrowing = page.narrowing;
    bool shows(String way) => narrowing?.allows(way) ?? true;
    final codeLink = config.emailOtpLoginEnabled
        ? (
            link(
              t(WordingKey.loginSignInWithCode),
              const ShowLogin(LoginView.code),
            ),
            'email_otp',
          )
        : null;
    final passwordLink = passwordless
        ? null
        : (
            link(
              t(WordingKey.loginUsePasswordInstead),
              const ShowLogin(LoginView.password),
            ),
            'password',
          );
    final ssoLink = ways.sso
        ? (
            link(
              t(WordingKey.loginSignInWithSso),
              const ShowLogin(LoginView.sso),
            ),
            'sso',
          )
        : null;
    // The way back to every way in, for someone with another address: only
    // once the ways are narrowed to one address's organization and the way on
    // screen was ruled out.
    final differentEmail = (narrowing?.ruledOutShown ?? false)
        ? link(
            t(WordingKey.loginUseDifferentEmail),
            FormCommand.useDifferentEmail,
          )
        : null;

    List<LoginPiece> otherWays(
      List<(LinkBlock, String)?> others, {
      required bool or,
    }) {
      final present = [for (final other in others) ?other];
      final showing = [
        for (final other in present)
          if (shows(other.$2)) other,
      ];
      final links = [for (final other in showing) other.$1, ?differentEmail];

      return [
        // The divider and the links are one group (`data-hp-ways`), as the
        // web form draws them.
        if (or && present.isNotEmpty)
          LoginOr(DividerBlock(t(WordingKey.loginOr)), heading: true),
        if (links.isNotEmpty)
          LoginBlocks(
            [LinksBlock(links)],
            [for (final other in showing) other.$2],
          ),
      ];
    }

    List<LoginPiece> way(List<Block> blocks, String name) => shows(name)
        ? [
            LoginBlocks(blocks, [name]),
          ]
        : const [];

    final signupFootnote = !config.allowSelfSignup
        ? const <LoginPiece>[]
        : [
            LoginBlocks([
              page.signupView
                  ? FootnoteBlock(
                      t(WordingKey.loginHaveAccount),
                      link(
                        t(WordingKey.loginSignInLink),
                        FormCommand.openSignIn,
                      ),
                    )
                  : FootnoteBlock(
                      t(WordingKey.loginNoAccount),
                      link(
                        t(WordingKey.loginCreateAccount),
                        FormCommand.openSignUp,
                      ),
                    ),
            ], const []),
          ];
    FocusTarget? focus;
    List<LoginPiece> viewPieces;

    switch (page.view) {
      case LoginView.password:
        final email = field(
          FieldName.email,
          FieldRole.username,
          t(WordingKey.loginEmailLabel),
          submit: FormCommand.signInWithPassword,
        );
        final password = field(
          FieldName.password,
          FieldRole.currentPassword,
          t(WordingKey.loginPasswordLabel),
          under: link(
            t(WordingKey.loginForgotPassword),
            FormCommand.showForgotPassword,
          ),
          submit: FormCommand.signInWithPassword,
        );

        focus = FieldFocus(
          fields.email.isEmpty ? FieldName.email : FieldName.password,
        );
        viewPieces = [
          ...way([
            email,
            password,
            button(
              t(WordingKey.loginSignInButton),
              FormCommand.signInWithPassword,
            ),
          ], 'password'),
          ...otherWays([codeLink, ssoLink], or: true),
          ...signupFootnote,
        ];
      case LoginView.code:
        final (pieces, target) = _codeView(
          page,
          otherWays([passwordLink, ssoLink], or: false),
          way,
        );

        focus = target;
        viewPieces = [...pieces, if (!page.otpSent) ...signupFootnote];
      case LoginView.sso:
        final (pieces, target) = _ssoView(page, way);

        focus = target;
        viewPieces = pieces;
      case LoginView.providers:
        viewPieces = signupFootnote;
    }

    // The provider buttons show on the view the form opens on, not on a step
    // the person chose from it or one a form led to.
    final providers = opensOnProviders(page)
        ? providerButtons(passwordlessSignup, shows)
        : null;
    final providerPieces = [
      if (providers != null) LoginBlocks([providers.$1], providers.$2),
    ];

    if (ways.none) {
      return (const <LoginPiece>[], focus);
    }

    if (providers != null && page.view != LoginView.providers) {
      return (
        [
          ...providerPieces,
          LoginOr(DividerBlock(t(WordingKey.loginOr))),
          ...viewPieces,
        ],
        focus,
      );
    }

    return ([...providerPieces, ...viewPieces], focus);
  }

  /// The emailed-code view, as `#codeView`: the address and "Email me a
  /// code", then, once it is sent, the address read-only, the code and the
  /// way to send it again.
  (List<LoginPiece>, FocusTarget?) _codeView(
    LoginPage page,
    List<LoginPiece> others,
    _Way way,
  ) {
    if (page.otpSent) {
      final email = field(
        FieldName.email,
        FieldRole.username,
        t(WordingKey.loginEmailLabel),
        readOnly: true,
      );
      final code = field(
        FieldName.code,
        FieldRole.oneTimeCode,
        t(WordingKey.loginSignInCodeLabel),
        hint: t(WordingKey.loginSignInCodeHint),
        maxLength: 6,
        submit: FormCommand.submitCode,
        code: true,
      );

      // The code, sending it again and another address are three forms, as
      // `#codeView` draws them.
      return (
        [
          LoginBlocks([
            email,
            code,
            button(t(WordingKey.loginVerifyAndSignIn), FormCommand.submitCode),
          ], const []),
          LoginBlocks([
            button(
              t(WordingKey.loginResendCode),
              FormCommand.resendCode,
              style: FormButtonStyle.secondary,
              isMain: false,
            ),
          ], const []),
          LoginBlocks([
            LinksBlock([
              link(
                t(WordingKey.loginUseDifferentEmail),
                FormCommand.changeEmailForCode,
              ),
            ]),
          ], const []),
        ],
        const FieldFocus(FieldName.code),
      );
    }

    final email = field(
      FieldName.email,
      FieldRole.username,
      t(WordingKey.loginEmailLabel),
      submit: FormCommand.requestCode,
    );

    return (
      [
        ...way([
          email,
          button(t(WordingKey.loginEmailMeACode), FormCommand.requestCode),
        ], 'email_otp'),
        ...others,
      ],
      const FieldFocus(FieldName.email),
    );
  }

  /// The single sign-on view, as `#ssoView`: the work email and Continue,
  /// and the recovery code an administrator signs in with while single
  /// sign-on is down.
  (List<LoginPiece>, FocusTarget?) _ssoView(LoginPage page, _Way way) {
    final required = page.ssoEmail != null;
    final hasOtherWays =
        config.passwordLoginEnabled || config.emailOtpLoginEnabled;
    final notFound = page.ssoNotFound
        ? t(
            required
                ? WordingKey.loginSsoRequiredUnavailable
                : WordingKey.loginSsoNotSetUp,
          )
        : null;
    final email = field(
      FieldName.email,
      FieldRole.username,
      t(WordingKey.loginWorkEmailLabel),
      placeholder: t(WordingKey.loginWorkEmailPlaceholder),
      note: notFound == null && required
          ? t(WordingKey.loginSsoRequiredHint)
          : null,
      error: notFound,
      submit: FormCommand.continueWithSso,
    );
    final recovery = DisclosureBlock(
      title: t(WordingKey.loginSsoRecoveryToggle),
      isOpen: page.ssoRecoveryOpen,
      toggle: FormCommand.toggleSsoRecovery,
      blocks: [
        ParagraphBlock(t(WordingKey.loginSsoRecoveryHint)),
        field(
          FieldName.email,
          FieldRole.username,
          t(WordingKey.loginEmailLabel),
          submit: FormCommand.signInWithSsoRecoveryCode,
        ),
        field(
          FieldName.code,
          FieldRole.recoveryCode,
          t(WordingKey.loginSsoRecoveryCodeLabel),
          submit: FormCommand.signInWithSsoRecoveryCode,
          code: true,
        ),
        button(
          t(WordingKey.loginSsoRecoverySubmit),
          FormCommand.signInWithSsoRecoveryCode,
          isMain: false,
        ),
      ],
    );
    final links = [
      if (hasOtherWays && !required)
        link(t(WordingKey.loginUseAnotherWay), FormCommand.openSignIn),
      if (required)
        link(
          t(WordingKey.loginUseDifferentEmail),
          FormCommand.useDifferentEmail,
        ),
    ];

    return (
      [
        ...way([
          email,
          button(
            t(WordingKey.loginContinueWithSso),
            FormCommand.continueWithSso,
          ),
        ], 'sso'),
        LoginBlocks([
          recovery,
          if (links.isNotEmpty) LinksBlock(links),
        ], const []),
      ],
      // An address already filled in, by the lookup or a refused password, is
      // not typed again: focus goes to the button, so whatever the person
      // types next (often the password they were about to type) lands in no
      // field, never shown in the plain-text Work email.
      page.ssoRecoveryOpen
          ? const FieldFocus(FieldName.code)
          : fields.email.isEmpty || notFound != null
          ? const FieldFocus(FieldName.email)
          : const ButtonFocus(FormCommand.continueWithSso),
    );
  }

  /// The passkey and provider buttons the opening view leads with, as
  /// `#providerButtons`, and the ways they offer; each way [shows] rules out
  /// is left out. `null` when there are none.
  (ProvidersBlock, List<String>)? providerButtons(
    bool passwordlessSignup, [
    bool Function(String way)? shows,
  ]) {
    final buttons = <(ButtonBlock, String)>[
      // A first passkey is added after signing in another way, so signing up
      // offers none.
      if (ways.passkey && !passwordlessSignup)
        (
          button(
            t(WordingKey.loginSignInWithPasskey),
            FormCommand.signInWithPasskey,
            style: FormButtonStyle.social,
            isMain: false,
            mark: ProviderMark.passkey,
          ),
          'passkey',
        ),
      if (ways.social)
        for (final provider in config.socialProviders)
          (
            button(
              t(WordingKey.loginContinueWithProvider, {
                'name': WordValue.of(provider.displayName),
              }),
              SignInWithProvider(provider.slug),
              style: FormButtonStyle.social,
              isMain: false,
              mark: providerMark(provider.kind),
            ),
            wayOf(provider),
          ),
    ];
    final showing = [
      for (final button in buttons)
        if (shows?.call(button.$2) ?? true) button,
    ];

    if (showing.isEmpty) {
      return null;
    }

    return (
      ProvidersBlock([
        for (final button in showing) button.$1,
      ], t(WordingKey.loginSocialGroupLabel)),
      [for (final button in showing) button.$2],
    );
  }

  /// Whether the passkey and provider buttons show: on the view the form
  /// opens on, not on a step the person chose from it or one a form led to.
  bool opensOnProviders(LoginPage page) =>
      (ways.social || ways.passkey) &&
      page.view == flow.openingView() &&
      !page.otpSent &&
      page.ssoEmail == null &&
      !page.ssoRecoveryOpen;
}

/// A provider's mark: its own for the providers Canopy knows, the generic one
/// for a custom provider.
ProviderMark providerMark(CanopySocialProviderKind kind) => switch (kind) {
  CanopySocialProviderKind.google => ProviderMark.google,
  CanopySocialProviderKind.github => ProviderMark.github,
  CanopySocialProviderKind.microsoft => ProviderMark.microsoft,
  CanopySocialProviderKind.apple => ProviderMark.apple,
  _ => ProviderMark.generic,
};

/// A social provider's sign-in method, as an organization's policy names it.
String wayOf(CanopySocialProvider provider) =>
    provider.kind == CanopySocialProviderKind.oidc
    ? 'oidc:${provider.slug}'
    : provider.kind.rawValue;

/// The parts drawn: a part that offers ways only while one of them shows,
/// and a divider only between two shown ways, as `#tidy` leaves them. A
/// divider that heads the next part is drawn in it; any other is a part of
/// its own.
List<List<Block>> tidy(List<LoginPiece> pieces) {
  final sections = <List<Block>>[];
  Block? heading;
  var wayBefore = false;

  for (var index = 0; index < pieces.length; index += 1) {
    switch (pieces[index]) {
      case LoginBlocks(:final blocks, ways: final offered):
        sections.add([?heading, ...blocks]);
        heading = null;
        wayBefore = wayBefore || offered.isNotEmpty;
      case LoginOr(:final divider, heading: final heads):
        final later = pieces.skip(index + 1).toList();
        final wayAfter = later.any(
          (it) => it is LoginBlocks && it.ways.isNotEmpty,
        );

        if (!wayBefore || !wayAfter) {
          continue;
        }

        wayBefore = false;

        if (heads && later.firstOrNull is LoginBlocks) {
          heading = divider;
        } else {
          sections.add([divider]);
        }
    }
  }

  return sections;
}
