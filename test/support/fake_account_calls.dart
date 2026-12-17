import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/account_state.dart';

import 'account_catalog.dart';
import 'form_fixtures.dart';
import 'message_json.dart';

/// The account calls answered by the test, each noted in the order the form
/// made it, over the security settings in [overview]. Only what the form
/// calls is answered; anything else fails the test.
class FakeAccountCalls implements CanopyDirectClient {
  /// Calls answering from [overview] and [config].
  FakeAccountCalls({AccountOverview? overview, CanopyDirectAuthConfig? config})
    : overview = overview ?? AccountSamples.plain(),
      config = config ?? AccountSamples.config();

  /// What the security settings read.
  AccountOverview overview;

  /// What the configuration read answers.
  CanopyDirectAuthConfig config;

  /// The direction the words read in: `ltr` or `rtl`.
  String direction = 'ltr';

  /// Texts served beside the recorded account form's, each replacing the
  /// recorded one of its key.
  Map<String, String> texts = {};

  /// Each call made, by name and what it sent.
  final List<String> made = [];

  /// The refusal the next call named in it throws, once.
  final Map<String, Object> refusals = {};

  /// What the device says of passkeys.
  bool devicePasskeys = true;

  /// The session's status the snapshot reads.
  CanopySessionStatus status = CanopySessionStatus.signedIn;

  /// What the next profile save answers.
  CanopyAccountProfile? saved;

  /// Holds a request to change the address until it completes.
  Completer<void>? emailChangeGate;

  /// Holds each call named in it until its completer completes.
  final Map<String, Completer<void>> gates = {};

  /// The session's changes.
  final StreamController<CanopyDirectSessionSnapshot> sessionChanges =
      StreamController.broadcast();

  /// Notes [call], then throws the refusal waiting for [name], if any.
  void _note(String name, [String call = '']) {
    made.add(call.isEmpty ? name : '$name($call)');

    final refusal = refusals.remove(name);

    if (refusal != null) {
      throw refusal;
    }
  }

  /// Ends the session, as signing out elsewhere does.
  void endSession() {
    status = CanopySessionStatus.signedOut;
    sessionChanges.add(FormFixtures.snapshot(status));
  }

  @override
  Future<CanopyDirectAuthConfig> getConfig() async {
    _note('getConfig');

    return config;
  }

  @override
  Future<CanopyDirectAuthText> getText({
    String? language,
    CanopyEmbeddedForm? form,
  }) async {
    _note('getText', '$language, $form');

    final json = FormFixtures.recorded('config-reads-account', 0);

    json['direction'] = direction;
    json['texts'] = {...json['texts']! as Map<String, Object?>, ...texts};

    return directAuthTextOf(directAuthTextMessageFromJson(json));
  }

  @override
  Future<CanopyDirectAuthTheme> getTheme() async {
    _note('getTheme');

    return FormFixtures.theme;
  }

  @override
  Future<bool> deviceSupportsPasskeys() async {
    _note('deviceSupportsPasskeys');

    return devicePasskeys;
  }

  @override
  Future<CanopyDirectSessionSnapshot> getSnapshot() async =>
      FormFixtures.snapshot(status, email: AccountSamples.email);

  @override
  Stream<CanopyDirectSessionSnapshot> get changes => sessionChanges.stream;

  @override
  Future<CanopyAccountSecurity> getSecurity() async {
    _note('getSecurity');

    return overview.security;
  }

  @override
  Future<CanopyAccountProfile> getProfile() async {
    _note('getProfile');

    return overview.profile;
  }

  @override
  Future<List<CanopyAccountFactor>> listMfaFactors() async {
    _note('listMfaFactors');

    return overview.factors;
  }

  @override
  Future<List<CanopyTrustedDevice>> listTrustedDevices() async {
    _note('listTrustedDevices');

    return overview.devices;
  }

  @override
  Future<CanopyAccountSessionPage> listSessions({int? page, int? take}) async {
    _note('listSessions');

    return CanopyAccountSessionPage(
      sessions: overview.sessions,
      pagination: CanopyPageInfo(
        page: 1,
        take: 20,
        itemCount: overview.sessionsTotal,
        pageCount: 1,
        hasPreviousPage: false,
        hasNextPage: false,
      ),
    );
  }

  @override
  Future<List<CanopyLinkedAccount>> listLinkedAccounts() async {
    _note('listLinkedAccounts');

    return overview.links;
  }

  @override
  Future<CanopyAccountProfile> updateProfile({
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer?>? profile,
    required int version,
  }) async {
    _note('updateProfile', '$firstName, $lastName, $version');

    return saved ??
        AccountSamples.profile(
          firstName: firstName ?? overview.profile.firstName,
          version: version + 1,
        );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => _note('changePassword');

  @override
  Future<void> setPassword(String newPassword) async => _note('setPassword');

  @override
  Future<void> requestEmailChange({
    required String newEmail,
    String? currentPassword,
    String? language,
  }) async {
    await emailChangeGate?.future;
    _note('requestEmailChange', newEmail);
  }

  @override
  Future<void> confirmEmailChange(String code) async =>
      _note('confirmEmailChange', code);

  @override
  Future<void> revokeSession(String id) async => _note('revokeSession', id);

  @override
  Future<int> revokeOtherSessions() async {
    _note('revokeOtherSessions');

    return 1;
  }

  @override
  Future<void> revokeAllSessions() async {
    _note('revokeAllSessions');
    endSession();
  }

  @override
  Future<void> revokeTrustedDevice(String id) async {
    await gates['revokeTrustedDevice']?.future;
    _note('revokeTrustedDevice', id);
  }

  @override
  Future<void> revokeAllTrustedDevices() async =>
      _note('revokeAllTrustedDevices');

  @override
  Future<void> removeMfaFactor({required String id, String? language}) async =>
      _note('removeMfaFactor', id);

  @override
  Future<CanopyRecoveryCodes> regenerateRecoveryCodes({
    String? language,
  }) async {
    await gates['regenerateRecoveryCodes']?.future;
    _note('regenerateRecoveryCodes');

    return const CanopyRecoveryCodes(
      recoveryCodes: ['aaaa-bbbb-cccc-dddd'],
      recoveryCodesGeneration: 2,
    );
  }

  @override
  Future<CanopyTotpEnrollmentStart> startTotpEnrollment() async {
    _note('startTotpEnrollment');

    return const CanopyTotpEnrollmentStart(
      enrollmentToken: 'enrol-1',
      otpauthUri: 'otpauth://totp/Canopy:ada?secret=JBSWY3DPEHPK3PXP',
      manualEntryKey: 'JBSWY3DPEHPK3PXP',
    );
  }

  @override
  Future<CanopyFactorEnrolled> verifyTotpEnrollment({
    required String enrollmentToken,
    required String code,
    required String label,
    String? language,
  }) async {
    _note('verifyTotpEnrollment', '$enrollmentToken, $code, $label');

    return CanopyFactorEnrolled(
      factor: CanopyEnrolledFactor(
        id: 'f9',
        type: const CanopyFactorType('totp'),
        label: label,
        enrolledAt: AccountSamples.enrolled,
        secondFactor: true,
      ),
      recoveryCodes: const ['aaaa-bbbb-cccc-dddd'],
      recoveryCodesGeneration: 1,
    );
  }

  @override
  Future<CanopyKeyEnrolled> addSecurityKey({
    required String label,
    String? language,
  }) async {
    _note('addSecurityKey', label);

    return CanopyKeyEnrolled(
      factor: CanopyEnrolledFactor(
        id: 'f8',
        type: const CanopyFactorType('webauthn'),
        label: label,
        enrolledAt: AccountSamples.enrolled,
        secondFactor: true,
      ),
    );
  }

  @override
  Future<CanopyKeyEnrolled> addSignInPasskey({
    required String label,
    String? language,
  }) async {
    _note('addSignInPasskey', label);

    return CanopyKeyEnrolled(
      factor: CanopyEnrolledFactor(
        id: 'f7',
        type: const CanopyFactorType('webauthn'),
        label: label,
        enrolledAt: AccountSamples.enrolled,
        secondFactor: false,
      ),
    );
  }

  static const CanopyStepUpHeld _held = CanopyStepUpHeld(
    expiresAt: '2026-12-09T10:05:00.000Z',
  );

  @override
  Future<CanopyStepUpHeld> stepUpWithTotp(String code) async {
    _note('stepUpWithTotp', code);

    return _held;
  }

  @override
  Future<CanopyStepUpHeld> stepUpWithRecoveryCode(String code) async {
    _note('stepUpWithRecoveryCode', code);

    return _held;
  }

  @override
  Future<CanopyStepUpHeld> stepUpWithPassword(String password) async {
    _note('stepUpWithPassword');

    return _held;
  }

  @override
  Future<void> sendStepUpEmailCode({String? language}) async =>
      _note('sendStepUpEmailCode');

  @override
  Future<CanopyStepUpHeld> stepUpWithEmailCode(String code) async {
    _note('stepUpWithEmailCode', code);

    return _held;
  }

  @override
  Future<CanopyStepUpHeld> stepUpWithPasskey() async {
    _note('stepUpWithPasskey');

    return _held;
  }

  @override
  Future<void> clearStepUp() async => _note('clearStepUp');

  @override
  Future<void> unlinkSocialAccount({
    required String id,
    String? currentPassword,
  }) async => _note('unlinkSocialAccount', id);

  @override
  Future<CanopyDirectSignInResult> linkSocialAccount({
    required String provider,
    required String returnUrl,
    String? currentPassword,
  }) async {
    _note('linkSocialAccount', provider);

    return CanopyDirectLinked(AccountSamples.link('l9', provider, provider));
  }

  @override
  Object? noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'The account form called ${invocation.memberName}, which the test does '
    'not answer.',
  );
}
