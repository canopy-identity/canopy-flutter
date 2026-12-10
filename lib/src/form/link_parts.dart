import 'form_value.dart';

/// An emailed link as the form reads it: the page its path's last segment
/// names, and its `token` query parameter, empty when it has none.
class LinkParts extends FormValue {
  /// A link to [page] carrying [token].
  const LinkParts(this.page, this.token);

  /// [url] read; one that does not parse names no page and no token.
  factory LinkParts.of(String url) {
    final Uri parsed;

    try {
      parsed = Uri.parse(url);
    } on FormatException {
      return const LinkParts('', '');
    }

    var path = parsed.path;

    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    final page = path.substring(path.lastIndexOf('/') + 1);
    var token = '';

    for (final pair in parsed.query.split('&')) {
      final at = pair.indexOf('=');
      final name = at < 0 ? pair : pair.substring(0, at);

      if (name != 'token') {
        continue;
      }

      if (at >= 0) {
        try {
          token = Uri.decodeQueryComponent(pair.substring(at + 1));
        } on ArgumentError {
          token = '';
        }
      }

      break;
    }

    return LinkParts(page, token);
  }

  /// The page of an email verification link.
  static const String verifyEmail = 'verify-email';

  /// The page of a password reset link.
  static const String resetPassword = 'reset-password';

  /// The page of an invitation link.
  static const String acceptInvite = 'accept-invite';

  /// The page the path's last segment names.
  final String page;

  /// The `token` query parameter, or empty.
  final String token;

  @override
  List<Object?> get props => [page, token];
}
