import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/allowed_ways.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/footer.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/input_checks.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';

import 'form_fixtures.dart';
import 'message_json.dart';

/// A state's name as the catalog groups it, `<group>/<state>`: the screen,
/// then what that screen shows (its outcome, refusal or step), whom the API
/// said the invitation was read as where it said (`as-invitee`, `as-other`),
/// then the message in its alert slot and whether the input checks stopped
/// it.
String catalogStateName(SignInState state) {
  final parts = _pageParts(state.page);
  final page = state.page;

  if (page is AcceptInvitePage &&
      page.refusal == null &&
      page.accepted == null) {
    final asInvitee = page.invite?.signedInAsInvitee;

    if (asInvitee != null) {
      parts.add(asInvitee ? 'as-invitee' : 'as-other');
    }
  }

  final alert = state.alert;

  if (alert != null) {
    parts.add('alert-${alert.tone.name}');
  }

  if (state.invalid.isNotEmpty) {
    parts.add('invalid');
  }

  return '${catalogGroup(state.page)}/${parts.join('-')}';
}

/// The group a page's states are listed under.
String catalogGroup(SignInPage page) => switch (page) {
  LoginPage() => 'sign-in',
  RegisterPage() => 'sign-up',
  VerifyFirstPage() || VerifyEmailPage() => 'verify',
  ForgotPasswordPage() ||
  ResetPasswordPage() ||
  ResetPasswordCodePage() => 'reset',
  MfaChallengePage() => 'second-factor',
  MfaEnrollPage() || MfaEnrollmentCodesPage() => 'set-up',
  FinishProfilePage() => 'profile',
  AcceptInvitePage() => 'invitation',
  SignedInPage() => 'signed-in',
};

List<String> _flag(bool on, String name) => on ? [name] : [];

List<String> _pageParts(SignInPage page) => switch (page) {
  LoginPage() => [
    'login',
    page.view.rawValue,
    ..._flag(page.otpSent, 'sent'),
    ..._flag(page.signupView, 'signup'),
    ..._flag(page.ssoEmail != null, 'required'),
    ..._flag(page.ssoNotFound, 'not-found'),
    ..._flag(page.ssoRecoveryOpen, 'recovery'),
    ..._flag(page.narrowing != null, 'narrowed'),
    ..._flag(page.narrowing?.ruledOutShown ?? false, 'ruled-out'),
  ],
  RegisterPage() => [
    'register',
    ..._flag(page.unavailable, 'unavailable'),
    ..._flag(page.problems.length == 1, 'problem'),
    ..._flag(page.problems.length > 1, 'problems'),
  ],
  VerifyFirstPage() => ['code', page.reason.rawValue],
  VerifyEmailPage() => ['link', page.outcome?.rawValue ?? 'valid'],
  ForgotPasswordPage() => ['forgot'],
  ResetPasswordPage() => [
    'link',
    switch (page.outcome) {
      ResetUpdated() => 'updated',
      ResetRefused(:final refusal) => refusal.rawValue,
      null => 'valid',
    },
    ..._flag(page.errorField != null, 'field-error'),
  ],
  ResetPasswordCodePage() => [
    'code',
    ..._flag(page.updated, 'updated'),
    ..._flag(page.errorField != null, 'field-error'),
  ],
  MfaChallengePage() => [
    page.active.rawValue,
    ..._flag(page.factors.length > 1, 'choice'),
    ..._flag(page.emailOtpSent, 'sent'),
    ..._flag(page.fieldError, 'refused'),
    ..._flag(page.webauthnFailed, 'failed'),
    ..._flag(page.ended, 'ended'),
  ],
  MfaEnrollPage() => [
    'enroll',
    page.active.rawValue,
    ..._flag(page.factors.length > 1, 'choice'),
    ..._flag(
      page.active == MfaEnrollmentFactor.totp && page.totp == null,
      'no-secret',
    ),
    ..._flag(page.webauthnFailed, 'failed'),
    ..._flag(page.expired, 'expired'),
    ..._flag(page.appNotOpened, 'app-not-opened'),
  ],
  MfaEnrollmentCodesPage() => [
    'codes',
    switch (page.next) {
      AfterCodesSignedIn() => 'then-signed-in',
      AfterCodesProfile() => 'then-profile',
    },
    ..._flag(page.verify, 'verified'),
    ..._flag(page.ackError, 'unticked'),
  ],
  FinishProfilePage() => [
    'finish',
    ..._flag(page.verify, 'verified'),
    ..._flag(page.problems.isNotEmpty, 'problems'),
  ],
  AcceptInvitePage() => _inviteParts(page),
  SignedInPage() => ['done'],
};

List<String> _inviteParts(AcceptInvitePage page) {
  final refusal = page.refusal;

  if (refusal != null) {
    return ['refused', refusal.rawValue];
  }

  final invite = page.invite;

  if (invite == null) {
    return ['unread'];
  }

  if (page.accepted != null) {
    return ['accepted', invite.intent.rawValue];
  }

  final proofs = [for (final method in invite.proofMethods) method.rawValue]
    ..sort();

  return [
    invite.intent.rawValue,
    proofs.join('+'),
    ..._flag(page.preferPassword, 'password'),
    ..._flag(page.errorField != null, 'field-error'),
    ..._flag(page.problems.isNotEmpty, 'problems'),
  ];
}

/// One state of the catalog: a screen to describe, or a load state.
sealed class CatalogEntry {
  const CatalogEntry(this.id);

  /// The state's name, `<group>/<state>`, with a variant after `~` where one
  /// state is shown more than one way.
  final String id;

  /// What the form draws in this state, `null` while loading.
  ScreenContent? content(Words words);
}

/// A screen: a state described over a configuration and what was typed.
final class CatalogScreen extends CatalogEntry {
  /// [state] named [id], drawn with these parts.
  const CatalogScreen(
    super.id,
    this.state, {
    required this.config,
    this.fields = const FormFields(),
    this.activity,
    this.returnUrl = true,
    this.showsCancel = false,
    this.signedInEmail,
    this.now,
  });

  /// The screen and what it shows.
  final SignInState state;

  /// What was typed.
  final FormFields fields;

  /// The request out, if any.
  final Activity? activity;

  /// The Environment's configuration.
  final CanopyDirectAuthConfig config;

  /// Whether the app gave a return address.
  final bool returnUrl;

  /// Whether the app asked for Cancel.
  final bool showsCancel;

  /// Who the client holds a session for.
  final String? signedInEmail;

  /// The moment the state is drawn at.
  final DateTime? now;

  /// The describers this state is drawn with, in [words].
  Screens screens(Words words) => Screens(
    SignInFlow(
      config,
      words,
      const FormPlatform(passkeys: true, webAuthn: true),
      hasReturnUrl: returnUrl,
    ),
    fields,
    activity: activity,
    showsCancel: showsCancel,
    signedInEmail: signedInEmail,
    now: now ?? CatalogStates.now,
  );

  @override
  ScreenContent content(Words words) => screens(words).describe(state);
}

/// The form reading the Environment.
final class CatalogLoading extends CatalogEntry {
  /// Loading, named [id].
  const CatalogLoading(super.id);

  @override
  ScreenContent? content(Words words) => null;
}

/// A first load that failed, in the Environment's words or in the form's
/// own when [themed] is false, with Cancel where [cancels].
final class CatalogFailed extends CatalogEntry {
  /// A failed load named [id].
  const CatalogFailed(
    super.id, {
    required this.themed,
    required this.cancels,
    required this.config,
  });

  /// Whether the words and look were read before the failure.
  final bool themed;

  /// Whether the app asked for Cancel.
  final bool cancels;

  /// The configuration whose footer is drawn.
  final CanopyDirectAuthConfig config;

  /// What the failed-load screen shows.
  LoadFailure failure(Words words) => LoadFailure(
    error: const CanopyUnreachableException(
      url: 'https://example.test',
      reason: 'offline',
    ),
    message: themed
        ? words.get(WordingKey.commonGenericError)
        : FallbackWords.message,
    retry: themed ? words.get(WordingKey.captchaReload) : FallbackWords.retry,
    cancel: themed ? words.get(WordingKey.commonCancel) : FallbackWords.cancel,
    footer: FormFooter.of(config.branding, words),
  );

  @override
  ScreenContent content(Words words) =>
      failure(words).content(showsCancel: cancels);
}

/// The states of the sign-in form, each named by [catalogStateName], with a
/// variant after `~` where one state is shown more than one way, then the
/// load states.
class CatalogStates {
  /// The states over the recorded configuration, alerts written in [words].
  CatalogStates(this.words) : _base = FormFixtures.recorded('config-reads', 0);

  /// The words the alerts are written in.
  final Words words;
  final Map<String, Object?> _base;
  final List<CatalogEntry> _entries = [];

  /// The moment invitation states are drawn at, so a start date is to come
  /// or past.
  static final DateTime now = DateTime.fromMillisecondsSinceEpoch(
    1800000000000,
    isUtc: true,
  );

  /// The address the states show.
  static const String email = 'ada@example.test';

  static const String _otpauth =
      'otpauth://totp/Example:ada%40example.test?secret=JBSWY3DPEHPK3PXP'
      '&issuer=Example';

  /// The recovery codes a setup shows.
  static const List<String> recoveryCodes = [
    '7KD2-9QWE',
    'M3XP-4LZA',
    'QH8R-2VNC',
    'TY6B-1JKS',
    'WE5F-8PMD',
    'ZC4N-7GHT',
    'B2LQ-6RXU',
    'DF9V-3SWY',
    'HJ1K-5TAE',
    'NP7M-0CBZ',
  ];

  static const Map<String, String> _footerLinks = {
    'support_url': 'mailto:help@example.test',
    'terms_url': 'https://example.test/terms',
    'privacy_url': 'https://example.test/privacy',
  };

  static const List<(String, String, String)> _providers = [
    ('google', 'google', 'Google'),
    ('github', 'github', 'GitHub'),
    ('microsoft', 'microsoft', 'Microsoft'),
    ('apple', 'apple', 'Apple'),
    ('acme', 'oidc', 'Acme SSO'),
  ];

  static Map<String, Object?> _provider((String, String, String) it) => {
    'slug': it.$1,
    'kind': it.$2,
    'display_name': it.$3,
  };

  static Map<String, Object?> _builtIn(String key, bool required) => {
    'key': key,
    'type': 'built_in',
    'required': required,
  };

  static Map<String, Object?> _own(
    String key,
    String type, {
    bool required = false,
    Map<String, Object?> more = const {},
  }) => {
    'key': key,
    'type': type,
    'required': required,
    'label': '${key[0].toUpperCase()}${key.substring(1)}',
    'person_can_see': true,
    ...more,
  };

  /// One field of every kind the Environment can ask at sign-up.
  static List<Map<String, Object?>> everyKind() => [
    _builtIn('first_name', true),
    _builtIn('last_name', false),
    _builtIn('email', true),
    _own(
      'company',
      'short_text',
      required: true,
      more: {'max_length': 80, 'help_text': 'Where you work'},
    ),
    _builtIn('password', true),
    _own('about', 'long_text', more: {'max_length': 500}),
    _own(
      'team',
      'dropdown',
      more: {
        'choices': [
          {'value': 'eng', 'label': 'Engineering'},
          {'value': 'ops', 'label': 'Operations'},
        ],
      },
    ),
    _own('seats', 'number', more: {'min': 1, 'max': 50}),
    _own(
      'terms',
      'checkbox',
      required: true,
      more: {'label': 'I accept the [terms](https://example.test/terms)'},
    ),
  ];

  /// The configuration with [changes] over the recorded one, on a device
  /// that runs passkeys.
  CanopyDirectAuthConfig config([Map<String, Object?> changes = const {}]) {
    final json = FormFixtures.copy(_base)! as Map<String, Object?>
      ..['native_passkeys_available'] = true
      ..addAll(FormFixtures.copy(changes)! as Map<String, Object?>);

    return directAuthConfigOf(directAuthConfigMessageFromJson(json));
  }

  void _add(
    SignInState state,
    CanopyDirectAuthConfig config, {
    String? variant,
    FormFields fields = const FormFields(),
    FormAction? activity,
    String? signedInEmail,
    bool showsCancel = false,
    bool returnUrl = true,
  }) {
    final name = catalogStateName(state);
    final page = state.page;
    // The address an invitation is for, as the form fills it in on arriving.
    final invited = page is AcceptInvitePage ? page.invite?.email : null;
    final shown = invited != null && fields.email.isEmpty
        ? fields.copyWith(email: invited)
        : fields;

    _entries.add(
      CatalogScreen(
        variant == null ? name : '$name~$variant',
        state,
        config: config,
        fields: shown,
        activity: activity == null ? null : Activity(activity),
        returnUrl: returnUrl,
        showsCancel: showsCancel,
        signedInEmail: signedInEmail,
        now: now,
      ),
    );
  }

  FormMessage _refusal(String code, {int status = 400}) =>
      words.refusal(CanopyRefusedException(code: code, status: status));

  static const CanopyDirectIdentity _identity = CanopyDirectIdentity(
    id: '00000000-0000-4000-8000-000000000001',
    email: email,
    firstName: 'Ada',
    lastName: 'Lovelace',
  );

  static List<CanopySignupFieldProblem> _problems(List<String> keys) => [
    for (final key in keys)
      CanopySignupFieldProblem(
        key: key,
        code: CanopySignupFieldProblemCode.required,
        message: '',
      ),
  ];

  /// The configuration with the branding's links and attribution set.
  CanopyDirectAuthConfig _branded(
    Map<String, String> links, {
    required bool attribution,
  }) {
    final branding =
        FormFixtures.copy(_base['branding'])! as Map<String, Object?>
          ..addAll(links)
          ..['attribution'] = attribution;

    return config({'branding': branding});
  }

  /// [state] with the footer under its card: every link and the mark, some
  /// links alone, the mark alone, and addresses the API would not take,
  /// which draw nothing.
  void _footers(SignInState state) {
    _add(state, _branded(_footerLinks, attribution: true), variant: 'footer');
    _add(
      state,
      _branded({'terms_url': _footerLinks['terms_url']!}, attribution: false),
      variant: 'footer-terms',
    );
    _add(
      state,
      _branded(_footerLinks, attribution: false),
      variant: 'footer-links',
    );
    _add(
      state,
      _branded(const {}, attribution: true),
      variant: 'footer-attribution',
    );
    _add(
      state,
      _branded(const {
        'support_url': 'help@example.test',
        'terms_url': 'http://example.test/terms',
      }, attribution: false),
      variant: 'footer-refused',
    );
  }

  /// The screen states, in their groups' order.
  List<CatalogScreen> screens() {
    _entries.clear();
    _signIn();
    _signUp();
    _verify();
    _reset();
    _secondFactor();
    _setUp();
    _profile();
    _invitation();
    _signedIn();

    return _entries.cast<CatalogScreen>();
  }

  /// Every state: the screens, then the load states.
  List<CatalogEntry> build() => [
    ...screens(),
    const CatalogLoading('load/loading'),
    CatalogFailed('load/failed', themed: true, cancels: true, config: config()),
    CatalogFailed(
      'load/failed-no-cancel',
      themed: true,
      cancels: false,
      config: config(),
    ),
    CatalogFailed(
      'load/failed-footer',
      themed: true,
      cancels: false,
      config: _branded(_footerLinks, attribution: true),
    ),
    CatalogFailed(
      'load/failed-unthemed',
      themed: false,
      cancels: true,
      config: config(),
    ),
    CatalogFailed(
      'load/failed-unthemed-no-cancel',
      themed: false,
      cancels: false,
      config: config(),
    ),
  ];

  void _signIn() {
    final providers = [for (final it in _providers) _provider(it)];
    final password = config({'allow_self_signup': true});
    final everyWay = config({
      'allow_self_signup': true,
      'email_otp_login_enabled': true,
      'passkey_login_enabled': true,
      'social_providers': providers,
    });
    final code = config({
      'password_login_enabled': false,
      'email_otp_login_enabled': true,
      'allow_self_signup': true,
    });
    final providersOnly = config({
      'password_login_enabled': false,
      'sso_login_enabled': false,
      'social_providers': providers,
    });
    final sso = config({
      'password_login_enabled': false,
      'allow_self_signup': false,
    });
    final nothing = config({
      'password_login_enabled': false,
      'email_otp_login_enabled': false,
      'passkey_login_enabled': false,
      'sso_login_enabled': false,
      'allow_self_signup': false,
      'social_providers': <Object?>[],
    });
    const typed = FormFields(email: email, password: 'correct horse');
    const withEmail = FormFields(email: email);
    SignInState login(LoginPage page, [FormMessage? alert]) =>
        SignInState(page, alert: alert);
    const passwordPage = LoginPage(LoginView.password);

    _add(login(passwordPage), password);
    _add(login(passwordPage), everyWay, variant: 'every-way');
    _footers(login(passwordPage));
    _add(
      login(passwordPage),
      password,
      variant: 'busy',
      fields: typed,
      activity: FormCommand.signInWithPassword,
    );
    _add(
      login(passwordPage, _refusal('auth.invalid_credentials', status: 401)),
      password,
      fields: typed,
    );
    _add(
      login(
        passwordPage,
        FormMessage(
          MessageTone.success,
          words.get(WordingKey.resetPasswordSuccess),
        ),
      ),
      password,
    );
    _add(
      const SignInState(
        passwordPage,
        invalid: [
          InvalidInput(
            FieldName.email,
            InputProblem.format,
            FormCommand.signInWithPassword,
          ),
        ],
      ),
      password,
      fields: const FormFields(email: 'ada'),
    );
    _add(
      login(
        const LoginPage(
          LoginView.password,
          narrowing: Narrowing(['password'], ssoAvailable: false),
        ),
      ),
      everyWay,
      fields: withEmail,
    );
    _add(
      login(
        const LoginPage(
          LoginView.password,
          narrowing: Narrowing(
            ['email_otp'],
            ssoAvailable: false,
            ruledOutShown: true,
          ),
        ),
        FormMessage(
          MessageTone.error,
          words.get(WordingKey.refusalsMethodNotAllowedUse, {
            'methods': WordValue.of(words.get(WordingKey.loginWaysEmailOtp)),
          }),
        ),
      ),
      everyWay,
      fields: withEmail,
    );

    _add(login(const LoginPage(LoginView.code)), code);
    _add(
      login(
        const LoginPage(LoginView.code),
        _refusal('auth.rate_limited', status: 429),
      ),
      code,
    );
    _add(
      login(const LoginPage(LoginView.code, otpSent: true)),
      code,
      fields: withEmail,
    );
    _add(
      login(
        const LoginPage(LoginView.code, otpSent: true),
        _refusal('auth.email_otp_login_invalid'),
      ),
      code,
      fields: withEmail,
    );

    _add(login(const LoginPage(LoginView.providers)), providersOnly);
    _add(login(const LoginPage(LoginView.sso)), sso);
    _add(
      login(const LoginPage(LoginView.sso)),
      sso,
      variant: 'checking',
      fields: withEmail,
      activity: FormCommand.continueWithSso,
    );
    _add(
      login(const LoginPage(LoginView.sso, ssoNotFound: true)),
      sso,
      fields: withEmail,
    );
    _add(
      login(const LoginPage(LoginView.sso, ssoEmail: email)),
      sso,
      fields: withEmail,
    );
    _add(
      login(const LoginPage(LoginView.sso, ssoEmail: email, ssoNotFound: true)),
      sso,
      fields: withEmail,
    );
    _add(
      login(
        const LoginPage(LoginView.sso, ssoEmail: email, ssoRecoveryOpen: true),
      ),
      sso,
      fields: withEmail,
    );
    _add(
      login(const LoginPage(LoginView.sso, ssoRecoveryOpen: true)),
      sso,
      fields: withEmail,
    );

    // The app's own Cancel, an app with no return address (no single sign-on
    // or social buttons), and an Environment offering no way to sign in.
    _add(login(passwordPage), password, variant: 'cancel', showsCancel: true);
    _add(
      login(passwordPage),
      everyWay,
      variant: 'no-return-url',
      returnUrl: false,
    );
    _add(login(const LoginPage(LoginView.sso)), nothing, variant: 'nothing');
  }

  void _signUp() {
    final open = config({
      'allow_self_signup': true,
      'signup_fields': everyKind(),
    });
    final few = config({
      'allow_self_signup': true,
      'social_providers': [for (final it in _providers.take(2)) _provider(it)],
    });
    final closed = config({'allow_self_signup': false});

    _add(const SignInState(RegisterPage()), open);
    _add(const SignInState(RegisterPage()), few, variant: 'providers');
    _add(
      const SignInState(RegisterPage()),
      open,
      variant: 'busy',
      fields: const FormFields(
        email: email,
        password: 'correct horse',
        firstName: 'Ada',
      ),
      activity: FormCommand.submitSignUp,
    );
    _add(
      SignInState(
        const RegisterPage(),
        alert: _refusal('auth.password_breached'),
      ),
      open,
    );
    _add(SignInState(RegisterPage(problems: _problems(['company']))), open);
    _add(
      SignInState(RegisterPage(problems: _problems(['company', 'terms']))),
      open,
    );
    _add(const SignInState(RegisterPage(unavailable: true)), closed);
  }

  void _verify() {
    final flow = config();

    for (final reason in [VerifyReason.signIn, VerifyReason.signUp]) {
      final page = VerifyFirstPage(email, reason);

      _add(SignInState(page), flow);
      _add(
        SignInState(
          page,
          alert: _refusal('auth.email_verification_code_invalid'),
        ),
        flow,
      );
    }

    final resent = words.get(WordingKey.formVerifyCodeResent, {
      'email': WordValue.of(email),
    });

    _add(
      SignInState(
        const VerifyFirstPage(email, VerifyReason.signUp),
        alert: FormMessage(
          MessageTone.success,
          '$resent ${words.get(WordingKey.deliveryTip)}',
        ),
      ),
      flow,
    );

    for (final outcome in [
      null,
      VerifyOutcome.verified,
      VerifyOutcome.invalid,
      VerifyOutcome.expired,
      VerifyOutcome.replaced,
    ]) {
      _add(SignInState(VerifyEmailPage('link', outcome)), flow);
    }

    _add(
      SignInState(
        const VerifyEmailPage('link'),
        alert: _refusal('server_error', status: 500),
      ),
      flow,
    );
  }

  void _reset() {
    final flow = config();

    _add(const SignInState(ForgotPasswordPage()), flow);
    _add(
      SignInState(
        const ForgotPasswordPage(),
        alert: _refusal('auth.rate_limited', status: 429),
      ),
      flow,
    );
    _add(const SignInState(ResetPasswordPage('link')), flow);
    _add(
      SignInState(
        const ResetPasswordPage('link'),
        alert: _refusal('auth.password_breached'),
      ),
      flow,
    );

    for (final refusal in LinkRefusal.values) {
      _add(SignInState(ResetPasswordPage('link', ResetRefused(refusal))), flow);
    }

    const code = ResetPasswordCodePage(email);

    _add(const SignInState(code), flow);
    _add(
      SignInState(code, alert: _refusal('auth.rate_limited', status: 429)),
      flow,
    );
    _add(
      const SignInState(
        ResetPasswordCodePage(
          email,
          errorField: ResetCodeField.confirmPassword,
        ),
      ),
      flow,
    );
    _add(
      SignInState(
        const ResetPasswordCodePage(email, errorField: ResetCodeField.code),
        alert: _refusal('auth.password_reset_code_invalid'),
      ),
      flow,
    );
    _add(const SignInState(ResetPasswordCodePage(email, updated: true)), flow);
  }

  void _secondFactor() {
    final flow = config({'mfa_trusted_device_days': 30});
    // A device, or an Environment, that cannot run a security key or passkey
    // for this app.
    final noKeys = config({
      'mfa_trusted_device_days': 30,
      'native_passkeys_available': false,
    });
    const every = [
      MfaFactor.webauthn,
      MfaFactor.totp,
      MfaFactor.emailOtp,
      MfaFactor.recoveryCode,
    ];
    MfaChallengePage challenge(MfaFactor active, List<MfaFactor> factors) =>
        MfaChallengePage('challenge', factors, active);
    SignInState shown(MfaChallengePage page, [FormMessage? alert]) =>
        SignInState(page, alert: alert);
    final codeRefused = _refusal('auth.mfa_code_invalid');

    _add(shown(challenge(MfaFactor.totp, [MfaFactor.totp])), flow);
    _add(shown(challenge(MfaFactor.totp, every)), flow);
    _add(
      shown(
        challenge(
          MfaFactor.totp,
          every,
        ).copyWith(fieldError: true, emailOtpSent: true),
        codeRefused,
      ),
      flow,
    );
    _add(
      shown(
        challenge(MfaFactor.totp, [MfaFactor.totp]).copyWith(ended: true),
        _refusal('auth.mfa_challenge_locked', status: 423),
      ),
      flow,
    );
    _add(shown(challenge(MfaFactor.emailOtp, every)), flow);
    _add(
      shown(challenge(MfaFactor.emailOtp, every).copyWith(emailOtpSent: true)),
      flow,
    );
    _add(
      shown(
        challenge(MfaFactor.emailOtp, every).copyWith(emailOtpSent: true),
        _refusal('auth.rate_limited', status: 429),
      ),
      flow,
    );
    _add(
      shown(
        challenge(
          MfaFactor.emailOtp,
          every,
        ).copyWith(emailOtpSent: true, fieldError: true),
        codeRefused,
      ),
      flow,
    );
    _add(shown(challenge(MfaFactor.recoveryCode, every)), flow);
    _add(
      shown(
        challenge(
          MfaFactor.recoveryCode,
          every,
        ).copyWith(emailOtpSent: true, fieldError: true),
        codeRefused,
      ),
      flow,
    );
    _add(shown(challenge(MfaFactor.webauthn, every)), flow);
    _add(
      shown(challenge(MfaFactor.webauthn, every)),
      flow,
      variant: 'waiting',
      activity: FormCommand.verifyMfaWebAuthn,
    );
    _add(
      shown(
        challenge(MfaFactor.webauthn, every).copyWith(webauthnFailed: true),
      ),
      flow,
    );
    // A challenge that offers only a key the device cannot use: the way
    // back, and why.
    _add(
      shown(challenge(MfaFactor.webauthn, const [])),
      noKeys,
      variant: 'unsupported',
    );
  }

  void _setUp() {
    final flow = config();
    final noKeys = config({'native_passkeys_available': false});
    const totp = CanopyMfaEnrollmentTotp(
      otpauthUri: _otpauth,
      manualEntryKey: 'JBSWY3DPEHPK3PXP',
    );
    MfaEnrollPage enroll(
      MfaEnrollmentFactor active,
      List<MfaEnrollmentFactor> factors,
    ) => MfaEnrollPage(
      'enrollment',
      factors,
      active == MfaEnrollmentFactor.totp ? totp : null,
      active,
    );
    const both = [MfaEnrollmentFactor.totp, MfaEnrollmentFactor.webauthn];
    const onlyTotp = [MfaEnrollmentFactor.totp];
    const onlyKey = [MfaEnrollmentFactor.webauthn];

    _add(SignInState(enroll(MfaEnrollmentFactor.totp, onlyTotp)), flow);
    _add(SignInState(enroll(MfaEnrollmentFactor.totp, both)), flow);
    _add(
      SignInState(
        enroll(MfaEnrollmentFactor.totp, onlyTotp),
        alert: _refusal('auth.mfa_code_invalid'),
      ),
      flow,
    );
    _add(
      SignInState(
        enroll(MfaEnrollmentFactor.totp, onlyTotp).copyWith(appNotOpened: true),
      ),
      flow,
    );
    _add(
      SignInState(
        enroll(MfaEnrollmentFactor.totp, both).copyWith(expired: true),
      ),
      flow,
    );
    _add(SignInState(enroll(MfaEnrollmentFactor.webauthn, onlyKey)), flow);
    _add(SignInState(enroll(MfaEnrollmentFactor.webauthn, both)), flow);
    _add(
      SignInState(
        enroll(
          MfaEnrollmentFactor.webauthn,
          onlyKey,
        ).copyWith(webauthnFailed: true),
      ),
      flow,
    );
    // Only a key is offered, on a device that cannot add one: why, and the
    // way back.
    _add(
      SignInState(enroll(MfaEnrollmentFactor.webauthn, onlyKey)),
      noKeys,
      variant: 'unsupported',
    );

    const signedIn = SignedInStep(_identity, null, recoveryCodes, null);

    _add(
      const SignInState(
        MfaEnrollmentCodesPage(AfterCodesSignedIn(signedIn), verify: true),
      ),
      flow,
    );
    _add(
      const SignInState(
        MfaEnrollmentCodesPage(
          AfterCodesSignedIn(signedIn),
          verify: true,
          ackError: true,
        ),
      ),
      flow,
    );
  }

  void _profile() {
    final flow = config();
    final fields = FormFixtures.signupFields([
      {
        'key': 'company',
        'type': 'short_text',
        'required': true,
        'label': 'Company',
        'help_text': 'Where you work',
        'person_can_see': true,
        'max_length': 80,
      },
      {
        'key': 'terms',
        'type': 'checkbox',
        'required': true,
        'label': 'I accept the [terms](https://example.test/terms)',
        'person_can_see': true,
      },
    ]);
    final hold = ProfileHold('hold', fields, '', _identity, null);

    _add(SignInState(FinishProfilePage(hold, verify: false)), flow);
    _add(SignInState(FinishProfilePage(hold, verify: true)), flow);
    _add(
      SignInState(
        FinishProfilePage(hold, verify: false),
        alert: _refusal('server_error', status: 500),
      ),
      flow,
    );
    _add(
      SignInState(
        FinishProfilePage(
          hold,
          verify: false,
          problems: _problems(['company', 'terms']),
        ),
      ),
      flow,
    );
  }

  void _invitation() {
    final flow = config();
    const inviteEmail = 'grace@example.test';
    const later = '2030-01-01T00:00:00.000Z';
    CanopyInvitationInfo invite([Map<String, Object?> change = const {}]) =>
        invitationInfoOf(
          invitationInfoMessageFromJson({
            'email': inviteEmail,
            'intent': 'activate',
            'organization_name': null,
            'node_name': null,
            'role_name': null,
            'effective_from': null,
            'effective_to': null,
            'inviter_name': 'Ada Lovelace',
            'proof_methods': ['session'],
            'first_name': 'Grace',
            'last_name': 'Hopper',
            'app_name': 'Analytical Engine',
            'inviter_email': null,
            'requires_sso': false,
            'signup_fields': [
              _builtIn('first_name', true),
              _builtIn('last_name', false),
              _builtIn('email', true),
              _builtIn('password', true),
            ],
            ...change,
          }),
        );
    CanopyInvitationInfo grant(List<String> proofs, bool? readAsInvitee) =>
        invite({
          'signed_in_as_invitee': readAsInvitee,
          'intent': 'grant',
          'organization_name': 'Initrode',
          'role_name': 'Member',
          'effective_from': later,
          'proof_methods': proofs,
          'signup_fields': null,
        });
    SignInState page(
      CanopyInvitationInfo info, [
      AcceptInvitePage Function(AcceptInvitePage page)? change,
    ]) {
      final shown = AcceptInvitePage('invite', invite: info);

      return SignInState(change == null ? shown : change(shown));
    }

    final activate = invite();
    const typed = FormFields(firstName: 'Grace', lastName: 'Hopper');
    final mismatch = page(
      activate,
      (it) => it.copyWith(errorField: PasswordField.confirmPassword),
    );

    _add(page(activate), flow, fields: typed);
    _add(mismatch, flow, fields: typed);
    _add(
      mismatch.copyWith(alert: _refusal('auth.password_breached')),
      flow,
      fields: typed,
    );
    _add(
      page(activate, (it) => it.copyWith(problems: _problems(['first_name']))),
      flow,
    );
    _add(
      page(invite({'intent': 'password_reset', 'signup_fields': null})),
      flow,
    );
    _add(
      page(
        invite({
          'intent': 'add_to_app',
          'proof_methods': ['password', 'session'],
          'signup_fields': null,
        }),
      ),
      flow,
    );
    _add(page(invite({'intent': 'add_to_app', 'signup_fields': null})), flow);

    final both = grant(['password', 'session'], null);
    final bothAsOther = grant(['password', 'session'], false);

    _add(page(both), flow);
    _add(page(bothAsOther), flow, signedInEmail: email);
    _add(
      page(bothAsOther, (it) => it.copyWith(preferPassword: true)),
      flow,
      signedInEmail: email,
    );
    _add(
      page(grant(['password', 'session'], true)),
      flow,
      signedInEmail: inviteEmail,
    );
    _add(
      page(both, (it) => it.copyWith(errorField: PasswordField.password)),
      flow,
    );
    _add(page(grant(['session'], null)), flow);
    _add(page(grant(['session'], false)), flow, signedInEmail: email);
    _add(page(grant(['session'], true)), flow, signedInEmail: inviteEmail);

    for (final refusal in InviteRefusal.values) {
      _add(
        SignInState(
          AcceptInvitePage(
            'invite',
            refusal: refusal,
            endedAt: refusal == InviteRefusal.windowEnded
                ? '2026-01-01T00:00:00.000Z'
                : null,
          ),
        ),
        flow,
      );
    }

    _add(const SignInState(AcceptInvitePage('invite')), flow);
    _add(
      page(activate, (it) => it.copyWith(accepted: FormFixtures.accepted())),
      flow,
    );
  }

  void _signedIn() {
    _add(const SignInState(SignedInPage(_identity)), config());
  }
}
