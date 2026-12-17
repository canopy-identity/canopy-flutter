import Flutter
import Foundation
import UIKit
import UniformTypeIdentifiers
import XCTest

@testable import canopy_flutter

/// The sign-in form's side of the channel: a value it copies is on the pasteboard, on this
/// device only and for ten minutes, a secret on the screen is covered while the app is in the
/// background, and a language's lists, numbers and days are written as that language writes
/// them, whatever the device's own.
final class FormHostTests: XCTestCase {
  /// 3 November 2026 at midnight in UTC, which is still 2 November west of it.
  private let day: Int64 = 1_793_664_000_000

  func testACopiedValueIsOnThePasteboard() throws {
    let registrar = NoRegistrar()
    let host = FormHost(registrar: registrar)

    try host.copy(text: "JBSWY3DPEHPK3PXP")

    XCTAssertEqual(UIPasteboard.general.string, "JBSWY3DPEHPK3PXP")
  }

  func testACopiedValueStaysOnThisDeviceForTenMinutes() {
    let now = Date(timeIntervalSince1970: 1_793_664_000)
    let (items, options) = FormHost.pasteboardEntry("JBSWY3DPEHPK3PXP", now: now)

    XCTAssertEqual(items.count, 1)
    XCTAssertEqual(items[0][UTType.utf8PlainText.identifier] as? String, "JBSWY3DPEHPK3PXP")
    XCTAssertEqual(options[.localOnly] as? Bool, true)
    XCTAssertEqual(options[.expirationDate] as? Date, now.addingTimeInterval(600))
  }

  @MainActor
  func testASecretOnTheScreenIsCoveredWhileTheAppIsInTheBackground() {
    let center = NotificationCenter()
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 375, height: 667))
    let cover = SecretCover(center: center) { view }

    cover.shown = true
    center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)

    XCTAssertTrue(cover.covered)
    XCTAssertEqual(view.subviews.count, 1)
    XCTAssertEqual(view.subviews.first?.frame, view.bounds)

    center.post(name: UIApplication.willEnterForegroundNotification, object: nil)

    XCTAssertFalse(cover.covered)
    XCTAssertTrue(view.subviews.isEmpty)
  }

  @MainActor
  func testWithNoSecretOnTheScreenNothingIsCovered() {
    let center = NotificationCenter()
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 375, height: 667))
    let cover = SecretCover(center: center) { view }

    center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)

    XCTAssertFalse(cover.covered)
    XCTAssertTrue(view.subviews.isEmpty)
  }

  func testNumbersAreWrittenInTheFormsLanguage() {
    XCTAssertEqual(FormFormats.number(5000, locale: Locale(identifier: "en")), "5,000")
    XCTAssertEqual(FormFormats.number(2.5, locale: Locale(identifier: "en")), "2.5")
    XCTAssertEqual(FormFormats.number(5000, locale: Locale(identifier: "de")), "5.000")
  }

  func testEnglishDaysAreWrittenDayFirstInUtc() {
    XCTAssertEqual(FormFormats.longDate(day, language: "en"), "3 November 2026")
    XCTAssertEqual(FormFormats.longDate(day, language: "fr"), "3 novembre 2026")
  }

  func testListsAreJoinedWithOr() {
    XCTAssertEqual(
      FormFormats.orList(["a password", "a code", "SSO"], locale: Locale(identifier: "en")),
      "a password, a code, or SSO"
    )
  }

  func testEveryValueAskedForIsAnsweredInItsOrder() {
    let written = FormFormats.of(
      FormFormatsMessage(
        language: "en",
        orLists: [FormListMessage(names: ["a", "b"])],
        numbers: [1, 5000],
        days: [day],
        // 3 November 2026 at noon in UTC, the same day in every zone near it.
        times: [1_793_707_200_000]
      )
    )

    XCTAssertEqual(written.orLists, ["a or b"])
    XCTAssertEqual(written.numbers, ["1", "5,000"])
    XCTAssertEqual(written.days, ["3 November 2026"])
    XCTAssertEqual(written.times, ["Nov 3, 2026"])
  }
}

/// A registrar for a host whose call reaches no engine: copying reads nothing from it.
private final class NoRegistrar: NSObject, FlutterPluginRegistrar {
  var engineIdentifier: Int64 { 0 }
  var viewController: UIViewController? { nil }

  func messenger() -> any FlutterBinaryMessenger { fatalError("not used") }
  func textures() -> any FlutterTextureRegistry { fatalError("not used") }
  func register(_ factory: any FlutterPlatformViewFactory, withId factoryId: String) {}
  func register(
    _ factory: any FlutterPlatformViewFactory, withId factoryId: String,
    gestureRecognizersBlockingPolicy: FlutterPlatformViewGestureRecognizersBlockingPolicy
  ) {}
  func publish(_ value: NSObject) {}
  func addMethodCallDelegate(_ delegate: any FlutterPlugin, channel: FlutterMethodChannel) {}
  func addApplicationDelegate(_ delegate: any FlutterPlugin) {}
  func addSceneDelegate(_ delegate: any FlutterSceneLifeCycleDelegate) {}
  func lookupKey(forAsset asset: String) -> String { asset }
  func lookupKey(forAsset asset: String, fromPackage package: String) -> String { asset }
  func valuePublished(byPlugin pluginKey: String) -> NSObject? { nil }
}
