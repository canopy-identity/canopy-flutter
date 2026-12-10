import Canopy
import Foundation
import Security
import XCTest

@testable import canopy_flutter

/// The account calls of the plugin's side of the Direct API channel, against a real
/// `CanopyDirectClient` made through its public initializer, whose base URL is a server on the
/// loopback interface: each read crosses as the message Dart reads, field for field, each change
/// sends what Dart gave it, and a refusal crosses as the channel error Dart reads.
final class DirectAccountBridgeTests: XCTestCase {
  private static let auth = "/v1/identity/auth"
  private static let stepUpHeader = "x-mfa-step-up-token"

  private var server: ReplayServer!
  private let received = Received()

  /// The requests the server received, and the answers a test sets for a route, by method and
  /// path.
  private final class Received: @unchecked Sendable {
    private let lock = NSLock()
    private var requests: [ServedRequest] = []
    private var answers: [String: ServedResponse] = [:]

    var all: [ServedRequest] {
      lock.lock()
      defer { lock.unlock() }

      return requests
    }

    var last: ServedRequest? { all.last }

    func append(_ request: ServedRequest) {
      lock.lock()
      requests.append(request)
      lock.unlock()
    }

    func answer(_ method: String, _ path: String) -> ServedResponse? {
      lock.lock()
      defer { lock.unlock() }

      return answers["\(method) \(path)"]
    }

    func set(_ method: String, _ path: String, _ response: ServedResponse) {
      lock.lock()
      answers["\(method) \(path)"] = response
      lock.unlock()
    }
  }

  override func setUp() async throws {
    let received = received

    server = try await ReplayServer.start { request in
      received.append(request)

      if let answer = received.answer(request.method, request.path) {
        return answer
      }

      let auth = Self.auth

      switch (request.method, request.path) {
      case ("POST", "\(auth)/login"):
        return Self.ok(Self.signedIn())
      case ("GET", "\(auth)/me"), ("PATCH", "\(auth)/me"):
        return Self.ok(#"{"data":\#(Self.profile)}"#)
      case ("GET", "\(auth)/me/security"):
        return Self.ok(#"{"data":\#(Self.security)}"#)
      case ("GET", "\(auth)/sessions"):
        return Self.ok(Self.sessions)
      case ("POST", "\(auth)/sessions/revoke-others"):
        return Self.ok(#"{"data":{"revoked_count":2}}"#)
      case ("GET", "\(auth)/mfa/factors"):
        return Self.ok(#"{"items":[\#(Self.factor)]}"#)
      case ("POST", "\(auth)/mfa/totp/enroll/start"):
        return Self.ok(#"{"data":\#(Self.totpStart)}"#)
      case ("POST", "\(auth)/mfa/totp/enroll/verify"):
        return Self.ok(#"{"data":\#(Self.factorEnrolled)}"#)
      case ("POST", "\(auth)/mfa/recovery-codes/regenerate"):
        return Self.ok(#"{"data":{"recovery_codes":["code-3"],"recovery_codes_generation":5}}"#)
      case ("GET", "\(auth)/mfa/trusted-devices"):
        return Self.ok(#"{"items":[\#(Self.trustedDevice)]}"#)
      case ("POST", "\(auth)/mfa/step-up"):
        return Self.ok(#"{"data":\#(Self.stepUp)}"#)
      case ("GET", "\(auth)/social-links"):
        return Self.ok(#"{"items":[\#(Self.linked)]}"#)
      case ("POST", "\(auth)/social-links/google/start"):
        return Self.ok(
          #"{"data":{"authorization_url":"https://accounts.example.test/authorize?x=1"}}"#)
      default:
        return ServedResponse(status: 204)
      }
    }
  }

  override func tearDown() {
    server.stop()
    removeKeychainItems(naming: server.origin)
  }

  func testTheProfileCrossesFieldForFieldAndSavesWithItsVersion() async throws {
    let calls = try await signedInCalls()
    let profile = try await calls.getProfile()

    XCTAssertEqual(profile.id, "identity-1")
    XCTAssertEqual(profile.email, "ada@example.com")
    XCTAssertEqual(profile.firstName, "Ada")
    XCTAssertEqual(profile.lastName, "Lovelace")
    XCTAssertEqual(profile.avatarUrl, "https://example.test/ada.png")
    XCTAssertTrue(profile.emailVerified)
    XCTAssertFalse(profile.hasPassword)
    XCTAssertTrue(profile.emailManagedBySso)
    XCTAssertFalse(profile.nameManaged)
    XCTAssertEqual(profile.profile["team"]?.text, "engines")
    XCTAssertEqual(profile.profile["age"]?.number, 36)
    XCTAssertEqual(profile.profile["newsletter"]?.flag, true)
    XCTAssertEqual(profile.version, 7)
    XCTAssertEqual(profile.createdAt, "2026-01-02T03:04:05.000Z")

    let changes: [String: SignupAnswerMessage?] = [
      "team": SignupAnswerMessage(text: "looms"), "age": nil,
    ]

    _ = try await calls.updateProfile(
      firstName: "Augusta", lastName: nil, profile: changes, version: 7)

    let save = try XCTUnwrap(received.all.last { $0.method == "PATCH" })
    let body = try XCTUnwrap(CaseJSON.parse(save.body) as? [String: Any])
    let answers = try XCTUnwrap(body["profile"] as? [String: Any])

    XCTAssertEqual(header(save, "If-Match"), "7")
    XCTAssertEqual(body["first_name"] as? String, "Augusta")
    XCTAssertNil(body["last_name"])
    XCTAssertEqual(answers["team"] as? String, "looms")
    XCTAssertTrue(answers["age"] is NSNull)
  }

  func testAVersionMismatchCrossesWithItsCode() async throws {
    received.set(
      "PATCH", "\(Self.auth)/me",
      Self.refused(
        409,
        #"{"error":{"statusCode":409,"code":"version_mismatch","message":"The profile changed","#
          + #""data":{"current_version":8}}}"#))

    let calls = try await signedInCalls()
    let message = try await refusal {
      _ = try await calls.updateProfile(firstName: "Ada", lastName: nil, profile: nil, version: 7)
    }

    XCTAssertEqual(message.kind, .refused)
    XCTAssertEqual(message.code, "version_mismatch")
    XCTAssertEqual(message.status, 409)
  }

  func testTheSecurityCrossesWithItsRawValues() async throws {
    let security = try await signedInCalls().getSecurity()

    XCTAssertTrue(security.twoStepEnabled)
    XCTAssertEqual(security.recoveryCodesRemaining, 3)
    XCTAssertTrue(security.canAddSecondFactor)
    XCTAssertEqual(security.secondFactorKinds, ["totp", "webauthn"])
    XCTAssertFalse(security.canAddSignInPasskey)
    XCTAssertTrue(security.canSetPassword)
    XCTAssertFalse(security.canChangePassword)
    XCTAssertTrue(security.canChangeEmail)
    XCTAssertEqual(security.stepUpProofs, ["webauthn", "email_code"])
    XCTAssertEqual(security.linkableSocialProviders.map(\.slug), ["google"])
    XCTAssertEqual(security.linkableSocialProviders.map(\.kind), ["google"])
    XCTAssertEqual(security.linkableSocialProviders.map(\.label), ["Google"])
  }

  func testSessionsCrossAsAPageAndEndOnRequest() async throws {
    let calls = try await signedInCalls()
    let page = try await calls.listSessions(page: 2, take: 5)

    XCTAssertEqual(received.last?.target, "\(Self.auth)/sessions?page=2&take=5")
    XCTAssertEqual(page.sessions.map(\.id), ["session-1", "session-2"])
    XCTAssertEqual(page.sessions.map(\.isCurrent), [true, false])
    XCTAssertEqual(page.sessions.first?.ipAddress, "203.0.113.9")
    XCTAssertNil(page.sessions.last?.userAgent)
    XCTAssertEqual(page.pagination.page, 2)
    XCTAssertEqual(page.pagination.take, 5)
    XCTAssertEqual(page.pagination.itemCount, 7)
    XCTAssertEqual(page.pagination.pageCount, 2)
    XCTAssertTrue(page.pagination.hasPreviousPage)
    XCTAssertFalse(page.pagination.hasNextPage)

    try await calls.revokeSession(id: "session 2")

    XCTAssertEqual(received.last?.target, "\(Self.auth)/sessions/session%202")

    let revoked = try await calls.revokeOtherSessions()

    XCTAssertEqual(revoked, 2)

    try await calls.revokeAllSessions()

    let snapshot = await calls.getSnapshot()

    XCTAssertEqual(received.last?.target, "\(Self.auth)/sessions/revoke-all")
    XCTAssertEqual(snapshot.status, .signedOut)
    XCTAssertEqual(snapshot.error?.code, "session_revoked")
  }

  func testFactorsAndDevicesCrossFieldForField() async throws {
    let calls = try await signedInCalls()
    let factors = try await calls.listMfaFactors()
    let factor = try XCTUnwrap(factors.first)

    XCTAssertEqual(factor.id, "factor-1")
    XCTAssertEqual(factor.type, "webauthn")
    XCTAssertEqual(factor.label, "This phone")
    XCTAssertEqual(factor.enrolledAt, "2026-02-01T00:00:00.000Z")
    XCTAssertNil(factor.lastUsedAt)
    XCTAssertEqual(factor.webauthnRpId, "example.test")
    XCTAssertFalse(factor.secondFactor)
    XCTAssertTrue(factor.allowed)
    XCTAssertTrue(factor.countsAsSecondFactor)

    let start = try await calls.startTotpEnrollment()

    XCTAssertEqual(start.enrollmentToken, "enrollment-1")
    XCTAssertEqual(start.otpauthUri, "otpauth://totp/Canopy:ada")
    XCTAssertEqual(start.manualEntryKey, "JBSWY3DP")

    let enrolled = try await calls.verifyTotpEnrollment(
      enrollmentToken: "enrollment-1", code: "123456", label: "Phone", language: "de")
    let verify = try XCTUnwrap(CaseJSON.parse(received.last?.body ?? Data()) as? [String: Any])

    XCTAssertEqual(enrolled.factor.id, "totp-1")
    XCTAssertEqual(enrolled.factor.type, "totp")
    XCTAssertEqual(enrolled.recoveryCodes, ["code-1", "code-2"])
    XCTAssertEqual(enrolled.recoveryCodesGeneration, 4)
    XCTAssertEqual(verify["label"] as? String, "Phone")
    XCTAssertEqual(verify["language"] as? String, "de")

    let codes = try await calls.regenerateRecoveryCodes(language: nil)

    XCTAssertEqual(codes.recoveryCodes, ["code-3"])
    XCTAssertEqual(codes.recoveryCodesGeneration, 5)

    try await calls.removeMfaFactor(id: "factor-1", language: nil)

    XCTAssertEqual(received.last?.method, "DELETE")
    XCTAssertEqual(received.last?.target, "\(Self.auth)/mfa/factors/factor-1")

    let devices = try await calls.listTrustedDevices()
    let device = try XCTUnwrap(devices.first)

    XCTAssertEqual(device.id, "device-1")
    XCTAssertEqual(device.environmentId, "environment-1")
    XCTAssertEqual(device.label, "Safari on iPhone")
    XCTAssertNil(device.ipAddress)
    XCTAssertEqual(device.createdAt, "2026-03-01T00:00:00.000Z")
    XCTAssertEqual(device.lastSeenAt, "2026-03-02T00:00:00.000Z")
    XCTAssertEqual(device.expiresAt, "2026-04-01T00:00:00.000Z")

    try await calls.revokeTrustedDevice(id: "device-1")

    XCTAssertEqual(received.last?.target, "\(Self.auth)/mfa/trusted-devices/device-1")

    try await calls.revokeAllTrustedDevices()

    XCTAssertEqual(received.last?.method, "DELETE")
    XCTAssertEqual(received.last?.target, "\(Self.auth)/mfa/trusted-devices")
  }

  func testAStepUpCrossesAsWhenItExpiresAndGoesWithTheNextChange() async throws {
    let calls = try await signedInCalls()
    let before = await calls.hasStepUp()

    XCTAssertFalse(before)

    let held = try await calls.stepUpWithPassword(password: "made-up-password")
    let proof = try XCTUnwrap(CaseJSON.parse(received.last?.body ?? Data()) as? [String: Any])
    let holding = await calls.hasStepUp()

    XCTAssertEqual(held.expiresAt, Self.stepUpExpires)
    XCTAssertEqual(proof["factor"] as? String, "password")
    XCTAssertTrue(holding)

    try await calls.setPassword(newPassword: "new-made-up-password")

    XCTAssertEqual(received.last?.target, "\(Self.auth)/set-password")
    XCTAssertEqual(header(try XCTUnwrap(received.last), Self.stepUpHeader), "made-up-step-up")

    await calls.clearStepUp()

    let after = await calls.hasStepUp()

    XCTAssertFalse(after)

    try await calls.changePassword(
      currentPassword: "made-up-password", newPassword: "newer-made-up-password")

    XCTAssertNil(header(try XCTUnwrap(received.last), Self.stepUpHeader))
  }

  func testAChangeAskingForAProofCrossesAsItsRefusal() async throws {
    received.set(
      "POST", "\(Self.auth)/change-email",
      Self.refused(
        403,
        #"{"error":{"statusCode":403,"code":"mfa.step_up_required","#
          + #""message":"Prove it is you first"}}"#))

    let calls = try await signedInCalls()
    let message = try await refusal {
      try await calls.requestEmailChange(
        newEmail: "ada@example.org", currentPassword: nil, language: "fr")
    }
    let body = try XCTUnwrap(CaseJSON.parse(received.last?.body ?? Data()) as? [String: Any])

    XCTAssertEqual(message.code, "mfa.step_up_required")
    XCTAssertEqual(message.status, 403)
    XCTAssertEqual(body["language"] as? String, "fr")
  }

  func testLinkedAccountsCrossAndALinkStartsWithItsAddress() async throws {
    let calls = try await signedInCalls()
    let accounts = try await calls.listLinkedAccounts()
    let account = try XCTUnwrap(accounts.first)

    XCTAssertEqual(account.id, "link-1")
    XCTAssertEqual(account.label, "Google")
    XCTAssertEqual(account.slug, "google")
    XCTAssertEqual(account.kind, "google")

    let address = try await calls.socialLinkUrl(
      provider: "google", returnUrl: "com.example.app:/sso", currentPassword: "made-up-password")
    let start = try XCTUnwrap(CaseJSON.parse(received.last?.body ?? Data()) as? [String: Any])

    XCTAssertEqual(address, "https://accounts.example.test/authorize?x=1")
    XCTAssertEqual(start["return_url"] as? String, "com.example.app:/sso")
    XCTAssertEqual(start["current_password"] as? String, "made-up-password")
    XCTAssertNotNil(start["state"] as? String)

    try await calls.unlinkSocialAccount(id: "link-1", currentPassword: "made-up-password")

    let unlink = try XCTUnwrap(CaseJSON.parse(received.last?.body ?? Data()) as? [String: Any])

    XCTAssertEqual(received.last?.method, "DELETE")
    XCTAssertEqual(received.last?.target, "\(Self.auth)/social-links/link-1")
    XCTAssertEqual(unlink["current_password"] as? String, "made-up-password")
  }

  func testAnAccountCallWhileSignedOutSendsNothing() async throws {
    let calls = DirectCalls(client: client())
    let message = try await refusal { _ = try await calls.getProfile() }

    XCTAssertEqual(message.code, "login_required")
    XCTAssertTrue(received.all.isEmpty)
  }

  private func signedInCalls() async throws -> DirectCalls {
    let calls = DirectCalls(client: client())

    _ = try await calls.signInWithPassword(
      email: "ada@example.com", password: "made-up-password", captchaToken: nil, organization: nil)

    return calls
  }

  /// What `body` fails with, as Dart reads it.
  private func refusal(_ body: () async throws -> Void) async throws -> ErrorMessage {
    var thrown: (any Error)?

    do {
      try await body()
    } catch {
      thrown = error
    }

    let channel = channelError(of: try XCTUnwrap(thrown))

    XCTAssertEqual(channel.code, "canopy")

    return try XCTUnwrap(channel.details as? ErrorMessage)
  }

  /// Remove the Keychain items the client for `origin` kept beside the session: a link's pending
  /// `state`.
  private func removeKeychainItems(naming origin: String) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "com.canopy-io.session",
      kSecMatchLimit as String: kSecMatchLimitAll,
      kSecReturnAttributes as String: true,
    ]
    var result: AnyObject?

    guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
      let items = result as? [[String: Any]]
    else {
      return
    }

    for account in items.compactMap({ $0[kSecAttrAccount as String] as? String })
    where account.contains(origin) {
      let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.canopy-io.session",
        kSecAttrAccount as String: account,
      ]

      SecItemDelete(item as CFDictionary)
    }
  }

  private func header(_ request: ServedRequest, _ name: String) -> String? {
    request.headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
  }

  private func client() -> CanopyDirectClient {
    CanopyDirectClient(
      publishableKey: "pk_test_native",
      baseURL: URL(string: server.origin)!,
      tokenStore: SharedTokenStore()
    )
  }

  private static func ok(_ body: String) -> ServedResponse {
    ServedResponse(
      status: 200, headers: ["Content-Type": "application/json"], body: Data(body.utf8))
  }

  private static func refused(_ status: Int, _ body: String) -> ServedResponse {
    ServedResponse(
      status: status, headers: ["Content-Type": "application/json"], body: Data(body.utf8))
  }

  private static func signedIn() -> String {
    #"{"data":{"requires_mfa_challenge":false,"expires_in":900,"#
      + #""identity":{"id":"identity-1","email":"ada@example.com","first_name":"Ada","#
      + #""last_name":"Lovelace"},"access_token":"\#(accessToken())","token_type":"Bearer","#
      + #""refresh_token":"made-up-refresh-token"}}"#
  }

  /// An access token carrying no `permissions` claim.
  private static func accessToken() -> String {
    func encode(_ text: String) -> String {
      Data(text.utf8).base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
    }

    let exp = Int(Date().timeIntervalSince1970) + 3600

    return encode(#"{"alg":"none","typ":"JWT"}"#) + "."
      + encode(#"{"sub":"identity-1","type":"identity","exp":\#(exp)}"#) + ".signature"
  }

  /// An hour from now, far enough ahead for the proof to be held.
  private static let stepUpExpires: String = {
    let formatter = ISO8601DateFormatter()

    return formatter.string(from: Date().addingTimeInterval(3600))
  }()

  private static var stepUp: String {
    #"{"step_up_token":"made-up-step-up","expires_at":"\#(stepUpExpires)"}"#
  }

  private static let profile =
    #"{"id":"identity-1","email":"ada@example.com","first_name":"Ada","last_name":"Lovelace","#
    + #""avatar_url":"https://example.test/ada.png","email_verified":true,"has_password":false,"#
    + #""email_managed_by_sso":true,"name_managed":false,"#
    + #""profile":{"team":"engines","age":36,"newsletter":true},"version":7,"#
    + #""created_at":"2026-01-02T03:04:05.000Z"}"#

  private static let security =
    #"{"two_step_enabled":true,"recovery_codes_remaining":3,"can_add_second_factor":true,"#
    + #""second_factor_kinds":["totp","webauthn"],"can_add_sign_in_passkey":false,"#
    + #""can_set_password":true,"can_change_password":false,"can_change_email":true,"#
    + #""step_up_proofs":["webauthn","email_code"],"#
    + #""linkable_social_providers":[{"slug":"google","kind":"google","label":"Google"}]}"#

  private static let sessions =
    #"{"items":[{"id":"session-1","ip_address":"203.0.113.9","user_agent":"Canopy test","#
    + #""is_current":true,"created_at":"2026-01-01T00:00:00.000Z","#
    + #""expires_at":"2026-02-01T00:00:00.000Z"},{"id":"session-2","is_current":false,"#
    + #""created_at":"2026-01-03T00:00:00.000Z","expires_at":"2026-02-03T00:00:00.000Z"}],"#
    + #""pagination":{"page":2,"take":5,"item_count":7,"page_count":2,"#
    + #""has_previous_page":true,"has_next_page":false}}"#

  private static let factor =
    #"{"id":"factor-1","type":"webauthn","label":"This phone","#
    + #""enrolled_at":"2026-02-01T00:00:00.000Z","webauthn_rp_id":"example.test","#
    + #""second_factor":false,"allowed":true,"counts_as_second_factor":true}"#

  private static let totpStart =
    #"{"enrollment_token":"enrollment-1","otpauth_uri":"otpauth://totp/Canopy:ada","#
    + #""manual_entry_key":"JBSWY3DP"}"#

  private static let factorEnrolled =
    #"{"factor":{"id":"totp-1","type":"totp","label":"Phone","#
    + #""enrolled_at":"2026-02-02T00:00:00.000Z","second_factor":true},"#
    + #""recovery_codes":["code-1","code-2"],"recovery_codes_generation":4}"#

  private static let trustedDevice =
    #"{"id":"device-1","environment_id":"environment-1","label":"Safari on iPhone","#
    + #""created_at":"2026-03-01T00:00:00.000Z","last_seen_at":"2026-03-02T00:00:00.000Z","#
    + #""expires_at":"2026-04-01T00:00:00.000Z"}"#

  private static let linked =
    #"{"id":"link-1","label":"Google","slug":"google","kind":"google","#
    + #""email":"ada@gmail.example","linked_at":"2026-05-01T00:00:00.000Z"}"#
}
