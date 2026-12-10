import 'dart:math' as math;

import '../direct_api_types.dart';
import '../errors.dart';
import 'form_value.dart';
import 'wording_key.dart';

/// The only words the form carries itself: for when the Environment's could
/// not be read.
abstract final class FallbackWords {
  /// The language these words are in.
  static const String language = 'en';

  /// What the sign-in form says when its first load failed.
  static const String message = "The sign-in form couldn't load.";

  /// What the account form says when its first load failed.
  static const String accountMessage =
      'Something went wrong. Please try again.';

  /// The button that loads the form again.
  static const String retry = 'Try again';

  /// The Cancel control, drawn only for a form the app presents over itself.
  static const String cancel = 'Cancel';
}

/// How a [FormMessage] is drawn.
enum MessageTone {
  /// Something was refused or went wrong.
  error('error'),

  /// Something worked.
  success('success'),

  /// Something to heed.
  warning('warning');

  /// A tone named [rawValue].
  const MessageTone(this.rawValue);

  /// The tone's name, as the web form's classes name it.
  final String rawValue;
}

/// A message for the form's alert slot, with the bold title some carry.
class FormMessage extends FormValue {
  /// A message in [tone] saying [text], under [title] when it has one.
  const FormMessage(this.tone, this.text, {this.title});

  /// How the message is drawn.
  final MessageTone tone;

  /// What the message says.
  final String text;

  /// The bold title above [text], if any.
  final String? title;

  @override
  List<Object?> get props => [tone, text, title];

  @override
  String toString() => 'FormMessage(${tone.name}, $text, $title)';
}

/// A value filled into a placeholder: text, or a number a plural form counts
/// by.
class WordValue extends FormValue {
  const WordValue._(this.text, this.number);

  /// [text] as a value; a plural form counts it as the number it reads as.
  factory WordValue.of(String text) =>
      WordValue._(text, double.tryParse(text.trim()) ?? double.nan);

  /// A whole [number] as a value.
  factory WordValue.ofInt(int number) =>
      WordValue._(number.toString(), number.toDouble());

  /// A [number] as a value, written as [written] writes it.
  factory WordValue.ofDouble(double number) =>
      WordValue._(written(number), number);

  /// The value as the placeholder shows it.
  final String text;

  /// The value as a plural form counts it: the number given, or the text
  /// read as a number.
  final double number;

  @override
  List<Object?> get props => [text, number.isNaN ? 'NaN' : number];

  /// A number as a plural case names it and `#` shows it: whole numbers with
  /// no point.
  static String written(double number) {
    if (number.isNaN) {
      return 'NaN';
    }

    if (number.roundToDouble() == number && number.abs() < 1e15) {
      return number.toInt().toString();
    }

    return number.toString();
  }
}

/// A placeholder's values, by name.
typedef WordVars = Map<String, WordValue>;

// One character or one braced case at a time: a repeat inside the repeat
// would let a crafted string take exponential time to refuse.
final RegExp _plural = RegExp(
  r'\{(\w+),\s*plural,\s*((?:[^{}]|\{[^{}]*\})*)\}',
);
final RegExp _placeholder = RegExp(r'\{\{(\w+)\}\}');
final RegExp _other = RegExp(r'other\s*\{([^{}]*)\}');

/// The plural forms in [text] filled from [vars]:
/// `{days, plural, =1 {# day} other {# days}}` takes the case that names the
/// count exactly, else `other`, with `#` as the count. A form whose count has
/// no value, or with no case that fits, is left as written.
String _plurals(String text, WordVars vars) =>
    text.replaceAllMapped(_plural, (match) {
      final value = vars[match.group(1)!];

      if (value == null) {
        return match.group(0)!;
      }

      final count = WordValue.written(value.number);
      final cases = match.group(2)!;
      final exact = RegExp(
        '=${RegExp.escape(count)}'
        r'\s*\{([^{}]*)\}',
      ).firstMatch(cases);
      final chosen = exact ?? _other.firstMatch(cases);

      return chosen?.group(1)?.replaceAll('#', count) ?? match.group(0)!;
    });

/// [text] with [vars] filled in; a placeholder with no value is left as
/// written.
String interpolate(String text, WordVars vars) =>
    _plurals(text, vars).replaceAllMapped(
      _placeholder,
      (match) => vars[match.group(1)!]?.text ?? match.group(0)!,
    );

/// The words in one language, read by key.
class Words extends FormValue {
  /// The words [text] holds.
  const Words(this.text);

  /// The text read for one language.
  final CanopyDirectAuthText text;

  @override
  List<Object?> get props => [text];

  /// The text for [key], or the key itself when there is none, as the hosted
  /// pages show it.
  String get(WordingKey key, [WordVars vars = const {}]) =>
      named(key.key, vars);

  /// The text for a key the form builds from the Environment's own names, or
  /// the key itself when there is none.
  String named(String key, [WordVars vars = const {}]) {
    final value = text.texts[key];

    if (value == null) {
      return key;
    }

    if (vars.isEmpty) {
      return value;
    }

    return interpolate(value, vars);
  }

  /// What the form says when a request is refused: the sentence for the
  /// refusal's code, the generic one for a code it has none for or for a
  /// request that got no answer, and how long to wait when it was refused for
  /// asking too often.
  FormMessage refusal(Object error) {
    final refused = error is CanopyException ? error : null;

    if (refused != null && refused.status == 429) {
      final seconds = refused.retryAfterSeconds ?? 60.0;
      final minutes = math.max(1, (seconds / 60).ceil());

      return FormMessage(
        MessageTone.error,
        get(WordingKey.errorsTooManyAttemptsBody, {
          'minutes': WordValue.ofInt(minutes),
        }),
        title: get(WordingKey.errorsTooManyAttemptsTitle),
      );
    }

    final code = refused?.code;
    final sentence = code == null ? null : text.refusals[code];

    return FormMessage(
      MessageTone.error,
      sentence ?? get(WordingKey.commonGenericError),
    );
  }
}
