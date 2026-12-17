import 'direct_api_types.dart';
import 'messages.g.dart';

/// Everything the SDK throws or reports, carrying the same error codes as
/// Canopy's other SDKs.
///
/// Two cases carry Canopy's own codes, because an app acts on the
/// distinction: [CanopyRefusedException] means Canopy answered and said no (or
/// the client refused what it was handed), and [CanopyUnreachableException]
/// means no answer could be read at all. Branch on [code], never on a message.
sealed class CanopyException implements Exception {
  const CanopyException();

  /// The code Canopy or the client gave a refusal, or `null` for the other
  /// cases.
  String? get code => null;

  /// The HTTP status of a refusal that came from a response.
  int? get status => null;

  /// Seconds to wait before asking again, from a response's `Retry-After`.
  double? get retryAfterSeconds => null;

  /// The sign-up fields a refusal names (`auth.signup_fields_invalid`), each
  /// with why it was refused, so a form can mark each field. Empty for every
  /// other error.
  List<CanopySignupFieldProblem> get signupFieldProblems => const [];

  /// When the access an invitation offered ended, as an ISO 8601 time, for an
  /// invitation refused with `invite.window_ended`, so a form can say the day.
  /// `null` for every other error.
  String? get effectiveTo => null;

  /// True when the answer means the person has to sign in through the hosted
  /// pages: a sign-in with [code] `login_required` (a `CanopyPrompt.none`
  /// sign-in found no session), `interaction_required` or `consent_required`.
  /// Show your sign-in button rather than trying again silently.
  bool get needsSignIn =>
      code == 'login_required' ||
      code == 'interaction_required' ||
      code == 'consent_required';
}

/// Canopy answered with a failure, or the client refused what it was given.
///
/// [code] is the OAuth `error` of the redirect or the token endpoint
/// (`invalid_grant`, `login_required`), the API's `error.code`
/// (`request.rate_limited`), or the client's own: `state_mismatch`,
/// `invalid_token`, `invalid_issuer`, `server_error` (a failure whose body
/// names no code or is not JSON, or a failure on the device that is not
/// Canopy's, which [description] names by its type alone) and
/// `session_changed` (a refresh or sign-in answered after the
/// session it was asked for ended). A `CanopyDirectClient` adds
/// `session_revoked` (the person ended every session in the Environment),
/// `login_required` (a call that needs a session with nobody signed in,
/// sending nothing), `captcha_unsupported` (a CAPTCHA challenge the client
/// cannot answer), `passkey_cancelled` (the person dismissed the passkey or
/// security key prompt, or no key on the device answers it) and
/// `passkey_failed` (the device could not run the passkey ceremony). A refusal with the code
/// `version_mismatch` is thrown as [CanopyVersionMismatchException].
final class CanopyRefusedException extends CanopyException {
  /// A refusal with [code], and what else the answer gave.
  const CanopyRefusedException({
    required this.code,
    this.description,
    this.status,
    this.retryAfterSeconds,
    this.signupFieldProblems = const [],
    this.effectiveTo,
  });

  @override
  final String code;

  /// What the refusal says, for logs, not for people.
  final String? description;

  @override
  final int? status;

  @override
  final double? retryAfterSeconds;

  @override
  final List<CanopySignupFieldProblem> signupFieldProblems;

  @override
  final String? effectiveTo;

  @override
  String toString() {
    final detail = description == null ? '' : ': $description';
    final suffix = status == null ? '' : ' ($status)';

    return 'CanopyRefusedException: $code$detail$suffix';
  }
}

/// The record changed since it was read: Canopy refused a save sent with the
/// version read before (`409`, the code `version_mismatch`), such as
/// `CanopyDirectClient.updateProfile`'s. Read the record again and apply the
/// change to what it says now. It carries nothing more to read.
final class CanopyVersionMismatchException extends CanopyRefusedException {
  /// A refused save, with what else the answer gave.
  const CanopyVersionMismatchException({
    super.description,
    super.status,
    super.retryAfterSeconds,
  }) : super(code: versionMismatchCode);

  /// The code Canopy gives a version mismatch.
  static const String versionMismatchCode = 'version_mismatch';

  @override
  String toString() =>
      'CanopyVersionMismatchException: the record changed since it was read'
      '${status == null ? '' : ' ($status)'}';
}

/// No answer could be read from [url]: the request failed, or a successful
/// answer could not be decoded.
final class CanopyUnreachableException extends CanopyException {
  /// No answer from [url], for [reason].
  const CanopyUnreachableException({required this.url, required this.reason});

  /// The address that could not be read.
  final String url;

  /// Why, for logs.
  final String reason;

  @override
  String toString() =>
      'CanopyUnreachableException: could not read a response from $url: '
      '$reason';
}

/// The person closed the browser without finishing (a hosted sign-in, or a
/// `CanopyDirectClient` single sign-on or social sign-in). Nothing changed:
/// show the sign-in button again.
final class CanopyCancelledException extends CanopyException {
  /// The person closed the browser.
  const CanopyCancelledException();

  @override
  String toString() =>
      'CanopyCancelledException: the person closed the browser without '
      'finishing.';
}

/// The redirect or post-logout address cannot receive an answer on this
/// device: it must be a private-use scheme address such as
/// `com.example.app:/callback`, or an `https` address the app is associated
/// with (iOS 17.4 and later; an App Link on Android).
final class CanopyUnsupportedRedirectException extends CanopyException {
  /// [uri] cannot receive the answer.
  const CanopyUnsupportedRedirectException({required this.uri});

  /// The address as it was configured.
  final String uri;

  @override
  String toString() =>
      'CanopyUnsupportedRedirectException: $uri cannot receive an answer from '
      'the browser.';
}

/// The longest wait a `Retry-After` is read as: a day.
const double longestRetryAfter = 86400;

/// A wait the native side read from `Retry-After`, in seconds, held between
/// none and a day: a huge or endless value is a day, and one that is no
/// number is none at all (`null`), so nothing that reads it fails on it.
double? retryAfterOf(double? seconds) {
  if (seconds == null || seconds.isNaN) {
    return null;
  }

  return seconds.clamp(0, longestRetryAfter);
}

/// The exception a native error message describes.
CanopyException exceptionOf(ErrorMessage message) {
  switch (message.kind) {
    case ErrorKind.refused
        when message.code == CanopyVersionMismatchException.versionMismatchCode:
      return CanopyVersionMismatchException(
        description: message.detail,
        status: message.status,
        retryAfterSeconds: retryAfterOf(message.retryAfterSeconds),
      );
    case ErrorKind.refused:
      return CanopyRefusedException(
        code: message.code ?? 'server_error',
        description: message.detail,
        status: message.status,
        retryAfterSeconds: retryAfterOf(message.retryAfterSeconds),
        signupFieldProblems: [
          for (final problem
              in message.signupFieldProblems ??
                  const <SignupFieldProblemMessage>[])
            signupFieldProblemOf(problem),
        ],
        effectiveTo: message.effectiveTo,
      );
    case ErrorKind.unreachable:
      return CanopyUnreachableException(
        url: message.url ?? '',
        reason: message.reason ?? '',
      );
    case ErrorKind.cancelled:
      return const CanopyCancelledException();
    case ErrorKind.unsupportedRedirectUri:
      return CanopyUnsupportedRedirectException(uri: message.url ?? '');
  }
}
