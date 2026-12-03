import AuthenticationServices
import Canopy
import Foundation
import UIKit

/// The process's native clients, one per configuration, shared by every Flutter engine that
/// opens the same configuration.
///
/// Two clients over one configuration would read and write the same Keychain item, and each would
/// rotate the refresh token the other holds, so an app running several engines still gets one
/// client per configuration. A client is dropped when the last engine that opened it detaches.
@MainActor
final class ClientRegistry {
  static let shared = ClientRegistry()

  private final class Entry {
    let id: Int64
    let configuration: ConfigurationMessage
    let client: CanopyClient
    var hosts: [ObjectIdentifier: CanopyHost] = [:]

    init(id: Int64, configuration: ConfigurationMessage, client: CanopyClient) {
      self.id = id
      self.configuration = configuration
      self.client = client
    }
  }

  private var entries: [Int64: Entry] = [:]
  private var nextID: Int64 = 1
  /// The engine that last opened the browser sheet: the sheet is presented over its window.
  private weak var presenting: CanopyHost?

  /// The id of the client for `configuration`, made if no engine holds one, and held for `host`
  /// until it is released. Throws `CanopyError.unsupportedRedirectURI` or `unreachable` for an
  /// address that is not a URL.
  func open(_ configuration: ConfigurationMessage, for host: CanopyHost) throws -> Int64 {
    if let existing = entries.values.first(where: { $0.configuration == configuration }) {
      existing.hosts[ObjectIdentifier(host)] = host

      return existing.id
    }

    guard let issuer = URL(string: configuration.issuer) else {
      throw CanopyError.unreachable(
        url: URL(fileURLWithPath: configuration.issuer),
        reason: "The issuer is not a URL."
      )
    }

    guard let redirectURI = URL(string: configuration.redirectUri) else {
      throw CanopyError.unsupportedRedirectURI(URL(fileURLWithPath: configuration.redirectUri))
    }

    let postLogoutRedirectURI = try configuration.postLogoutRedirectUri.map { address in
      guard let url = URL(string: address) else {
        throw CanopyError.unsupportedRedirectURI(URL(fileURLWithPath: address))
      }

      return url
    }

    let id = nextID

    nextID += 1

    // The SDK's default store, the Keychain, and its sheet, presented over the window of the
    // engine that asked for it.
    let client = CanopyClient(
      issuer: issuer,
      clientID: configuration.clientId,
      redirectURI: redirectURI,
      scopes: configuration.scopes,
      postLogoutRedirectURI: postLogoutRedirectURI,
      presentationAnchor: { ClientRegistry.shared.presentationAnchor() },
      onSessionEnd: { error in
        Task { @MainActor in ClientRegistry.shared.sessionEnded(id, error) }
      }
    )
    let entry = Entry(id: id, configuration: configuration, client: client)

    entry.hosts[ObjectIdentifier(host)] = host
    entries[id] = entry

    return id
  }

  /// The client `id` names, or `nil` when no engine holds it.
  func client(_ id: Int64) -> CanopyClient? {
    entries[id]?.client
  }

  /// `host` is about to open the browser sheet.
  func willPresent(from host: CanopyHost) {
    presenting = host
  }

  /// `host`'s engine detached: it holds no client now, and a client nobody holds is dropped.
  func release(_ host: CanopyHost) {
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

  /// The window of the engine that opened the sheet, else the app's key window.
  private func presentationAnchor() -> ASPresentationAnchor {
    if let window = presenting?.window {
      return window
    }

    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let active = scenes.filter { $0.activationState == .foregroundActive }
    let windows = (active.isEmpty ? scenes : active).flatMap(\.windows)

    if let window = windows.first(where: \.isKeyWindow) ?? windows.first {
      return window
    }

    if let scene = active.first ?? scenes.first {
      return UIWindow(windowScene: scene)
    }

    return ASPresentationAnchor()
  }
}
