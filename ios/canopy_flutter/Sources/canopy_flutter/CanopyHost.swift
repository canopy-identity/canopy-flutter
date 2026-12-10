import Canopy
import Flutter
import UIKit

/// One Flutter engine's side of the channel: it answers the engine's calls from the native
/// clients in `ClientRegistry`, and tells the engine when a client it opened changes.
///
/// The channel delivers calls on the main thread and the generated handlers answer there; the
/// state this class holds is read and written only on the main actor, which is why it can be
/// marked `Sendable`. When the engine detaches, nothing more is sent to it.
final class CanopyHost: NSObject, CanopyHostApi, PresentingEngine, @unchecked Sendable {
  private weak var registrar: (any FlutterPluginRegistrar)?
  private let flutterApi: CanopyFlutterApi
  private var watching: [Int64: Task<Void, Never>] = [:]
  private var detached = false

  init(registrar: any FlutterPluginRegistrar) {
    self.registrar = registrar
    flutterApi = CanopyFlutterApi(binaryMessenger: registrar.messenger())
  }

  /// The window this engine's view is in, for the browser sheet.
  @MainActor var window: UIWindow? {
    registrar?.viewController?.view.window
  }

  func open(configuration: ConfigurationMessage) throws -> Int64 {
    try MainActor.assumeIsolated {
      let id: Int64

      do {
        id = try ClientRegistry.shared.open(configuration, for: self)
      } catch {
        throw channelError(of: error)
      }

      if watching[id] == nil, let client = ClientRegistry.shared.client(id) {
        watching[id] = Task { [weak self] in
          await self?.watch(id, client)
        }
      }

      return id
    }
  }

  /// Send the engine the session each time the client reports a change. Each send waits for the
  /// engine's answer, and the client keeps only its latest change meanwhile, so a burst of
  /// changes reaches Dart as the session after the burst.
  private func watch(_ id: Int64, _ client: CanopyClient) async {
    for await _ in await client.changes() {
      let snapshot = await client.getSnapshot().message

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
  @MainActor private func send(_ notify: @MainActor (CanopyFlutterApi) async throws -> Void) async {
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
    ClientRegistry.shared.release(self)
  }

  // MARK: - Calls from Dart

  func restoreSession(client: Int64) async throws {
    try await call(client) { try await $0.restoreSession() }
  }

  func signIn(client: Int64, options: SignInMessage) async throws {
    await MainActor.run { Presentation.shared.willPresent(from: self) }
    try await call(client) { try await $0.signIn(options.options) }
  }

  func signOut(client: Int64) async throws {
    await MainActor.run { Presentation.shared.willPresent(from: self) }
    try await call(client) { try await $0.signOut() }
  }

  func getAccessToken(client: Int64) async throws -> String? {
    try await call(client) { try await $0.getAccessToken() }
  }

  func refresh(client: Int64) async throws {
    try await call(client) { try await $0.refresh() }
  }

  func getSnapshot(client: Int64) async throws -> SnapshotMessage {
    try await call(client) { await $0.getSnapshot().message }
  }

  func isSignedIn(client: Int64) async throws -> Bool {
    try await call(client) { await $0.isSignedIn() }
  }

  func getClaims(client: Int64) async throws -> [String: Any?]? {
    try await call(client) { canopy in
      let claims = await canopy.getClaims()

      return claims.flatMap { claims in
        channelClaims { try claims.decode([String: ClaimValue].self) }
      }
    }
  }

  func getAccessTokenClaims(client: Int64) async throws -> [String: Any?]? {
    try await call(client) { canopy in
      let claims = await canopy.getAccessTokenClaims()

      return claims.flatMap { claims in
        channelClaims { try claims.decode([String: ClaimValue].self) }
      }
    }
  }

  func checkPermissions(client: Int64, checks: [CheckMessage]) async throws
    -> [CheckResultMessage]
  {
    try await call(client) { await Self.askAll($0, checks) }
  }

  func getPermissionState(client: Int64, check: CheckMessage) async throws
    -> PermissionStateMessage
  {
    try await call(client) {
      await $0.getPermissionState(check.permission, nodeID: check.nodeId).message
    }
  }

  func listPermissions(client: Int64) async throws -> [String] {
    try await call(client) { try await $0.listPermissions() }
  }

  func listOrganizations(client: Int64) async throws -> [OrganizationMessage] {
    try await call(client) { try await $0.listOrganizations().map(\.message) }
  }

  func getOrganizationsState(client: Int64) async throws -> OrganizationsStateMessage {
    try await call(client) { await $0.getOrganizationsState().message }
  }

  /// Run `body` on client `id`, and throw any failure as the channel's error.
  private func call<T>(_ id: Int64, _ body: (CanopyClient) async throws -> T) async throws -> T {
    guard let client = await MainActor.run(body: { ClientRegistry.shared.client(id) }) else {
      throw PigeonError(
        code: "no_client",
        message: "No Canopy client is open with the handle \(id).",
        details: nil
      )
    }

    do {
      return try await body(client)
    } catch {
      throw channelError(of: error)
    }
  }

  /// Ask `client` every check of one Dart frame, each from its own child task, all started before
  /// any is awaited: they reach the SDK within microseconds of each other, inside its 8
  /// millisecond gathering window, so the checks that need the API leave in one request. Each
  /// check is answered on its own, so one failure does not fail the others.
  static func askAll(_ client: CanopyClient, _ checks: [CheckMessage]) async
    -> [CheckResultMessage]
  {
    await askAll(checks) { permission, nodeID in
      try await client.checkPermission(permission, nodeID: nodeID)
    }
  }

  /// `askAll` for any client's `checkPermission`: the hosted client's or the Direct one's.
  static func askAll(
    _ checks: [CheckMessage],
    _ check: @escaping @Sendable (String, String?) async throws -> Bool
  ) async -> [CheckResultMessage] {
    await withTaskGroup(of: (Int, CheckResultMessage).self) { group in
      for (index, message) in checks.enumerated() {
        group.addTask {
          do {
            let allowed = try await check(message.permission, message.nodeId)

            return (index, CheckResultMessage(allowed: allowed))
          } catch {
            return (index, CheckResultMessage(error: errorMessage(of: error)))
          }
        }
      }

      var results = Array(repeating: CheckResultMessage(), count: checks.count)

      for await (index, result) in group {
        results[index] = result
      }

      return results
    }
  }
}
