import Canopy
import Foundation

/// Each call of the Dart `CanopyDirectClient`, made on one native `CanopyDirectClient` and
/// answered as the channel's message. Every call is the native client's call of the same name:
/// nothing here sends a request, holds a value or reads a token of its own. `DirectHost` finds the
/// client by its handle and runs these.
struct DirectCalls: Sendable {
  let client: CanopyDirectClient

  // MARK: - Starting

  func start(url: String?) async throws -> DirectSignInResultMessage {
    try await client.start(url: url.map(returnAddress)).message
  }

  // MARK: - The Environment's configuration

  func getConfig() async throws -> DirectAuthConfigMessage {
    try await client.getConfig().message
  }

  func getText(language: String?, form: String?) async throws -> DirectAuthTextMessage {
    try await client.getText(language: language, form: form.map(EmbeddedForm.init(rawValue:)))
      .message
  }

  func getTheme() async throws -> DirectAuthThemeMessage {
    try await client.getTheme().message
  }

  func solveCaptcha() async throws -> String {
    try await client.solveCaptcha()
  }

  // MARK: - Signing in

  func signInWithPassword(
    email: String, password: String, captchaToken: String?, organization: String?
  ) async throws -> SignInStepMessage {
    try await client.signInWithPassword(
      email: email, password: password, captchaToken: captchaToken, organization: organization
    ).message
  }

  func signInWithSsoRecoveryCode(email: String, code: String) async throws -> SignInStepMessage {
    try await client.signInWithSsoRecoveryCode(email: email, code: code).message
  }

  func signUp(
    email: String,
    password: String,
    firstName: String?,
    lastName: String?,
    profile: [String: SignupAnswerMessage]?,
    captchaToken: String?,
    language: String?
  ) async throws -> SignInStepMessage {
    try await client.signUp(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
      profile: signupAnswers(profile),
      captchaToken: captchaToken,
      language: language
    ).message
  }

  func requestEmailCode(email: String, captchaToken: String?, language: String?) async throws {
    try await client.requestEmailCode(email: email, captchaToken: captchaToken, language: language)
  }

  func signInWithEmailCode(email: String, code: String, organization: String?) async throws
    -> SignInStepMessage
  {
    try await client.signInWithEmailCode(email: email, code: code, organization: organization)
      .message
  }

  func verifyMfaCode(
    challengeToken: String, factor: MfaCodeFactorMessage, code: String, rememberDevice: Bool?
  ) async throws -> SignInStepMessage {
    try await client.verifyMfaCode(
      challengeToken: challengeToken, factor: factor.factor, code: code,
      rememberDevice: rememberDevice
    ).message
  }

  func verifyMfaWebAuthn(challengeToken: String, rememberDevice: Bool?) async throws
    -> SignInStepMessage
  {
    try await client.verifyMfaWebAuthn(
      challengeToken: challengeToken, rememberDevice: rememberDevice
    ).message
  }

  func sendMfaEmailCode(challengeToken: String, language: String?) async throws {
    try await client.sendMfaEmailCode(challengeToken: challengeToken, language: language)
  }

  func enrollTotp(enrollmentToken: String, code: String, label: String?) async throws
    -> SignInStepMessage
  {
    try await client.enrollTotp(enrollmentToken: enrollmentToken, code: code, label: label)
      .message
  }

  func enrollWebAuthn(enrollmentToken: String, label: String?) async throws -> SignInStepMessage {
    try await client.enrollWebAuthn(enrollmentToken: enrollmentToken, label: label).message
  }

  func signInWithPasskey(organization: String?) async throws -> SignInStepMessage {
    try await client.signInWithPasskey(organization: organization).message
  }

  func completeProfile(
    completionToken: String,
    firstName: String?,
    lastName: String?,
    profile: [String: SignupAnswerMessage]?
  ) async throws -> SignInStepMessage {
    try await client.completeProfile(
      completionToken: completionToken,
      firstName: firstName,
      lastName: lastName,
      profile: signupAnswers(profile)
    ).message
  }

  func switchOrganization(organizationId: String) async throws -> SignInStepMessage {
    try await client.switchOrganization(organizationId).message
  }

  func signOut() async throws {
    try await client.signOut()
  }

  // MARK: - Email verification and password reset

  func verifyEmail(token: String) async throws {
    try await client.verifyEmail(token: token)
  }

  func verifyEmailCode(email: String, code: String) async throws {
    try await client.verifyEmailCode(email: email, code: code)
  }

  func resendVerificationEmail(email: String, language: String?) async throws {
    try await client.resendVerificationEmail(email: email, language: language)
  }

  func checkEmailVerificationLink(token: String) async throws -> EmailVerificationLinkMessage {
    try await client.checkEmailVerificationLink(token: token).message
  }

  func resendVerificationLink(token: String, language: String?) async throws {
    try await client.resendVerificationLink(token: token, language: language)
  }

  func requestPasswordReset(email: String, language: String?) async throws {
    try await client.requestPasswordReset(email: email, language: language)
  }

  func requestPasswordResetCode(email: String, language: String?) async throws {
    try await client.requestPasswordResetCode(email: email, language: language)
  }

  func checkPasswordResetLink(token: String) async throws -> PasswordResetLinkMessage {
    try await client.checkPasswordResetLink(token: token).message
  }

  func resetPassword(token: String, password: String) async throws {
    try await client.resetPassword(token: token, password: password)
  }

  func resetPasswordWithCode(email: String, code: String, password: String) async throws {
    try await client.resetPasswordWithCode(email: email, code: code, password: password)
  }

  // MARK: - The session

  func getAccessToken() async throws -> String? {
    try await client.getAccessToken()
  }

  func refresh() async throws {
    try await client.refresh()
  }

  func getSnapshot() async -> DirectSnapshotMessage {
    await client.getSnapshot().directMessage
  }

  func isSignedIn() async -> Bool {
    await client.isSignedIn()
  }

  func getIdentity() async -> DirectIdentityMessage? {
    await client.getIdentity()?.message
  }

  func getAccessTokenClaims() async -> [String: Any?]? {
    let claims = await client.getAccessTokenClaims()

    return claims.flatMap { claims in
      channelClaims { try claims.decode([String: ClaimValue].self) }
    }
  }

  // MARK: - Permissions and organizations

  func checkPermissions(_ checks: [CheckMessage]) async -> [CheckResultMessage] {
    let client = client

    return await CanopyHost.askAll(checks) { permission, nodeID in
      try await client.checkPermission(permission, nodeID: nodeID)
    }
  }

  func getPermissionState(_ check: CheckMessage) async -> PermissionStateMessage {
    await client.getPermissionState(check.permission, nodeID: check.nodeId).message
  }

  func listPermissions() async throws -> [String] {
    try await client.listPermissions()
  }

  func listOrganizations() async throws -> [OrganizationMessage] {
    try await client.listOrganizations().map(\.message)
  }

  func getOrganizationsState() async -> OrganizationsStateMessage {
    await client.getOrganizationsState().message
  }

  // MARK: - Invitations

  func getInvitation(token: String) async throws -> InvitationInfoMessage {
    try await client.getInvitation(token: token).message
  }

  func acceptInvitation(
    token: String,
    firstName: String?,
    lastName: String?,
    profile: [String: SignupAnswerMessage]?,
    password: String?,
    language: String?
  ) async throws -> AcceptedInvitationMessage {
    try await client.acceptInvitation(
      token: token,
      firstName: firstName,
      lastName: lastName,
      profile: signupAnswers(profile),
      password: password,
      language: language
    ).message
  }

  // MARK: - Single sign-on and social sign-in

  func resolveSso(email: String) async throws -> SsoRouteMessage {
    try await client.resolveSso(email: email).message
  }

  func ssoSignInUrl(
    connectionId: String,
    type: SsoTypeMessage,
    returnUrl: String,
    organization: String?,
    language: String?
  ) async throws -> String {
    try await client.ssoSignInURL(
      connectionID: connectionId,
      type: type.type,
      returnURL: returnAddress(returnUrl),
      organization: organization,
      language: language
    ).absoluteString
  }

  func socialSignInUrl(
    provider: String, returnUrl: String, organization: String?, language: String?
  ) async throws -> String {
    try await client.socialSignInURL(
      provider: provider,
      returnURL: returnAddress(returnUrl),
      organization: organization,
      language: language
    ).absoluteString
  }

  func signInWithSso(
    connectionId: String,
    type: SsoTypeMessage,
    returnUrl: String,
    organization: String?,
    language: String?
  ) async throws -> DirectSignInResultMessage {
    try await client.signInWithSso(
      connectionID: connectionId,
      type: type.type,
      returnURL: returnAddress(returnUrl),
      organization: organization,
      language: language
    ).message
  }

  func signInWithSocial(
    provider: String, returnUrl: String, organization: String?, language: String?
  ) async throws -> DirectSignInResultMessage {
    try await client.signInWithSocial(
      provider: provider,
      returnURL: returnAddress(returnUrl),
      organization: organization,
      language: language
    ).message
  }
}
