/// What the form asks of the device beyond the client: the hand-offs to the
/// system that a value description cannot make itself.
abstract interface class FormSystem {
  /// Opens [url] in the app that handles it (an `otpauth://` link opens the
  /// authenticator app; an `https` address, the system browser), answering
  /// whether one did.
  Future<bool> openUrl(String url);

  /// Puts [text] on the clipboard, marked as sensitive where the system
  /// lets it be, so it is kept out of clipboard previews and history: a
  /// secret key or recovery codes.
  Future<void> copy(String text);

  /// Offers [text] to the system's share sheet, from which the person saves
  /// or sends it.
  Future<void> share(String text);
}
