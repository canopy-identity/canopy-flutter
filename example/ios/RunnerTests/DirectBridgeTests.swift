import Canopy
import Foundation
import XCTest

@testable import canopy_flutter

/// The plugin's side of the Direct API channel, against a real `CanopyDirectClient` made through
/// its public initializer, whose base URL is a server on the loopback interface: what a call
/// answers crosses as the message Dart reads, and a failure as the channel error Dart reads.
final class DirectBridgeTests: XCTestCase {
  private static let evaluatePath = "/v1/identity/auth/me/permissions/evaluate"

  private var server: ReplayServer!
  private let received = Received()

  private final class Received: @unchecked Sendable {
    private let lock = NSLock()
    private var requests: [ServedRequest] = []

    var all: [ServedRequest] {
      lock.lock()
      defer { lock.unlock() }

      return requests
    }

    func append(_ request: ServedRequest) {
      lock.lock()
      requests.append(request)
      lock.unlock()
    }
  }

  override func setUp() async throws {
    let received = received

    server = try await ReplayServer.start { request in
      received.append(request)

      let json = ["Content-Type": "application/json"]

      switch (request.method, request.path) {
      case ("POST", "/v1/identity/auth/login"):
        return ServedResponse(status: 200, headers: json, body: Self.signedIn())
      case ("POST", Self.evaluatePath):
        return ServedResponse(status: 200, headers: json, body: Self.evaluated(request.body))
      case ("POST", "/v1/identity/auth/register"):
        return ServedResponse(status: 400, headers: json, body: Data(Self.refusedFields.utf8))
      case ("POST", "/v1/identity/auth/accept-invite"):
        return ServedResponse(status: 400, headers: json, body: Data(Self.windowEnded.utf8))
      default:
        return ServedResponse(
          status: 404, headers: json, body: Data(#"{"error":{"code":"not_found"}}"#.utf8))
      }
    }
  }

  override func tearDown() {
    server.stop()
  }

  func testASignInCrossesAsAStepWithNoSessionToken() async throws {
    let store = SharedTokenStore()
    let calls = DirectCalls(client: client(store))

    let step = try await calls.signInWithPassword(
      email: "ada@example.com", password: "made-up-password", captchaToken: nil, organization: nil)

    XCTAssertEqual(step.kind, .signedIn)
    XCTAssertEqual(step.identity?.email, "ada@example.com")
    XCTAssertNil(step.challengeToken)

    let snapshot = await calls.getSnapshot()

    XCTAssertEqual(snapshot.status, .signedIn)
    XCTAssertEqual(snapshot.identity?.id, "identity-1")

    let accessToken = try await calls.getAccessToken()
    let claims = await calls.getAccessTokenClaims()

    XCTAssertEqual(accessToken, Self.accessToken())
    XCTAssertEqual(claims?["sub"] as? String, "identity-1")
    // The refresh token stays in the store the client was given.
    XCTAssertTrue(
      String(decoding: store.read() ?? Data(), as: UTF8.self).contains("made-up-refresh-token"))
  }

  func testAFrameOfChecksLeavesInOneEvaluateRequest() async throws {
    let calls = DirectCalls(client: client(SharedTokenStore()))

    _ = try await calls.signInWithPassword(
      email: "ada@example.com", password: "made-up-password", captchaToken: nil, organization: nil)

    let checks = (0..<6).map { CheckMessage(permission: "deals.edit", nodeId: "node-\($0)") }
    let results = await calls.checkPermissions(checks)

    XCTAssertEqual(results.map(\.allowed), checks.map { Self.allowed($0.nodeId) })
    XCTAssertEqual(received.all.filter { $0.path == Self.evaluatePath }.count, 1)
  }

  func testARefusedSignUpCrossesWithItsFieldProblems() async throws {
    let calls = DirectCalls(client: client(SharedTokenStore()))
    var thrown: (any Error)?

    do {
      _ = try await calls.signUp(
        email: "ada@example.com", password: "made-up-password", firstName: nil, lastName: "Byron",
        profile: nil, captchaToken: nil, language: nil)
    } catch {
      thrown = error
    }

    let channel = channelError(of: try XCTUnwrap(thrown))
    let message = try XCTUnwrap(channel.details as? ErrorMessage)

    XCTAssertEqual(channel.code, "canopy")
    XCTAssertEqual(message.kind, .refused)
    XCTAssertEqual(message.code, "auth.signup_fields_invalid")
    XCTAssertEqual(message.status, 400)
    XCTAssertEqual(message.signupFieldProblems?.map(\.key), ["first_name", "last_name"])
    XCTAssertEqual(message.signupFieldProblems?.map(\.code), ["required", "not_asked"])
  }

  func testAnUnexpectedErrorCrossesByItsTypeAlone() throws {
    let channel = channelError(of: MadeUpFailure())
    let message = try XCTUnwrap(channel.details as? ErrorMessage)

    XCTAssertEqual(message.kind, .refused)
    XCTAssertEqual(message.code, "server_error")
    XCTAssertEqual(message.detail, "Failed with \(String(reflecting: MadeUpFailure.self)).")
    XCTAssertFalse(channel.message?.contains("made-up-marker") ?? false)
  }

  func testAnEndedInvitationCrossesWithWhenItsAccessEnded() async throws {
    let calls = DirectCalls(client: client(SharedTokenStore()))
    var thrown: (any Error)?

    do {
      _ = try await calls.acceptInvitation(
        token: "made-up-invitation", firstName: nil, lastName: nil, profile: nil, password: nil,
        language: nil)
    } catch {
      thrown = error
    }

    let message = try XCTUnwrap(channelError(of: try XCTUnwrap(thrown)).details as? ErrorMessage)

    XCTAssertEqual(message.code, "invite.window_ended")
    XCTAssertEqual(message.effectiveTo, "2026-11-30T00:00:00.000Z")
  }

  func testThisSimulatorRunsPasskeys() {
    // The tests run on iOS 16 or later, where a passkey in iCloud Keychain signs in.
    XCTAssertTrue(PasskeySupport.onThisDevice)
  }

  func testAnAnswerWithNoValueIsRefusedBeforeAnythingIsSent() async throws {
    let calls = DirectCalls(client: client(SharedTokenStore()))
    var thrown: (any Error)?

    do {
      _ = try await calls.signUp(
        email: "ada@example.com", password: "made-up-password", firstName: nil, lastName: nil,
        profile: ["team": SignupAnswerMessage()], captchaToken: nil, language: nil)
    } catch {
      thrown = error
    }

    XCTAssertEqual(
      (channelError(of: try XCTUnwrap(thrown)).details as? ErrorMessage)?.kind, .refused)
    XCTAssertTrue(received.all.isEmpty)
  }

  private func client(_ store: SharedTokenStore) -> CanopyDirectClient {
    CanopyDirectClient(
      publishableKey: "pk_test_native",
      baseURL: URL(string: server.origin)!,
      tokenStore: store
    )
  }

  /// The server's answer for a check at `nodeID`: allowed at the even-numbered nodes.
  private static func allowed(_ nodeID: String?) -> Bool {
    guard let nodeID, let number = Int(nodeID.dropFirst("node-".count)) else {
      return false
    }

    return number % 2 == 0
  }

  private static func signedIn() -> Data {
    let body: [String: Any] = [
      "data": [
        "requires_mfa_challenge": false,
        "expires_in": 900,
        "identity": [
          "id": "identity-1", "email": "ada@example.com", "first_name": "Ada",
          "last_name": "Lovelace",
        ],
        "access_token": accessToken(),
        "token_type": "Bearer",
        "refresh_token": "made-up-refresh-token",
      ] as [String: Any]
    ]

    return (try? JSONSerialization.data(withJSONObject: body)) ?? Data()
  }

  private static func evaluated(_ body: Data) -> Data {
    let checks = member(CaseJSON.parse(body), "checks") as? [Any] ?? []
    let items = checks.map { ["allowed": allowed(member($0, "node_id") as? String)] }

    return (try? JSONSerialization.data(withJSONObject: ["items": items])) ?? Data()
  }

  /// An access token carrying no `permissions` claim, so every check goes to the API.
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

  private static let refusedFields =
    #"{"error":{"statusCode":400,"code":"auth.signup_fields_invalid","#
    + #""message":"Some fields are refused","data":{"fields":["#
    + #"{"key":"first_name","code":"required","message":"first_name is required"},"#
    + #"{"key":"last_name","code":"not_asked","message":"last_name is not asked"}]}}}"#

  private static let windowEnded =
    #"{"error":{"statusCode":400,"code":"invite.window_ended","#
    + #""message":"The invitation's access has ended","#
    + #""data":{"effective_to":"2026-11-30T00:00:00.000Z"}}}"#
}

/// An error whose text holds a marker that must not reach Dart.
struct MadeUpFailure: Error, CustomStringConvertible {
  var description: String { "Could not read made-up-marker." }
}
