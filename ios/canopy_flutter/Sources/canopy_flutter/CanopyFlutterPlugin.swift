import Canopy
import Flutter

/// The iOS side of the Canopy SDK for Flutter: it answers the Dart API's calls from the Canopy SDK
/// for iOS, one engine at a time.
public final class CanopyFlutterPlugin: NSObject, FlutterPlugin {
  /// The version of the Canopy SDK for iOS this plugin is built against.
  /// Naming it here makes the build fail when that package does not resolve.
  static let nativeSdkVersion = CanopySDK.version

  private let host: CanopyHost
  private let directHost: DirectHost
  private let formHost: FormHost
  private let messenger: any FlutterBinaryMessenger

  private init(registrar: any FlutterPluginRegistrar) {
    host = CanopyHost(registrar: registrar)
    directHost = DirectHost(registrar: registrar)
    formHost = FormHost(registrar: registrar)
    messenger = registrar.messenger()
  }

  public static func register(with registrar: any FlutterPluginRegistrar) {
    let plugin = CanopyFlutterPlugin(registrar: registrar)

    CanopyHostApiSetup.setUp(binaryMessenger: plugin.messenger, api: plugin.host)
    CanopyDirectHostApiSetup.setUp(binaryMessenger: plugin.messenger, api: plugin.directHost)
    CanopyFormHostApiSetup.setUp(binaryMessenger: plugin.messenger, api: plugin.formHost)
    registrar.publish(plugin)
  }

  /// The engine is going away: stop answering it and sending to it.
  public func detachFromEngine(for registrar: any FlutterPluginRegistrar) {
    CanopyHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
    CanopyDirectHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
    CanopyFormHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
    MainActor.assumeIsolated {
      host.detach()
      directHost.detach()
    }
  }
}
