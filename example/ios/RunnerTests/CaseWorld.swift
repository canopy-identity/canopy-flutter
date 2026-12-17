import CryptoKit
import Foundation
import Network

// What the Direct API conformance replay needs beside the client: JSON as plain values, the
// server's side of each exchange, and a loopback server that carries headers both ways. The
// format is specified in Canopy's repository (`apps/canopy-api/src/auth/conformance/types.ts`).

/// JSON as plain values: dictionaries, arrays, strings, `Bool`, `Int64` or `Double`, and `NSNull`.
enum CaseJSON {
  static func parse(_ data: Data) -> Any? {
    try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
  }

  /// One form for every value: numbers as one type each, `nil` as `NSNull`, at every depth.
  static func canonical(_ value: Any?) -> Any {
    guard let value = unwrapped(value) else {
      return NSNull()
    }

    switch value {
    case is NSNull:
      return NSNull()
    case let text as String:
      return text
    case let number as NSNumber:
      if CFGetTypeID(number) == CFBooleanGetTypeID() {
        return number.boolValue
      }

      let double = number.doubleValue

      return double == double.rounded() && abs(double) < 9e15 ? Int64(double) as Any : double
    case let list as [Any?]:
      return list.map { canonical($0) }
    case let object as [String: Any?]:
      return object.mapValues { canonical($0) }
    default:
      return String(describing: value)
    }
  }

  /// `value` written as JSON, keys sorted, so two values compare as their text.
  static func write(_ value: Any?) -> String {
    let data = try? JSONSerialization.data(
      withJSONObject: canonical(value),
      options: [.sortedKeys, .fragmentsAllowed, .withoutEscapingSlashes]
    )

    return data.map { String(decoding: $0, as: UTF8.self) } ?? "unwritable"
  }

  static func equal(_ left: Any?, _ right: Any?) -> Bool {
    write(left) == write(right)
  }

  /// An object's members whose value is null dropped, at every depth.
  static func withoutNulls(_ value: Any?) -> Any {
    switch canonical(value) {
    case let object as [String: Any]:
      return object.filter { !($0.value is NSNull) }.mapValues { withoutNulls($0) }
    case let list as [Any]:
      return list.map { withoutNulls($0) }
    case let other:
      return other
    }
  }

  private static func unwrapped(_ value: Any?) -> Any? {
    guard let value else {
      return nil
    }

    let mirror = Mirror(reflecting: value)

    if mirror.displayStyle == .optional {
      return mirror.children.first.flatMap { unwrapped($0.value) }
    }

    return value
  }
}

/// The member `key` of an object, or `nil`.
func member(_ value: Any?, _ key: String) -> Any? {
  (value as? [String: Any])?[key]
}

func has(_ value: Any?, _ key: String) -> Bool {
  (value as? [String: Any])?[key] != nil
}

/// A target's query parameters, decoded.
func queryOf(_ target: String) -> [String: String] {
  let items = URLComponents(string: "http://query.invalid" + target)?.queryItems ?? []

  return Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { first, _ in first })
}

/// One request the server received; its target keeps the query.
struct ServedRequest: Sendable {
  let method: String
  let target: String
  let headers: [String: String]
  let body: Data

  var path: String { String(target.split(separator: "?", maxSplits: 1).first ?? "") }
}

/// What the server writes back.
struct ServedResponse: Sendable {
  var status: Int
  var headers: [String: String] = [:]
  var body = Data()
}

/// The server's side of a conformance case: it checks each request against the step's next
/// exchange and answers it with the recorded response. The client keeps no cookie jar, so
/// `credentials` and `cookies` are not checked and an answer's cookies are not sent.
final class CaseWorld: @unchecked Sendable {
  private let testCase: Any?
  private let clockSeconds: Double
  private let lock = NSRecursiveLock()
  private var captured: [String: String] = [:]
  private var encoded: [String: String] = [:]
  private var pending: [Any] = []
  private var problems: [String] = []

  init(testCase: Any?, clockSeconds: Double) {
    self.testCase = testCase
    self.clockSeconds = clockSeconds
  }

  private func locked<T>(_ body: () -> T) -> T {
    lock.lock()
    defer { lock.unlock() }

    return body()
  }

  func expect(_ exchanges: [Any]) {
    locked { pending = exchanges }
  }

  func problem(_ text: String) {
    locked { problems.append(text) }
  }

  /// Every exchange the step listed and the client never made, then every problem found.
  func takeProblems() -> [String] {
    locked {
      let left = pending.map { exchange in
        let request = member(exchange, "request")

        return "not requested: \(member(request, "method") ?? "") \(member(request, "path") ?? "")"
      }
      let taken = left + problems

      pending = []
      problems = []

      return taken
    }
  }

  /// The recorded answer to `request`, or `nil` for a network that drops it.
  func answer(_ request: ServedRequest) -> ServedResponse? {
    locked {
      let place = "\(request.method) \(request.path)"

      guard !pending.isEmpty, has(pending[0], "request") else {
        problems.append("\(place): requested, but the case lists no request here")

        return nil
      }

      let exchange = pending.removeFirst()

      check(request, member(exchange, "request"), place)

      let answer = member(exchange, "response")

      if member(answer, "network_error") as? Bool == true {
        return nil
      }

      var response = ServedResponse(status: (member(answer, "status") as? NSNumber)?.intValue ?? 200)

      if has(answer, "body") {
        response.body = Data(CaseJSON.write(resolve(member(answer, "body"))).utf8)
        response.headers["Content-Type"] = "application/json"
      }

      for (name, value) in member(answer, "headers") as? [String: Any] ?? [:] {
        response.headers[name] = "\(value)"
      }

      return response
    }
  }

  private func check(_ request: ServedRequest, _ expected: Any?, _ place: String) {
    let method = member(expected, "method") as? String ?? ""
    let path = member(expected, "path") as? String ?? ""

    if request.method != method || request.path != path {
      problems.append("\(place): requested, but the case expects \(method) \(path)")
    }

    // The query as a whole: no parameter it does not name.
    let query = queryOf(request.target)

    matchQuery(query, member(expected, "query"), "\(place) query")

    for name in query.keys.sorted() where !has(member(expected, "query"), name) {
      problems.append("\(place) query.\(name): sent, but the case names no such parameter")
    }

    // The headers as a subset, and none of the three credentials it does not name.
    let headers = member(expected, "headers") as? [String: Any] ?? [:]
    let named = Set(headers.keys.map { $0.lowercased() })

    for (name, matcher) in headers {
      var value = request.headers.first { $0.key.lowercased() == name.lowercased() }?.value

      if name.lowercased() == "content-type" {
        value = value?.split(separator: ";").first.map {
          $0.trimmingCharacters(in: .whitespaces).lowercased()
        }
      }

      match(value, matcher, "\(place) header \(name)", sentAtAll: value != nil)
    }

    for header in ["authorization", "cookie", "x-api-key"]
    where !named.contains(header) && request.headers.keys.contains(where: { $0.lowercased() == header }) {
      problems.append("\(place) header \(header): sent, but the case does not name it")
    }

    // The body as a whole.
    let sent = request.body.isEmpty ? nil : CaseJSON.parse(request.body)

    if has(expected, "json") {
      match(sent, member(expected, "json"), "\(place) json", sentAtAll: sent != nil, whole: true)
    } else if let sent {
      problems.append("\(place): sent the body \(CaseJSON.write(sent)), but the case sends none")
    }
  }

  // MARK: - Values that are not literal

  /// A value with every reference resolved.
  func resolve(_ value: Any?, inClaims: Bool = false) -> Any {
    locked {
      if let (kind, name) = reference(value) {
        let offset = (name as? NSNumber)?.doubleValue ?? 0

        switch kind {
        case "served_seconds" where inClaims:
          return CaseJSON.canonical(clockSeconds + offset)
        case "served_time":
          return Self.time(clockSeconds + offset)
        case "captured":
          return captured[name as? String ?? ""] as Any? ?? NSNull()
        case "jwt":
          return encode(name as? String ?? "")
        case "bearer":
          return "Bearer \(encode(name as? String ?? ""))"
        default:
          break
        }
      }

      switch value {
      case let list as [Any]:
        return list.map { resolve($0, inClaims: inClaims) }
      case let object as [String: Any]:
        return object.mapValues { resolve($0, inClaims: inClaims) }
      default:
        return CaseJSON.canonical(value)
      }
    }
  }

  /// A token is encoded once, and every later reference is that same string.
  private func encode(_ name: String) -> String {
    if let token = encoded[name] {
      return token
    }

    let claims = resolve(
      member(member(member(testCase, "tokens"), name), "claims") ?? [String: Any](),
      inClaims: true
    )
    let token = [
      #"{"alg":"RS256","typ":"JWT","kid":"conformance"}"#,
      CaseJSON.write(claims),
      "conformance-signature",
    ]
    .map { text in
      Data(text.utf8).base64EncodedString()
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "=", with: "")
    }
    .joined(separator: ".")

    encoded[name] = token

    return token
  }

  // MARK: - Matching what the client sent

  /// Match one sent value (`sentAtAll` false: not sent), capturing what a rule asks to.
  func match(
    _ actual: Any?, _ matcher: Any?, _ place: String, sentAtAll: Bool = true, whole: Bool = false
  ) {
    locked {
      if isRule(matcher) {
        if member(matcher, "absent") as? Bool == true {
          if sentAtAll {
            problems.append("\(place): sent, but the case says it is not")
          }

          return
        }

        guard sentAtAll, let sent = scalarText(actual) else {
          problems.append("\(place): not sent")

          return
        }

        if let pattern = member(matcher, "pattern") as? String,
          sent.range(of: pattern, options: .regularExpression) == nil
        {
          problems.append("\(place): \(sent) does not match \(pattern)")
        }

        if let challenge = member(matcher, "verifies_challenge") as? String {
          if let expected = captured[challenge] {
            if Self.challenge(of: sent) != expected {
              problems.append("\(place): \(sent) is not the verifier of the challenge \(challenge)")
            }
          } else {
            problems.append("\(place): verifies \(challenge), which the case has not captured")
          }
        }

        if let name = member(matcher, "capture") as? String {
          captured[name] = sent
        }

        return
      }

      if let object = matcher as? [String: Any], reference(matcher) == nil {
        guard sentAtAll, let actual = actual as? [String: Any] else {
          problems.append("\(place): sent \(describe(actual, sentAtAll)), expected an object")

          return
        }

        for (name, inner) in object {
          match(actual[name], inner, "\(place).\(name)", sentAtAll: actual[name] != nil, whole: whole)
        }

        if whole {
          for key in actual.keys where object[key] == nil {
            problems.append("\(place).\(key): sent, but the case names no such field")
          }
        }

        return
      }

      if let list = matcher as? [Any] {
        guard sentAtAll, let actual = actual as? [Any], actual.count == list.count else {
          problems.append(
            "\(place): sent \(describe(actual, sentAtAll)), expected \(CaseJSON.write(list))")

          return
        }

        for (index, inner) in list.enumerated() {
          match(actual[index], inner, "\(place)[\(index)]", whole: whole)
        }

        return
      }

      let expected = resolve(matcher)

      if !sentAtAll || !CaseJSON.equal(actual, expected) {
        problems.append(
          "\(place): sent \(describe(actual, sentAtAll)), expected \(CaseJSON.write(expected))")
      }
    }
  }

  /// Match a query, a parameter at a time.
  func matchQuery(_ parameters: [String: String], _ matcher: Any?, _ place: String) {
    for (name, inner) in matcher as? [String: Any] ?? [:] {
      match(parameters[name], inner, "\(place).\(name)", sentAtAll: parameters[name] != nil)
    }
  }

  private func describe(_ value: Any?, _ sentAtAll: Bool) -> String {
    sentAtAll ? CaseJSON.write(value) : "nothing"
  }

  private func scalarText(_ value: Any?) -> String? {
    switch CaseJSON.canonical(value) {
    case let text as String:
      return text
    case let flag as Bool:
      return flag ? "true" : "false"
    case let number as Int64:
      return String(number)
    case let number as Double:
      return String(number)
    default:
      return nil
    }
  }

  private func reference(_ value: Any?) -> (String, Any?)? {
    guard let object = value as? [String: Any], object.count == 1,
      let (key, inner) = object.first, Self.references.contains(key)
    else {
      return nil
    }

    return (key, inner)
  }

  private func isRule(_ value: Any?) -> Bool {
    guard let object = value as? [String: Any], !object.isEmpty else {
      return false
    }

    return object.keys.allSatisfy { Self.rules.contains($0) }
  }

  private static let references: Set<String> = [
    "jwt", "bearer", "captured", "served_seconds", "served_time",
  ]
  private static let rules: Set<String> = ["absent", "capture", "pattern", "verifies_challenge"]

  /// The PKCE S256 challenge of `verifier`: its SHA-256, base64url without padding.
  static func challenge(of verifier: String) -> String {
    Data(SHA256.hash(data: Data(verifier.utf8))).base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
  }

  /// `{ "served_time": n }`: ISO 8601 with milliseconds, in UTC.
  static func time(_ seconds: Double) -> String {
    let formatter = DateFormatter()

    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "UTC")
    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"

    return formatter.string(from: Date(timeIntervalSince1970: (seconds * 1000).rounded() / 1000))
  }
}

/// A minimal HTTP/1.1 server on the loopback interface, on a port the system picks, for tests: it
/// hands each request, headers included, to `answer`, and writes the status, headers and body it
/// returns, closing the connection after each. An answer of `nil` closes the connection without a
/// response, as a network that drops the request would.
final class ReplayServer: @unchecked Sendable {
  typealias Answer = @Sendable (ServedRequest) -> ServedResponse?

  private let listener: NWListener
  private let queue = DispatchQueue(label: "replay-server")
  private let answer: Answer

  /// Its origin, as a client is configured with it.
  var origin: String { "http://127.0.0.1:\(listener.port?.rawValue ?? 0)" }

  private init(answer: @escaping Answer) throws {
    let parameters = NWParameters.tcp

    parameters.requiredInterfaceType = .loopback
    listener = try NWListener(using: parameters, on: .any)
    self.answer = answer
  }

  /// A server listening, once it is ready.
  static func start(answer: @escaping Answer) async throws -> ReplayServer {
    let server = try ReplayServer(answer: answer)
    let ready = Once()

    try await withCheckedThrowingContinuation {
      (continuation: CheckedContinuation<Void, any Error>) in
      server.listener.stateUpdateHandler = { state in
        switch state {
        case .ready:
          ready.run { continuation.resume() }
        case .failed(let error):
          ready.run { continuation.resume(throwing: error) }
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

  private func respond(_ connection: NWConnection, to request: ServedRequest) {
    guard let response = answer(request) else {
      connection.cancel()

      return
    }

    var head = "HTTP/1.1 \(response.status) Status\r\n"

    for (name, value) in response.headers {
      head += "\(name): \(value)\r\n"
    }

    head += "Content-Length: \(response.body.count)\r\nConnection: close\r\n\r\n"

    connection.send(
      content: Data(head.utf8) + response.body,
      completion: .contentProcessed { _ in connection.cancel() }
    )
  }

  /// The request `buffer` holds, once it holds all of it.
  private static func request(in buffer: Data) -> ServedRequest? {
    guard let end = buffer.range(of: Data("\r\n\r\n".utf8)) else {
      return nil
    }

    let head = String(decoding: buffer[..<end.lowerBound], as: UTF8.self)
    let lines = head.components(separatedBy: "\r\n")
    let requestLine = lines.first?.split(separator: " ") ?? []
    var headers: [String: String] = [:]

    for line in lines.dropFirst() {
      guard let colon = line.firstIndex(of: ":") else {
        continue
      }

      headers[String(line[..<colon]).trimmingCharacters(in: .whitespaces)] =
        String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
    }

    let length =
      headers.first { $0.key.lowercased() == "content-length" }.flatMap { Int($0.value) } ?? 0
    let body = buffer[end.upperBound...]

    guard requestLine.count >= 2, body.count >= length else {
      return nil
    }

    return ServedRequest(
      method: String(requestLine[0]),
      target: String(requestLine[1]),
      headers: headers,
      body: Data(body.prefix(length))
    )
  }
}

/// Runs its body the first time only, from any thread.
final class Once: @unchecked Sendable {
  private let lock = NSLock()
  private var done = false

  func run(_ body: () -> Void) {
    lock.lock()

    let first = !done

    done = true
    lock.unlock()

    if first {
      body()
    }
  }
}
