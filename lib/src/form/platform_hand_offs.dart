import 'package:flutter/foundation.dart';

import '../messages.g.dart';
import '../platform.dart';
import 'form_system.dart';
import 'formats.dart';

/// What the form hands to the system on a device, each through the channel:
/// a value to the clipboard (marked sensitive on Android, which Flutter's
/// own clipboard cannot do), a link to the app that opens it, and text to
/// the share sheet.
class PlatformFormSystem implements FormSystem {
  /// Hand-offs through [platform].
  PlatformFormSystem(this.platform);

  /// The native side.
  final CanopyPlatform platform;

  @override
  Future<bool> openUrl(String url) async {
    try {
      return await platform.form.openUrl(url);
    } on Exception {
      return false;
    }
  }

  @override
  Future<void> copy(String text) async {
    try {
      await platform.form.copy(text);
    } on Exception catch (error) {
      debugPrint('Canopy: the value was not copied: $error');
    }
  }

  /// Tells the native side whether a secret is on the screen, so the
  /// picture the system keeps for its app switcher or Recents holds none.
  Future<void> showingSecret(bool shown) async {
    try {
      await platform.form.showingSecret(shown);
    } on Exception catch (error) {
      debugPrint('Canopy: the secret on the screen was not reported: $error');
    }
  }

  @override
  Future<void> share(String text) async {
    try {
      await platform.form.share(text);
    } on Exception catch (error) {
      debugPrint('Canopy: the share sheet did not open: $error');
    }
  }
}

/// The device's own formats for the form's language, read through the
/// channel and kept. A value not yet read answers `null` and is noted;
/// [read] reads every one noted in one call, after which the form is drawn
/// again with them. The form holds back a screen until its values are read,
/// so it never shows one written another way first.
class PlatformFormats implements FormLocaleFormats {
  /// Formats read through [platform].
  PlatformFormats(this.platform);

  /// The native side.
  final CanopyPlatform platform;

  final Map<(String, String), String?> _orLists = {};
  final Map<(String, double), String?> _numbers = {};
  final Map<(String, int), String?> _days = {};
  final Map<(String, int), String?> _times = {};
  final Set<(String, List<String>)> _wantedLists = {};
  final Set<(String, double)> _wantedNumbers = {};
  final Set<(String, int)> _wantedDays = {};
  final Set<(String, int)> _wantedTimes = {};
  Future<void>? _reading;

  /// Whether a value asked for is not yet read.
  bool get wanting =>
      _wantedLists.isNotEmpty ||
      _wantedNumbers.isNotEmpty ||
      _wantedDays.isNotEmpty ||
      _wantedTimes.isNotEmpty;

  static const String _separator = '\u0000';

  @override
  String? orList(String language, List<String> names) {
    final key = (language, names.join(_separator));

    if (_orLists.containsKey(key)) {
      return _orLists[key];
    }

    _wantedLists.add((language, names));

    return null;
  }

  @override
  String? number(String language, double value) {
    final key = (language, value);

    if (_numbers.containsKey(key)) {
      return _numbers[key];
    }

    _wantedNumbers.add(key);

    return null;
  }

  @override
  String? longDate(String language, DateTime day) {
    final key = (language, day.millisecondsSinceEpoch);

    if (_days.containsKey(key)) {
      return _days[key];
    }

    _wantedDays.add(key);

    return null;
  }

  @override
  String? mediumDate(String language, DateTime time) {
    final key = (language, time.millisecondsSinceEpoch);

    if (_times.containsKey(key)) {
      return _times[key];
    }

    _wantedTimes.add(key);

    return null;
  }

  /// Reads every value noted, one call per language. A value the device
  /// cannot write, or a call that fails, is kept as none, so the form writes
  /// it its own way.
  Future<void> read() => _reading ??= _readWanted().whenComplete(() {
    _reading = null;
  });

  Future<void> _readWanted() async {
    final lists = {..._wantedLists};
    final numbers = {..._wantedNumbers};
    final days = {..._wantedDays};
    final times = {..._wantedTimes};

    _wantedLists.clear();
    _wantedNumbers.clear();
    _wantedDays.clear();
    _wantedTimes.clear();

    final languages = {
      for (final (language, _) in lists) language,
      for (final (language, _) in numbers) language,
      for (final (language, _) in days) language,
      for (final (language, _) in times) language,
    };

    for (final language in languages) {
      final ownLists = [
        for (final (tag, names) in lists)
          if (tag == language) names,
      ];
      final ownNumbers = [
        for (final (tag, value) in numbers)
          if (tag == language) value,
      ];
      final ownDays = [
        for (final (tag, day) in days)
          if (tag == language) day,
      ];
      final ownTimes = [
        for (final (tag, time) in times)
          if (tag == language) time,
      ];
      FormFormattedMessage? written;

      try {
        written = await platform.form.format(
          FormFormatsMessage(
            language: language,
            orLists: [
              for (final names in ownLists) FormListMessage(names: names),
            ],
            numbers: ownNumbers,
            days: ownDays,
            times: ownTimes,
          ),
        );
      } on Exception {
        written = null;
      }

      for (final (index, names) in ownLists.indexed) {
        _orLists[(language, names.join(_separator))] = written?.orLists
            .elementAtOrNull(index);
      }

      for (final (index, value) in ownNumbers.indexed) {
        _numbers[(language, value)] = written?.numbers.elementAtOrNull(index);
      }

      for (final (index, day) in ownDays.indexed) {
        _days[(language, day)] = written?.days.elementAtOrNull(index);
      }

      for (final (index, time) in ownTimes.indexed) {
        _times[(language, time)] = written?.times.elementAtOrNull(index);
      }
    }
  }
}
