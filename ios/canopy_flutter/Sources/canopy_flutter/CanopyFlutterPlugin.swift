import Canopy
import Flutter

/// The iOS side of the Canopy SDK for Flutter. It registers nothing yet.
public final class CanopyFlutterPlugin: NSObject, FlutterPlugin {
  /// The version of the Canopy SDK for iOS this plugin is built against.
  /// Naming it here makes the build fail when that package does not resolve.
  static let nativeSdkVersion = CanopySDK.version

  public static func register(with registrar: FlutterPluginRegistrar) {}
}
