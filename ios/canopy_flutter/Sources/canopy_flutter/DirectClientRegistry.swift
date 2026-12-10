import Canopy
import Foundation

/// The process's native Direct API clients, one per configuration, shared by every Flutter engine
/// that opens the same configuration, as `ClientRegistry` holds the hosted clients.
///
/// Two clients over one configuration would read and write the same Keychain item and rotate each
/// other's refresh token. A client is dropped when the last engine that opened it detaches.
@MainActor
final class DirectClientRegistry {
  static let shared = DirectClientRegistry()

  private final class Entry {
    let id: Int64
    let configuration: DirectConfigurationMessage
    let client: CanopyDirectClient
    var hosts: [ObjectIdentifier: DirectHost] = [:]

    init(id: Int64, configuration: DirectConfigurationMessage, client: CanopyDirectClient) {
      self.id = id
      self.configuration = configuration
      self.client = client
    }
  }

  private var entries: [Int64: Entry] = [:]
  private var nextID: Int64 = 1

  /// The id of the client for `configuration`, made if no engine holds one, and held for `host`
  /// until it is released. Throws `CanopyError.unreachable` for a base URL that is not a URL.
  func open(_ configuration: DirectConfigurationMessage, for host: DirectHost) throws -> Int64 {
    if let existing = entries.values.first(where: { $0.configuration == configuration }) {
      existing.hosts[ObjectIdentifier(host)] = host

      return existing.id
    }

    guard let baseURL = URL(string: configuration.baseUrl) else {
      throw CanopyError.unreachable(
        url: URL(fileURLWithPath: configuration.baseUrl),
        reason: "The base URL is not a URL."
      )
    }

    let id = nextID

    nextID += 1

    // The SDK's default store, the Keychain, and its browser sheet and passkey prompt, presented
    // over the window of the engine that asked for them.
    let client = CanopyDirectClient(
      publishableKey: configuration.publishableKey,
      baseURL: baseURL,
      presentationAnchor: { Presentation.shared.anchor() },
      onSessionEnd: { error in
        Task { @MainActor in DirectClientRegistry.shared.sessionEnded(id, error) }
      }
    )
    let entry = Entry(id: id, configuration: configuration, client: client)

    entry.hosts[ObjectIdentifier(host)] = host
    entries[id] = entry

    return id
  }

  /// The client `id` names, or `nil` when no engine holds it.
  func client(_ id: Int64) -> CanopyDirectClient? {
    entries[id]?.client
  }

  /// `host`'s engine detached: it holds no client now, and a client nobody holds is dropped.
  func release(_ host: DirectHost) {
    let key = ObjectIdentifier(host)

    for (id, entry) in entries {
      entry.hosts[key] = nil

      if entry.hosts.isEmpty {
        entries[id] = nil
      }
    }
  }

  private func sessionEnded(_ id: Int64, _ error: CanopyError) {
    for host in entries[id]?.hosts.values.map({ $0 }) ?? [] {
      host.sessionEnded(id, error)
    }
  }
}
