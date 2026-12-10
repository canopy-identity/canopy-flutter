import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/errors.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/mfa_screens.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_platform.dart';
import '../support/form_fixtures.dart';
import '../support/form_models.dart';
import '../support/message_json.dart';

// The Direct API conformance cases played through the form, as a person
// would: every case whose calls are all ones the sign-in screen makes (or an
// app makes beside it), and whose capabilities `CanopyDirectClient` has, is
// either played here or listed with why the form cannot play it. Each step
// brings the form to the screen that makes the step's call, types the call's
// arguments into its fields and presses its action, through a real
// `CanopyDirectClient` over the fake platform. The fake host stands in for the
// native client: it answers the step's call with the result or refusal the
// case expects of the client, and the step must reach the host as exactly the
// call the case makes, then land on the screen the answer leads to.

/// The calls the sign-in screen makes, by the case format's names.
const Set<String> playable = {
  'sign_in_with_password',
  'request_email_code',
  'sign_in_with_email_code',
  'resolve_sso',
  'sign_in_with_sso_recovery_code',
  'sign_up',
  'verify_email_code',
  'resend_verification_email',
  'request_password_reset_code',
  'reset_password_with_code',
  'verify_email',
  'resend_verification_link',
  'reset_password',
  'verify_mfa_code',
  'send_mfa_email_code',
  'verify_mfa_webauthn',
  'enroll_totp',
  'enroll_webauthn',
  'complete_profile',
  'get_invitation',
  'accept_invitation',
};

/// The calls an app makes beside the form, which the form has no control
/// for.
const Set<String> appCalls = {
  'refresh',
  'get_access_token',
  'sign_out',
  'start',
  'revoke_all_trusted_devices',
  'revoke_all_sessions',
};

/// What `CanopyDirectClient` can do, as the SDK's own replay says.
const Set<String> capabilities = {
  'body_refresh_token',
  'native_form',
  'passkey',
};

const String _sameRequest =
    'it signs in with a code after asking for one was refused; the form then '
    'has no code field';

const String _reload =
    'it reopens the app partway (a reload), which this driver does not play';

/// The cases the form plays differently from a bare call, by name, with why.
const Map<String, String> notPlayable = {
  'sign-in-captcha':
      'the form solves the CAPTCHA itself whenever the Environment requires '
      'one, so it never sends a sign-in without a token, nor the case\'s '
      'unsolved one',
  'sign-in-email-code-captcha':
      'the form solves the CAPTCHA itself whenever the Environment requires '
      'one, so it never asks for a code without a token, nor the case\'s '
      'unsolved one',
  'sign-up-captcha':
      'the form solves the CAPTCHA itself whenever the Environment requires '
      'one, so it never signs up without a token, nor the case\'s unsolved '
      'one',
  'sign-up-verify-with-code':
      'its last step verifies the address again after it was verified; the '
      'form has moved to signing in',
  'password-reset-code-refused':
      'it resets with a code before asking for one, and again after the '
      'password changed; the form takes a code only between the two',
  'verify-email-link-refused':
      'its last step resends a link the API called not valid; the form '
      'offers only signing in there',
  'email-routes-unknown-publishable-key':
      'it verifies an address with a code on no screen that asks for one',
  'invitation-identity-refused':
      'it accepts invitations it never read; the form reads an invitation '
      'before it offers Accept',
  'invitation-not-available':
      'it accepts an invitation it never read; the form reads an invitation '
      'before it offers Accept',
  'invitation-validation-refused':
      'it reads an invitation with no token, which the form answers as not '
      'valid without asking, and accepts naming a language that is no tag; '
      'the form names the language it shows',
  'sign-in-email-code-invalid':
      'its last step signs in with a code for an address the form sent no '
      'code to',
  'sign-in-email-code-disabled': _sameRequest,
  'email-routes-custom-domain-key-mismatch': _sameRequest,
  'email-routes-validation-refused': _sameRequest,
  'email-routes-rate-limited': _sameRequest,
  'sign-in-validation-refused':
      'it signs in with an address that holds no @; the form stops that '
      'before sending, as the browser\'s own check of an email field does',
  'next-steps-validation-refused':
      'every step answers a challenge, a setup or a profile no sign-in in the '
      'case reached',
  'next-steps-rate-limited':
      'every step answers a challenge, a setup or a profile no sign-in in the '
      'case reached',
  'security-key-enrollment-not-allowed':
      'it sets up a security key where the setup does not offer one; the '
      'form shows only the ways offered',
  'mfa-remember-device-kept-native': _reload,
  'start-restores-session-native': _reload,
  'revoke-all-sessions-native': _reload,
};

const String _earlierSignIns =
    'it answers steps of sign-ins the case started earlier; the form holds '
    'only the latest';

const String _unreadAccepted =
    'it accepts each invitation the API refused to read; the form then says '
    'why and offers no Accept';

/// The cases the form plays only in part: the steps, by index, it cannot
/// make, and why.
const Map<String, (Set<int>, String)> partlyPlayable = {
  'mfa-challenge-locked': (
    {7, 8, 9},
    'its last steps answer the challenge after it locked; the form then '
        'offers only the way back',
  ),
  'mfa-security-key-locked': (
    {2, 3, 4, 5, 6},
    'it answers again after the key\'s answer was refused as not valid, '
        'which ends the challenge as expired; the form then offers only the '
        'way back',
  ),
  'mfa-factor-not-available': (
    {1, 2},
    'it asks for, and answers with, an emailed code on a challenge that '
        'does not offer one; the form shows only the factors offered',
  ),
  'mfa-security-key-not-available': (
    {1},
    'it answers with a security key on a challenge that does not offer one; '
        'the form shows only the factors offered',
  ),
  'next-steps-membership-required': ({7, 8, 9, 10}, _earlierSignIns),
  'next-steps-staff-entry-refused': ({7, 8, 9, 10}, _earlierSignIns),
  'next-steps-removed-from-environment': ({7, 8, 9, 10}, _earlierSignIns),
  'passkeys-next-steps-refused': (
    {2, 6, 10},
    'it answers each challenge after a later sign-in moved on to a setup; '
        'the form holds only the latest',
  ),
  'invitation-activate-sign-up-fields': (
    {1, 2},
    'its first acceptances leave a required answer and then the password '
        'empty, which the form\'s own checks stop before anything is sent',
  ),
  'invitation-add-to-app': (
    {3},
    'it accepts again after the invitation was accepted; the form then '
        'offers only signing in',
  ),
  'invitation-link-refused': ({1, 3, 5, 7}, _unreadAccepted),
  'invitation-offer-withdrawn': ({1, 3, 5}, _unreadAccepted),
  'invitation-answered-by-hand': (
    {1, 2},
    'it accepts an invitation the API refused to read; the form then says '
        'why and offers no Accept',
  ),
};

/// Every case the sign-in screen's calls cover and the client's
/// capabilities reach.
List<String> get covered => [
  for (final testCase in FormFixtures.cases)
    if (_covers(testCase)) testCase['name']! as String,
];

bool _covers(Map<String, Object?> testCase) {
  final required = [
    for (final item in (testCase['requires'] as List<Object?>?) ?? const [])
      item! as String,
  ];
  final calls = [
    for (final step in testCase['steps']! as List<Object?>)
      if (!_has(step, 'advance_clock_seconds') && !_has(step, 'reload'))
        _at(_at(step, 'call'), 'name') as String?,
  ];

  return capabilities.containsAll(required) &&
      calls.every((it) => playable.contains(it) || appCalls.contains(it)) &&
      calls.any(playable.contains);
}

void main() {
  late FakePlatform platform;

  setUp(() {
    platform = FakePlatform();
    CanopyPlatform.instance = platform;
  });

  tearDown(() async {
    await platform.close();
  });

  group('the conformance cases played through the form', () {
    for (final name in covered) {
      test(name, skip: notPlayable[name], () async {
        final testCase = FormFixtures.cases.firstWhere(
          (it) => it['name'] == name,
        );
        final problems = <String>[];
        final replay = _FormReplay(
          testCase,
          platform,
          problems,
          partlyPlayable[name]?.$1 ?? const {},
        );

        await replay.run();
        await replay.dispose();

        expect(problems, isEmpty, reason: '$name:\n${problems.join('\n')}');
      });
    }
  });

  test('every covered case is played or explained, and enough are played '
      'to matter', () {
    final all = covered;
    final played = all.where((it) => !notPlayable.containsKey(it)).toSet();

    expect(
      notPlayable.keys.where((it) => !all.contains(it)),
      isEmpty,
      reason: 'listed but not covered',
    );
    expect(
      partlyPlayable.keys.where((it) => !played.contains(it)),
      isEmpty,
      reason: 'partly played but not played',
    );
    expect(played.length, greaterThan(30));
  });
}

// Reading the case format

Object? _at(Object? value, String key) =>
    value is Map<Object?, Object?> ? value[key] : null;

bool _has(Object? value, String key) =>
    value is Map<Object?, Object?> && value.containsKey(key);

/// Where the replay's clock starts.
final DateTime _replayStart = DateTime.utc(2026);

const String _returnUrl = 'com.example.app://signed-in';

/// Where the form's emailed links open the app, as the replay builds them.
const String _linkBase = 'https://app.example.test/';

/// The calls the sign-in screen makes, checked by where they land on it.
const Set<String> _signInCalls = {
  'sign_in_with_password',
  'request_email_code',
  'sign_in_with_email_code',
  'resolve_sso',
  'sign_in_with_sso_recovery_code',
};

/// The calls after which the form emails a verification code on its own.
const Set<String> _signsIn = {
  'sign_in_with_password',
  'sign_in_with_email_code',
  'sign_in_with_sso_recovery_code',
};

/// The calls that answer a sign-in step.
const Set<String> _stepCalls = {
  'sign_in_with_password',
  'sign_in_with_email_code',
  'sign_in_with_sso_recovery_code',
  'sign_up',
  'verify_mfa_code',
  'verify_mfa_webauthn',
  'enroll_totp',
  'enroll_webauthn',
  'complete_profile',
};

/// Each call of the case format as the host receives it: the host's method,
/// and the case's argument for each of its arguments after the client's
/// handle.
const Map<String, (String, List<String>)> _hostCalls = {
  'sign_in_with_password': (
    'signInWithPassword',
    ['email', 'password', 'captcha_token', 'organization'],
  ),
  'request_email_code': (
    'requestEmailCode',
    ['email', 'captcha_token', 'language'],
  ),
  'sign_in_with_email_code': (
    'signInWithEmailCode',
    ['email', 'code', 'organization'],
  ),
  'resolve_sso': ('resolveSso', ['email']),
  'sign_in_with_sso_recovery_code': (
    'signInWithSsoRecoveryCode',
    ['email', 'code'],
  ),
  'sign_up': (
    'signUp',
    [
      'email',
      'password',
      'first_name',
      'last_name',
      'profile',
      'captcha_token',
      'language',
    ],
  ),
  'verify_email_code': ('verifyEmailCode', ['email', 'code']),
  'resend_verification_email': (
    'resendVerificationEmail',
    ['email', 'language'],
  ),
  'request_password_reset_code': (
    'requestPasswordResetCode',
    ['email', 'language'],
  ),
  'reset_password_with_code': (
    'resetPasswordWithCode',
    ['email', 'code', 'password'],
  ),
  'verify_email': ('verifyEmail', ['token']),
  'resend_verification_link': ('resendVerificationLink', ['token', 'language']),
  'reset_password': ('resetPassword', ['token', 'password']),
  'verify_mfa_code': (
    'verifyMfaCode',
    ['challenge_token', 'factor', 'code', 'remember_device'],
  ),
  'send_mfa_email_code': ('sendMfaEmailCode', ['challenge_token', 'language']),
  'verify_mfa_webauthn': (
    'verifyMfaWebAuthn',
    ['challenge_token', 'remember_device'],
  ),
  'enroll_totp': ('enrollTotp', ['enrollment_token', 'code', 'label']),
  'enroll_webauthn': ('enrollWebAuthn', ['enrollment_token', 'label']),
  'complete_profile': (
    'completeProfile',
    ['completion_token', 'first_name', 'last_name', 'profile'],
  ),
  'get_invitation': ('getInvitation', ['token']),
  'accept_invitation': (
    'acceptInvitation',
    ['token', 'first_name', 'last_name', 'profile', 'password', 'language'],
  ),
  'refresh': ('refresh', []),
  'get_access_token': ('getAccessToken', []),
  'sign_out': ('signOut', []),
  'start': ('start', []),
};

/// A sign-up field of the Environment's own, as the API writes it.
Map<String, Object?> _fieldJson(Map<String, Object?> field) => {
  'label': null,
  'help_text': null,
  'person_can_see': null,
  'person_can_edit': null,
  'choices': null,
  'max_length': null,
  'min': null,
  'max': null,
  'pattern': null,
  'pattern_message': null,
  ...field,
};

/// The native client, played by the fake host: the reads on opening are
/// answered from the recorded configuration, words and look with every way
/// turned on; the step's own call is answered with what the case expects of
/// the client; and what the form does around it that a case does not record
/// is answered here.
/// - The verification code the form emails on its own after an unverified
///   sign-in is answered here and noted.
/// - The address lookups the form makes on its own are answered as an
///   address no organization claims, except in a step whose call is the
///   lookup.
/// - The language the form names on a call is noted; the driver checks it is
///   the language the form shows.
/// - The name the form gives a factor it sets up is noted; the driver checks
///   it is the name the field started with when the case names none.
/// - Single sign-on, social sign-in and passkeys are closed by the person: a
///   browser or a system prompt cannot be played here.
/// - The session the client holds follows the answers: a sign-in step that
///   signs in holds one; signing out ends it.
class _ReplayHost {
  _ReplayHost(this.platform, this.requires, this.clock);

  final FakePlatform platform;
  final List<Object?> requires;
  final double Function() clock;

  String name = '';
  Map<Object?, Object?> args = const {};
  Map<Object?, Object?> expected = const {};
  bool lookupsThrough = false;
  bool answerOwnResend = false;
  final List<String> ownResends = [];
  final List<String?> languages = [];
  final List<String> ssoOpened = [];

  /// The names the form sent for a factor it set up.
  final List<String?> labels = [];

  /// The step's own call reached the host.
  bool made = false;

  /// What the step's own call settled on: the answer, or the refusal.
  Object? settled;

  /// The step's own call was refused.
  bool refused = false;

  final List<String> problems = [];
  DirectIdentityMessage? held;

  /// Readies the host for the step making [call] with [arguments], expected
  /// to settle on [expect].
  void beginStep(
    String call,
    Map<Object?, Object?> arguments,
    Map<Object?, Object?> expect,
  ) {
    name = call;
    args = arguments;
    expected = expect;
    made = false;
    settled = null;
    refused = false;
    lookupsThrough = call == 'resolve_sso';
    answerOwnResend = _signsIn.contains(call);
    ownResends.clear();
    languages.clear();
    labels.clear();
    problems.clear();
  }

  /// [value] with the case's references resolved: a served time is the
  /// replay's clock moved on by its offset.
  Object? resolve(Object? value) {
    if (value is Map<Object?, Object?>) {
      if (value.length == 1 && value.containsKey('served_time')) {
        final offset = (value['served_time']! as num).toDouble();

        return _replayStart
            .add(Duration(milliseconds: ((clock() + offset) * 1000).round()))
            .toIso8601String();
      }

      if (value.length == 1 && value.containsKey('captured')) {
        return value['captured'];
      }

      return <String, Object?>{
        for (final entry in value.entries)
          entry.key! as String: resolve(entry.value),
      };
    }

    if (value is List<Object?>) {
      return [for (final item in value) resolve(item)];
    }

    return value;
  }

  DirectAuthConfigMessage _config() {
    final json = FormFixtures.recorded('config-reads', 0)
      ..addAll({
        ...FormFixtures.everyWay,
        'require_captcha_login': false,
        'require_captcha_signup': false,
        'mfa_trusted_device_days': 30,
        // A case recorded with a passkey ran in an Environment that runs one
        // for a phone app.
        'native_passkeys_available': requires.contains('passkey'),
        'signup_fields': [
          _fieldJson({
            'key': 'first_name',
            'type': 'built_in',
            'required': false,
          }),
          _fieldJson({
            'key': 'last_name',
            'type': 'built_in',
            'required': false,
          }),
          _fieldJson({'key': 'email', 'type': 'built_in', 'required': true}),
          _fieldJson({'key': 'password', 'type': 'built_in', 'required': true}),
          _fieldJson({
            'key': 'company',
            'type': 'short_text',
            'required': false,
            'label': 'Company',
            'person_can_see': true,
            'person_can_edit': true,
          }),
        ],
      });

    return directAuthConfigMessageFromJson(
      FormFixtures.copy(json)! as Map<String, Object?>,
    );
  }

  static ErrorMessage _cancelled() => ErrorMessage(kind: ErrorKind.cancelled);

  /// Answers [call] as the native client would.
  Future<Object?> respond(Call call) async {
    final arguments = call.arguments;

    switch (call.method) {
      case 'getSnapshot':
        return DirectSnapshotMessage(
          status: held == null
              ? StatusMessage.signedOut
              : StatusMessage.signedIn,
          identity: held,
        );
      case 'getConfig':
        return _config();
      case 'getText':
        return directAuthTextMessageFromJson(
          FormFixtures.recorded('config-reads', 2),
        );
      case 'getTheme':
        return directAuthThemeMessageFromJson(
          FormFixtures.recorded('config-theme-reads', 0),
        );
      case 'solveCaptcha':
        throw canopyFailure(
          ErrorMessage(kind: ErrorKind.refused, code: 'captcha_unsupported'),
        );
      // Answered as a link that can be used, so the press that follows makes
      // the case's call.
      case 'checkEmailVerificationLink':
        return EmailVerificationLinkMessage(state: 'valid');
      case 'checkPasswordResetLink':
        return PasswordResetLinkMessage(state: 'valid');
      case 'signInWithSso':
        ssoOpened.add(arguments[1]! as String);

        throw canopyFailure(_cancelled());
      case 'signInWithSocial' || 'signInWithPasskey':
        throw canopyFailure(_cancelled());
      case 'resolveSso' when !lookupsThrough:
        return SsoRouteMessage(ssoAvailable: false);
      case 'resendVerificationEmail' when answerOwnResend:
        ownResends.add(arguments[1]! as String);
        languages.add(arguments[2] as String?);

        return null;
    }

    final host = _hostCalls[name];

    if (host == null || call.method != host.$1) {
      problems.add('made $call, which the step does not make');

      throw canopyFailure(
        ErrorMessage(kind: ErrorKind.refused, code: 'not_recorded'),
      );
    }

    if (made) {
      problems.add('made $call again');
    }

    made = true;
    _checkArguments(host.$2, arguments);

    return _answer();
  }

  /// The arguments the host received are the case's, the language and the
  /// factor's name aside, which the driver checks.
  void _checkArguments(List<String> keys, List<Object?> arguments) {
    for (final (index, key) in keys.indexed) {
      final sent = _plain(arguments[index + 1]);

      if (key == 'language') {
        languages.add(sent as String?);

        continue;
      }

      if (key == 'label') {
        labels.add(sent as String?);

        if (!args.containsKey('label')) {
          continue;
        }
      }

      final asked = _normal(key, resolve(args[key]));

      if (!_same(sent, asked)) {
        problems.add('sent $key $sent, the case sends $asked');
      }
    }
  }

  static Object? _plain(Object? value) => switch (value) {
    MfaCodeFactorMessage.totp => 'totp',
    MfaCodeFactorMessage.recoveryCode => 'recovery_code',
    MfaCodeFactorMessage.emailOtp => 'email_otp',
    final Map<Object?, Object?> answers when answers.isEmpty => null,
    final Map<Object?, Object?> answers => {
      for (final entry in answers.entries)
        entry.key: switch (entry.value) {
          final SignupAnswerMessage answer =>
            answer.text ?? answer.number ?? answer.flag,
          final other => other,
        },
    },
    _ => value,
  };

  static Object? _normal(String key, Object? value) => switch (value) {
    false when key == 'remember_device' => null,
    final Map<Object?, Object?> map when map.isEmpty => null,
    _ => value,
  };

  static bool _same(Object? a, Object? b) {
    if (a is Map<Object?, Object?> && b is Map<Object?, Object?>) {
      return a.length == b.length &&
          a.keys.every((key) => b.containsKey(key) && _same(a[key], b[key]));
    }

    if (a is num && b is num) {
      return a == b;
    }

    return a == b;
  }

  /// The step's answer: its refusal, or its result as the host sends it.
  Future<Object?> _answer() async {
    final error = _at(expected, 'error');

    if (error is Map<Object?, Object?>) {
      final kind = error['kind']! as String;
      final message = switch (kind) {
        'unreachable' => ErrorMessage(
          kind: ErrorKind.unreachable,
          url: 'https://auth.example.test',
          reason: 'The host could not be reached.',
        ),
        'cancelled' => _cancelled(),
        _ => _refusal(error),
      };

      settled = exceptionOf(message);
      refused = true;

      if (name == 'sign_out') {
        held = null;
      }

      if (name == 'refresh' && kind == 'refused') {
        held = null;
      }

      throw canopyFailure(message);
    }

    final result = resolve(_at(expected, 'result'));
    final json = result is Map<String, Object?> ? result : null;
    final Object? answer = switch (name) {
      _ when _stepCalls.contains(name) => signInStepMessageFromJson(json!),
      'get_invitation' => invitationInfoMessageFromJson(json!),
      'accept_invitation' => acceptedInvitationMessageFromJson(json!),
      'resolve_sso' => ssoRouteMessageFromJson(json!),
      'get_access_token' => json?['jwt'],
      'start' => _startResult(json!),
      _ => null,
    };

    if (answer is SignInStepMessage && answer.kind == SignInStepKind.signedIn) {
      held = answer.identity;
    }

    if (name == 'sign_out') {
      held = null;
    }

    settled = answer ?? true;

    return answer;
  }

  /// A refusal with what the recorded answer's body adds: the sign-up fields
  /// refused, and when an invitation's access ended.
  ErrorMessage _refusal(Map<Object?, Object?> error) {
    final kind = error['kind']! as String;
    final code = error['code'] as String? ?? kind;
    final body = _lastBody();
    final data = _at(_at(body, 'error'), 'data');
    final fields = _at(data, 'fields');

    return ErrorMessage(
      kind: ErrorKind.refused,
      code: code,
      status: (error['status'] as num?)?.toInt(),
      retryAfterSeconds: (error['retry_after_seconds'] as num?)?.toDouble(),
      signupFieldProblems: fields is List<Object?>
          ? [
              for (final field in fields)
                signupFieldProblemMessageFromJson({
                  'max_length': null,
                  'min': null,
                  'max': null,
                  ...(field! as Map<Object?, Object?>).cast<String, Object?>(),
                }),
            ]
          : null,
      effectiveTo: _at(data, 'effective_to') as String?,
    );
  }

  /// The body of the step's last recorded answer.
  Object? Function() _lastBody = () => null;

  DirectSignInResultMessage _startResult(Map<String, Object?> json) {
    switch (json['status']) {
      case 'signed_out':
        held = null;

        return DirectSignInResultMessage(
          kind: DirectSignInResultKind.signedOut,
        );
      case 'error':
        return DirectSignInResultMessage(
          kind: DirectSignInResultKind.error,
          error: ErrorMessage(
            kind: ErrorKind.refused,
            code: _at(json['error'], 'kind') as String?,
          ),
        );
      default:
        final step = signInStepMessageFromJson(json);

        if (step.kind == SignInStepKind.signedIn) {
          held = step.identity;
        }

        return DirectSignInResultMessage(
          kind: DirectSignInResultKind.step,
          step: step,
        );
    }
  }
}

/// One case played through the form.
class _FormReplay {
  _FormReplay(this.testCase, this.platform, this.problems, this.skipping) {
    host = _ReplayHost(
      platform,
      (testCase['requires'] as List<Object?>?) ?? const [],
      () => clockSeconds,
    );
    platform.direct.respond = host.respond;
    client = CanopyDirectClient(
      publishableKey: _at(testCase['client'], 'publishable_key')! as String,
      baseUrl: _at(testCase['client'], 'base_url')! as String,
    );
    model = SignInModel(
      client: client,
      options: const CanopySignInOptions(returnUrl: _returnUrl),
      platform: const FormPlatform(passkeys: true, webAuthn: true),
      onOutcome: outcomes.add,
    );
  }

  final Map<String, Object?> testCase;
  final FakePlatform platform;
  final List<String> problems;

  /// The steps, by index, the form cannot make, left out of the play.
  final Set<int> skipping;

  double clockSeconds = 0;
  late final _ReplayHost host;
  late final CanopyDirectClient client;
  late final SignInModel model;
  final List<CanopySignInOutcome> outcomes = [];

  /// The name the factor field started with, when the step's case names
  /// none.
  String? prefilledLabel;

  Future<void> dispose() async {
    model.dispose();
    await client.dispose();
  }

  Future<void> run() async {
    await model.begin(CanopySignInStart.signIn);
    await settle();

    for (final (index, step) in (testCase['steps']! as List<Object?>).indexed) {
      final seconds = _at(step, 'advance_clock_seconds') as num?;

      if (seconds != null) {
        clockSeconds += seconds.toDouble();
      } else if (!skipping.contains(index)) {
        await play(step! as Map<Object?, Object?>, 'step $index');
      }
    }
  }

  Future<void> play(Map<Object?, Object?> step, String label) async {
    final call = step['call']! as Map<Object?, Object?>;
    final name = call['name']! as String;
    final args = (call['args'] as Map<Object?, Object?>?) ?? const {};
    final place = '$label $name';
    final expect = (step['expect'] as Map<Object?, Object?>?) ?? const {};
    final exchanges = (step['exchanges'] as List<Object?>?) ?? const [];

    host
      ..beginStep(name, args, expect)
      .._lastBody = () => exchanges.isEmpty
          ? null
          : _at(_at(exchanges.last, 'response'), 'body');
    prefilledLabel = null;
    model.options = CanopySignInOptions(
      organization: args['organization'] as String?,
      returnUrl: _returnUrl,
    );

    if (!playable.contains(name)) {
      await _appCall(name, args);
      await settle();

      for (final problem in host.problems) {
        problems.add('$place: $problem');
      }

      return;
    }

    final before = model.state;

    if (!await _person(name, args)) {
      problems.add('$place: the form cannot make this call from $before');

      return;
    }

    await settle();

    for (final problem in host.problems) {
      problems.add('$place: $problem');
    }

    for (final language in host.languages) {
      if (language != model.language) {
        problems.add(
          '$place: named the language $language, showing ${model.language}',
        );
      }
    }

    final prefilled = prefilledLabel;

    if (prefilled != null &&
        (prefilled.isEmpty || !listEquals(host.labels, [prefilled]))) {
      problems.add(
        '$place: named the factor ${host.labels}, not the name it starts '
        'with ($prefilled)',
      );
    }

    if (_signInCalls.contains(name)) {
      _checkSettled(expect, place);
      _checkLanding(name, expect, place);
    } else {
      if (!host.made) {
        problems.add('$place: the form made no call');

        return;
      }

      await _check(name, args, expect, before, place);
    }
  }

  // Playing the person

  String _text(Map<Object?, Object?> args, String key) =>
      args[key] as String? ?? '';

  /// Brings the form to the screen that makes [name], types its arguments
  /// and presses its action: `false` when no screen the form is on, or can go
  /// to, makes it.
  Future<bool> _person(String name, Map<Object?, Object?> args) async {
    String text(String key) => _text(args, key);
    final page = model.state?.page;

    if (args['captcha_token'] != null) {
      return false;
    }

    switch (name) {
      case 'sign_in_with_password':
        model
          ..go(const SignInState(LoginPage(LoginView.password)))
          ..edit(FieldName.email, text('email'))
          ..edit(FieldName.password, text('password'));
        await model.run(FormCommand.signInWithPassword);
      case 'request_email_code':
        model
          ..go(const SignInState(LoginPage(LoginView.code)))
          ..edit(FieldName.email, text('email'));
        await model.run(FormCommand.requestCode);
      case 'sign_in_with_email_code':
        model
          ..go(const SignInState(LoginPage(LoginView.code, otpSent: true)))
          ..edit(FieldName.email, text('email'))
          ..edit(FieldName.code, text('code'));
        await model.run(FormCommand.submitCode);
      case 'resolve_sso':
        model
          ..go(const SignInState(LoginPage(LoginView.sso)))
          ..edit(FieldName.email, text('email'));
        await model.run(FormCommand.continueWithSso);
      case 'sign_in_with_sso_recovery_code':
        model
          ..go(
            const SignInState(LoginPage(LoginView.sso, ssoRecoveryOpen: true)),
          )
          ..edit(FieldName.email, text('email'))
          ..edit(FieldName.code, text('code'));
        await model.run(FormCommand.signInWithSsoRecoveryCode);
      case 'sign_up':
        if (page is! RegisterPage) {
          model.perform(FormCommand.openSignUp);
        }

        model
          ..edit(FieldName.email, text('email'))
          ..edit(FieldName.password, text('password'))
          ..edit(FieldName.firstName, text('first_name'))
          ..edit(FieldName.lastName, text('last_name'));
        _typeProfile(args['profile']);
        await model.run(FormCommand.submitSignUp);
      case 'verify_email_code':
        if (page is! VerifyFirstPage || page.email != text('email')) {
          return false;
        }

        model.edit(FieldName.code, text('code'));
        await model.run(FormCommand.verifyEmailCode);
      case 'resend_verification_email':
        if (page is! VerifyFirstPage || page.email != text('email')) {
          return false;
        }

        await model.run(FormCommand.resendVerificationCode);
      case 'request_password_reset_code':
        if (page is ResetPasswordCodePage &&
            !page.updated &&
            page.email == text('email')) {
          await model.run(FormCommand.resendPasswordResetCode);

          return true;
        }

        model
          ..perform(FormCommand.showForgotPassword)
          ..edit(FieldName.email, text('email'));
        await model.run(FormCommand.requestPasswordReset);
      case 'reset_password_with_code':
        if (page is! ResetPasswordCodePage ||
            page.updated ||
            page.email != text('email')) {
          return false;
        }

        model
          ..edit(FieldName.code, text('code'))
          ..edit(FieldName.password, text('password'))
          ..edit(FieldName.confirmPassword, text('password'));
        await model.run(FormCommand.resetPasswordWithCode);
      case 'verify_email':
        if (text('token').isEmpty) {
          return false;
        }

        await model.begin(_link('verify-email', text('token')));

        final verify = model.state?.page;

        if (verify is! VerifyEmailPage || verify.outcome != null) {
          return false;
        }

        await model.run(FormCommand.verifyEmailLink);
      case 'resend_verification_link':
        if (page is! VerifyEmailPage ||
            page.token != text('token') ||
            (page.outcome != VerifyOutcome.expired &&
                page.outcome != VerifyOutcome.replaced)) {
          return false;
        }

        await model.run(FormCommand.resendVerificationLink);
      case 'reset_password':
        await model.begin(_link('reset-password', text('token')));

        final reset = model.state?.page;

        if (reset is! ResetPasswordPage || reset.outcome != null) {
          return false;
        }

        model
          ..edit(FieldName.password, text('password'))
          ..edit(FieldName.confirmPassword, text('password'));
        await model.run(FormCommand.resetPasswordWithLink);
      case 'complete_profile':
        if (page is! FinishProfilePage ||
            page.hold.completionToken != text('completion_token')) {
          return false;
        }

        model
          ..edit(FieldName.firstName, text('first_name'))
          ..edit(FieldName.lastName, text('last_name'));
        _typeProfile(args['profile']);
        await model.run(FormCommand.completeProfile);
      case 'get_invitation':
        // A link with no token is answered as an invalid one without asking.
        if (text('token').isEmpty) {
          return false;
        }

        await model.begin(_link('accept-invite', text('token')));
        await settle();
        await model.followingSettled();
      case 'verify_mfa_code' || 'send_mfa_email_code' || 'verify_mfa_webauthn':
        return _challenge(name, args);
      case 'enroll_totp' || 'enroll_webauthn':
        if (page is! MfaEnrollPage ||
            page.enrollmentToken != text('enrollment_token')) {
          return false;
        }

        final factor = name == 'enroll_totp'
            ? MfaEnrollmentFactor.totp
            : MfaEnrollmentFactor.webauthn;

        if (page.active != factor) {
          model.chooseEnrollFactor(factor);
        }

        // A case that names no factor leaves the name the field starts with,
        // which the form must send.
        final label = args['label'] as String?;

        if (label != null) {
          model.edit(FieldName.factorLabel, label);
        } else {
          prefilledLabel = model.fields.factorLabel;
        }

        if (factor == MfaEnrollmentFactor.totp) {
          model.edit(FieldName.code, text('code'));
          await model.enrollTotp();
        } else {
          await model.enrollWebAuthn();
        }
      case 'accept_invitation':
        return _accept(args);
      default:
        return false;
    }

    return true;
  }

  /// Types a case's answers to sign-up fields as a person does: text as it
  /// is, a number as written, a box as ticked or not.
  void _typeProfile(Object? value) {
    if (value is! Map<Object?, Object?>) {
      return;
    }

    for (final MapEntry(:key, value: answer) in value.entries) {
      final written = switch (answer) {
        final String text => text,
        final bool flag => '$flag',
        final num number when number % 1 == 0 => '${number.toInt()}',
        final num number => '$number',
        _ => null,
      };

      if (written != null) {
        model.edit(ProfileField(key! as String), written);
      }
    }
  }

  /// Accepting the invitation on screen as a person does: a new person's
  /// names, answers and password typed twice; someone holding an account
  /// types their password, choosing the password form where the screen offers
  /// another way. `false` when the screen has no Accept, or the form's own
  /// checks stop what the case sends.
  Future<bool> _accept(Map<Object?, Object?> args) async {
    final page = model.state?.page;

    if (page is! AcceptInvitePage) {
      return false;
    }

    final invite = page.invite;

    if (page.token != args['token'] ||
        page.refusal != null ||
        page.accepted != null ||
        invite == null) {
      return false;
    }

    final password = args['password'] as String?;

    if (invite.intent == CanopyInvitationIntent.activate ||
        invite.intent == CanopyInvitationIntent.passwordReset) {
      final first = args['first_name'] as String?;
      final last = args['last_name'] as String?;

      if (first != null) {
        model.edit(FieldName.firstName, first);
      }

      if (last != null) {
        model.edit(FieldName.lastName, last);
      }

      _typeProfile(args['profile']);
      model
        ..edit(FieldName.password, password ?? '')
        ..edit(FieldName.confirmPassword, password ?? '');
    } else {
      if (password != null && invite.signedInAsInvitee == false) {
        model.perform(FormCommand.useInvitePassword);
      }

      model.edit(FieldName.password, password ?? '');
    }

    await model.run(FormCommand.acceptInvitation);

    return model.state?.invalid.isEmpty ?? false;
  }

  /// A step of the second-factor challenge: the person picks the factor the
  /// call names, types its code and ticks "Remember this device" as the call
  /// asks.
  Future<bool> _challenge(String name, Map<Object?, Object?> args) async {
    final page = model.state?.page;

    if (page is! MfaChallengePage ||
        page.ended ||
        page.challengeToken != args['challenge_token']) {
      return false;
    }

    final factor = _factorOf(name, args);

    if (factor == null || !page.factors.contains(factor)) {
      return false;
    }

    if (page.active != factor) {
      model.chooseFactor(factor);
    }

    model.edit(
      FieldName.rememberDevice,
      args['remember_device'] == true ? FormFields.ticked : '',
    );

    switch (name) {
      case 'send_mfa_email_code':
        await model.sendMfaEmailCode();
      case 'verify_mfa_webauthn':
        await model.verifyMfaWebAuthn();
      default:
        if (factor == MfaFactor.emailOtp && !page.emailOtpSent) {
          return false;
        }

        model.edit(FieldName.code, args['code'] as String? ?? '');
        await model.verifyMfaCode();
    }

    return true;
  }

  /// A call the app makes beside the form, straight on the client. The
  /// client offers no call that ends every session or forgets every trusted
  /// device, so those steps change only the session the host holds.
  Future<void> _appCall(String name, Map<Object?, Object?> args) async {
    try {
      switch (name) {
        case 'refresh':
          await client.refresh();
        case 'get_access_token':
          await client.getAccessToken();
        case 'sign_out':
          await client.signOut();
        case 'start':
          await client.start(url: args['url'] as String?);
        case 'revoke_all_sessions':
          host.held = null;
        case 'revoke_all_trusted_devices':
          break;
        default:
          problems.add('no app call $name');
      }
    } on CanopyException {
      // A refused app call is the case's to check, not the form's.
    }
  }

  // Where the sign-in screen's calls must land

  /// The step's call settled as the case recorded: its answer, or its
  /// refusal's code.
  void _checkSettled(Map<Object?, Object?> expect, String place) {
    if (!host.made) {
      problems.add('$place: the form made no call');

      return;
    }

    final settled = host.settled;

    if (expect.containsKey('error')) {
      final code = settled is CanopyException ? settled.code : null;
      final wanted = _at(expect['error'], 'code') as String?;

      if (!host.refused || (wanted != null && code != wanted)) {
        problems.add(
          '$place: settled on ${code ?? settled}, expected the refusal $wanted',
        );
      }
    } else if (host.refused) {
      problems.add('$place: refused with $settled, expected an answer');
    }
  }

  /// The form landed on the screen the answer leads to.
  void _checkLanding(String name, Map<Object?, Object?> expect, String place) {
    final page = model.state?.page;
    final login = page is LoginPage ? page : null;
    final result = expect['result'];
    final bool landed;

    if (expect.containsKey('error')) {
      landed = _at(expect['error'], 'code') == 'organization.sso_required'
          ? login?.view == LoginView.sso && login?.ssoEmail != null
          : login != null && model.state?.alert != null;
    } else if (name == 'request_email_code') {
      landed = login?.otpSent ?? false;
    } else if (name == 'resolve_sso') {
      landed = _at(result, 'sso_available') == true
          ? host.ssoOpened.isNotEmpty && login?.view == LoginView.sso
          : login?.ssoNotFound ?? false;
    } else {
      landed = _landedOnStep(name, result);
    }

    if (!landed) {
      problems.add(
        '$place: landed on $page with ${model.state?.alert}, after $expect',
      );
    }
  }

  /// The form shows the screen a sign-in step leads to.
  bool _landedOnStep(String name, Object? result, {bool codesShown = false}) {
    final page = model.state?.page;

    switch (_at(result, 'status')) {
      case 'signed_in':
        final codes = _at(result, 'recovery_codes') as List<Object?>?;

        if (codesShown || codes == null || codes.isEmpty) {
          return page is SignedInPage &&
              page.identity.email == _at(_at(result, 'identity'), 'email') &&
              outcomes.lastOrNull is CanopySignInOutcomeSignedIn;
        }

        return page is MfaEnrollmentCodesPage;
      case 'mfa_required':
        final factors = [
          for (final factor in (_at(result, 'factors') as List<Object?>?) ?? [])
            ...MfaFactor.values.where((it) => it.rawValue == factor),
        ];

        return page is MfaChallengePage &&
            page.challengeToken == _at(result, 'challenge_token') &&
            listEquals(
              page.factors,
              SignInFlow.factorOrder.where(factors.contains).toList(),
            );
      case 'mfa_enrollment_required':
        return page is MfaEnrollPage &&
            page.enrollmentToken == _at(result, 'enrollment_token');
      case 'profile_completion_required':
        return page is FinishProfilePage &&
            page.hold.completionToken == _at(result, 'completion_token');
      case 'verify_email':
        final signUp = name == 'sign_up';
        final address = _at(result, 'email') as String?;

        return page is VerifyFirstPage &&
            page.email == address &&
            page.reason ==
                (signUp ? VerifyReason.signUp : VerifyReason.signIn) &&
            listEquals(host.ownResends, signUp ? <String>[] : [?address]);
      default:
        return false;
    }
  }

  // Where every other call must land

  Future<void> _check(
    String name,
    Map<Object?, Object?> args,
    Map<Object?, Object?> expect,
    SignInState? before,
    String place,
  ) async {
    final flow = model.flow;

    if (flow == null) {
      return;
    }

    final state = model.state;
    final words = flow.words;
    final email = args['email'] as String? ?? '';
    final token = args['token'] as String? ?? '';
    final error = expect['error'];

    if (error is Map<Object?, Object?>) {
      final refused = CanopyRefusedException(
        code: error['code'] as String? ?? '',
        status: (error['status'] as num?)?.toInt(),
        retryAfterSeconds: (error['retry_after_seconds'] as num?)?.toDouble(),
      );
      final code = refused.code;
      final alert = flow.refusal(refused);

      void marked(List<CanopySignupFieldProblem>? landed) {
        if (landed == null || landed.isEmpty || state?.alert != null) {
          problems.add('$place: expected the refused fields marked, on $state');
        }
      }

      final SignInState? wanted;
      final page = state?.page;
      final was = before?.page;

      switch (name) {
        case 'sign_up':
          if (code == 'auth.signup_fields_invalid') {
            marked(page is RegisterPage ? page.problems : null);

            return;
          }

          wanted = SignInState(const RegisterPage(), alert: alert);
        case 'verify_email_code':
          wanted = was == null
              ? null
              : SignInState(
                  was,
                  alert: code == 'auth.verification_code_invalid'
                      ? FormMessage(
                          MessageTone.error,
                          words.get(WordingKey.formVerifyCodeInvalid),
                        )
                      : alert,
                );
        case 'resend_verification_email' || 'resend_verification_link':
          wanted = was == null ? null : SignInState(was, alert: alert);
        case 'request_password_reset_code':
          wanted = was is ResetPasswordCodePage
              ? SignInState(ResetPasswordCodePage(email), alert: alert)
              : SignInState(const ForgotPasswordPage(), alert: alert);
        case 'reset_password_with_code':
          ResetCodeField? errorField;
          var message = alert;

          if (code == 'auth.reset_code_invalid') {
            errorField = ResetCodeField.code;
            message = FormMessage(
              MessageTone.error,
              words.get(WordingKey.formResetCodeInvalid),
            );
          } else if (code == 'auth.password_breached') {
            errorField = ResetCodeField.password;
          }

          wanted = SignInState(
            ResetPasswordCodePage(email, errorField: errorField),
            alert: message,
          );
        case 'verify_email':
          final outcome = SignInFlow.verifyRefusals[code];

          wanted = outcome != null
              ? SignInState(VerifyEmailPage(token, outcome))
              : SignInState(VerifyEmailPage(token), alert: alert);
        case 'reset_password':
          final refusal = SignInFlow.resetRefusals[code];

          wanted = refusal != null
              ? SignInState(ResetPasswordPage(token, ResetRefused(refusal)))
              : SignInState(
                  ResetPasswordPage(
                    token,
                    null,
                    code == 'auth.password_breached'
                        ? PasswordField.password
                        : null,
                  ),
                  alert: alert,
                );
        case 'verify_mfa_code' ||
            'send_mfa_email_code' ||
            'verify_mfa_webauthn':
          final chosen = _chosen(before, name, args);

          if (chosen == null) {
            return;
          }

          wanted =
              flow.challengeEnded(refused, chosen) ??
              switch (name) {
                'verify_mfa_code' => SignInState(
                  chosen.copyWith(fieldError: true),
                  alert: alert,
                ),
                'verify_mfa_webauthn' => SignInState(
                  chosen.copyWith(webauthnFailed: true),
                ),
                _ => SignInState(chosen, alert: alert),
              };
        case 'enroll_totp' || 'enroll_webauthn':
          if (was is! MfaEnrollPage) {
            return;
          }

          var enroll = was;
          final factor = name == 'enroll_totp'
              ? MfaEnrollmentFactor.totp
              : MfaEnrollmentFactor.webauthn;

          if (enroll.active != factor) {
            enroll = enroll.copyWith(active: factor, webauthnFailed: false);
          }

          if (code == 'mfa.enrollment_token_invalid') {
            wanted = SignInState(enroll.copyWith(expired: true));
          } else if (factor == MfaEnrollmentFactor.webauthn) {
            wanted = SignInState(enroll.copyWith(webauthnFailed: true));
          } else {
            wanted = SignInState(enroll, alert: alert);
          }
        case 'complete_profile':
          if (was is! FinishProfilePage) {
            return;
          }

          if (code == 'auth.signup_fields_invalid') {
            marked(page is FinishProfilePage ? page.problems : null);

            return;
          }

          if (code == 'auth.profile_completion_invalid' ||
              code == 'auth.account_deactivated') {
            wanted = flow
                .opening(CanopySignInStart.signIn)
                .copyWith(
                  alert: code == 'auth.account_deactivated'
                      ? alert
                      : FormMessage(
                          MessageTone.error,
                          words.get(WordingKey.mfaChallengeExpired),
                        ),
                );
          } else {
            wanted = SignInState(
              was.withProblems(const []),
              alert: code == 'version_mismatch'
                  ? FormMessage(
                      MessageTone.error,
                      words.get(WordingKey.profileChanged),
                    )
                  : alert,
            );
          }
        case 'get_invitation':
          final refusal =
              SignInFlow.inviteRefusals[code] ?? InviteRefusal.invalid;

          if (refusal == InviteRefusal.windowEnded) {
            if (page is! AcceptInvitePage || page.endedAt == null) {
              problems.add('$place: the window\'s end is not named, on $state');
            }

            return;
          }

          wanted = SignInModel.invitationRefused(token, null, refusal, refused);
        case 'accept_invitation':
          if (was is! AcceptInvitePage) {
            return;
          }

          final invite = was.invite;

          if (invite == null) {
            return;
          }

          final refusal = SignInFlow.inviteRefusals[code];

          if (refusal != null) {
            wanted = SignInModel.invitationRefused(
              was.token,
              invite,
              refusal,
              refused,
            );
          } else if (code == 'auth.signup_fields_invalid') {
            marked(page is AcceptInvitePage ? page.problems : null);

            return;
          } else {
            wanted = SignInState(
              AcceptInvitePage(
                was.token,
                invite: invite,
                readAs: was.readAs,
                preferPassword: args.containsKey('password'),
                errorField: SignInFlow.invitePasswordRefusals.contains(code)
                    ? PasswordField.password
                    : null,
              ),
              alert: alert,
            );
          }
        default:
          wanted = null;
      }

      if (state != wanted) {
        problems.add('$place: landed on $state, expected $wanted');
      }

      return;
    }

    final result = host.resolve(expect['result']);

    if (result is! Map<Object?, Object?>) {
      _checkDone(name, email, token, before, place);

      return;
    }

    if (name == 'get_invitation' || name == 'accept_invitation') {
      _checkInvitation(name, token, result.cast<String, Object?>(), place);

      return;
    }

    // The codes of a factor just set up are shown once, before what follows
    // them: they must be the step's codes, and ticking the box and
    // continuing goes on to the rest.
    final codes = [
      for (final code in (result['recovery_codes'] as List<Object?>?) ?? [])
        if (code is String) code,
    ];

    if (codes.isNotEmpty) {
      final page = state?.page;

      if (page is! MfaEnrollmentCodesPage ||
          !listEquals(recoveryCodesOf(page.next), codes)) {
        problems.add('$place: expected the recovery codes, landed on $state');

        return;
      }

      model.edit(FieldName.acknowledgement, FormFields.ticked);
      await model.acknowledgeRecoveryCodes();
      await settle();
    }

    if (!_landedOnStep(name, result, codesShown: codes.isNotEmpty)) {
      problems.add('$place: landed on ${model.state}, after $result');
    }
  }

  /// The challenge [before] was on, with the factor the call names chosen as
  /// the person chose it.
  MfaChallengePage? _chosen(
    SignInState? before,
    String name,
    Map<Object?, Object?> args,
  ) {
    final page = before?.page;

    if (page is! MfaChallengePage) {
      return null;
    }

    final factor = _factorOf(name, args);

    return factor != null && page.active != factor
        ? page.copyWith(
            active: factor,
            fieldError: false,
            webauthnFailed: false,
          )
        : page;
  }

  /// The factor a challenge call names.
  MfaFactor? _factorOf(String name, Map<Object?, Object?> args) =>
      switch (name) {
        'send_mfa_email_code' => MfaFactor.emailOtp,
        'verify_mfa_webauthn' => MfaFactor.webauthn,
        _ =>
          MfaFactor.values
              .where((it) => it.rawValue == args['factor'])
              .firstOrNull,
      };

  /// A call that answers nothing, answered.
  void _checkDone(
    String name,
    String email,
    String token,
    SignInState? before,
    String place,
  ) {
    final flow = model.flow;

    if (flow == null) {
      return;
    }

    final words = flow.words;

    FormMessage sent(WordingKey key) => FormMessage(
      MessageTone.success,
      '${words.get(key, {'email': WordValue.of(email)})} '
      '${words.get(WordingKey.deliveryTip)}',
    );

    final SignInState? wanted;

    switch (name) {
      case 'send_mfa_email_code':
        final chosen = _chosen(before, name, host.args);

        wanted = chosen == null
            ? null
            : SignInState(
                chosen.copyWith(emailOtpSent: true, fieldError: false),
              );
      case 'verify_email_code':
        if (model.fields.email != email) {
          problems.add('$place: the address is not filled in on signing in');
        }

        wanted = SignInState(
          LoginPage(flow.openingView()),
          alert: FormMessage(
            MessageTone.success,
            words.get(WordingKey.verifyEmailSuccess),
          ),
        );
      case 'resend_verification_email':
        final was = before?.page;

        wanted = was == null
            ? null
            : SignInState(was, alert: sent(WordingKey.formVerifyCodeResent));
      case 'request_password_reset_code':
        wanted = before?.page is ResetPasswordCodePage
            ? SignInState(
                ResetPasswordCodePage(email),
                alert: sent(WordingKey.formResetCodeResent),
              )
            : SignInState(ResetPasswordCodePage(email));
      case 'reset_password_with_code':
        wanted = SignInState(ResetPasswordCodePage(email, updated: true));
      case 'verify_email':
        wanted = SignInState(VerifyEmailPage(token, VerifyOutcome.verified));
      case 'resend_verification_link':
        wanted = SignInState(VerifyEmailPage(token, VerifyOutcome.resent));
      case 'reset_password':
        wanted = SignInState(ResetPasswordPage(token, const ResetUpdated()));
      default:
        problems.add('$place: answered nothing, which this call never does');

        return;
    }

    if (model.state != wanted) {
      problems.add('$place: landed on ${model.state}, expected $wanted');
    }
  }

  /// An invitation read or accepted: its screen with what the API answered.
  void _checkInvitation(
    String name,
    String token,
    Map<String, Object?> result,
    String place,
  ) {
    final state = model.state;
    final page = state?.page;

    if (page is! AcceptInvitePage ||
        page.refusal != null ||
        page.token != token) {
      problems.add('$place: expected the invitation, landed on $state');

      return;
    }

    if (name == 'get_invitation') {
      final invite = invitationInfoOf(invitationInfoMessageFromJson(result));

      if (page.invite != invite || page.accepted != null) {
        problems.add('$place: expected $result on screen, landed on $state');
      }

      return;
    }

    final accepted = acceptedInvitationOf(
      acceptedInvitationMessageFromJson(result),
    );

    if (page.accepted != accepted || state?.alert != null) {
      problems.add('$place: expected $result accepted, landed on $state');
    }
  }

  /// The emailed link that opens the app on [path] with [token].
  static CanopySignInStart _link(String path, String token) =>
      CanopySignInStart.link(
        '$_linkBase$path?token=${Uri.encodeQueryComponent(token)}',
      );
}
