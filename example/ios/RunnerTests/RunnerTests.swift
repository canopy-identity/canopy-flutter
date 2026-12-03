import Canopy
import Foundation
import Network
import XCTest

@testable import canopy_flutter

/// The checks one Dart frame sends in one channel message leave the device in one evaluate
/// request.
///
/// The plugin hands a message's checks to the Canopy SDK for iOS through `CanopyHost.askAll`, so
/// these tests call it with a real `CanopyClient` whose issuer is a server on the loopback
/// interface, and count the requests that server receives. Nothing in the SDK is replaced: its own
/// transport, clock and 8 millisecond gathering window run as they do in an app.
///
/// The client is signed in by handing it a store that already holds a session, written in the
/// form the SDK writes it to its store (`accessToken`, and `expiresAt` as seconds since 2001).
/// That form is the SDK's own and is not a published contract, so these tests are the first
/// thing to fail if it changes.
final class OneRequestTests: XCTestCase {
  private static let evaluatePath = "/v1/identity/auth/me/permissions/evaluate"

  private var server: LoopbackServer!

  override func setUp() async throws {
    server = try await LoopbackServer.start { method, path, body in
      guard method == "POST", path == Self.evaluatePath,
        let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
        let checks = object["checks"] as? [Any]
      else {
        return (404, Data(#"{"error":{"code":"not_found"}}"#.utf8))
      }

      // Each check is answered by its own node, so the answers do not depend on the order the
      // checks were queued in: the plugin starts them together, in no fixed order.
      let items = checks.map { check in
        ["allowed": Self.allowed((check as? [String: Any])?["node_id"] as? String)]
      }
      let answer = try? JSONSerialization.data(withJSONObject: ["items": items])

      return (200, answer ?? Data())
    }
  }

  override func tearDown() {
    server.stop()
  }

  func testAFrameOfChecksLeavesInOneEvaluateRequest() async throws {
    let client = try signedInClient()
    let checks = (0..<8).map { CheckMessage(permission: "projects.edit", nodeId: "node-\($0)") }

    let results = await CanopyHost.askAll(client, checks)

    XCTAssertEqual(results.map(\.allowed), checks.map { Self.allowed($0.nodeId) })
    XCTAssertEqual(server.requests.map(\.path), [Self.evaluatePath])

    let sent = try sentChecks(server.requests[0].body)

    XCTAssertEqual(
      Set(sent.compactMap { $0["node_id"] as? String }),
      Set((0..<8).map { "node-\($0)" })
    )
    XCTAssertEqual(sent.count, 8)

    // The same frame asked again, as a gate does after a change, is answered from what the SDK
    // holds: nothing more leaves.
    let again = await CanopyHost.askAll(client, checks)

    XCTAssertEqual(again, results)
    XCTAssertEqual(server.requests.count, 1)
  }

  func testChecksAtTheSameNodeAndAnywhereShareTheRequest() async throws {
    let client = try signedInClient()
    let checks = [
      CheckMessage(permission: "projects.read"),
      CheckMessage(permission: "projects.edit", nodeId: "node-1"),
      CheckMessage(permission: "projects.delete", nodeId: "node-1"),
    ]

    _ = await CanopyHost.askAll(client, checks)

    XCTAssertEqual(server.requests.count, 1)
    XCTAssertEqual(try sentChecks(server.requests[0].body).count, 3)
  }

  /// The server's answer for a check at `nodeID`: allowed at the even-numbered nodes.
  private static func allowed(_ nodeID: String?) -> Bool {
    guard let nodeID, let number = Int(nodeID.dropFirst("node-".count)) else {
      return false
    }

    return number % 2 == 0
  }

  private func signedInClient() throws -> CanopyClient {
    let store = InMemoryTokenStore()
    let session: [String: Any] = [
      "accessToken": Self.accessToken(),
      "expiresAt": Date().addingTimeInterval(3600).timeIntervalSinceReferenceDate,
    ]

    store.write(try JSONSerialization.data(withJSONObject: session))

    return CanopyClient(
      issuer: URL(string: "http://localhost:\(server.port)/environments/env-1")!,
      clientID: "client-1",
      redirectURI: URL(string: "com.example.app:/callback")!,
      tokenStore: store
    )
  }

  private func sentChecks(_ body: Data) throws -> [[String: Any]] {
    let object = try JSONSerialization.jsonObject(with: body) as? [String: Any]

    return object?["checks"] as? [[String: Any]] ?? []
  }

  /// An access token carrying no `permissions` claim, so the token answers no check and every
  /// check goes to the API. The SDK reads its claims and never checks its signature.
  private static func accessToken() -> String {
    func encode(_ text: String) -> String {
      Data(text.utf8).base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
    }

    return encode(#"{"alg":"none","typ":"JWT"}"#) + "."
      + encode(#"{"sub":"identity-1","scope":"openid"}"#) + ".signature"
  }
}

/// A minimal HTTP/1.1 server on the loopback interface, on a port the system picks, for tests: it
/// reads each request, hands its method, path and body to `answer`, and writes the status and JSON
/// body `answer` returns, closing the connection after each.
final class LoopbackServer: @unchecked Sendable {
  struct Request {
    let method: String
    let path: String
    let body: Data
  }

  typealias Answer = @Sendable (String, String, Data) -> (Int, Data)

  private let listener: NWListener
  private let queue = DispatchQueue(label: "loopback-server")
  private let answer: Answer
  private let lock = NSLock()
  private var received: [Request] = []

  /// Every request answered so far, in order.
  var requests: [Request] {
    lock.lock()
    defer { lock.unlock() }

    return received
  }

  /// The port it listens on.
  var port: UInt16 { listener.port?.rawValue ?? 0 }

  private init(answer: @escaping Answer) throws {
    let parameters = NWParameters.tcp

    parameters.requiredInterfaceType = .loopback
    listener = try NWListener(using: parameters, on: .any)
    self.answer = answer
  }

  /// A server listening, once it is ready.
  static func start(answer: @escaping Answer) async throws -> LoopbackServer {
    let server = try LoopbackServer(answer: answer)

    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
      var resumed = false

      server.listener.stateUpdateHandler = { state in
        if resumed {
          return
        }

        switch state {
        case .ready:
          resumed = true
          continuation.resume()
        case .failed(let error):
          resumed = true
          continuation.resume(throwing: error)
        default:
          break
        }
      }
      server.listener.newConnectionHandler = { connection in
        server.serve(connection)
      }
      server.listener.start(queue: server.queue)
    }

    return server
  }

  func stop() {
    listener.cancel()
  }

  private func serve(_ connection: NWConnection) {
    connection.start(queue: queue)
    read(connection, Data())
  }

  /// Read until the head and the body its `Content-Length` names have arrived, then answer.
  private func read(_ connection: NWConnection, _ buffer: Data) {
    connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
      [self] data, _, isComplete, error in
      var buffer = buffer

      if let data {
        buffer.append(data)
      }

      if let request = Self.request(in: buffer) {
        respond(connection, to: request)

        return
      }

      if isComplete || error != nil {
        connection.cancel()

        return
      }

      read(connection, buffer)
    }
  }

  private func respond(_ connection: NWConnection, to request: Request) {
    lock.lock()
    received.append(request)
    lock.unlock()

    let (status, body) = answer(request.method, request.path, request.body)
    let head =
      "HTTP/1.1 \(status) \(status == 200 ? "OK" : "Error")\r\n"
      + "Content-Type: application/json\r\n"
      + "Content-Length: \(body.count)\r\n"
      + "Connection: close\r\n\r\n"

    connection.send(
      content: Data(head.utf8) + body,
      completion: .contentProcessed { _ in connection.cancel() }
    )
  }

  /// The request `buffer` holds, once it holds all of it.
  private static func request(in buffer: Data) -> Request? {
    guard let end = buffer.range(of: Data("\r\n\r\n".utf8)) else {
      return nil
    }

    let head = String(decoding: buffer[..<end.lowerBound], as: UTF8.self)
    let lines = head.components(separatedBy: "\r\n")
    let requestLine = lines.first?.split(separator: " ") ?? []
    let length =
      lines.dropFirst()
      .first { $0.lowercased().hasPrefix("content-length:") }
      .flatMap { Int($0.split(separator: ":")[1].trimmingCharacters(in: .whitespaces)) } ?? 0
    let body = buffer[end.upperBound...]

    guard requestLine.count >= 2, body.count >= length else {
      return nil
    }

    return Request(
      method: String(requestLine[0]),
      path: String(requestLine[1].split(separator: "?")[0]),
      body: Data(body.prefix(length))
    )
  }
}
