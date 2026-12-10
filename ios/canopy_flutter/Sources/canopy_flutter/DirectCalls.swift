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

  // MARK: - The account

  func getProfile() async throws -> AccountProfileMessage {
    try await client.getProfile().message
  }

  func updateProfile(
    firstName: String?, lastName: String?, profile: [String: SignupAnswerMessage?]?,
    version: Int64
  ) async throws -> AccountProfileMessage {
    try await client.updateProfile(
      firstName: firstName,
      lastName: lastName,
      profile: signupAnswerChanges(profile),
      version: Int(version)
    ).message
  }

  func getSecurity() async throws -> AccountSecurityMessage {
    try await client.getSecurity().message
  }

  func changePassword(currentPassword: String, newPassword: String) async throws {
    try await client.changePassword(currentPassword: currentPassword, newPassword: newPassword)
  }

  func setPassword(newPassword: String) async throws {
    try await client.setPassword(newPassword)
  }

  func requestEmailChange(newEmail: String, currentPassword: String?, language: String?)
    async throws
  {
    try await client.requestEmailChange(
      newEmail: newEmail, currentPassword: currentPassword, language: language)
  }

  func confirmEmailChange(code: String) async throws {
    try await client.confirmEmailChange(code: code)
  }

  func listSessions(page: Int64?, take: Int64?) async throws -> AccountSessionPageMessage {
    try await client.listSessions(page: page.map { Int($0) }, take: take.map { Int($0) }).message
  }

  func revokeSession(id: String) async throws {
    try await client.revokeSession(id: id)
  }

  func revokeOtherSessions() async throws -> Int64 {
    Int64(try await client.revokeOtherSessions())
  }

  func revokeAllSessions() async throws {
    try await client.revokeAllSessions()
  }

  func listMfaFactors() async throws -> [AccountFactorMessage] {
    try await client.listMfaFactors().map(\.message)
  }

  func startTotpEnrollment() async throws -> TotpEnrollmentStartMessage {
    try await client.startTotpEnrollment().message
  }

  func verifyTotpEnrollment(
    enrollmentToken: String, code: String, label: String, language: String?
  ) async throws -> FactorEnrolledMessage {
    try await client.verifyTotpEnrollment(
      enrollmentToken: enrollmentToken, code: code, label: label, language: language
    ).message
  }

  func removeMfaFactor(id: String, language: String?) async throws {
    try await client.removeMfaFactor(id: id, language: language)
  }

  func addSecurityKey(label: String, language: String?) async throws -> KeyEnrolledMessage {
    try await client.addSecurityKey(label: label, language: language).message
  }

  func addSignInPasskey(label: String, language: String?) async throws -> KeyEnrolledMessage {
    try await client.addSignInPasskey(label: label, language: language).message
  }

  func regenerateRecoveryCodes(language: String?) async throws -> RecoveryCodesMessage {
    try await client.regenerateRecoveryCodes(language: language).message
  }

  func listTrustedDevices() async throws -> [TrustedDeviceMessage] {
    try await client.listTrustedDevices().map(\.message)
  }

  func revokeTrustedDevice(id: String) async throws {
    try await client.revokeTrustedDevice(id: id)
  }

  func revokeAllTrustedDevices() async throws {
    try await client.revokeAllTrustedDevices()
  }

  // MARK: - Step-up

  func stepUpWithTotp(code: String) async throws -> StepUpHeldMessage {
    try await client.stepUpWithTotp(code).message
  }

  func stepUpWithRecoveryCode(code: String) async throws -> StepUpHeldMessage {
    try await client.stepUpWithRecoveryCode(code).message
  }

  func stepUpWithPassword(password: String) async throws -> StepUpHeldMessage {
    try await client.stepUpWithPassword(password).message
  }

  func sendStepUpEmailCode(language: String?) async throws {
    try await client.sendStepUpEmailCode(language: language)
  }

  func stepUpWithEmailCode(code: String) async throws -> StepUpHeldMessage {
    try await client.stepUpWithEmailCode(code).message
  }

  func stepUpWithPasskey() async throws -> StepUpHeldMessage {
    try await client.stepUpWithPasskey().message
  }

  func hasStepUp() async -> Bool {
    await client.hasStepUp()
  }

  func clearStepUp() async {
    await client.clearStepUp()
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

  // MARK: - Linked social accounts

  func listLinkedAccounts() async throws -> [LinkedAccountMessage] {
    try await client.listLinkedAccounts().map(\.message)
  }

  func unlinkSocialAccount(id: String, currentPassword: String?) async throws {
    try await client.unlinkSocialAccount(id: id, currentPassword: currentPassword)
  }

  func socialLinkUrl(provider: String, returnUrl: String, currentPassword: String?)
    async throws -> String
  {
    try await client.socialLinkURL(
      provider: provider, returnURL: returnAddress(returnUrl), currentPassword: currentPassword
    ).absoluteString
  }

  func linkSocialAccount(provider: String, returnUrl: String, currentPassword: String?)
    async throws -> DirectSignInResultMessage
  {
    try await client.linkSocialAccount(
      provider: provider, returnURL: returnAddress(returnUrl), currentPassword: currentPassword
    ).message
  }
}
