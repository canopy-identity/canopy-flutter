import AuthenticationServices
import UIKit

/// An engine's side of the channel that can put something on the screen: the browser sheet of a
/// sign-in, or the passkey and security key prompt.
protocol PresentingEngine: AnyObject {
  /// The window the engine's view is in.
  @MainActor var window: UIWindow? { get }
}

/// Where the native SDKs present over: the window of the engine that last asked for something to
/// be presented, shared by the hosted and the Direct API clients, since one app shows one sheet or
/// prompt at a time.
@MainActor
final class Presentation {
  static let shared = Presentation()

  /// The engine that last opened a sheet or prompt.
  private weak var presenting: (any PresentingEngine)?

  /// `engine` is about to open a sheet or prompt.
  func willPresent(from engine: any PresentingEngine) {
    presenting = engine
  }

  /// The window of the engine that opened the sheet or prompt, else the app's key window.
  func anchor() -> ASPresentationAnchor {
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
