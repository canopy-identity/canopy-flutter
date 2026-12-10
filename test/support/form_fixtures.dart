import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/words.dart';

import 'message_json.dart';

/// The configuration, words and look the tests draw with, read from the
/// answers the conformance cases recorded, so the form is tested against what
/// the API sends.
abstract final class FormFixtures {
  static final Map<String, Object?> _bundle = (jsonDecode(
    File('test/resources/direct-conformance.json').readAsStringSync(),
  ) as Map<Object?, Object?>).cast<String, Object?>();

  /// Every case in the bundle.
  static List<Map<String, Object?>> get cases => [
    for (final item in _bundle['cases']! as List<Object?>)
      (item! as Map<Object?, Object?>).cast<String, Object?>(),
  ];

  /// A fresh copy of the `data` of the first answer to step [step] of case
  /// [name].
  static Map<String, Object?> recorded(String name, int step) {
    final found = cases.firstWhere((it) => it['name'] == name);
    final steps = found['steps']! as List<Object?>;
    final exchange =
        ((steps[step]! as Map<Object?, Object?>)['exchanges']! as List<Object?>)
                .first!
            as Map<Object?, Object?>;
    final response = exchange['response']! as Map<Object?, Object?>;
    final body = response['body']! as Map<Object?, Object?>;

    return copy(body['data'])! as Map<String, Object?>;
  }

  /// [value] copied deep, each map keyed by strings.
  static Object? copy(Object? value) => switch (value) {
    final Map<Object?, Object?> map => <String, Object?>{
      for (final entry in map.entries) entry.key! as String: copy(entry.value),
    },
    final List<Object?> list => [for (final item in list) copy(item)],
    _ => value,
  };

  /// The recorded configuration with [changes] laid over it, and [branding]
  /// over its branding.
  static CanopyDirectAuthConfig config([
    Map<String, Object?> changes = const {},
    Map<String, Object?> branding = const {},
  ]) {
    final json = recorded('config-reads', 0);

    json.addAll(copy(changes)! as Map<String, Object?>);
    (json['branding']! as Map<String, Object?>).addAll(
      copy(branding)! as Map<String, Object?>,
    );

    return directAuthConfigOf(directAuthConfigMessageFromJson(json));
  }

  /// Every way in a phone app can offer turned on, for an Environment that
  /// offers them all.
  static const Map<String, Object?> everyWay = {
    'password_login_enabled': true,
    'email_otp_login_enabled': true,
    'passkey_login_enabled': true,
    'native_passkeys_available': true,
    'sso_login_enabled': true,
    'allow_self_signup': true,
    'social_providers': [
      {'slug': 'google', 'kind': 'google', 'display_name': 'Google'},
    ],
  };

  /// The words in English.
  static final CanopyDirectAuthText text = textWith();

  /// The words in French.
  static final CanopyDirectAuthText frenchText = directAuthTextOf(
    directAuthTextMessageFromJson(recorded('config-reads', 4)),
  );

  /// The look.
  static final CanopyDirectAuthTheme theme = directAuthThemeOf(
    directAuthThemeMessageFromJson(recorded('config-theme-reads', 0)),
  );

  /// The English words, as the form reads them.
  static final Words words = Words(text);

  /// The words with [changes] laid over the recorded text.
  static CanopyDirectAuthText textWith({
    Map<String, String> changes = const {},
    Map<String, String> refusals = const {},
  }) {
    final json = recorded('config-reads', 2);

    (json['texts']! as Map<String, Object?>).addAll(changes);
    (json['refusals']! as Map<String, Object?>).addAll(refusals);

    return directAuthTextOf(directAuthTextMessageFromJson(json));
  }

  /// What the address lookup answers.
  static CanopySsoRoute route(Map<String, Object?> fields) => ssoRouteOf(
    ssoRouteMessageFromJson({
      'sso_available': false,
      'connection_id': null,
      'type': null,
      'allowed_methods': null,
      ...fields,
    }),
  );

  /// The person signed in.
  static const CanopyDirectIdentity identity = CanopyDirectIdentity(
    id: 'id-1',
    email: 'ada@example.com',
    firstName: 'Ada',
    lastName: 'Lovelace',
  );

  /// Signed in, with nothing more to do.
  static const CanopySignInStep signedIn = CanopySignedInStep(
    identity: identity,
  );

  /// The flow over [config], on a device that can run passkeys.
  static SignInFlow flow({
    CanopyDirectAuthConfig? config,
    bool returnUrl = true,
    FormPlatform platform = const FormPlatform(passkeys: true, webAuthn: true),
  }) => SignInFlow(
    config ?? FormFixtures.config(everyWay),
    words,
    platform,
    hasReturnUrl: returnUrl,
  );

  /// The describers over [flow] and [fields].
  static Screens screens({
    SignInFlow? flow,
    FormFields fields = const FormFields(),
    Activity? activity,
    bool showsCancel = false,
  }) => Screens(
    flow ?? FormFixtures.flow(),
    fields,
    activity: activity,
    showsCancel: showsCancel,
  );

  /// A refusal with [code].
  static CanopyException refused(
    String code, {
    int status = 400,
    double? retryAfter,
    List<CanopySignupFieldProblem> problems = const [],
    String? effectiveTo,
  }) => CanopyRefusedException(
    code: code,
    status: status,
    retryAfterSeconds: retryAfter,
    signupFieldProblems: problems,
    effectiveTo: effectiveTo,
  );

  /// The Environment's sign-up fields, as the API writes them.
  static List<CanopySignupField> signupFields(
    List<Map<String, Object?>> fields,
  ) => [
    for (final field in fields)
      signupFieldOf(signupFieldMessageFromJson(_signupFieldJson(field))),
  ];

  /// The fields refused, each with its code.
  static List<CanopySignupFieldProblem> problems(
    List<(String, String)> pairs,
  ) => [
    for (final (key, code) in pairs)
      CanopySignupFieldProblem(
        key: key,
        code: CanopySignupFieldProblemCode(code),
        message: '',
      ),
  ];

  /// An invitation, with [fields] laid over a new person's.
  static CanopyInvitationInfo invitation([
    Map<String, Object?> fields = const {},
  ]) => invitationInfoOf(
    invitationInfoMessageFromJson({
      'email': 'grace@example.test',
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
        for (final (key, required) in [
          ('first_name', true),
          ('last_name', false),
          ('email', true),
          ('password', true),
        ])
          {'key': key, 'type': 'built_in', 'required': required},
      ].map(_signupFieldJson).toList(),
      ...copy(fields)! as Map<String, Object?>,
    }),
  );

  static Map<String, Object?> _signupFieldJson(Map<String, Object?> field) => {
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

  /// An invitation accepted, with [fields] laid over a new person's.
  static CanopyAcceptedInvitation accepted([
    Map<String, Object?> fields = const {},
  ]) => acceptedInvitationOf(
    acceptedInvitationMessageFromJson({
      'intent': 'activate',
      'app_name': 'Analytical Engine',
      'organization_name': null,
      'node_name': null,
      'role_name': null,
      'effective_from': null,
      'already_member': false,
      ...fields,
    }),
  );

  /// A verification link in [state].
  static CanopyEmailVerificationLink verifyLink(String state) =>
      emailVerificationLinkOf(
        emailVerificationLinkMessageFromJson({'state': state}),
      );

  /// A reset link in [state].
  static CanopyPasswordResetLink resetLink(String state) =>
      passwordResetLinkOf(passwordResetLinkMessageFromJson({'state': state}));

  /// A session in [status], held for [email] when signed in.
  static CanopyDirectSessionSnapshot snapshot(
    CanopySessionStatus status, {
    String? email,
  }) => CanopyDirectSessionSnapshot(
    status: status,
    identity: email == null
        ? null
        : CanopyDirectIdentity(
            id: 'id-2',
            email: email,
            firstName: '',
            lastName: '',
          ),
  );
}

/// Calls answered by the test, each one noted in the order the form made it.
/// Only what the form calls is answered; anything else fails the test.
class FakeCalls implements CanopyDirectClient {
  /// Calls answered from [config], [text] and [theme].
  FakeCalls({
    CanopyDirectAuthConfig? config,
    CanopyDirectAuthText? text,
    CanopyDirectAuthTheme? theme,
  }) : config = config ?? FormFixtures.config(FormFixtures.everyWay),
       text = text ?? FormFixtures.text,
       theme = theme ?? FormFixtures.theme;

  CanopyDirectAuthConfig config;
  CanopyDirectAuthText text;
  CanopyDirectAuthTheme theme;
  final List<String> made = [];
  Object? configError;
  bool devicePasskeys = true;
  Future<CanopySignInStep> Function() signIn = _signedIn;
  Future<void> Function() codeRequest = _nothing;
  Future<CanopySsoRoute> Function(String email) route = _noRoute;
  Future<CanopySignInStep> Function() passkey = _signedIn;
  Future<CanopyDirectSignInResult> Function() redirect = _redirected;
  Future<CanopySignInStep> Function() signUpStep = _signedIn;
  Future<void> Function() emailVerification = _nothing;
  Future<CanopyEmailVerificationLink> Function() verifyLink = _validVerifyLink;
  Future<void> Function() linkVerification = _nothing;
  Future<void> Function() linkResend = _nothing;
  Future<void> Function() resetRequest = _nothing;
  Future<void> Function() resetWithCode = _nothing;
  Future<CanopyPasswordResetLink> Function() resetLink = _validResetLink;
  Future<void> Function() linkReset = _nothing;
  Future<CanopySignInStep> Function() profileStep = _signedIn;
  Future<CanopySignInStep> Function() mfaStep = _signedIn;
  Future<void> Function() mfaEmail = _nothing;
  Future<CanopySignInStep> Function() enrollStep = _signedIn;
  Future<CanopyInvitationInfo> Function(String token) invitation = _invitation;
  Future<CanopyAcceptedInvitation> Function() acceptance = _accepted;
  CanopyDirectSessionSnapshot snapshotNow = FormFixtures.snapshot(
    CanopySessionStatus.signedOut,
  );
  final StreamController<CanopyDirectSessionSnapshot> sessionChanges =
      StreamController.broadcast();

  /// The answers the last sign-up, profile or acceptance sent for the
  /// Environment's own fields.
  Map<String, CanopySignupAnswer>? answers;

  static Future<CanopySignInStep> _signedIn() async => FormFixtures.signedIn;

  static Future<void> _nothing() async {}

  static Future<CanopySsoRoute> _noRoute(String email) async =>
      FormFixtures.route({'sso_available': false});

  static Future<CanopyDirectSignInResult> _redirected() async =>
      const CanopyDirectSignInStep(FormFixtures.signedIn);

  static Future<CanopyEmailVerificationLink> _validVerifyLink() async =>
      FormFixtures.verifyLink('valid');

  static Future<CanopyPasswordResetLink> _validResetLink() async =>
      FormFixtures.resetLink('valid');

  static Future<CanopyInvitationInfo> _invitation(String token) async =>
      FormFixtures.invitation();

  static Future<CanopyAcceptedInvitation> _accepted() async =>
      FormFixtures.accepted();

  @override
  Future<CanopyDirectAuthConfig> getConfig() async {
    made.add('getConfig');

    final error = configError;

    if (error != null) {
      throw error;
    }

    return config;
  }

  @override
  Future<CanopyDirectAuthText> getText({
    String? language,
    CanopyEmbeddedForm? form,
  }) async {
    made.add('getText($language)');

    return language == 'fr' ? FormFixtures.frenchText : text;
  }

  @override
  Future<CanopyDirectAuthTheme> getTheme() async {
    made.add('getTheme');

    return theme;
  }

  @override
  Future<bool> deviceSupportsPasskeys() async {
    made.add('deviceSupportsPasskeys');

    return devicePasskeys;
  }

  @override
  Future<String> solveCaptcha() async {
    made.add('solveCaptcha');

    return 'solved';
  }

  @override
  Future<CanopySignInStep> signInWithPassword({
    required String email,
    required String password,
    String? captchaToken,
    String? organization,
  }) {
    made.add('signInWithPassword($email, $captchaToken, $organization)');

    return signIn();
  }

  @override
  Future<void> requestEmailCode({
    required String email,
    String? captchaToken,
    String? language,
  }) {
    made.add('requestEmailCode($email, $captchaToken, $language)');

    return codeRequest();
  }

  @override
  Future<CanopySignInStep> signInWithEmailCode({
    required String email,
    required String code,
    String? organization,
  }) {
    made.add('signInWithEmailCode($email, $code, $organization)');

    return signIn();
  }

  @override
  Future<void> resendVerificationEmail({
    required String email,
    String? language,
  }) async {
    made.add('resendVerificationEmail($email, $language)');
  }

  @override
  Future<CanopySsoRoute> resolveSso(String email) {
    made.add('resolveSso($email)');

    return route(email);
  }

  @override
  Future<CanopyDirectSignInResult> signInWithSso({
    required String connectionId,
    required CanopySsoType type,
    required String returnUrl,
    String? organization,
    String? language,
  }) {
    made.add(
      'signInWithSso($connectionId, ${type.name}, $returnUrl, $language)',
    );

    return redirect();
  }

  @override
  Future<CanopyDirectSignInResult> signInWithSocial({
    required String provider,
    required String returnUrl,
    String? organization,
    String? language,
  }) {
    made.add('signInWithSocial($provider, $returnUrl, $language)');

    return redirect();
  }

  @override
  Future<CanopySignInStep> signInWithPasskey({String? organization}) {
    made.add('signInWithPasskey($organization)');

    return passkey();
  }

  @override
  Future<CanopySignInStep> signInWithSsoRecoveryCode({
    required String email,
    required String code,
  }) {
    made.add('signInWithSsoRecoveryCode($email, $code)');

    return signIn();
  }

  @override
  Future<CanopySignInStep> verifyMfaCode({
    required String challengeToken,
    required CanopyMfaCodeFactor factor,
    required String code,
    bool? rememberDevice,
  }) {
    made.add(
      'verifyMfaCode($challengeToken, ${_factorName(factor)}, $code, '
      '$rememberDevice)',
    );

    return mfaStep();
  }

  static String _factorName(CanopyMfaCodeFactor factor) => switch (factor) {
    CanopyMfaCodeFactor.totp => 'totp',
    CanopyMfaCodeFactor.recoveryCode => 'recovery_code',
    CanopyMfaCodeFactor.emailOtp => 'email_otp',
  };

  @override
  Future<void> sendMfaEmailCode({
    required String challengeToken,
    String? language,
  }) {
    made.add('sendMfaEmailCode($challengeToken, $language)');

    return mfaEmail();
  }

  @override
  Future<CanopySignInStep> verifyMfaWebAuthn({
    required String challengeToken,
    bool? rememberDevice,
  }) {
    made.add('verifyMfaWebAuthn($challengeToken, $rememberDevice)');

    return mfaStep();
  }

  @override
  Future<CanopySignInStep> enrollTotp({
    required String enrollmentToken,
    required String code,
    String? label,
  }) {
    made.add('enrollTotp($enrollmentToken, $code, $label)');

    return enrollStep();
  }

  @override
  Future<CanopySignInStep> enrollWebAuthn({
    required String enrollmentToken,
    String? label,
  }) {
    made.add('enrollWebAuthn($enrollmentToken, $label)');

    return enrollStep();
  }

  @override
  Future<CanopySignInStep> signUp({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer>? profile,
    String? captchaToken,
    String? language,
  }) {
    made.add('signUp($email, $firstName, $lastName, $captchaToken, $language)');
    answers = profile;

    return signUpStep();
  }

  @override
  Future<void> verifyEmailCode({required String email, required String code}) {
    made.add('verifyEmailCode($email, $code)');

    return emailVerification();
  }

  @override
  Future<CanopyEmailVerificationLink> checkEmailVerificationLink(String token) {
    made.add('checkEmailVerificationLink($token)');

    return verifyLink();
  }

  @override
  Future<void> verifyEmail(String token) {
    made.add('verifyEmail($token)');

    return linkVerification();
  }

  @override
  Future<void> resendVerificationLink({
    required String token,
    String? language,
  }) {
    made.add('resendVerificationLink($token, $language)');

    return linkResend();
  }

  @override
  Future<void> requestPasswordResetCode({
    required String email,
    String? language,
  }) {
    made.add('requestPasswordResetCode($email, $language)');

    return resetRequest();
  }

  @override
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String password,
  }) {
    made.add('resetPasswordWithCode($email, $code)');

    return resetWithCode();
  }

  @override
  Future<CanopyPasswordResetLink> checkPasswordResetLink(String token) {
    made.add('checkPasswordResetLink($token)');

    return resetLink();
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String password,
  }) {
    made.add('resetPassword($token)');

    return linkReset();
  }

  @override
  Future<CanopySignInStep> completeProfile({
    required String completionToken,
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer>? profile,
  }) {
    made.add('completeProfile($completionToken, $firstName, $lastName)');
    answers = profile;

    return profileStep();
  }

  @override
  Future<CanopyInvitationInfo> getInvitation(String token) {
    made.add('getInvitation($token)');

    return invitation(token);
  }

  @override
  Future<CanopyAcceptedInvitation> acceptInvitation({
    required String token,
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer>? profile,
    String? password,
    String? language,
  }) {
    made.add(
      'acceptInvitation($token, $firstName, $lastName, ${password != null}, '
      '$language)',
    );
    answers = profile;

    return acceptance();
  }

  @override
  Future<CanopyDirectSessionSnapshot> getSnapshot() async => snapshotNow;

  @override
  Future<void> signOut() async {
    made.add('signOut');
    snapshotNow = FormFixtures.snapshot(CanopySessionStatus.signedOut);
  }

  @override
  Stream<CanopyDirectSessionSnapshot> get changes => sessionChanges.stream;

  /// Tells the form the session changed to [snapshot].
  void changeSession(CanopyDirectSessionSnapshot snapshot) {
    snapshotNow = snapshot;
    sessionChanges.add(snapshot);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'The form does not call ${invocation.memberName}.',
  );
}
