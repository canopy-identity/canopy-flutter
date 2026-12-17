import Flutter
import UIKit
import UniformTypeIdentifiers

/// What the sign-in form hands to the system, a value to the pasteboard, a link to the app that
/// opens it and text to the share sheet, the device's own formats for the form's language, and
/// the cover over a secret on the screen, for one Flutter engine.
///
/// The channel delivers calls on the main thread, where this class reads its engine's window,
/// which is why it can be marked `Sendable`.
final class FormHost: NSObject, CanopyFormHostApi, PresentingEngine, @unchecked Sendable {
  private weak var registrar: (any FlutterPluginRegistrar)?

  /// Keeps the app switcher's picture of this engine's screen clear of the secrets it shows.
  @MainActor private lazy var cover = SecretCover { [weak self] in self?.registrar?.viewController?.view }

  /// How long a copied value stays on the pasteboard, in seconds.
  static let pasteboardLifetime: TimeInterval = 600

  init(registrar: any FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  /// The window this engine's view is in, which the share sheet is presented over.
  @MainActor var window: UIWindow? {
    registrar?.viewController?.view.window
  }

  /// Puts `text` on the general pasteboard as the Canopy SDK's own form does: on this device
  /// only, for ten minutes. Every value the form copies is a secret (recovery codes, an
  /// authenticator app's key), so it never reaches the person's other devices through Universal
  /// Clipboard, and does not stay once it has been pasted where it belongs: ten minutes leaves
  /// time to paste the codes into a password manager, or to switch to an authenticator app and
  /// type the key.
  func copy(text: String) throws {
    let (items, options) = Self.pasteboardEntry(text, now: Date())

    UIPasteboard.general.setItems(items, options: options)
  }

  /// What `copy` puts on the pasteboard at `now`: the value as plain text, kept on this device,
  /// until `pasteboardLifetime` has passed.
  static func pasteboardEntry(_ value: String, now: Date) -> (
    items: [[String: Any]], options: [UIPasteboard.OptionsKey: Any]
  ) {
    (
      [[UTType.utf8PlainText.identifier: value]],
      [.localOnly: true, .expirationDate: now.addingTimeInterval(pasteboardLifetime)]
    )
  }

  /// Whether a secret is on this engine's screen, so the app is covered while it is in the
  /// background (`SecretCover`).
  func showingSecret(shown: Bool) throws {
    MainActor.assumeIsolated {
      cover.shown = shown
    }
  }

  @MainActor
  func openUrl(url: String) async throws -> Bool {
    guard let address = URL(string: url) else {
      return false
    }

    return await UIApplication.shared.open(address)
  }

  @MainActor
  func share(text: String) async throws {
    Presentation.shared.willPresent(from: self)

    var top = Presentation.shared.anchor().rootViewController

    while let presented = top?.presentedViewController {
      top = presented
    }

    guard let top else {
      return
    }

    let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)

    // On iPad the sheet is a popover: it points at the middle of the form, with no arrow.
    if let popover = sheet.popoverPresentationController {
      let bounds = top.view.bounds

      popover.sourceView = top.view
      popover.sourceRect = CGRect(origin: CGPoint(x: bounds.midX, y: bounds.midY), size: .zero)
      popover.permittedArrowDirections = []
    }

    top.present(sheet, animated: true)
  }

  func format(request: FormFormatsMessage) throws -> FormFormattedMessage {
    FormFormats.of(request)
  }
}

/// Lists, numbers and days as a language writes them, never as the device's own language does: an
/// English form on a French device writes 5,000, and a French one 5 000.
enum FormFormats {
  /// Every value `request` asks for, in its order.
  static func of(_ request: FormFormatsMessage) -> FormFormattedMessage {
    let locale = Locale(identifier: request.language)

    return FormFormattedMessage(
      orLists: request.orLists.map { orList($0.names, locale: locale) },
      numbers: request.numbers.map { number($0, locale: locale) },
      days: request.days.map { longDate($0, language: request.language) },
      times: request.times.map { mediumDate($0, locale: locale) }
    )
  }

  /// `names` as one "or" list: "a password, a code, or SSO".
  static func orList(_ names: [String], locale: Locale) -> String {
    names.formatted(.list(type: .or).locale(locale))
  }

  /// A number with every decimal it has: 5,000 or 5.000 or 5 000.
  static func number(_ value: Double, locale: Locale) -> String? {
    let formatter = NumberFormatter()

    formatter.locale = locale
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = 20

    return formatter.string(from: NSNumber(value: value))
  }

  /// The day starting at `millis` in UTC as a long date ("3 November 2026"). English writes the
  /// day first, as the hosted pages do.
  static func longDate(_ millis: Int64, language: String) -> String {
    let formatter = DateFormatter()

    formatter.locale = Locale(identifier: language == "en" ? "en-GB" : language)
    formatter.timeZone = TimeZone(identifier: "UTC")
    formatter.setLocalizedDateFormatFromTemplate("dMMMMy")

    return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(millis) / 1000))
  }

  /// The time `millis` as a medium date in the device's time zone ("Nov 2, 2026").
  static func mediumDate(_ millis: Int64, locale: Locale) -> String {
    let formatter = DateFormatter()

    formatter.locale = locale
    formatter.dateStyle = .medium
    formatter.timeStyle = .none

    return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(millis) / 1000))
  }
}

/// The cover that keeps a secret on the screen (recovery codes, an authenticator app's key) out
/// of the picture iOS takes for the app switcher.
///
/// The form fades a secret out in Dart as soon as the app stops being active, but Flutter draws
/// that frame later, on the next vsync, and iOS takes its picture as soon as the app or its scene
/// has entered the background, whether or not the frame has reached the screen. So while a secret
/// is shown, the engine's view is covered as it enters the background, before the picture, and
/// uncovered as it comes back to the foreground, where the secret stays faded until the app is
/// active again. Screenshots and recording are left alone: a person may keep a picture of their
/// own codes.
@MainActor
final class SecretCover: NSObject {
  /// Whether a secret is on the screen.
  var shown = false

  private let view: () -> UIView?
  private var covering: UIView?

  /// Covers the view `view` answers, told the app's and its scenes' moves by `center`. The
  /// notifications UIKit posts for them arrive on the main thread.
  init(center: NotificationCenter = .default, view: @escaping () -> UIView?) {
    self.view = view
    super.init()

    for name in [
      UIApplication.didEnterBackgroundNotification, UIScene.didEnterBackgroundNotification,
    ] {
      center.addObserver(self, selector: #selector(leave(_:)), name: name, object: nil)
    }

    for name in [
      UIApplication.willEnterForegroundNotification, UIScene.willEnterForegroundNotification,
    ] {
      center.addObserver(self, selector: #selector(comeBack(_:)), name: name, object: nil)
    }
  }

  /// The view is covered now, which iOS takes its picture of.
  var covered: Bool { covering != nil }

  /// Whether a move of `object` (the application, or a scene) is this view's: a scene's only
  /// when the view is in it.
  private func concerns(_ object: Any?, view: UIView) -> Bool {
    guard let scene = object as? UIScene else {
      return true
    }

    return view.window?.windowScene === scene
  }

  @objc private func leave(_ notification: Notification) {
    guard shown, covering == nil, let view = view(), concerns(notification.object, view: view)
    else {
      return
    }

    let cover = UIView(frame: view.bounds)

    cover.backgroundColor = .systemBackground
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(cover)
    covering = cover
  }

  @objc private func comeBack(_ notification: Notification) {
    guard let cover = covering else {
      return
    }

    if let view = view(), !concerns(notification.object, view: view) {
      return
    }

    cover.removeFromSuperview()
    covering = nil
  }
}
