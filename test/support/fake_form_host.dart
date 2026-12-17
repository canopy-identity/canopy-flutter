import 'package:canopy_flutter/src/messages.g.dart';

import 'fake_platform.dart';

/// Stands in for the sign-in form's native side: records every call, opens
/// a link when [opens] says so, and writes each value as [written] does, or
/// throws [failure] when set.
class FakeFormHost extends CanopyFormHostApi {
  final List<Call> calls = [];

  /// Whether a link opens.
  bool opens = true;

  /// Thrown by every call when set.
  Object? failure;

  /// The language and what the device writes for a value, or `null` where it
  /// has no format; the value tagged in brackets when unset.
  String? Function(String language, Object value)? written;

  String? _write(String language, Object value) =>
      written == null ? '[$language $value]' : written!(language, value);

  Future<T> _answer<T>(String method, List<Object?> arguments, T value) {
    calls.add(Call(method, arguments));

    final failure = this.failure;

    if (failure != null) {
      return Future<T>.error(failure);
    }

    return Future<T>.value(value);
  }

  @override
  Future<bool> openUrl(String url) => _answer('openUrl', [url], opens);

  @override
  Future<void> copy(String text) => _answer('copy', [text], null);

  @override
  Future<void> share(String text) => _answer('share', [text], null);

  @override
  Future<void> showingSecret(bool shown) =>
      _answer('showingSecret', [shown], null);

  @override
  Future<FormFormattedMessage> format(FormFormatsMessage request) {
    final language = request.language;

    return _answer(
      'format',
      [request],
      FormFormattedMessage(
        orLists: [
          for (final list in request.orLists) _write(language, list.names),
        ],
        numbers: [
          for (final number in request.numbers) _write(language, number),
        ],
        days: [
          for (final day in request.days)
            _write(
              language,
              DateTime.fromMillisecondsSinceEpoch(day, isUtc: true),
            ),
        ],
        times: [
          for (final time in request.times)
            _write(
              language,
              DateTime.fromMillisecondsSinceEpoch(time, isUtc: true),
            ),
        ],
      ),
    );
  }
}
