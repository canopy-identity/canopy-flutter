import Flutter
import UIKit

/// What the sign-in form hands to the system, a value to the pasteboard, a link to the app that
/// opens it and text to the share sheet, and the device's own formats for the form's language, for one Flutter engine.
///
/// The channel delivers calls on the main thread, where this class reads its engine's window,
/// which is why it can be marked `Sendable`.
final class FormHost: NSObject, CanopyFormHostApi, PresentingEngine, @unchecked Sendable {
  private weak var registrar: (any FlutterPluginRegistrar)?

  init(registrar: any FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  /// The window this engine's view is in, which the share sheet is presented over.
  @MainActor var window: UIWindow? {
    registrar?.viewController?.view.window
  }

  /// Puts `text` on the general pasteboard, as the Canopy SDK's own form does.
  func copy(text: String) throws {
    UIPasteboard.general.string = text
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
