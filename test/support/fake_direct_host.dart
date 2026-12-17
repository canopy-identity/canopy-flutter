import 'dart:async';

import 'package:canopy_flutter/src/messages.g.dart';

import 'fake_platform.dart';

/// Stands in for the native Direct API client: records every call, and
/// answers each with what a test put in [answers] under its name, or throws
/// [failure] when set. `open` answers [handle].
class FakeDirectHost extends CanopyDirectHostApi {
  FakeDirectHost({this.handle = 11});

  final int handle;
  final List<Call> calls = [];

  /// What each call answers, by its name. A call with nothing set answers
  /// `null`, which only a call that may answer nothing accepts.
  final Map<String, Object?> answers = {};

  /// Thrown by every call but `open` when set.
  Object? failure;

  /// Answers every call but `open` and `deviceSupportsPasskeys` when set, in
  /// place of [answers] and [failure].
  Future<Object?> Function(Call call)? respond;

  /// Thrown by `open` when set.
  Object? openFailure;

  /// Holds `open`'s answer until it completes, when set.
  Completer<void>? openGate;

  /// The arguments of the last call named [method].
  List<Object?> last(String method) =>
      calls.lastWhere((call) => call.method == method).arguments;

  Future<T> _answer<T>(String method, List<Object?> arguments) {
    final call = Call(method, arguments);

    calls.add(call);

    final respond = this.respond;

    if (respond != null) {
      return respond(call).then((value) => value as T);
    }

    final failure = this.failure;

    if (failure != null) {
      return Future<T>.error(failure);
    }

    return Future<T>.value(answers[method] as T);
  }

  @override
  Future<int> open(DirectConfigurationMessage configuration) async {
    calls.add(Call('open', [configuration]));
    await openGate?.future;

    final failure = openFailure;

    if (failure != null) {
      throw failure;
    }

    return handle;
  }

  /// What `deviceSupportsPasskeys` answers.
  bool devicePasskeys = true;

  @override
  Future<bool> deviceSupportsPasskeys() {
    calls.add(Call('deviceSupportsPasskeys'));

    return Future.value(devicePasskeys);
  }

  @override
  Future<DirectSignInResultMessage> start(int client, String? url) =>
      _answer('start', [client, url]);

  @override
  Future<DirectAuthConfigMessage> getConfig(int client) =>
      _answer('getConfig', [client]);

  @override
  Future<DirectAuthTextMessage> getText(
    int client,
    String? language,
    String? form,
  ) => _answer('getText', [client, language, form]);

  @override
  Future<DirectAuthThemeMessage> getTheme(int client) =>
      _answer('getTheme', [client]);

  @override
  Future<String> solveCaptcha(int client) => _answer('solveCaptcha', [client]);

  @override
  Future<SignInStepMessage> signInWithPassword(
    int client,
    String email,
    String password,
    String? captchaToken,
    String? organization,
  ) => _answer('signInWithPassword', [
    client,
    email,
    password,
    captchaToken,
    organization,
  ]);

  @override
  Future<SignInStepMessage> signInWithSsoRecoveryCode(
    int client,
    String email,
    String code,
  ) => _answer('signInWithSsoRecoveryCode', [client, email, code]);

  @override
  Future<SignInStepMessage> signUp(
    int client,
    String email,
    String password,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage>? profile,
    String? captchaToken,
    String? language,
  ) => _answer('signUp', [
    client,
    email,
    password,
    firstName,
    lastName,
    profile,
    captchaToken,
    language,
  ]);

  @override
  Future<void> requestEmailCode(
    int client,
    String email,
    String? captchaToken,
    String? language,
  ) => _answer('requestEmailCode', [client, email, captchaToken, language]);

  @override
  Future<SignInStepMessage> signInWithEmailCode(
    int client,
    String email,
    String code,
    String? organization,
  ) => _answer('signInWithEmailCode', [client, email, code, organization]);

  @override
  Future<SignInStepMessage> verifyMfaCode(
    int client,
    String challengeToken,
    MfaCodeFactorMessage factor,
    String code,
    bool? rememberDevice,
  ) => _answer('verifyMfaCode', [
    client,
    challengeToken,
    factor,
    code,
    rememberDevice,
  ]);

  @override
  Future<SignInStepMessage> verifyMfaWebAuthn(
    int client,
    String challengeToken,
    bool? rememberDevice,
  ) => _answer('verifyMfaWebAuthn', [client, challengeToken, rememberDevice]);

  @override
  Future<void> sendMfaEmailCode(
    int client,
    String challengeToken,
    String? language,
  ) => _answer('sendMfaEmailCode', [client, challengeToken, language]);

  @override
  Future<SignInStepMessage> enrollTotp(
    int client,
    String enrollmentToken,
    String code,
    String? label,
  ) => _answer('enrollTotp', [client, enrollmentToken, code, label]);

  @override
  Future<SignInStepMessage> enrollWebAuthn(
    int client,
    String enrollmentToken,
    String? label,
  ) => _answer('enrollWebAuthn', [client, enrollmentToken, label]);

  @override
  Future<SignInStepMessage> signInWithPasskey(
    int client,
    String? organization,
  ) => _answer('signInWithPasskey', [client, organization]);

  @override
  Future<SignInStepMessage> completeProfile(
    int client,
    String completionToken,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage>? profile,
  ) => _answer('completeProfile', [
    client,
    completionToken,
    firstName,
    lastName,
    profile,
  ]);

  @override
  Future<SignInStepMessage> switchOrganization(
    int client,
    String organizationId,
  ) => _answer('switchOrganization', [client, organizationId]);

  @override
  Future<void> signOut(int client) => _answer('signOut', [client]);

  @override
  Future<void> verifyEmail(int client, String token) =>
      _answer('verifyEmail', [client, token]);

  @override
  Future<void> verifyEmailCode(int client, String email, String code) =>
      _answer('verifyEmailCode', [client, email, code]);

  @override
  Future<void> resendVerificationEmail(
    int client,
    String email,
    String? language,
  ) => _answer('resendVerificationEmail', [client, email, language]);

  @override
  Future<EmailVerificationLinkMessage> checkEmailVerificationLink(
    int client,
    String token,
  ) => _answer('checkEmailVerificationLink', [client, token]);

  @override
  Future<void> resendVerificationLink(
    int client,
    String token,
    String? language,
  ) => _answer('resendVerificationLink', [client, token, language]);

  @override
  Future<void> requestPasswordReset(
    int client,
    String email,
    String? language,
  ) => _answer('requestPasswordReset', [client, email, language]);

  @override
  Future<void> requestPasswordResetCode(
    int client,
    String email,
    String? language,
  ) => _answer('requestPasswordResetCode', [client, email, language]);

  @override
  Future<PasswordResetLinkMessage> checkPasswordResetLink(
    int client,
    String token,
  ) => _answer('checkPasswordResetLink', [client, token]);

  @override
  Future<void> resetPassword(int client, String token, String password) =>
      _answer('resetPassword', [client, token, password]);

  @override
  Future<void> resetPasswordWithCode(
    int client,
    String email,
    String code,
    String password,
  ) => _answer('resetPasswordWithCode', [client, email, code, password]);

  @override
  Future<String?> getAccessToken(int client) =>
      _answer('getAccessToken', [client]);

  @override
  Future<void> refresh(int client) => _answer('refresh', [client]);

  @override
  Future<DirectSnapshotMessage> getSnapshot(int client) =>
      _answer('getSnapshot', [client]);

  @override
  Future<bool> isSignedIn(int client) => _answer('isSignedIn', [client]);

  @override
  Future<DirectIdentityMessage?> getIdentity(int client) =>
      _answer('getIdentity', [client]);

  @override
  Future<Map<String, Object?>?> getAccessTokenClaims(int client) =>
      _answer('getAccessTokenClaims', [client]);

  @override
  Future<List<CheckResultMessage>> checkPermissions(
    int client,
    List<CheckMessage> checks,
  ) => _answer('checkPermissions', [client, checks]);

  @override
  Future<PermissionStateMessage> getPermissionState(
    int client,
    CheckMessage check,
  ) => _answer('getPermissionState', [client, check]);

  @override
  Future<List<String>> listPermissions(int client) =>
      _answer('listPermissions', [client]);

  @override
  Future<List<OrganizationMessage>> listOrganizations(int client) =>
      _answer('listOrganizations', [client]);

  @override
  Future<OrganizationsStateMessage> getOrganizationsState(int client) =>
      _answer('getOrganizationsState', [client]);

  @override
  Future<InvitationInfoMessage> getInvitation(int client, String token) =>
      _answer('getInvitation', [client, token]);

  @override
  Future<AcceptedInvitationMessage> acceptInvitation(
    int client,
    String token,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage>? profile,
    String? password,
    String? language,
  ) => _answer('acceptInvitation', [
    client,
    token,
    firstName,
    lastName,
    profile,
    password,
    language,
  ]);

  @override
  Future<SsoRouteMessage> resolveSso(int client, String email) =>
      _answer('resolveSso', [client, email]);

  @override
  Future<String> ssoSignInUrl(
    int client,
    String connectionId,
    SsoTypeMessage type,
    String returnUrl,
    String? organization,
    String? language,
  ) => _answer('ssoSignInUrl', [
    client,
    connectionId,
    type,
    returnUrl,
    organization,
    language,
  ]);

  @override
  Future<String> socialSignInUrl(
    int client,
    String provider,
    String returnUrl,
    String? organization,
    String? language,
  ) => _answer('socialSignInUrl', [
    client,
    provider,
    returnUrl,
    organization,
    language,
  ]);

  @override
  Future<DirectSignInResultMessage> signInWithSso(
    int client,
    String connectionId,
    SsoTypeMessage type,
    String returnUrl,
    String? organization,
    String? language,
  ) => _answer('signInWithSso', [
    client,
    connectionId,
    type,
    returnUrl,
    organization,
    language,
  ]);

  @override
  Future<DirectSignInResultMessage> signInWithSocial(
    int client,
    String provider,
    String returnUrl,
    String? organization,
    String? language,
  ) => _answer('signInWithSocial', [
    client,
    provider,
    returnUrl,
    organization,
    language,
  ]);

  @override
  Future<AccountProfileMessage> getProfile(int client) =>
      _answer('getProfile', [client]);

  @override
  Future<AccountProfileMessage> updateProfile(
    int client,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage?>? profile,
    int version,
  ) =>
      _answer('updateProfile', [client, firstName, lastName, profile, version]);

  @override
  Future<AccountSecurityMessage> getSecurity(int client) =>
      _answer('getSecurity', [client]);

  @override
  Future<void> changePassword(
    int client,
    String currentPassword,
    String newPassword,
  ) => _answer('changePassword', [client, currentPassword, newPassword]);

  @override
  Future<void> setPassword(int client, String newPassword) =>
      _answer('setPassword', [client, newPassword]);

  @override
  Future<void> requestEmailChange(
    int client,
    String newEmail,
    String? currentPassword,
    String? language,
  ) => _answer('requestEmailChange', [
    client,
    newEmail,
    currentPassword,
    language,
  ]);

  @override
  Future<void> confirmEmailChange(int client, String code) =>
      _answer('confirmEmailChange', [client, code]);

  @override
  Future<AccountSessionPageMessage> listSessions(
    int client,
    int? page,
    int? take,
  ) => _answer('listSessions', [client, page, take]);

  @override
  Future<void> revokeSession(int client, String id) =>
      _answer('revokeSession', [client, id]);

  @override
  Future<int> revokeOtherSessions(int client) =>
      _answer('revokeOtherSessions', [client]);

  @override
  Future<void> revokeAllSessions(int client) =>
      _answer('revokeAllSessions', [client]);

  @override
  Future<List<AccountFactorMessage>> listMfaFactors(int client) =>
      _answer('listMfaFactors', [client]);

  @override
  Future<TotpEnrollmentStartMessage> startTotpEnrollment(int client) =>
      _answer('startTotpEnrollment', [client]);

  @override
  Future<FactorEnrolledMessage> verifyTotpEnrollment(
    int client,
    String enrollmentToken,
    String code,
    String label,
    String? language,
  ) => _answer('verifyTotpEnrollment', [
    client,
    enrollmentToken,
    code,
    label,
    language,
  ]);

  @override
  Future<void> removeMfaFactor(int client, String id, String? language) =>
      _answer('removeMfaFactor', [client, id, language]);

  @override
  Future<KeyEnrolledMessage> addSecurityKey(
    int client,
    String label,
    String? language,
  ) => _answer('addSecurityKey', [client, label, language]);

  @override
  Future<KeyEnrolledMessage> addSignInPasskey(
    int client,
    String label,
    String? language,
  ) => _answer('addSignInPasskey', [client, label, language]);

  @override
  Future<RecoveryCodesMessage> regenerateRecoveryCodes(
    int client,
    String? language,
  ) => _answer('regenerateRecoveryCodes', [client, language]);

  @override
  Future<List<TrustedDeviceMessage>> listTrustedDevices(int client) =>
      _answer('listTrustedDevices', [client]);

  @override
  Future<void> revokeTrustedDevice(int client, String id) =>
      _answer('revokeTrustedDevice', [client, id]);

  @override
  Future<void> revokeAllTrustedDevices(int client) =>
      _answer('revokeAllTrustedDevices', [client]);

  @override
  Future<StepUpHeldMessage> stepUpWithTotp(int client, String code) =>
      _answer('stepUpWithTotp', [client, code]);

  @override
  Future<StepUpHeldMessage> stepUpWithRecoveryCode(int client, String code) =>
      _answer('stepUpWithRecoveryCode', [client, code]);

  @override
  Future<StepUpHeldMessage> stepUpWithPassword(int client, String password) =>
      _answer('stepUpWithPassword', [client, password]);

  @override
  Future<void> sendStepUpEmailCode(int client, String? language) =>
      _answer('sendStepUpEmailCode', [client, language]);

  @override
  Future<StepUpHeldMessage> stepUpWithEmailCode(int client, String code) =>
      _answer('stepUpWithEmailCode', [client, code]);

  @override
  Future<StepUpHeldMessage> stepUpWithPasskey(int client) =>
      _answer('stepUpWithPasskey', [client]);

  @override
  Future<bool> hasStepUp(int client) => _answer('hasStepUp', [client]);

  @override
  Future<void> clearStepUp(int client) => _answer('clearStepUp', [client]);

  @override
  Future<List<LinkedAccountMessage>> listLinkedAccounts(int client) =>
      _answer('listLinkedAccounts', [client]);

  @override
  Future<void> unlinkSocialAccount(
    int client,
    String id,
    String? currentPassword,
  ) => _answer('unlinkSocialAccount', [client, id, currentPassword]);

  @override
  Future<String> socialLinkUrl(
    int client,
    String provider,
    String returnUrl,
    String? currentPassword,
  ) => _answer('socialLinkUrl', [client, provider, returnUrl, currentPassword]);

  @override
  Future<DirectSignInResultMessage> linkSocialAccount(
    int client,
    String provider,
    String returnUrl,
    String? currentPassword,
  ) => _answer('linkSocialAccount', [
    client,
    provider,
    returnUrl,
    currentPassword,
  ]);
}
