import Canopy
import Flutter
import UIKit

/// One Flutter engine's side of the Direct API channel: it answers the engine's calls from the
/// native clients in `DirectClientRegistry`, and tells the engine when a client it opened changes,
/// as `CanopyHost` does for the hosted clients.
///
/// The channel delivers calls on the main thread and the generated handlers answer there; the
/// state this class holds is read and written only on the main actor, which is why it can be
/// marked `Sendable`. When the engine detaches, nothing more is sent to it.
final class DirectHost: NSObject, CanopyDirectHostApi, PresentingEngine, @unchecked Sendable {
  private weak var registrar: (any FlutterPluginRegistrar)?
  private let flutterApi: CanopyDirectFlutterApi
  private var watching: [Int64: Task<Void, Never>] = [:]
  private var detached = false

  init(registrar: any FlutterPluginRegistrar) {
    self.registrar = registrar
    flutterApi = CanopyDirectFlutterApi(binaryMessenger: registrar.messenger())
  }

  /// The window this engine's view is in, for the browser sheet and the passkey prompt.
  @MainActor var window: UIWindow? {
    registrar?.viewController?.view.window
  }

  func open(configuration: DirectConfigurationMessage) throws -> Int64 {
    try MainActor.assumeIsolated {
      let id: Int64

      do {
        id = try DirectClientRegistry.shared.open(configuration, for: self)
      } catch {
        throw channelError(of: error)
      }

      if watching[id] == nil, let client = DirectClientRegistry.shared.client(id) {
        watching[id] = Task { [weak self] in
          await self?.watch(id, client)
        }
      }

      return id
    }
  }

  func deviceSupportsPasskeys() throws -> Bool {
    PasskeySupport.onThisDevice
  }

  /// Send the engine the session each time the client reports a change. Each send waits for the
  /// engine's answer, and the client keeps only its latest change meanwhile, so a burst of
  /// changes reaches Dart as the session after the burst.
  private func watch(_ id: Int64, _ client: CanopyDirectClient) async {
    for await _ in await client.changes() {
      let snapshot = await client.getSnapshot().directMessage

      await send { api in try await api.onChange(client: id, snapshot: snapshot) }
    }
  }

  /// Called on the main actor when client `id`'s session ended on its own.
  @MainActor func sessionEnded(_ id: Int64, _ error: CanopyError) {
    let message = errorMessage(of: error)

    Task { @MainActor in
      await send { api in try await api.onSessionEnd(client: id, error: message) }
    }
  }

  /// Send one notification to the engine, unless it has detached. A notification the engine
  /// cannot take (it is shutting down) is dropped.
  @MainActor private func send(_ notify: @MainActor (CanopyDirectFlutterApi) async throws -> Void)
    async
  {
    if detached {
      return
    }

    try? await notify(flutterApi)
  }

  /// The engine detached: stop its notifications, and release its clients.
  @MainActor func detach() {
    detached = true

    for task in watching.values {
      task.cancel()
    }

    watching = [:]
    DirectClientRegistry.shared.release(self)
  }

  // MARK: - Calls from Dart

  func start(client: Int64, url: String?) async throws -> DirectSignInResultMessage {
    try await call(client) { try await $0.start(url: url) }
  }

  func getConfig(client: Int64) async throws -> DirectAuthConfigMessage {
    try await call(client) { try await $0.getConfig() }
  }

  func getText(client: Int64, language: String?, form: String?) async throws
    -> DirectAuthTextMessage
  {
    try await call(client) { try await $0.getText(language: language, form: form) }
  }

  func getTheme(client: Int64) async throws -> DirectAuthThemeMessage {
    try await call(client) { try await $0.getTheme() }
  }

  func solveCaptcha(client: Int64) async throws -> String {
    try await call(client) { try await $0.solveCaptcha() }
  }

  func signInWithPassword(
    client: Int64, email: String, password: String, captchaToken: String?, organization: String?
  ) async throws -> SignInStepMessage {
    try await call(client) {
      try await $0.signInWithPassword(
        email: email, password: password, captchaToken: captchaToken, organization: organization)
    }
  }

  func signInWithSsoRecoveryCode(client: Int64, email: String, code: String) async throws
    -> SignInStepMessage
  {
    try await call(client) { try await $0.signInWithSsoRecoveryCode(email: email, code: code) }
  }

  func signUp(
    client: Int64,
    email: String,
    password: String,
    firstName: String?,
    lastName: String?,
    profile: [String: SignupAnswerMessage]?,
    captchaToken: String?,
    language: String?
  ) async throws -> SignInStepMessage {
    try await call(client) {
      try await $0.signUp(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        profile: profile,
        captchaToken: captchaToken,
        language: language
      )
    }
  }

  func requestEmailCode(client: Int64, email: String, captchaToken: String?, language: String?)
    async throws
  {
    try await call(client) {
      try await $0.requestEmailCode(email: email, captchaToken: captchaToken, language: language)
    }
  }

  func signInWithEmailCode(client: Int64, email: String, code: String, organization: String?)
    async throws -> SignInStepMessage
  {
    try await call(client) {
      try await $0.signInWithEmailCode(email: email, code: code, organization: organization)
    }
  }

  func verifyMfaCode(
    client: Int64,
    challengeToken: String,
    factor: MfaCodeFactorMessage,
    code: String,
    rememberDevice: Bool?
  ) async throws -> SignInStepMessage {
    try await call(client) {
      try await $0.verifyMfaCode(
        challengeToken: challengeToken, factor: factor, code: code,
        rememberDevice: rememberDevice)
    }
  }

  func verifyMfaWebAuthn(client: Int64, challengeToken: String, rememberDevice: Bool?)
    async throws -> SignInStepMessage
  {
    await willPresent()

    return try await call(client) {
      try await $0.verifyMfaWebAuthn(challengeToken: challengeToken, rememberDevice: rememberDevice)
    }
  }

  func sendMfaEmailCode(client: Int64, challengeToken: String, language: String?) async throws {
    try await call(client) {
      try await $0.sendMfaEmailCode(challengeToken: challengeToken, language: language)
    }
  }

  func enrollTotp(client: Int64, enrollmentToken: String, code: String, label: String?)
    async throws -> SignInStepMessage
  {
    try await call(client) {
      try await $0.enrollTotp(enrollmentToken: enrollmentToken, code: code, label: label)
    }
  }

  func enrollWebAuthn(client: Int64, enrollmentToken: String, label: String?) async throws
    -> SignInStepMessage
  {
    await willPresent()

    return try await call(client) {
      try await $0.enrollWebAuthn(enrollmentToken: enrollmentToken, label: label)
    }
  }

  func signInWithPasskey(client: Int64, organization: String?) async throws -> SignInStepMessage {
    await willPresent()

    return try await call(client) { try await $0.signInWithPasskey(organization: organization) }
  }

  func completeProfile(
    client: Int64,
    completionToken: String,
    firstName: String?,
    lastName: String?,
    profile: [String: SignupAnswerMessage]?
  ) async throws -> SignInStepMessage {
    try await call(client) {
      try await $0.completeProfile(
        completionToken: completionToken, firstName: firstName, lastName: lastName,
        profile: profile)
    }
  }

  func switchOrganization(client: Int64, organizationId: String) async throws
    -> SignInStepMessage
  {
    try await call(client) { try await $0.switchOrganization(organizationId: organizationId) }
  }

  func signOut(client: Int64) async throws {
    try await call(client) { try await $0.signOut() }
  }

  func verifyEmail(client: Int64, token: String) async throws {
    try await call(client) { try await $0.verifyEmail(token: token) }
  }

  func verifyEmailCode(client: Int64, email: String, code: String) async throws {
    try await call(client) { try await $0.verifyEmailCode(email: email, code: code) }
  }

  func resendVerificationEmail(client: Int64, email: String, language: String?) async throws {
    try await call(client) { try await $0.resendVerificationEmail(email: email, language: language) }
  }

  func checkEmailVerificationLink(client: Int64, token: String) async throws
    -> EmailVerificationLinkMessage
  {
    try await call(client) { try await $0.checkEmailVerificationLink(token: token) }
  }

  func resendVerificationLink(client: Int64, token: String, language: String?) async throws {
    try await call(client) { try await $0.resendVerificationLink(token: token, language: language) }
  }

  func requestPasswordReset(client: Int64, email: String, language: String?) async throws {
    try await call(client) { try await $0.requestPasswordReset(email: email, language: language) }
  }

  func requestPasswordResetCode(client: Int64, email: String, language: String?) async throws {
    try await call(client) {
      try await $0.requestPasswordResetCode(email: email, language: language)
    }
  }

  func checkPasswordResetLink(client: Int64, token: String) async throws
    -> PasswordResetLinkMessage
  {
    try await call(client) { try await $0.checkPasswordResetLink(token: token) }
  }

  func resetPassword(client: Int64, token: String, password: String) async throws {
    try await call(client) { try await $0.resetPassword(token: token, password: password) }
  }

  func resetPasswordWithCode(client: Int64, email: String, code: String, password: String)
    async throws
  {
    try await call(client) {
      try await $0.resetPasswordWithCode(email: email, code: code, password: password)
    }
  }

  func getAccessToken(client: Int64) async throws -> String? {
    try await call(client) { try await $0.getAccessToken() }
  }

  func refresh(client: Int64) async throws {
    try await call(client) { try await $0.refresh() }
  }

  func getSnapshot(client: Int64) async throws -> DirectSnapshotMessage {
    try await call(client) { await $0.getSnapshot() }
  }

  func isSignedIn(client: Int64) async throws -> Bool {
    try await call(client) { await $0.isSignedIn() }
  }

  func getIdentity(client: Int64) async throws -> DirectIdentityMessage? {
    try await call(client) { await $0.getIdentity() }
  }

  func getAccessTokenClaims(client: Int64) async throws -> [String: Any?]? {
    try await call(client) { await $0.getAccessTokenClaims() }
  }

  func checkPermissions(client: Int64, checks: [CheckMessage]) async throws
    -> [CheckResultMessage]
  {
    try await call(client) { await $0.checkPermissions(checks) }
  }

  func getPermissionState(client: Int64, check: CheckMessage) async throws
    -> PermissionStateMessage
  {
    try await call(client) { await $0.getPermissionState(check) }
  }

  func listPermissions(client: Int64) async throws -> [String] {
    try await call(client) { try await $0.listPermissions() }
  }

  func listOrganizations(client: Int64) async throws -> [OrganizationMessage] {
    try await call(client) { try await $0.listOrganizations() }
  }

  func getOrganizationsState(client: Int64) async throws -> OrganizationsStateMessage {
    try await call(client) { await $0.getOrganizationsState() }
  }

  func getInvitation(client: Int64, token: String) async throws -> InvitationInfoMessage {
    try await call(client) { try await $0.getInvitation(token: token) }
  }

  func acceptInvitation(
    client: Int64,
    token: String,
    firstName: String?,
    lastName: String?,
    profile: [String: SignupAnswerMessage]?,
    password: String?,
    language: String?
  ) async throws -> AcceptedInvitationMessage {
    try await call(client) {
      try await $0.acceptInvitation(
        token: token, firstName: firstName, lastName: lastName, profile: profile,
        password: password, language: language)
    }
  }

  func resolveSso(client: Int64, email: String) async throws -> SsoRouteMessage {
    try await call(client) { try await $0.resolveSso(email: email) }
  }

  func ssoSignInUrl(
    client: Int64,
    connectionId: String,
    type: SsoTypeMessage,
    returnUrl: String,
    organization: String?,
    language: String?
  ) async throws -> String {
    try await call(client) {
      try await $0.ssoSignInUrl(
        connectionId: connectionId, type: type, returnUrl: returnUrl,
        organization: organization, language: language)
    }
  }

  func socialSignInUrl(
    client: Int64, provider: String, returnUrl: String, organization: String?, language: String?
  ) async throws -> String {
    try await call(client) {
      try await $0.socialSignInUrl(
        provider: provider, returnUrl: returnUrl, organization: organization, language: language)
    }
  }

  func signInWithSso(
    client: Int64,
    connectionId: String,
    type: SsoTypeMessage,
    returnUrl: String,
    organization: String?,
    language: String?
  ) async throws -> DirectSignInResultMessage {
    await willPresent()

    return try await call(client) {
      try await $0.signInWithSso(
        connectionId: connectionId, type: type, returnUrl: returnUrl,
        organization: organization, language: language)
    }
  }

  func signInWithSocial(
    client: Int64, provider: String, returnUrl: String, organization: String?, language: String?
  ) async throws -> DirectSignInResultMessage {
    await willPresent()

    return try await call(client) {
      try await $0.signInWithSocial(
        provider: provider, returnUrl: returnUrl, organization: organization, language: language)
    }
  }

  /// This engine is about to show the browser sheet or the passkey prompt: it is presented over
  /// its window.
  private func willPresent() async {
    await MainActor.run { Presentation.shared.willPresent(from: self) }
  }

  /// Run `body` on client `id`, and throw any failure as the channel's error.
  private func call<T>(_ id: Int64, _ body: (DirectCalls) async throws -> T) async throws -> T {
    guard let client = await MainActor.run(body: { DirectClientRegistry.shared.client(id) })
    else {
      throw PigeonError(
        code: "no_client",
        message: "No Canopy Direct API client is open with the handle \(id).",
        details: nil
      )
    }

    do {
      return try await body(DirectCalls(client: client))
    } catch {
      throw channelError(of: error)
    }
  }
}
