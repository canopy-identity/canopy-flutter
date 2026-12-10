/// `wanted` among [languages]: the tag, the tag without its script, then the
/// base language.
String? _offered(String wanted, List<String> languages) {
  for (final tag in [wanted, _withoutScript(wanted)]) {
    for (final language in languages) {
      if (language.toLowerCase() == tag.toLowerCase()) {
        return language;
      }
    }
  }

  final base = wanted.toLowerCase().split('-').first;

  for (final language in languages) {
    if (language.toLowerCase() == base) {
      return language;
    }
  }

  return null;
}

final RegExp _letters = RegExp(r'^[A-Za-z]{4}$');

/// `zh-Hant-TW` as `zh-TW`: a tag's four-letter script subtag left out.
String _withoutScript(String tag) {
  final parts = tag.split('-');

  if (parts.length < 2 || !_letters.hasMatch(parts[1])) {
    return tag;
  }

  return [parts[0], ...parts.skip(2)].join('-');
}

/// The language the form shows, as the web form picks it: the one the app
/// asked for, else the first of the device's languages the Environment
/// offers, else the Environment's default.
String chooseLanguage(
  String? requested,
  List<String> offered,
  String defaultLanguage,
  List<String> device,
) {
  for (final wanted in [requested, ...device]) {
    if (wanted == null || wanted.isEmpty) {
      continue;
    }

    final found = _offered(wanted, offered);

    if (found != null) {
      return found;
    }
  }

  return defaultLanguage;
}

/// Lists, numbers and dates as a language writes them, read from the
/// device's own formats. Each answers `null` when the device has no format
/// for the language, and the form then writes the value its own way.
abstract interface class FormLocaleFormats {
  /// [names] as one "or" list in [language] ("A, B, or C").
  String? orList(String language, List<String> names);

  /// [value] as [language] writes a number: 5,000 or 5.000 or 5 000, with
  /// every decimal it has.
  String? number(String language, double value);

  /// [day] (midnight UTC of the day meant) as [language] writes a long date
  /// ("3 November 2026"), English with the day first, as the hosted pages
  /// write it.
  String? longDate(String language, DateTime day);

  /// [time] as [language] writes a medium date in the device's time zone
  /// ("Nov 2, 2026"), as the security settings write when something
  /// happened.
  String? mediumDate(String language, DateTime time);
}

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

final RegExp _isoTime = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{3}))?(Z|[+-]\d{2}:\d{2}))?$',
);

/// Lists, numbers and dates in the form's [language]: the device's formats
/// for it where [locale] has them, else the English forms.
class ValueFormats {
  /// The formats of [language], read from [locale] where it has them.
  const ValueFormats(this.language, [this.locale]);

  /// The language the form is shown in, as the text read names it.
  final String language;

  /// The device's own formats, when the form was given them.
  final FormLocaleFormats? locale;

  /// [names] as one "or" list, joined by commas with [or] before the last
  /// where the device has no list format, the English form.
  String orList(List<String> names, String or) {
    final written = locale?.orList(language, names);

    if (written != null) {
      return written;
    }

    return switch (names.length) {
      0 => '',
      1 => names[0],
      2 => '${names[0]} $or ${names[1]}',
      _ =>
        '${names.sublist(0, names.length - 1).join(', ')}, $or ${names.last}',
    };
  }

  /// A number as the language writes it, with every decimal it has; the
  /// English form, commas between thousands, where the device has none.
  String number(double value) {
    final written = locale?.number(language, value);

    if (written != null) {
      return written;
    }

    if (value.isNaN || value.isInfinite) {
      return value.toString();
    }

    final negative = value < 0;
    final whole = value.abs().truncate();
    final rest = value.abs() - whole;
    final digits = whole.toString();
    final grouped = StringBuffer();

    for (var index = 0; index < digits.length; index += 1) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write(',');
      }

      grouped.write(digits[index]);
    }

    var fraction = '';

    if (rest > 0) {
      final text = value.abs().toString();
      final point = text.indexOf('.');

      fraction = point < 0 || text.contains('e') ? '' : text.substring(point);
    }

    return '${negative ? '-' : ''}$grouped$fraction';
  }

  /// A day as an invitation shows it ("3 November 2026"), read in UTC from
  /// the ISO 8601 time the API sends. A value that is not such a time is
  /// shown as it came.
  String inviteDate(String value) {
    final time = parse(value);

    if (time == null) {
      return value;
    }

    final day = DateTime.utc(time.year, time.month, time.day);

    return locale?.longDate(language, day) ??
        '${day.day} ${_months[day.month - 1]} ${day.year}';
  }

  /// A day as the security settings write it ("Nov 2, 2026"), in the device's
  /// time zone, or in the zone [zone] moves a UTC time to. A value that is
  /// not such a time is shown as it came.
  String mediumDate(String value, {DateTime Function(DateTime utc)? zone}) {
    final time = parse(value);

    if (time == null) {
      return value;
    }

    final written = locale?.mediumDate(language, time);

    if (written != null) {
      return written;
    }

    final local = zone == null ? time.toLocal() : zone(time);

    return '${_months[local.month - 1].substring(0, 3)} ${local.day}, '
        '${local.year}';
  }

  /// An ISO 8601 time, with or without fractional seconds, or a day, in UTC;
  /// `null` for anything else.
  static DateTime? parse(String value) {
    final match = _isoTime.firstMatch(value);

    if (match == null) {
      return null;
    }

    int part(int group) => int.parse(match.group(group) ?? '0');

    final year = part(1);
    final month = part(2);
    final day = part(3);
    final hour = part(4);
    final minute = part(5);
    final second = part(6);
    final millisecond = part(7);
    final local = DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
      second,
      millisecond,
    );

    if (local.year != year ||
        local.month != month ||
        local.day != day ||
        local.hour != hour ||
        local.minute != minute ||
        local.second != second) {
      return null;
    }

    final zone = match.group(8);

    if (zone == null || zone == 'Z') {
      return local;
    }

    final sign = zone.startsWith('-') ? -1 : 1;
    final offset = Duration(
      hours: int.parse(zone.substring(1, 3)),
      minutes: int.parse(zone.substring(4, 6)),
    );

    return local.subtract(offset * sign);
  }
}
