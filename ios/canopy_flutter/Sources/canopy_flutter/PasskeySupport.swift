/// Whether this device can run a passkey: one saved in iCloud Keychain signs in from iOS 16, and a
/// passkey prompt on iOS 15 is refused. The one place the plugin decides it.
enum PasskeySupport {
  static var onThisDevice: Bool {
    if #available(iOS 16, *) {
      return true
    }

    return false
  }
}
