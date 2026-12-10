import '../direct_account_types.dart';
import '../direct_api_types.dart';
import '../direct_types.dart';
import '../errors.dart';
import 'account_state.dart';
import 'account_wording_key.dart';
import 'blocks.dart';
import 'canopy_account_types.dart';
import 'fields.dart';
import 'footer.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'formats.dart';
import 'input_checks.dart';
import 'mfa_screens.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'sign_in_flow.dart';
import 'signup_fields.dart';
import 'wording_key.dart';
import 'words.dart';

part 'account_change_screens.dart';
part 'account_profile_screen.dart';
part 'account_proof_screens.dart';
part 'account_security_screen.dart';

/// The longest authenticator code an account field takes, as the web account
/// form's `maxlength`.
const int accountTotpLength = 6;

/// The longest emailed code an account field takes.
const int accountEmailCodeLength = 6;

/// The longest recovery code an account field takes.
const int accountRecoveryCodeLength = 19;

/// The longest name a new method takes.
const int accountFactorLabelLength = 80;

/// The account form's describers: one pure function per screen, from the
/// state, the configuration, the words and what has been typed to the
/// [ScreenContent] the views draw, each mirroring the web account form's
/// function of the same name.
class AccountScreens with Describing {
  /// The describers over [config], [words] and what was typed in [fields].
  ///
  /// [platform] is what the device can do, narrowed to what the Environment
  /// allows. [hasReturnUrl] says the app gave the address linking a social
  /// account comes back to. [data] is the security settings as last read,
  /// which the change screens read what the person holds from. [zone] moves
  /// a UTC time to the zone dates are written in where the device writes
  /// none itself; the device's own when `null`.
  AccountScreens(
    this.config,
    this.words,
    this.fields, {
    this.activity,
    required FormPlatform platform,
    this.hasReturnUrl = false,
    this.data,
    this.localeFormats,
    this.zone,
  }) : platform = platform.allowing(config);

  /// The Environment's configuration.
  final CanopyDirectAuthConfig config;

  @override
  final Words words;

  /// What has been typed.
  final FormFields fields;

  @override
  final Activity? activity;

  /// What this device can do in this Environment: adding a sign-in passkey
  /// needs passkeys, and a security key or a passkey as a second factor
  /// needs WebAuthn.
  final FormPlatform platform;

  /// The app gave the address linking a social account comes back to.
  final bool hasReturnUrl;

  /// The security settings as last read.
  final AccountOverview? data;

  @override
  final FormLocaleFormats? localeFormats;

  /// Moves a UTC time to the zone dates are written in, or `null` for the
  /// device's.
  final DateTime Function(DateTime utc)? zone;

  /// The screen for [state].
  ScreenContent describe(AccountState state) {
    final alert = state.alert;
    final content = switch (state.page) {
      SecurityAccountPage(:final overview) => security(overview, alert),
      ProfileAccountPage(:final page) => profile(page, alert),
      PasswordAccountPage(:final form) => password(form, alert),
      EmailAccountPage(:final page) => email(page, alert),
      EmailCodeAccountPage(:final email) => emailCode(email, alert),
      LinkedAccountPage(:final page) => linked(page, alert),
      StepUpAccountPage(:final page) => stepUp(page, alert),
      FirstProofAccountPage(:final page) => firstProof(page, alert),
      AddMethodAccountPage() => addMethod(alert),
      AddTotpAccountPage(:final page) => addTotp(page, alert),
      AddWebAuthnAccountPage(:final passkey, :final failed) => addWebAuthn(
        passkey,
        failed,
        alert,
      ),
      CodesAccountPage(:final page) => codes(page, alert),
      ConfirmAccountPage(:final kind) => confirm(kind, alert),
      EndedAccountPage() => ScreenContent(
        heading: m(AccountWordingKey.expiredTitle),
        subtitle: m(AccountWordingKey.sessionExpired),
        mark: const ScreenMark(FormIcon.clock, MarkTone.quiet),
      ),
      SignedOutAccountPage() => ScreenContent(
        heading: m(AccountWordingKey.sessionsSignedOutTitle),
        subtitle: m(AccountWordingKey.sessionsSignedOutBody),
        mark: const ScreenMark(FormIcon.signOut, MarkTone.success),
      ),
    };

    return marked(
      words,
      content,
      state.invalid,
    ).copyWith(footer: FormFooter.of(config.branding, words));
  }

  /// What a busy button says beyond a spinner: the profile's Save says it is
  /// saving, and a passkey's or security key's button says it is waiting for
  /// the key.
  @override
  String? busyLabel(FormAction action) => switch (action) {
    FormCommand.saveProfile => m(AccountWordingKey.profileSaving),
    FormCommand.proveWithPasskey => m(AccountWordingKey.stepUpWebauthnWaiting),
    AddKey(:final passkey) => m(
      passkey
          ? AccountWordingKey.addFactorWebauthnPasskeyWaiting
          : AccountWordingKey.addFactorWebauthnWaiting,
    ),
    _ => null,
  };

  // Shared pieces

  /// The account form's own text for [key].
  String m(AccountWordingKey key, [WordVars vars = const {}]) =>
      words.named(key.key, vars);

  /// A day as the security settings write it.
  String date(String value) => formats.mediumDate(value, zone: zone);

  /// The tabs between the security settings and the profile.
  TabsBlock tabs(CanopyAccountStart current) => TabsBlock([
    FormTab(
      label: m(AccountWordingKey.tabsSecurity),
      icon: FormIcon.shield,
      current: current == CanopyAccountStart.security,
      action: const ShowAccountTab(CanopyAccountStart.security),
    ),
    FormTab(
      label: m(AccountWordingKey.tabsProfile),
      icon: FormIcon.user,
      current: current == CanopyAccountStart.profile,
      action: const ShowAccountTab(CanopyAccountStart.profile),
    ),
  ], m(AccountWordingKey.tabsLabel));

  /// A footer's note with each count bold: the words with each count's place
  /// marked, then cut at the marks.
  List<NoteRun> note(AccountWordingKey key, Map<String, int> counts) {
    final marks = {
      for (final name in counts.keys) name: WordValue.of('%%$name%%'),
    };
    final values = {
      for (final MapEntry(:key, :value) in counts.entries)
        key: value.toString(),
    };

    return runs(m(key, marks), values);
  }

  /// The security settings' copy of what the person holds, which the change
  /// screens read.
  CanopyAccountSecurity? get held => data?.security;

  /// The proof the person gives before a change.
  AccountProof get proof {
    final held = this.held;

    return held == null ? const NoProof() : proofOf(held);
  }

  static final RegExp _mark = RegExp(r'%%(\w+)%%');

  /// [text] cut at each `%%name%%`, the mark's value drawn bold in its place.
  static List<NoteRun> runs(String text, Map<String, String> values) {
    final runs = <NoteRun>[];
    var last = 0;

    for (final match in _mark.allMatches(text)) {
      runs
        ..add(NoteRun(text.substring(last, match.start), bold: false))
        ..add(NoteRun(values[match.group(1)] ?? '', bold: true));
      last = match.end;
    }

    runs.add(NoteRun(text.substring(last), bold: false));

    return [
      for (final run in runs)
        if (run.text.isNotEmpty) run,
    ];
  }

  /// A provider's mark, by the kind the API names: its own for the providers
  /// Canopy knows, the generic one for any other.
  static ProviderMark providerMark(String kind) => switch (kind) {
    'google' => ProviderMark.google,
    'github' => ProviderMark.github,
    'microsoft' => ProviderMark.microsoft,
    'apple' => ProviderMark.apple,
    _ => ProviderMark.generic,
  };

  /// How the person proves it's them before a change, from `step_up_proofs`:
  /// the second factors offered, else the password, else an emailed code.
  static AccountProof proofOf(CanopyAccountSecurity security) {
    final proofs = [for (final proof in security.stepUpProofs) proof.rawValue];
    final factors = [
      for (final factor in SecondProof.values)
        if (proofs.contains(factor.rawValue)) factor,
    ];

    if (factors.isNotEmpty) {
      return FactorsProof(factors);
    }

    if (proofs.contains('password')) {
      return const PasswordProof();
    }

    if (proofs.contains('email_code')) {
      return const EmailCodeProof();
    }

    return const NoProof();
  }

  /// The factor a change form proves with: the one chosen when it is
  /// offered, else a passkey where this device can use one, else the first
  /// that takes a code.
  static SecondProof activeProof(
    List<SecondProof> factors,
    SecondProof? selected, {
    required bool passkeyUsable,
  }) {
    final offered = [
      for (final factor in factors)
        if (factor != SecondProof.webauthn || passkeyUsable) factor,
    ];

    if (selected != null && offered.contains(selected)) {
      return selected;
    }

    if (factors.contains(SecondProof.webauthn) && passkeyUsable) {
      return SecondProof.webauthn;
    }

    return factors.where((it) => it != SecondProof.webauthn).firstOrNull ??
        SecondProof.webauthn;
  }

  /// The line that says how to prove with [factor].
  static AccountWordingKey proofHint(SecondProof factor) => switch (factor) {
    SecondProof.webauthn => AccountWordingKey.stepUpWebauthnHint,
    SecondProof.totp => AccountWordingKey.stepUpTotpHint,
    SecondProof.recoveryCode => AccountWordingKey.stepUpRecoveryHint,
  };

  /// A factor's name in the choice (`stepUp.factor_tab.<factor>`).
  static AccountWordingKey proofTab(SecondProof factor) => switch (factor) {
    SecondProof.webauthn => AccountWordingKey.stepUpFactorTabWebauthn,
    SecondProof.totp => AccountWordingKey.stepUpFactorTabTotp,
    SecondProof.recoveryCode => AccountWordingKey.stepUpFactorTabRecoveryCode,
  };

  /// A factor's icon.
  static FormIcon proofIcon(SecondProof factor) => switch (factor) {
    SecondProof.webauthn => FormIcon.key,
    SecondProof.totp => FormIcon.phone,
    SecondProof.recoveryCode => FormIcon.lock,
  };

  /// A factor's title in the list of ways to prove it's you.
  static WordingKey methodTitle(SecondProof factor) => switch (factor) {
    SecondProof.webauthn => WordingKey.mfaChallengeMethodsWebauthnTitle,
    SecondProof.totp => WordingKey.mfaChallengeMethodsTotpTitle,
    SecondProof.recoveryCode => WordingKey.mfaChallengeMethodsRecoveryCodeTitle,
  };

  /// A factor's detail in the list of ways to prove it's you.
  static WordingKey methodDetail(SecondProof factor) => switch (factor) {
    SecondProof.webauthn => WordingKey.mfaChallengeMethodsWebauthnDetail,
    SecondProof.totp => WordingKey.mfaChallengeMethodsTotpDetail,
    SecondProof.recoveryCode =>
      WordingKey.mfaChallengeMethodsRecoveryCodeDetail,
  };
}

/// A short device name ("Chrome on macOS") for a user-agent string, as the
/// hosted page reads it.
abstract final class DeviceNames {
  /// The browser a user-agent string names, first match first.
  static final List<(RegExp, String)> browsers = [
    (RegExp(r'\bEdg(e|A|iOS)?/'), 'Edge'),
    (RegExp(r'\b(OPR|Opera)/'), 'Opera'),
    (RegExp(r'\b(Firefox|FxiOS)/'), 'Firefox'),
    (RegExp(r'\bSamsungBrowser/'), 'Samsung Internet'),
    (RegExp(r'\b(Chrome|CriOS)/'), 'Chrome'),
    (RegExp(r'\bVersion/[\d.]+.*\bSafari/'), 'Safari'),
  ];

  /// The operating system a user-agent string names, first match first.
  static final List<(RegExp, String)> systems = [
    (RegExp(r'\biPhone\b'), 'iOS'),
    (RegExp(r'\biPad\b'), 'iPadOS'),
    (RegExp(r'\bAndroid\b'), 'Android'),
    (RegExp(r'\bWindows NT\b'), 'Windows'),
    (RegExp(r'\bCrOS\b'), 'ChromeOS'),
    (RegExp(r'\bMac OS X\b'), 'macOS'),
    (RegExp(r'\bLinux\b'), 'Linux'),
  ];

  static final RegExp _phone = RegExp(
    'mobile|iphone|android',
    caseSensitive: false,
  );

  /// The name the first pattern of [table] that [value] matches gives.
  static String? first(List<(RegExp, String)> table, String value) {
    for (final (pattern, name) in table) {
      if (pattern.hasMatch(value)) {
        return name;
      }
    }

    return null;
  }

  /// The name for [userAgent]: the browser on the system when both are
  /// known, else whichever is, else [fallback].
  static String name(String? userAgent, String fallback, Words words) {
    if (userAgent == null || userAgent.isEmpty) {
      return fallback;
    }

    final browser = first(browsers, userAgent);
    final system = first(systems, userAgent);

    if (browser != null && system != null) {
      return words.named(AccountWordingKey.deviceName.key, {
        'browser': WordValue.of(browser),
        'os': WordValue.of(system),
      });
    }

    return browser ?? system ?? fallback;
  }

  /// The icon a session's row wears: a question for no user-agent, a phone
  /// for a phone's, else a laptop.
  static FormIcon icon(String? userAgent) {
    if (userAgent == null || userAgent.isEmpty) {
      return FormIcon.question;
    }

    return _phone.hasMatch(userAgent) ? FormIcon.phone : FormIcon.laptop;
  }
}

/// The codes that say the session is over: a call refused with one ends the
/// form.
abstract final class SessionOver {
  /// The codes.
  static const Set<String> codes = {
    'login_required',
    'auth.invalid_token',
    'auth.missing_token',
    'auth.no_account_context',
    'auth.account_deactivated',
  };

  /// Whether [error] says the session is over.
  static bool ends(Object error) =>
      error is CanopyException && codes.contains(error.code);
}
