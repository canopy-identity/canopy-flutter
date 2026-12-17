import 'dart:async';

import 'direct_account_types.dart';
import 'direct_api_types.dart';
import 'direct_types.dart';
import 'errors.dart';
import 'messages.g.dart';
import 'permission_batch.dart';
import 'platform.dart';
import 'types.dart';

/// A client for a Flutter app that draws its own sign-in form and signs people
/// in through Canopy's Direct API (`/v1/identity/auth/…`), with a publishable
/// key marked native, on iOS and Android.
///
/// The app sends what the person types; Canopy answers each step, and the
/// native SDK for the platform keeps the session one opens: the refresh token
/// in the Keychain on iOS, encrypted under an Android Keystore key on Android,
/// so the session survives the app's process ending. Call [start] when the app
/// launches, which trades it for a new access token. The access token is
/// refreshed when it is about to expire, and the session ends on its own only
/// when Canopy refuses a refresh or says the session is over. The tokens stay
/// on the native side; Dart receives the access token only from
/// [getAccessToken], and the step tokens a sign-in step carries for its next
/// call.
///
/// Create one client for the app and keep it. Two clients with the same
/// configuration share one native client.
///
/// A passkey or security key prompt, and the browser a single sign-on or
/// social sign-in opens in, are shown over the app's screen: the browser sheet
/// on iOS, a Custom Tab on Android. Whether passkeys can be used with this
/// publishable key is [CanopyDirectAuthConfig.nativePasskeysAvailable], from
/// [getConfig]; whether this device can run one is [deviceSupportsPasskeys].
///
/// Once someone is signed in, the client reads and changes their own account:
/// the profile, the password and the address, second factors and passkeys,
/// sessions, trusted devices and linked social accounts. A change that asks
/// the person to prove who they are again is refused with the code
/// `mfa.step_up_required` until one of the `stepUpWith` calls succeeds.
class CanopyDirectClient {
  /// A client for the Environment whose publishable key is [publishableKey].
  ///
  /// - [publishableKey]: the Environment's publishable key (`pk_…`) marked
  ///   native. It is not a secret.
  /// - [baseUrl]: where the Direct API is: `https://auth.canopy-io.com`, or
  ///   your custom auth domain. No request follows a redirect, so it must be
  ///   the final address: one that redirects throws
  ///   [CanopyUnreachableException] naming the origin it pointed to.
  /// - [onSessionEnd]: called once when the session ends on its own: Canopy
  ///   refused a refresh, the person ended every session in the Environment
  ///   (`session_revoked`), or Canopy refused a call because the session is
  ///   over. A refresh that
  ///   could not finish (no answer, a server fault, a rate limit) ends nothing.
  CanopyDirectClient({
    required this.publishableKey,
    required this.baseUrl,
    this.onSessionEnd,
  }) : _platform = CanopyPlatform.instance {
    _events = _platform.directEvents.listen(_receive);
    _handle = _platform.direct.open(
      DirectConfigurationMessage(
        publishableKey: publishableKey,
        baseUrl: baseUrl,
      ),
    );
    // A failure to open is thrown by every call that needs the client; it is
    // not also reported as an unhandled error.
    _handle.ignore();
    unawaited(_seed());
  }

  /// The Environment's publishable key.
  final String publishableKey;

  /// Where the Direct API is.
  final String baseUrl;

  /// Called once each time the session ends on its own.
  final void Function(CanopyException error)? onSessionEnd;

  final CanopyPlatform _platform;
  late final Future<int> _handle;
  late final StreamSubscription<DirectPlatformEvent> _events;
  final StreamController<CanopyDirectSessionSnapshot> _changes =
      StreamController<CanopyDirectSessionSnapshot>.broadcast();

  int? _id;

  /// What the native side reported before it answered which client this is,
  /// kept until it has; `null` from then on, and once opening failed.
  List<DirectPlatformEvent>? _early = [];
  bool _changed = false;
  CanopyDirectSessionSnapshot _snapshot = CanopyDirectSessionSnapshot.loading;

  // The checks one frame builds cross in one message, and the native SDK sends
  // those that need the API in one request.
  late final PermissionBatch _checks = PermissionBatch(
    (checks) => _call((client) => _direct.checkPermissions(client, checks)),
  );

  CanopyDirectHostApi get _direct => _platform.direct;

  // Starting

  /// Restore the session when the app starts, and finish a single sign-on or
  /// social sign-in the app was opened from.
  ///
  /// Given no [url], or one carrying no return: the refresh token kept from an
  /// earlier launch is traded once. The result is a [CanopyDirectSignInStep]
  /// with [CanopySignedInStep], or [CanopyDirectSignedOut] when nothing was kept
  /// or Canopy refused it, which ends nothing, as no session was open.
  ///
  /// Given the address a return came back to (its query carries `state`, and
  /// `sso_token` or `error`): the `state` is checked against the one kept when
  /// the person left, and forgotten. A sign-in's `sso_token` is redeemed,
  /// which can still ask for a second factor. A refusal, or a `state` this
  /// client did not keep (`state_mismatch`, sending nothing), is
  /// [CanopyDirectSignInFailed], not a thrown error; after a mismatch the
  /// session is restored as on any start.
  ///
  /// Throws a [CanopyException] when a restore could not finish (no answer, a
  /// server fault, a rate limit), settling nothing, so the next call tries
  /// again, and when the store cannot be read.
  Future<CanopyDirectSignInResult> start({String? url}) async =>
      directSignInResultOf(await _call((client) => _direct.start(client, url)));

  // The device

  /// Whether this device can run a passkey: Android 9 and later (through
  /// Credential Manager), iOS 16 and later (a passkey saved in iCloud
  /// Keychain). Below those, every passkey call is refused.
  ///
  /// A form shows a passkey control (a passkey sign-in, or a passkey or
  /// security key second factor) only when this is `true` and
  /// [CanopyDirectAuthConfig.nativePasskeysAvailable] from [getConfig] is
  /// `true`. This reads the device and sends nothing to Canopy; it is the same
  /// for every client.
  Future<bool> deviceSupportsPasskeys() => _direct.deviceSupportsPasskeys();

  // The Environment's configuration

  /// The Environment's sign-in methods, branding, sign-up fields and
  /// languages. Read once and held; a read that failed is asked again by the
  /// next call.
  Future<CanopyDirectAuthConfig> getConfig() async =>
      directAuthConfigOf(await _call(_direct.getConfig));

  /// The words of an embedded [form] in [language] (the Environment's default
  /// when `null`), with the Environment's own wording laid over Canopy's. Held
  /// with its `ETag`, one copy for each language and form, and asked for
  /// again with it: an unchanged answer returns the copy held.
  Future<CanopyDirectAuthText> getText({
    String? language,
    CanopyEmbeddedForm? form,
  }) async => directAuthTextOf(
    await _call((client) => _direct.getText(client, language, form?.rawValue)),
  );

  /// The embedded form's look as values (colors, fonts, sizes, the logo) for
  /// drawing it with Flutter's own widgets. Held with its `ETag` and asked for
  /// again with it, as [getText] is.
  Future<CanopyDirectAuthTheme> getTheme() async =>
      directAuthThemeOf(await _call(_direct.getTheme));

  /// Solve a CAPTCHA challenge for a call that takes `captchaToken`: read one
  /// from Canopy and work out its answer on the device. Needed when the
  /// configuration's `requireCaptchaLogin` (signing in, emailed codes) or
  /// `requireCaptchaSignup` (signing up) is on. The work takes a moment, off
  /// the main thread. A challenge the client cannot answer throws
  /// [CanopyRefusedException] with the code `captcha_unsupported`.
  Future<String> solveCaptcha() => _call(_direct.solveCaptcha);

  // Signing in

  /// Sign in with an [email] address and [password]. [captchaToken] is
  /// [solveCaptcha]'s answer, when the Environment requires one;
  /// [organization] (its id) starts the session inside that organization. An
  /// unverified address is [CanopyVerifyEmailStep], not an error.
  Future<CanopySignInStep> signInWithPassword({
    required String email,
    required String password,
    String? captchaToken,
    String? organization,
  }) => _step(
    (client) => _direct.signInWithPassword(
      client,
      email,
      password,
      captchaToken,
      organization,
    ),
  );

  /// Sign an organization's administrator in with one of its SSO recovery
  /// codes, while its identity provider is unavailable.
  Future<CanopySignInStep> signInWithSsoRecoveryCode({
    required String email,
    required String code,
  }) =>
      _step((client) => _direct.signInWithSsoRecoveryCode(client, email, code));

  /// Register a new person. [profile] answers the Environment's own sign-up
  /// fields, by key. The person confirms their address before they can sign
  /// in, and Canopy answers the same whether or not the address already had an
  /// account, so the result of an accepted sign-up is always
  /// [CanopyVerifyEmailStep] with the address given. [language] is the language
  /// the form is shown in: the person keeps it, and their emails are written
  /// in it. A refused field throws [CanopyRefusedException] whose
  /// [CanopyException.signupFieldProblems] name each one.
  Future<CanopySignInStep> signUp({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer>? profile,
    String? captchaToken,
    String? language,
  }) => _step(
    (client) => _direct.signUp(
      client,
      email,
      password,
      firstName,
      lastName,
      signupAnswerMessages(profile),
      captchaToken,
      language,
    ),
  );

  /// Email a sign-in code to [email]; finish with [signInWithEmailCode].
  /// Canopy answers the same whether or not a code was sent.
  Future<void> requestEmailCode({
    required String email,
    String? captchaToken,
    String? language,
  }) => _call(
    (client) => _direct.requestEmailCode(client, email, captchaToken, language),
  );

  /// Sign in with the [code] [requestEmailCode] emailed.
  Future<CanopySignInStep> signInWithEmailCode({
    required String email,
    required String code,
    String? organization,
  }) => _step(
    (client) => _direct.signInWithEmailCode(client, email, code, organization),
  );

  /// Answer a [CanopyMfaRequiredStep] step with a [code]: the authenticator
  /// app's, a recovery code, or the one [sendMfaEmailCode] emailed.
  ///
  /// [rememberDevice] asks Canopy to skip the second factor on this device for
  /// the Environment's trusted-device days. The native client keeps the
  /// remembered device for the app, apart from the session, and sends it with
  /// every password, emailed-code, passkey and single sign-on sign-in,
  /// whoever signs in. Signing out, the session ending and the app's process
  /// ending leave it.
  Future<CanopySignInStep> verifyMfaCode({
    required String challengeToken,
    required CanopyMfaCodeFactor factor,
    required String code,
    bool? rememberDevice,
  }) => _step(
    (client) => _direct.verifyMfaCode(
      client,
      challengeToken,
      mfaCodeFactorMessage(factor),
      code,
      rememberDevice,
    ),
  );

  /// Answer a [CanopyMfaRequiredStep] step that offers `webauthn` with a security
  /// key or passkey: the system's prompt asks the person for one of the keys
  /// Canopy names. [rememberDevice] is as [verifyMfaCode]'s. The person
  /// dismissing the prompt, or holding no key that answers, throws
  /// [CanopyRefusedException] with the code `passkey_cancelled`; a device that
  /// cannot run it throws `passkey_failed`. Nothing is sent after a refused
  /// prompt.
  Future<CanopySignInStep> verifyMfaWebAuthn({
    required String challengeToken,
    bool? rememberDevice,
  }) => _step(
    (client) =>
        _direct.verifyMfaWebAuthn(client, challengeToken, rememberDevice),
  );

  /// Email a code for a [CanopyMfaRequiredStep] step that offers `email_otp`.
  Future<void> sendMfaEmailCode({
    required String challengeToken,
    String? language,
  }) => _call(
    (client) => _direct.sendMfaEmailCode(client, challengeToken, language),
  );

  /// Finish a [CanopyMfaEnrollmentRequiredStep] step with the authenticator app:
  /// the [code] it shows for the step's `totp` secret. Signed in on success,
  /// with the new factor's recovery codes, or
  /// [CanopyProfileCompletionRequiredStep] carrying them.
  Future<CanopySignInStep> enrollTotp({
    required String enrollmentToken,
    required String code,
    String? label,
  }) => _step(
    (client) => _direct.enrollTotp(client, enrollmentToken, code, label),
  );

  /// Finish a [CanopyMfaEnrollmentRequiredStep] step that offers `webauthn` with a
  /// new security key or passkey: the system's prompt asks the person to
  /// create one. [label] names it in the person's list of factors. Signed in
  /// on success, as [enrollTotp] is. The person dismissing the prompt throws
  /// [CanopyRefusedException] with the code `passkey_cancelled`; a device that
  /// cannot run it throws `passkey_failed`.
  Future<CanopySignInStep> enrollWebAuthn({
    required String enrollmentToken,
    String? label,
  }) =>
      _step((client) => _direct.enrollWebAuthn(client, enrollmentToken, label));

  /// Sign in with a passkey, no address typed: the system's prompt offers the
  /// passkeys the person saved for the Environment's relying party. A passkey
  /// proves both factors, so the result is never [CanopyMfaRequiredStep].
  /// [organization] (its id) starts the session inside that organization. An
  /// unverified address is [CanopyVerifyEmailStep] with no `email`. The person
  /// dismissing the prompt, or holding no passkey for the relying party,
  /// throws [CanopyRefusedException] with the code `passkey_cancelled`; a
  /// device that cannot run it throws `passkey_failed`.
  Future<CanopySignInStep> signInWithPasskey({String? organization}) =>
      _step((client) => _direct.signInWithPasskey(client, organization));

  /// Finish a [CanopyProfileCompletionRequiredStep] step with the answers it asked
  /// for: the names, and [profile] for the Environment's own fields, by key. A
  /// refused answer leaves the sign-in held, so the same token can be sent
  /// again.
  Future<CanopySignInStep> completeProfile({
    required String completionToken,
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer>? profile,
  }) => _step(
    (client) => _direct.completeProfile(
      client,
      completionToken,
      firstName,
      lastName,
      signupAnswerMessages(profile),
    ),
  );

  /// Move the session into another of the person's organizations, by its id:
  /// [CanopySignedInStep], or [CanopyMfaRequiredStep] when the organization asks a
  /// second factor first, which [verifyMfaCode] answers; until then the
  /// session stays where it is. A refusal leaves the session as it was.
  Future<CanopySignInStep> switchOrganization(String organizationId) =>
      _step((client) => _direct.switchOrganization(client, organizationId));

  /// Sign out: forget the session here first, then ask Canopy to end it.
  /// Whatever Canopy answers, the client is signed out; no answer at all
  /// throws [CanopyUnreachableException], since the session may still stand
  /// at Canopy. The remembered device is kept. A refresh still under way keeps
  /// nothing, and its session is ended at Canopy too. When the store cannot
  /// delete the session, the next launch still starts signed out, and this
  /// throws [CanopyRefusedException] with the code `server_error` once Canopy
  /// has answered.
  Future<void> signOut() => _call(_direct.signOut);

  // Email verification and password reset

  /// Verify the address with the [token] from the verification email's link.
  /// An address already verified is answered as verified again.
  Future<void> verifyEmail(String token) =>
      _call((client) => _direct.verifyEmail(client, token));

  /// Verify the address with the six-digit [code] from the verification
  /// email.
  Future<void> verifyEmailCode({required String email, required String code}) =>
      _call((client) => _direct.verifyEmailCode(client, email, code));

  /// Send the verification email again. Canopy answers the same whether or
  /// not one was sent.
  Future<void> resendVerificationEmail({
    required String email,
    String? language,
  }) => _call(
    (client) => _direct.resendVerificationEmail(client, email, language),
  );

  /// What the verification link with [token] would do if it were followed
  /// now, without following it: `valid`, `verified`, `invalid`, `expired` or
  /// `replaced`. An `expired` or `replaced` link can ask for a new one with
  /// [resendVerificationLink].
  Future<CanopyEmailVerificationLink> checkEmailVerificationLink(
    String token,
  ) async => emailVerificationLinkOf(
    await _call((client) => _direct.checkEmailVerificationLink(client, token)),
  );

  /// Email a new verification link in place of the expired or replaced one
  /// with [token].
  Future<void> resendVerificationLink({
    required String token,
    String? language,
  }) => _call(
    (client) => _direct.resendVerificationLink(client, token, language),
  );

  /// Email a password reset link. Canopy answers the same whether or not the
  /// address has an account.
  Future<void> requestPasswordReset({
    required String email,
    String? language,
  }) =>
      _call((client) => _direct.requestPasswordReset(client, email, language));

  /// Email a six-digit password reset code; finish with
  /// [resetPasswordWithCode].
  Future<void> requestPasswordResetCode({
    required String email,
    String? language,
  }) => _call(
    (client) => _direct.requestPasswordResetCode(client, email, language),
  );

  /// What the reset link with [token] would do if it were followed now,
  /// without following it: `valid`, `invalid`, `expired`, `used` or
  /// `replaced`. Every state but `valid` means asking for a new reset email.
  Future<CanopyPasswordResetLink> checkPasswordResetLink(String token) async =>
      passwordResetLinkOf(
        await _call((client) => _direct.checkPasswordResetLink(client, token)),
      );

  /// Set a new [password] with the [token] from the reset link. Nobody is
  /// signed in by it, and every session of the person ends at Canopy, so a
  /// session held here is refused at its next refresh.
  Future<void> resetPassword({
    required String token,
    required String password,
  }) => _call((client) => _direct.resetPassword(client, token, password));

  /// Set a new [password] with the [code] [requestPasswordResetCode] emailed,
  /// as [resetPassword].
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String password,
  }) => _call(
    (client) => _direct.resetPasswordWithCode(client, email, code, password),
  );

  // The session

  /// A current access token for `Authorization: Bearer`, refreshed first when
  /// it is within 60 seconds of expiring. `null` when nobody is signed in, or
  /// the session has ended. A refresh that could not finish (no answer, a
  /// server fault, a rate limit) throws its error and keeps the session, so
  /// the next call tries again. Never log it.
  Future<String?> getAccessToken() => _call(_direct.getAccessToken);

  /// Trade the refresh token for new tokens now. A refresh Canopy refuses ends
  /// the session and calls [onSessionEnd]; one that could not finish throws
  /// and keeps the session. With no refresh token kept, nothing is sent and
  /// the call throws [CanopyRefusedException].
  Future<void> refresh() => _call(_direct.refresh);

  /// The latest session the native SDK reported:
  /// [CanopyDirectSessionSnapshot.loading] until it first does.
  CanopyDirectSessionSnapshot get snapshot => _snapshot;

  /// The session as the native SDK holds it now. Its `identity` names the
  /// person while signed in.
  Future<CanopyDirectSessionSnapshot> getSnapshot() async =>
      directSnapshotOf(await _call(_direct.getSnapshot));

  /// Each time the session, a permission answer or the organizations change:
  /// a sign-in, a refresh, the end of the session, or an answer arriving. It
  /// carries the session after the change, which [snapshot] then holds. Read
  /// what you render again when it emits.
  Stream<CanopyDirectSessionSnapshot> get changes => _changes.stream;

  /// Whether a session is held.
  Future<bool> isSignedIn() => _call(_direct.isSignedIn);

  /// The signed-in person, or `null`.
  Future<CanopyDirectIdentity?> getIdentity() async {
    final identity = await _call(_direct.getIdentity);

    return identity == null ? null : directIdentityOf(identity);
  }

  /// The current access token's claims, or `null`. For display and gating
  /// only.
  Future<CanopyAccessTokenClaims?> getAccessTokenClaims() async {
    final values = await _call(_direct.getAccessTokenClaims);

    return values == null ? null : CanopyAccessTokenClaims(values);
  }

  // Permissions

  /// Whether the signed-in person holds [permission]: at [nodeId] (walking its
  /// ancestors), or anywhere in the Environment without one. For deciding
  /// what a screen shows; your API still authorizes every request.
  ///
  /// The native SDK answers from the access token when it can, else from the
  /// API, and holds every answer until the token is refreshed, the
  /// organization changes or the person signs out. The checks one frame asks
  /// for cross to the native side together, and every check asked within 8
  /// milliseconds of the first goes to the API in one request. With nobody
  /// signed in the answer is `false`.
  Future<bool> checkPermission(String permission, {String? nodeId}) =>
      _checks.check(CanopyPermissionCheck(permission, nodeId: nodeId));

  /// [checkPermission] for several checks at once, answered in their order.
  /// Throws the first check's failure, if any fails.
  Future<List<bool>> checkPermissions(List<CanopyPermissionCheck> checks) =>
      _checks.checkAll(checks);

  /// What is known about a check now, without asking for it:
  /// [CanopyPermissionLoading] until an answer arrives.
  Future<CanopyPermissionState> getPermissionState(
    String permission, {
    String? nodeId,
  }) async {
    final check = CheckMessage(permission: permission, nodeId: nodeId);

    return permissionStateOf(
      await _call((client) => _direct.getPermissionState(client, check)),
    );
  }

  /// Every permission key the signed-in person holds anywhere in the
  /// Environment, held like a check. Empty when nobody is signed in.
  Future<List<String>> listPermissions() => _call(_direct.listPermissions);

  // Organizations

  /// The organizations the signed-in person belongs to, for an organization
  /// switcher; empty when nobody is signed in. Read once and held, until the
  /// token is refreshed, the organization changes or the person signs out.
  /// Switch with [switchOrganization].
  Future<List<CanopyOrganization>> listOrganizations() async => [
    for (final organization in await _call(_direct.listOrganizations))
      organizationOf(organization),
  ];

  /// What is known about the person's organizations now, without asking:
  /// [CanopyOrganizationsLoading] until [listOrganizations] answers.
  Future<CanopyOrganizationsState> getOrganizationsState() async =>
      organizationsStateOf(await _call(_direct.getOrganizationsState));

  // Invitations

  /// The invitation with [token], from its email's link: what it grants, and
  /// how it may be accepted. While someone is signed in, their access token
  /// goes with it, so `signedInAsInvitee` says whether they are the invited
  /// person.
  Future<CanopyInvitationInfo> getInvitation(String token) async =>
      invitationInfoOf(
        await _call((client) => _direct.getInvitation(client, token)),
      );

  /// Accept the invitation with [token]. A new person (`intent` `activate`)
  /// gives their names, [profile] answers and [password]; a signed-in person
  /// proves it is theirs with the session. Accepting opens no session: the
  /// person signs in afterwards. [language] is the language the form is shown
  /// in.
  Future<CanopyAcceptedInvitation> acceptInvitation({
    required String token,
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer>? profile,
    String? password,
    String? language,
  }) async => acceptedInvitationOf(
    await _call(
      (client) => _direct.acceptInvitation(
        client,
        token,
        firstName,
        lastName,
        signupAnswerMessages(profile),
        password,
        language,
      ),
    ),
  );

  // The account

  /// The signed-in person's profile. Throws [CanopyRefusedException] with the
  /// code `login_required`, sending nothing, when nobody is signed in; every
  /// account call does.
  Future<CanopyAccountProfile> getProfile() async =>
      accountProfileOf(await _call(_direct.getProfile));

  /// Change the person's names, or their answers to the Environment's own
  /// fields: a `null` answer in [profile] clears it, and a field not named
  /// stays as it is. [version] is the profile's `version` as read: a save made
  /// since is refused with [CanopyVersionMismatchException], so read the
  /// profile again and reapply the change. A refused answer throws
  /// [CanopyRefusedException] whose [CanopyException.signupFieldProblems] name
  /// each one.
  Future<CanopyAccountProfile> updateProfile({
    String? firstName,
    String? lastName,
    Map<String, CanopySignupAnswer?>? profile,
    required int version,
  }) async => accountProfileOf(
    await _call(
      (client) => _direct.updateProfile(
        client,
        firstName,
        lastName,
        signupAnswerUpdateMessages(profile),
        version,
      ),
    ),
  );

  /// What the person's account security allows now: second factors,
  /// passkeys, the password and the address, and the step-up proofs each
  /// change asks for.
  Future<CanopyAccountSecurity> getSecurity() async =>
      accountSecurityOf(await _call(_direct.getSecurity));

  /// Change the password. Needs a step-up proof when the Environment asks for
  /// one: without it the call throws [CanopyRefusedException] with the code
  /// `mfa.step_up_required`, as every call below that needs one does.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _call(
    (client) => _direct.changePassword(client, currentPassword, newPassword),
  );

  /// Set a password for a person who has none (one who signs in by code,
  /// passkey or a provider). Needs a step-up proof.
  Future<void> setPassword(String newPassword) =>
      _call((client) => _direct.setPassword(client, newPassword));

  /// Ask to change the address: a code goes to [newEmail], which
  /// [confirmEmailChange] takes. Needs a step-up proof when the Environment
  /// asks for one.
  Future<void> requestEmailChange({
    required String newEmail,
    String? currentPassword,
    String? language,
  }) => _call(
    (client) =>
        _direct.requestEmailChange(client, newEmail, currentPassword, language),
  );

  /// Finish an address change with the [code] sent to the new address.
  Future<void> confirmEmailChange(String code) =>
      _call((client) => _direct.confirmEmailChange(client, code));

  /// One page of the person's sessions in this Environment, on every device.
  Future<CanopyAccountSessionPage> listSessions({int? page, int? take}) async =>
      accountSessionPageOf(
        await _call((client) => _direct.listSessions(client, page, take)),
      );

  /// End one of the person's sessions, by its `id`.
  Future<void> revokeSession(String id) =>
      _call((client) => _direct.revokeSession(client, id));

  /// End every session of the person in this Environment but this one.
  /// Returns how many ended.
  Future<int> revokeOtherSessions() => _call(_direct.revokeOtherSessions);

  /// End every session of the person in this Environment, this one with them.
  /// Their sessions in the Account's other Environments go on. Once Canopy
  /// accepts it the session here ends too, and [onSessionEnd] is called with
  /// the code `session_revoked`.
  Future<void> revokeAllSessions() => _call(_direct.revokeAllSessions);

  /// The person's second factors and passkeys, the passkeys to sign in with
  /// among them.
  Future<List<CanopyAccountFactor>> listMfaFactors() async => [
    for (final factor in await _call(_direct.listMfaFactors))
      accountFactorOf(factor),
  ];

  /// Begin adding an authenticator app: show its secret, then
  /// [verifyTotpEnrollment]. Needs a step-up proof.
  Future<CanopyTotpEnrollmentStart> startTotpEnrollment() async =>
      totpEnrollmentStartOf(await _call(_direct.startTotpEnrollment));

  /// Finish adding an authenticator app with the [code] it shows. Returns the
  /// factor and, for a first factor, its recovery codes; show them once.
  Future<CanopyFactorEnrolled> verifyTotpEnrollment({
    required String enrollmentToken,
    required String code,
    required String label,
    String? language,
  }) async => factorEnrolledOf(
    await _call(
      (client) => _direct.verifyTotpEnrollment(
        client,
        enrollmentToken,
        code,
        label,
        language,
      ),
    ),
  );

  /// Remove a second factor or passkey, by its `id`. Needs a step-up proof.
  Future<void> removeMfaFactor({required String id, String? language}) =>
      _call((client) => _direct.removeMfaFactor(client, id, language));

  /// Add a security key or passkey as a second factor: the system's prompt
  /// asks the person to create one, and [label] names it in their list of
  /// factors. Returns the key and, for a first factor, its recovery codes;
  /// show them once. Needs a step-up proof. The person dismissing the prompt
  /// throws [CanopyRefusedException] with the code `passkey_cancelled`; a
  /// device that cannot run it throws `passkey_failed`.
  Future<CanopyKeyEnrolled> addSecurityKey({
    required String label,
    String? language,
  }) async => keyEnrolledOf(
    await _call((client) => _direct.addSecurityKey(client, label, language)),
  );

  /// Add a passkey to sign in with ([signInWithPasskey]), which is not a
  /// second factor: it is accepted wherever the Environment has passkey
  /// sign-in on. The system's prompt asks the person to create one, and
  /// [label] names it. Needs a step-up proof. Fails as [addSecurityKey] does.
  Future<CanopyKeyEnrolled> addSignInPasskey({
    required String label,
    String? language,
  }) async => keyEnrolledOf(
    await _call((client) => _direct.addSignInPasskey(client, label, language)),
  );

  /// Replace the person's recovery codes; the old ones stop working. Needs a
  /// step-up proof.
  Future<CanopyRecoveryCodes> regenerateRecoveryCodes({
    String? language,
  }) async => recoveryCodesOf(
    await _call((client) => _direct.regenerateRecoveryCodes(client, language)),
  );

  /// The devices that skip the second factor in this Environment.
  Future<List<CanopyTrustedDevice>> listTrustedDevices() async => [
    for (final device in await _call(_direct.listTrustedDevices))
      trustedDeviceOf(device),
  ];

  /// Stop one device skipping the second factor, by its `id`. The remembered
  /// device this client keeps is kept, even when [id] names it: Canopy refuses
  /// it at the next sign-in, which asks for the second factor.
  Future<void> revokeTrustedDevice(String id) =>
      _call((client) => _direct.revokeTrustedDevice(client, id));

  /// Stop every device skipping the second factor in this Environment, this
  /// one with them. Once Canopy accepts it, the client forgets the remembered
  /// device it keeps, so its next sign-in asks for the second factor; a
  /// refusal forgets nothing. The session is not touched.
  Future<void> revokeAllTrustedDevices() =>
      _call(_direct.revokeAllTrustedDevices);

  // Step-up

  /// Prove the person again with the authenticator app's [code], for the
  /// calls that ask for it. The native client holds the proof, in memory,
  /// until it expires, the person signs out or the session ends; Dart
  /// receives only when it expires. A wrong code throws
  /// [CanopyRefusedException] with the code `mfa.step_up_invalid`.
  Future<CanopyStepUpHeld> stepUpWithTotp(String code) =>
      _stepUp((client) => _direct.stepUpWithTotp(client, code));

  /// Prove the person again with one of their recovery codes.
  Future<CanopyStepUpHeld> stepUpWithRecoveryCode(String code) =>
      _stepUp((client) => _direct.stepUpWithRecoveryCode(client, code));

  /// Prove the person again with their [password].
  Future<CanopyStepUpHeld> stepUpWithPassword(String password) =>
      _stepUp((client) => _direct.stepUpWithPassword(client, password));

  /// Email a code that [stepUpWithEmailCode] takes.
  Future<void> sendStepUpEmailCode({String? language}) =>
      _call((client) => _direct.sendStepUpEmailCode(client, language));

  /// Prove the person again with the [code] [sendStepUpEmailCode] emailed.
  Future<CanopyStepUpHeld> stepUpWithEmailCode(String code) =>
      _stepUp((client) => _direct.stepUpWithEmailCode(client, code));

  /// Prove the person again with a security key or passkey: the system's
  /// prompt asks for one of the keys Canopy names. The person dismissing the
  /// prompt, or holding no key that answers, throws [CanopyRefusedException]
  /// with the code `passkey_cancelled`; a device that cannot run it throws
  /// `passkey_failed`.
  Future<CanopyStepUpHeld> stepUpWithPasskey() =>
      _stepUp(_direct.stepUpWithPasskey);

  /// Whether a step-up proof is held now.
  Future<bool> hasStepUp() => _call(_direct.hasStepUp);

  /// Forget the step-up proof held.
  Future<void> clearStepUp() => _call(_direct.clearStepUp);

  // Single sign-on and social sign-in

  /// Whether [email]'s domain signs in through an organization's identity
  /// provider, and the connection to send the person to.
  Future<CanopySsoRoute> resolveSso(String email) async =>
      ssoRouteOf(await _call((client) => _direct.resolveSso(client, email)));

  /// The address that starts a single sign-on through the connection
  /// [resolveSso] named. A fresh `state` is kept for its return, with
  /// [organization] (its id, to start the session inside it), and the start
  /// is bound to this app with PKCE: the address carries a `code_challenge`,
  /// and only the verifier the native client keeps with the `state` redeems
  /// the return, so another app that receives it cannot sign in with it.
  /// Open the address in the system browser yourself, then pass the address
  /// it comes back to to [start]. Prefer [signInWithSso], which does both and
  /// keeps the return inside the browser sheet or Custom Tab.
  ///
  /// The address the person comes back to carries a single-use token: pass it
  /// to [start] and never log it.
  ///
  /// - [returnUrl]: where Canopy sends the person back: one of the
  ///   Environment's SSO return URLs, exactly, such as
  ///   `com.example.app:/sso`. An `https` address on a domain verified for
  ///   your app (an Android App Link, an iOS universal link) is the stronger
  ///   return: no other app can claim it, as another app can claim a custom
  ///   scheme.
  /// - [language]: the language Canopy's pages are shown in; a person the
  ///   sign-in creates keeps it.
  Future<String> ssoSignInUrl({
    required String connectionId,
    required CanopySsoType type,
    required String returnUrl,
    String? organization,
    String? language,
  }) => _call(
    (client) => _direct.ssoSignInUrl(
      client,
      connectionId,
      ssoTypeMessage(type),
      returnUrl,
      organization,
      language,
    ),
  );

  /// The address that starts a sign-in with a social [provider], by its `slug`
  /// from the configuration's `socialProviders`, kept, bound to this app and
  /// finished as [ssoSignInUrl]'s is. Prefer [signInWithSocial]. The address
  /// the person comes back to carries a single-use token: pass it to [start]
  /// and never log it.
  Future<String> socialSignInUrl({
    required String provider,
    required String returnUrl,
    String? organization,
    String? language,
  }) => _call(
    (client) => _direct.socialSignInUrl(
      client,
      provider,
      returnUrl,
      organization,
      language,
    ),
  );

  /// Sign in through an organization's identity provider in the system
  /// browser (the browser sheet on iOS, a Custom Tab on Android): open
  /// [ssoSignInUrl], then finish with [start]. Throws
  /// [CanopyCancelledException] when the person closes the browser, and
  /// [CanopyUnsupportedRedirectException] when [returnUrl] cannot receive the
  /// answer.
  Future<CanopyDirectSignInResult> signInWithSso({
    required String connectionId,
    required CanopySsoType type,
    required String returnUrl,
    String? organization,
    String? language,
  }) async => directSignInResultOf(
    await _call(
      (client) => _direct.signInWithSso(
        client,
        connectionId,
        ssoTypeMessage(type),
        returnUrl,
        organization,
        language,
      ),
    ),
  );

  /// Sign in with a social [provider] in the system browser: open
  /// [socialSignInUrl], then finish with [start]. Throws as [signInWithSso]
  /// does.
  Future<CanopyDirectSignInResult> signInWithSocial({
    required String provider,
    required String returnUrl,
    String? organization,
    String? language,
  }) async => directSignInResultOf(
    await _call(
      (client) => _direct.signInWithSocial(
        client,
        provider,
        returnUrl,
        organization,
        language,
      ),
    ),
  );

  // Linked social accounts

  /// The social accounts linked to the person.
  Future<List<CanopyLinkedAccount>> listLinkedAccounts() async => [
    for (final account in await _call(_direct.listLinkedAccounts))
      linkedAccountOf(account),
  ];

  /// Unlink a social account, by its `id`. A person with a password sends it
  /// as [currentPassword]; one without gives a step-up first. The last way in
  /// is never removed.
  Future<void> unlinkSocialAccount({
    required String id,
    String? currentPassword,
  }) => _call(
    (client) => _direct.unlinkSocialAccount(client, id, currentPassword),
  );

  /// Start linking a social [provider] (a `slug` from
  /// [CanopyAccountSecurity.linkableSocialProviders]) to the signed-in person
  /// and return the address to open. A person with a password sends it as
  /// [currentPassword]; one without gives a step-up first. The address comes
  /// back to [returnUrl] (one of the Environment's SSO return URLs), which
  /// [start] finishes as [CanopyDirectLinked]. Prefer [linkSocialAccount],
  /// which does both. The address the person comes back to carries a
  /// single-use token: pass it to [start] and never log it. Its code is
  /// claimed only with the signed-in person's own session, so it needs no
  /// PKCE challenge.
  Future<String> socialLinkUrl({
    required String provider,
    required String returnUrl,
    String? currentPassword,
  }) => _call(
    (client) =>
        _direct.socialLinkUrl(client, provider, returnUrl, currentPassword),
  );

  /// Link a social [provider] to the signed-in person in the system browser:
  /// open [socialLinkUrl], then finish with [start], which ends in
  /// [CanopyDirectLinked]. Throws as [signInWithSso] does.
  Future<CanopyDirectSignInResult> linkSocialAccount({
    required String provider,
    required String returnUrl,
    String? currentPassword,
  }) async => directSignInResultOf(
    await _call(
      (client) => _direct.linkSocialAccount(
        client,
        provider,
        returnUrl,
        currentPassword,
      ),
    ),
  );

  /// Stop listening to the native side. The native client, and the session it
  /// holds, are unaffected; a client made again with the same configuration
  /// finds them.
  Future<void> dispose() {
    // Not waiting for the stream's listeners to see it close: they are gone
    // with the widgets that held them, or will be told on the next microtask.
    unawaited(_changes.close());

    return _events.cancel();
  }

  // Internals

  /// Run [call] on the native client, and throw a channel failure as the
  /// [CanopyException] it carries.
  Future<T> _call<T>(Future<T> Function(int client) call) async {
    try {
      return await call(await _handle);
    } catch (error) {
      final message = errorMessageOf(error);

      if (message != null) {
        throw exceptionOf(message);
      }

      rethrow;
    }
  }

  /// [_call] for a call that answers a sign-in step.
  Future<CanopySignInStep> _step(
    Future<SignInStepMessage> Function(int client) call,
  ) async => signInStepOf(await _call(call));

  /// [_call] for a call that answers a step-up proof held.
  Future<CanopyStepUpHeld> _stepUp(
    Future<StepUpHeldMessage> Function(int client) call,
  ) async => stepUpHeldOf(await _call(call));

  /// Read the session once the native client is open, unless the native side
  /// has already reported one, after delivering what it reported before
  /// then.
  Future<void> _seed() async {
    final int handle;

    try {
      handle = await _handle;
    } catch (_) {
      // Opening failed: every call reports the failure, and nothing reported
      // before it is anyone's to hear.
      _early = null;

      return;
    }

    _id = handle;

    // What arrived before the handle was known, this client's in order.
    final early = _early ?? const [];

    _early = null;
    early.forEach(_receive);

    try {
      final message = await _direct.getSnapshot(handle);

      if (!_changed) {
        _update(directSnapshotOf(message));
      }
    } catch (_) {
      // The session could not be read yet: the next change reports it.
    }
  }

  void _receive(DirectPlatformEvent event) {
    if (_id == null) {
      _early?.add(event);

      return;
    }

    if (event.client != _id) {
      return;
    }

    switch (event) {
      case DirectChangeEvent(:final snapshot):
        _changed = true;
        _update(directSnapshotOf(snapshot));
      case DirectSessionEndEvent(:final error):
        onSessionEnd?.call(exceptionOf(error));
    }
  }

  void _update(CanopyDirectSessionSnapshot snapshot) {
    _snapshot = snapshot;

    if (!_changes.isClosed) {
      _changes.add(snapshot);
    }
  }
}
