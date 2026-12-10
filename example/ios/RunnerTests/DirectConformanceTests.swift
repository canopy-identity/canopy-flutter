import Canopy
import Foundation
import Security
import XCTest

@testable import canopy_flutter

/// The Direct API conformance cases Canopy publishes, replayed through the plugin's side of the
/// channel: each call is the one Dart makes, run by `DirectCalls` on a real `CanopyDirectClient`
/// made through its public initializer, and each answer is read from the message Dart would
/// receive, failures from the channel error `channelError(of:)` makes. The client's base URL is a
/// loopback server that checks each request against the case and answers with the recorded
/// response. Nothing in the SDK is replaced; a sign-in's pending `state` and the remembered device
/// are kept in the simulator's Keychain, as in an app, and removed after each case.
///
/// `test/resources/direct-conformance.json` is a copy of the bundle the Canopy SDK for iOS
/// replays, made as CONTRIBUTING.md says; it is never edited by hand.
final class DirectConformanceTests: XCTestCase {
  /// What a client on the bridge can do: an installed app with a native publishable key, keeping
  /// the refresh token in its own storage and drawing its own form. The passkey ceremonies run
  /// through the platform's authenticator, which the public initializer does not let a test
  /// replace.
  private static let capabilities: Set<String> = ["body_refresh_token", "native_form"]

  /// The calls of the Direct client the bridge does not carry: the web form's stylesheet.
  private static let notBridged: Set<String> = ["get_css"]

  private static let bundle: Any? = {
    let url = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .appendingPathComponent("../../../test/resources/direct-conformance.json")
      .standardizedFileURL

    return (try? Data(contentsOf: url)).flatMap(CaseJSON.parse)
  }()

  private static var cases: [Any] { member(bundle, "cases") as? [Any] ?? [] }

  func testBundleIsVersionOne() {
    XCTAssertEqual(member(Self.bundle, "version") as? Int, 1)
  }

  func testEveryCaseIsReplayedOrSkipped() async throws {
    let names = Self.cases.compactMap { member($0, "name") as? String }

    XCTAssertFalse(names.isEmpty)
    XCTAssertEqual(names.count, Set(names).count)

    var replayed = 0
    var skipped: [String: Int] = [:]

    for testCase in Self.cases {
      let name = member(testCase, "name") as? String ?? "?"

      if let reason = Self.skipReason(testCase) {
        skipped[reason, default: 0] += 1

        continue
      }

      replayed += 1

      let problems = try await BridgeReplay.run(testCase)

      if !problems.isEmpty {
        XCTFail("\(name):\n\(problems.joined(separator: "\n"))")
      }
    }

    XCTAssertGreaterThan(replayed, 0)
    print("Direct API conformance through the bridge: \(replayed) replayed")

    for (reason, count) in skipped.sorted(by: { $0.key < $1.key }) {
      print("  \(count) skipped: \(reason)")
    }
  }

  /// Why `testCase` is not replayed through the bridge, or `nil` when it is.
  private static func skipReason(_ testCase: Any) -> String? {
    let requires = member(testCase, "requires") as? [String] ?? []
    let lacking = requires.filter { !capabilities.contains($0) }
    let steps = member(testCase, "steps") as? [Any] ?? []
    let calls = Set(steps.compactMap { member(member($0, "call"), "name") as? String })

    if !lacking.isEmpty {
      return "the client lacks \(lacking.sorted().joined(separator: ", "))"
    }

    if !calls.isDisjoint(with: notBridged) {
      return "it calls \(calls.intersection(notBridged).sorted().joined(separator: ", ")), not bridged"
    }

    if steps.contains(where: { has($0, "advance_clock_seconds") }) {
      return "it moves the clock, and the public initializer takes the system's"
    }

    return nil
  }
}

/// A token store the test can read after handing it to the client.
final class SharedTokenStore: TokenStore, @unchecked Sendable {
  private let lock = NSLock()
  private var data: Data?

  func read() -> Data? {
    lock.lock()
    defer { lock.unlock() }

    return data
  }

  func write(_ data: Data) {
    lock.lock()
    self.data = data
    lock.unlock()
  }

  func delete() {
    lock.lock()
    data = nil
    lock.unlock()
  }
}

/// One case's replay: a loopback server, and the client, made again at each reload.
private final class BridgeReplay: @unchecked Sendable {
  private let testCase: Any
  private let world: CaseWorld
  private let server: ReplayServer
  private let store = SharedTokenStore()
  private let ended = Ended()
  private var calls: DirectCalls!
  private var problems: [String] = []

  private final class Ended: @unchecked Sendable {
    private let lock = NSLock()
    private var errors: [ErrorMessage] = []

    var all: [ErrorMessage] {
      lock.lock()
      defer { lock.unlock() }

      return errors
    }

    func append(_ error: ErrorMessage) {
      lock.lock()
      errors.append(error)
      lock.unlock()
    }
  }

  private init(_ testCase: Any, world: CaseWorld, server: ReplayServer) {
    self.testCase = testCase
    self.world = world
    self.server = server
    calls = makeCalls()
  }

  static func run(_ testCase: Any) async throws -> [String] {
    let world = CaseWorld(testCase: testCase, clockSeconds: Date().timeIntervalSince1970.rounded())
    let server = try await ReplayServer.start { world.answer($0) }
    let replay = BridgeReplay(testCase, world: world, server: server)

    defer {
      server.stop()
      removeKeychainItems(naming: server.origin)
    }

    for (index, step) in (member(testCase, "steps") as? [Any] ?? []).enumerated() {
      await replay.runStep(step, "step \(index)")
    }

    return replay.problems
  }

  /// The bridge's calls over a client as the application makes one at launch.
  private func makeCalls() -> DirectCalls {
    let ended = ended

    return DirectCalls(
      client: CanopyDirectClient(
        publishableKey: member(member(testCase, "client"), "publishable_key") as? String ?? "",
        baseURL: URL(string: server.origin)!,
        tokenStore: store,
        onSessionEnd: { ended.append(errorMessage(of: $0)) }
      )
    )
  }

  private func runStep(_ step: Any, _ label: String) async {
    if has(step, "reload") {
      calls = makeCalls()

      return
    }

    let call = world.resolve(member(step, "call"))
    let place = "\(label) \(member(call, "name") as? String ?? "?")"
    let endedFrom = ended.all.count
    let expect = member(step, "expect") ?? [String: Any]()

    world.expect(member(step, "exchanges") as? [Any] ?? [])

    let (settled, navigated) = await run(call)

    check(settled, expect, place)
    checkNavigation(navigated, member(expect, "navigate"), place)
    await checkSession(member(expect, "session"), place)

    let expectedEnded = member(expect, "session_ended") as? [Any] ?? []
    let reported = ended.all.dropFirst(endedFrom).enumerated().map { index, error in
      asExpected(errorJSON(error), index < expectedEnded.count ? expectedEnded[index] : nil)
    }

    expectEqual("\(place) session ended", Array(reported), expectedEnded)
    problems += world.takeProblems().map { "\(place): \($0)" }
  }

  // MARK: - Calls

  private enum Settled {
    case value(Any?)
    case failed(Any)
  }

  private func run(_ call: Any) async -> (Settled, String?) {
    let calls = calls!
    let args = member(call, "args") ?? [String: Any]()
    let text = { (key: String) in member(args, key) as? String }
    let required = { (key: String) in member(args, key) as? String ?? "" }
    let remember = member(args, "remember_device") as? Bool
    var navigated: String?

    let settled = await settle { () async throws -> Any? in
      switch member(call, "name") as? String {
      case "sign_in_with_password":
        return stepJSON(
          try await calls.signInWithPassword(
            email: required("email"), password: required("password"),
            captchaToken: text("captcha_token"), organization: text("organization")))
      case "sign_in_with_sso_recovery_code":
        return stepJSON(
          try await calls.signInWithSsoRecoveryCode(email: required("email"), code: required("code")))
      case "sign_in_with_email_code":
        return stepJSON(
          try await calls.signInWithEmailCode(
            email: required("email"), code: required("code"), organization: text("organization")))
      case "request_email_code":
        try await calls.requestEmailCode(
          email: required("email"), captchaToken: text("captcha_token"), language: text("language"))
        return nil
      case "sign_up":
        return stepJSON(
          try await calls.signUp(
            email: required("email"), password: required("password"),
            firstName: text("first_name"), lastName: text("last_name"),
            profile: answers(member(args, "profile")), captchaToken: text("captcha_token"),
            language: text("language")))
      case "verify_mfa_code":
        return stepJSON(
          try await calls.verifyMfaCode(
            challengeToken: required("challenge_token"), factor: try factor(member(args, "factor")),
            code: required("code"), rememberDevice: remember))
      case "send_mfa_email_code":
        try await calls.sendMfaEmailCode(
          challengeToken: required("challenge_token"), language: text("language"))
        return nil
      case "enroll_totp":
        return stepJSON(
          try await calls.enrollTotp(
            enrollmentToken: required("enrollment_token"), code: required("code"),
            label: text("label")))
      case "complete_profile":
        return stepJSON(
          try await calls.completeProfile(
            completionToken: required("completion_token"), firstName: text("first_name"),
            lastName: text("last_name"), profile: answers(member(args, "profile"))))
      case "verify_email":
        try await calls.verifyEmail(token: required("token"))
        return nil
      case "verify_email_code":
        try await calls.verifyEmailCode(email: required("email"), code: required("code"))
        return nil
      case "resend_verification_email":
        try await calls.resendVerificationEmail(email: required("email"), language: text("language"))
        return nil
      case "resend_verification_link":
        try await calls.resendVerificationLink(token: required("token"), language: text("language"))
        return nil
      case "request_password_reset":
        try await calls.requestPasswordReset(email: required("email"), language: text("language"))
        return nil
      case "request_password_reset_code":
        try await calls.requestPasswordResetCode(
          email: required("email"), language: text("language"))
        return nil
      case "reset_password":
        try await calls.resetPassword(token: required("token"), password: required("password"))
        return nil
      case "reset_password_with_code":
        try await calls.resetPasswordWithCode(
          email: required("email"), code: required("code"), password: required("password"))
        return nil
      case "refresh":
        try await calls.refresh()
        return nil
      case "get_access_token":
        return try await calls.getAccessToken()
      case "start":
        return resultJSON(try await calls.start(url: returnAddress(args)))
      case "sign_out":
        try await calls.signOut()
        return nil
      case "switch_organization":
        return stepJSON(try await calls.switchOrganization(organizationId: required("organization_id")))
      case "get_invitation":
        return try await calls.getInvitation(token: required("token")).caseJSON
      case "accept_invitation":
        return try await calls.acceptInvitation(
          token: required("token"), firstName: text("first_name"), lastName: text("last_name"),
          profile: answers(member(args, "profile")), password: text("password"),
          language: text("language")
        ).caseJSON
      case "get_config":
        return try await calls.getConfig().caseJSON
      case "get_text":
        return try await calls.getText(language: text("language"), form: text("form")).caseJSON
      case "get_theme":
        return try await calls.getTheme().caseJSON
      case "resolve_sso":
        return try await calls.resolveSso(email: required("email")).caseJSON
      case "revoke_all_sessions":
        try await calls.revokeAllSessions()
        return nil
      case "revoke_all_trusted_devices":
        try await calls.revokeAllTrustedDevices()
        return nil
      case "sign_in_with_sso":
        guard let type = SsoTypeMessage.from(member(args, "type")) else {
          world.problem("the replay cannot read the type \(member(args, "type") ?? "nothing")")

          return nil
        }

        navigated = try await calls.ssoSignInUrl(
          connectionId: required("connection_id"), type: type, returnUrl: required("return_url"),
          organization: text("organization"), language: text("language"))

        return nil
      case let name:
        world.problem("the replay does not know the call \(name ?? "nothing")")

        return nil
      }
    }

    return (settled, navigated)
  }

  /// `start`'s address: `url` with `return_params` as its query, in the order given.
  private func returnAddress(_ args: Any) -> String? {
    guard let url = member(args, "url") as? String else {
      return nil
    }

    let parameters = member(args, "return_params") as? [String: Any] ?? [:]

    if parameters.isEmpty {
      return url
    }

    var allowed = CharacterSet.alphanumerics

    allowed.insert(charactersIn: "-._~")

    let query = parameters.map { key, value in
      let text = value as? String ?? CaseJSON.write(value)

      return "\(key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key)="
        + (text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text)
    }

    return "\(url)?\(query.joined(separator: "&"))"
  }

  /// Run `body`, and read a failure as Dart would: the channel error's message.
  private func settle(_ body: () async throws -> Any?) async -> Settled {
    do {
      return .value(try await body())
    } catch {
      let message = channelError(of: error).details as? ErrorMessage ?? ErrorMessage(kind: .refused)

      return .failed(errorJSON(message))
    }
  }

  // MARK: - Checking

  private func check(_ settled: Settled, _ expect: Any, _ place: String) {
    if has(expect, "error") {
      let expectedError = member(expect, "error")

      switch settled {
      case .failed(let error):
        expectEqual(place, asExpected(error, expectedError), expectedError)
      case .value(let result):
        expectEqual(place, ["result": CaseJSON.canonical(result)], expectedError)
      }

      return
    }

    switch settled {
    case .failed(let error):
      expectEqual(place, ["error": error], ["result": CaseJSON.canonical(member(expect, "result"))])
    case .value(let result):
      guard has(expect, "result") else {
        return
      }

      let expected = CaseJSON.withoutNulls(world.resolve(member(expect, "result")))

      expectEqual(place, narrow(CaseJSON.withoutNulls(result), expected), expected)
    }
  }

  private func checkNavigation(_ navigated: String?, _ expected: Any?, _ place: String) {
    guard let expected else {
      if let navigated {
        problems.append("\(place): sent the person to \(navigated), but the case navigates nowhere")
      }

      return
    }

    guard let navigated else {
      problems.append("\(place): sent the person nowhere, but the case navigates")

      return
    }

    let base = String(navigated.split(separator: "?", maxSplits: 1).first ?? "")
    let query = queryOf("/?" + (navigated.split(separator: "?", maxSplits: 1).dropFirst().first ?? ""))

    expectEqual("\(place) navigate", base, server.origin + (member(expected, "path") as? String ?? ""))
    world.matchQuery(query, member(expected, "query"), "\(place) navigate query")

    for name in query.keys.sorted() where !has(member(expected, "query"), name) {
      problems.append("\(place) navigate query.\(name): sent, but the case names no such parameter")
    }
  }

  private func checkSession(_ expected: Any?, _ place: String) async {
    guard let members = expected as? [String: Any] else {
      return
    }

    var actual: [String: Any] = [:]
    var wanted: [String: Any] = [:]

    for (name, value) in members {
      switch name {
      case "status":
        actual[name] = await calls.isSignedIn() ? "signed_in" : "signed_out"
      case "identity":
        actual[name] = await calls.getIdentity()?.caseJSON ?? NSNull()
      // The access token reaches Dart only through this call.
      case "access_token":
        actual[name] = (try? await calls.getAccessToken()) as Any? ?? NSNull()
      // The refresh token never crosses: it is read from the store the test gave.
      case "refresh_token":
        actual[name] =
          store.read().flatMap { member(CaseJSON.parse($0), "refreshToken") } ?? NSNull()
      // Nor does the remembered device: it is read from the Keychain item the client keeps.
      case "trusted_device_token":
        actual[name] = Self.rememberedDevice(origin: server.origin) ?? NSNull()
      default:
        actual[name] = "not reported"
      }

      wanted[name] = world.resolve(value)
    }

    expectEqual("\(place) session", actual, wanted)
  }

  private func expectEqual(_ place: String, _ actual: Any?, _ expected: Any?) {
    if !CaseJSON.equal(actual, expected) {
      problems.append(
        "\(place): got \(CaseJSON.write(actual)), expected \(CaseJSON.write(expected))")
    }
  }

  // MARK: - The Keychain items the client keeps beside the session

  private static let keychainService = "com.canopy-io.session"

  /// The accounts of the Keychain items the client for `origin` keeps.
  private static func keychainAccounts(origin: String) -> [String] {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecMatchLimit as String: kSecMatchLimitAll,
      kSecReturnAttributes as String: true,
    ]
    var result: AnyObject?

    guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
      let items = result as? [[String: Any]]
    else {
      return []
    }

    return items.compactMap { $0[kSecAttrAccount as String] as? String }
      .filter { $0.contains(origin) }
  }

  /// The remembered device's token, as the client keeps it, or `nil`.
  private static func rememberedDevice(origin: String) -> String? {
    for account in keychainAccounts(origin: origin) where account.hasPrefix("direct-device ") {
      let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: account,
        kSecReturnData as String: true,
      ]
      var result: AnyObject?

      if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
        let data = result as? Data
      {
        return member(CaseJSON.parse(data), "trusted_device_token") as? String
      }
    }

    return nil
  }

  static func removeKeychainItems(naming origin: String) {
    for account in keychainAccounts(origin: origin) {
      let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: account,
      ]

      SecItemDelete(query as CFDictionary)
    }
  }
}

// MARK: - Messages as the cases write them

private func stepJSON(_ step: SignInStepMessage) -> Any {
  switch step.kind {
  case .signedIn:
    return [
      "status": "signed_in",
      "identity": step.identity?.caseJSON ?? NSNull(),
      "mfa_enrollment_pending": step.mfaEnrollmentPending.map { ["grace_expires_at": $0] }
        ?? NSNull(),
      "recovery_codes": step.recoveryCodes ?? NSNull(),
      "device_remembered": step.deviceRemembered ?? NSNull(),
    ] as [String: Any]
  case .mfaRequired:
    return [
      "status": "mfa_required",
      "challenge_token": step.challengeToken ?? NSNull(),
      "factors": step.factors ?? NSNull(),
      "expires_at": step.expiresAt ?? NSNull(),
      "identity": step.identity?.caseJSON ?? NSNull(),
    ] as [String: Any]
  case .mfaEnrollmentRequired:
    return [
      "status": "mfa_enrollment_required",
      "enrollment_token": step.enrollmentToken ?? NSNull(),
      "factors": step.factors ?? NSNull(),
      "totp": step.totp?.caseJSON ?? NSNull(),
      "identity": step.identity?.caseJSON ?? NSNull(),
    ] as [String: Any]
  case .profileCompletionRequired:
    return [
      "status": "profile_completion_required",
      "completion_token": step.completionToken ?? NSNull(),
      "fields": step.fields?.map(\.caseJSON) ?? NSNull(),
      "expires_at": step.expiresAt ?? NSNull(),
      "identity": step.identity?.caseJSON ?? NSNull(),
      "recovery_codes": step.recoveryCodes ?? NSNull(),
    ] as [String: Any]
  case .verifyEmail:
    return ["status": "verify_email", "email": step.email ?? NSNull()] as [String: Any]
  }
}

private func resultJSON(_ result: DirectSignInResultMessage) -> Any {
  switch result.kind {
  case .step:
    return result.step.map(stepJSON) ?? NSNull()
  case .signedOut:
    return ["status": "signed_out"]
  case .linked:
    return ["status": "linked", "account": result.account?.caseJSON ?? NSNull()] as [String: Any]
  case .error:
    return ["status": "error", "error": result.error.map(errorJSON) ?? NSNull()] as [String: Any]
  }
}

private struct UnknownFactor: Error {}

private func factor(_ raw: Any?) throws -> MfaCodeFactorMessage {
  switch raw as? String {
  case "totp":
    return .totp
  case "recovery_code":
    return .recoveryCode
  case "email_otp":
    return .emailOtp
  default:
    throw UnknownFactor()
  }
}

extension SsoTypeMessage {
  fileprivate static func from(_ raw: Any?) -> SsoTypeMessage? {
    switch raw as? String {
    case "saml":
      return .saml
    case "oidc":
      return .oidc
    default:
      return nil
    }
  }
}

/// The answers a case gives to sign-up fields, as Dart sends them.
private func answers(_ value: Any?) -> [String: SignupAnswerMessage]? {
  guard let members = value as? [String: Any] else {
    return nil
  }

  return members.compactMapValues { answer -> SignupAnswerMessage? in
    switch CaseJSON.canonical(answer) {
    case let text as String:
      return SignupAnswerMessage(text: text)
    case let flag as Bool:
      return SignupAnswerMessage(flag: flag)
    case let number as Int64:
      return SignupAnswerMessage(number: Double(number))
    case let number as Double:
      return SignupAnswerMessage(number: number)
    default:
      return nil
    }
  }
}

private let clientKinds: Set<String> = [
  "session_revoked", "state_mismatch", "passkey_cancelled", "passkey_failed",
]

/// An error as the cases write it, from the message Dart receives.
private func errorJSON(_ error: ErrorMessage) -> Any {
  switch error.kind {
  case .refused:
    let code = error.code ?? ""

    if error.status == nil, clientKinds.contains(code) {
      return ["kind": code == "session_revoked" ? "revoked" : code]
    }

    var members: [String: Any] = ["kind": "refused", "code": code]

    if let status = error.status {
      members["status"] = status
    }

    if let retryAfterSeconds = error.retryAfterSeconds {
      members["retry_after_seconds"] = retryAfterSeconds
    }

    return members
  case .unreachable:
    return ["kind": "unreachable"]
  case .cancelled, .unsupportedRedirectUri:
    return ["kind": "not a refusal: \(error.kind)"]
  }
}

/// Only the fields an expected error names are compared.
private func asExpected(_ actual: Any?, _ expected: Any?) -> Any? {
  guard let keys = (expected as? [String: Any])?.keys, let actual = actual as? [String: Any] else {
    return actual
  }

  return Dictionary(uniqueKeysWithValues: keys.map { ($0, actual[$0] ?? NSNull()) })
}

/// A result, with every `error` inside it narrowed to what the case names.
private func narrow(_ actual: Any, _ expected: Any) -> Any {
  guard var object = actual as? [String: Any], let wanted = expected as? [String: Any],
    let error = object["error"], let wantedError = wanted["error"]
  else {
    return actual
  }

  object["error"] = asExpected(error, wantedError)

  return object
}
