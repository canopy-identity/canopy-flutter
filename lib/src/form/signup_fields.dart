import '../direct_api_types.dart';
import '../direct_types.dart';
import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'form_value.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'wording_key.dart';
import 'words.dart';

/// A sign-up field as the form's language reads it: a field of the
/// Environment's own with the wording its text holds for that language
/// (`signupFields.<key>.*`), and the field's own where it holds none.
class LocalizedField extends FormValue {
  /// A field with these parts.
  const LocalizedField({
    required this.key,
    required this.type,
    required this.required,
    required this.personCanSee,
    this.personCanEdit = true,
    required this.maxLength,
    required this.min,
    required this.max,
    required this.label,
    required this.helpText,
    required this.patternMessage,
    required this.choices,
  });

  /// A name as the profile asks it: required only where the Environment's
  /// [list] holds it so.
  factory LocalizedField.name(String key, List<CanopySignupField> list) =>
      LocalizedField(
        key: key,
        type: CanopySignupFieldType.builtIn,
        required: list.any((field) => field.key == key && field.required),
        personCanSee: true,
        maxLength: null,
        min: null,
        max: null,
        label: '',
        helpText: null,
        patternMessage: null,
        choices: const [],
      );

  /// [field] in the language [words] holds.
  factory LocalizedField.of(CanopySignupField field, Words words) {
    final prefix = 'signupFields.${field.key}';
    String own(String key, String fallback) =>
        words.text.texts['$prefix.$key'] ?? fallback;
    final builtIn = field.type == CanopySignupFieldType.builtIn;
    final helpText = field.helpText;
    final patternMessage = field.patternMessage;

    return LocalizedField(
      key: field.key,
      type: field.type,
      required: field.required,
      personCanSee: field.personCanSee ?? false,
      personCanEdit: field.personCanEdit ?? false,
      maxLength: field.maxLength,
      min: field.min,
      max: field.max,
      label: builtIn
          ? field.label ?? ''
          : own('label', field.label ?? field.key),
      helpText: builtIn || helpText == null
          ? helpText
          : own('helpText', helpText),
      patternMessage: builtIn || patternMessage == null
          ? patternMessage
          : own('patternMessage', patternMessage),
      choices: builtIn
          ? const []
          : [
              for (final choice
                  in field.choices ?? const <CanopySignupFieldChoice>[])
                ChoiceOption(
                  choice.value,
                  own('choices.${choice.value}', choice.label),
                ),
            ],
    );
  }

  /// The field's key.
  final String key;

  /// What the field is.
  final CanopySignupFieldType type;

  /// The person must answer.
  final bool required;

  /// The person is asked it.
  final bool personCanSee;

  /// The person may change their answer once given.
  final bool personCanEdit;

  /// The longest answer it takes.
  final int? maxLength;

  /// The lowest number it takes.
  final double? min;

  /// The highest number it takes.
  final double? max;

  /// What the person reads above it.
  final String label;

  /// The line under it.
  final String? helpText;

  /// What a pattern refusal says.
  final String? patternMessage;

  /// A dropdown's choices.
  final List<ChoiceOption> choices;

  /// A first or last name.
  bool get isBuiltIn => type == CanopySignupFieldType.builtIn;

  /// Whether the person sees the field: every name, and an own field the
  /// Environment shows.
  bool get visible => isBuiltIn || personCanSee;

  @override
  List<Object?> get props => [
    key,
    type,
    required,
    personCanSee,
    personCanEdit,
    maxLength,
    min,
    max,
    label,
    helpText,
    patternMessage,
    choices,
  ];
}

/// The fields a form asks, described: each block in the list's order, the
/// list of refused fields when more than one was refused, and what takes
/// focus.
class AskedFields extends FormValue {
  /// The fields asked.
  const AskedFields({
    required this.blocks,
    required this.summary,
    required this.refused,
    this.refusedItems = const [],
    required this.stray,
    required this.opening,
  });

  /// The fields, the page's own email and password where the list places
  /// them, and the two names side by side where one follows the other.
  final List<Block> blocks;

  /// The list of refused fields, which goes first in the form.
  final ErrorSummaryBlock? summary;

  /// The refused fields, in the list's order.
  final List<FieldKey> refused;

  /// The refused fields as the list of them names each.
  final List<ErrorSummaryItem> refusedItems;

  /// A refusal named a field this form does not draw.
  final bool stray;

  /// The first field that takes typing, which the form opens on.
  final FieldKey? opening;

  /// What takes focus: the list of refused fields, else the first refused,
  /// else the opening.
  FocusTarget? get focus {
    if (summary != null) {
      return const ErrorSummaryFocus();
    }

    final first = refused.firstOrNull ?? opening;

    return first == null ? null : FieldFocus(first);
  }

  @override
  List<Object?> get props => [
    blocks,
    summary,
    refused,
    refusedItems,
    stray,
    opening,
  ];
}

/// How a form asks the Environment's sign-up fields.
extension SignupFields on Describing {
  /// The sign-up fields in [list] a form asks, in the form's language, with
  /// each refused field's error beside it.
  ///
  /// [first] and [last] are what the form calls the names; [email],
  /// [password] and [confirm] are the page's own fields, drawn where the list
  /// places them (the confirmation after the password); [submit] is the
  /// action of the form the fields are in, which checks them.
  AskedFields askFields(
    List<CanopySignupField> list,
    List<CanopySignupFieldProblem> problems,
    String first,
    String last, {
    required FieldBlock? email,
    required FieldBlock? password,
    FieldBlock? confirm,
    required FormAction submit,
  }) => askLocalized(
    [for (final field in list) LocalizedField.of(field, words)],
    problems,
    first,
    last,
    email: email,
    password: password,
    confirm: confirm,
    submit: submit,
  );

  /// The fields of [localized] a form asks, as [askFields] draws them.
  ///
  /// With [locked], the line under a field the person sees and may not
  /// change, such a field is drawn read-only, showing its answer in
  /// [values], by key, as the controls hold them. [nameMaxLength] is the most
  /// characters a name takes.
  AskedFields askLocalized(
    List<LocalizedField> localized,
    List<CanopySignupFieldProblem> problems,
    String first,
    String last, {
    FieldBlock? email,
    FieldBlock? password,
    FieldBlock? confirm,
    FormAction? submit,
    String? locked,
    Map<String, String> values = const {},
    int? nameMaxLength,
  }) {
    final errors = <String, String>{};

    for (final problem in problems) {
      final asked = localized
          .where(
            (it) =>
                it.key == problem.key &&
                it.key != 'email' &&
                it.key != 'password' &&
                it.visible,
          )
          .firstOrNull;

      if (asked == null) {
        continue;
      }

      errors.putIfAbsent(asked.key, () => signupProblemText(asked, problem));
    }

    final drawn = <(String, Block)>[];
    final refused = <ErrorSummaryItem>[];
    FieldKey? opening;

    for (final asked in localized) {
      if (asked.key == 'email' || asked.key == 'password') {
        final own = asked.key == 'email' ? email : password;

        if (own != null) {
          drawn.add((asked.key, own));

          if (!own.readOnly) {
            opening ??= own.key;
          }
        }

        if (asked.key == 'password' && password != null && confirm != null) {
          drawn.add(('confirm_password', confirm));
        }

        continue;
      }

      if (!asked.visible) {
        continue;
      }

      var made = _control(asked, errors[asked.key], first, last, submit);

      if (asked.isBuiltIn) {
        made = made.copyWith(maxLength: nameMaxLength);
      } else if (locked != null && !asked.personCanEdit) {
        made = _lockedControl(made, asked, values[asked.key] ?? '', locked);
      }

      drawn.add((asked.key, made));

      if (made.control != PlainControl.checkbox && !made.readOnly) {
        opening ??= made.key;
      }

      if (errors.containsKey(asked.key)) {
        refused.add(
          ErrorSummaryItem(
            made.control == PlainControl.checkbox
                ? labelText(made.label)
                : made.label,
            made.key,
          ),
        );
      }
    }

    return AskedFields(
      blocks: _paired(drawn),
      summary: refused.length > 1
          ? ErrorSummaryBlock(t(WordingKey.fieldsSummary), refused)
          : null,
      refused: [for (final item in refused) item.field],
      refusedItems: refused,
      stray: problems.any((it) => !errors.containsKey(it.key)),
      opening: opening,
    );
  }

  /// A field the person sees and may not change: its answer read-only, with
  /// the line saying who may change it, required of nobody; a choice shows
  /// as the words it is offered under.
  SignupFieldBlock _lockedControl(
    SignupFieldBlock made,
    LocalizedField asked,
    String value,
    String locked,
  ) {
    final dropdown = made.control is DropdownControl;
    final held = made.copyWith(
      readOnly: true,
      locked: locked,
      optional: null,
      required: false,
      error: null,
      count: null,
      note: null,
      shown: dropdown
          ? asked.choices
                    .where((choice) => choice.value == value)
                    .firstOrNull
                    ?.label ??
                value
          : value,
      accessibilityLabel: asked.type == CanopySignupFieldType.checkbox
          ? labelText(asked.label)
          : asked.label,
      accessibilityHint: Screens.described([asked.helpText, locked]),
    );

    // A choice shows as words in a field, as the web form draws it
    // read-only.
    return dropdown
        ? held.copyWith(control: PlainControl.text, role: FieldRole.text)
        : held;
  }

  /// A name read-only, as the profile shows a name the person may not
  /// change.
  SignupFieldBlock readOnlyName(FieldKey key, String label, String value) =>
      SignupFieldBlock(
        key: key,
        role: key == FieldName.firstName
            ? FieldRole.givenName
            : FieldRole.familyName,
        control: PlainControl.text,
        label: label,
        required: false,
        readOnly: true,
        shown: value,
        accessibilityLabel: label,
      );

  /// One field as the control its type takes; a name as a text field.
  SignupFieldBlock _control(
    LocalizedField asked,
    String? error,
    String first,
    String last,
    FormAction? submit,
  ) {
    final optional = asked.required ? null : t(WordingKey.commonOptional);

    if (asked.isBuiltIn) {
      final isFirst = asked.key == 'first_name';
      final label = isFirst ? first : last;

      return SignupFieldBlock(
        key: isFirst ? FieldName.firstName : FieldName.lastName,
        role: isFirst ? FieldRole.givenName : FieldRole.familyName,
        control: PlainControl.text,
        label: label,
        error: error,
        optional: optional,
        required: asked.required,
        disabled: activity != null,
        submit: submit,
        accessibilityLabel: Screens.spoken(label, optional),
        accessibilityHint: Screens.described([error]),
      );
    }

    final hint = asked.helpText;
    final maxLength = asked.maxLength;
    final count = maxLength == null
        ? null
        : CharacterCount(
            maxLength,
            t(WordingKey.fieldsLimit, {'max': WordValue.ofInt(maxLength)}),
          );
    final made = SignupFieldBlock(
      key: ProfileField(asked.key),
      role: FieldRole.text,
      control: PlainControl.text,
      label: asked.label,
      hint: hint,
      error: error,
      optional: optional,
      required: asked.required,
      disabled: activity != null,
      submit: submit,
      accessibilityLabel: Screens.spoken(asked.label, optional),
      accessibilityHint: Screens.described([error, hint]),
    );

    switch (asked.type) {
      case CanopySignupFieldType.checkbox:
        return made.copyWith(
          role: FieldRole.check,
          control: PlainControl.checkbox,
          accessibilityLabel: Screens.spoken(labelText(asked.label), optional),
        );
      case CanopySignupFieldType.dropdown:
        return made.copyWith(
          role: FieldRole.choice,
          control: DropdownControl(asked.choices, t(WordingKey.fieldsChoose)),
        );
      case CanopySignupFieldType.longText:
        return made.copyWith(
          role: FieldRole.longText,
          control: PlainControl.longText,
          count: count,
        );
      case CanopySignupFieldType.number:
        // The range is what the error says, so it is not said twice.
        final note = error == null ? signupRangeText(asked) : null;

        return made.copyWith(
          role: FieldRole.number,
          control: PlainControl.number,
          note: note,
          accessibilityHint: Screens.described([error, hint, note]),
        );
      default:
        return made.copyWith(count: count);
    }
  }

  /// What a refused field says beside it, each refusal code in its own
  /// words. A pattern the customer wrote a sentence for says theirs.
  String signupProblemText(
    LocalizedField asked,
    CanopySignupFieldProblem problem,
  ) {
    final custom = !asked.isBuiltIn;
    WordValue value(double number) => WordValue.of(formats.number(number));

    switch (problem.code) {
      case CanopySignupFieldProblemCode.required:
        if (asked.key == 'first_name') {
          return t(WordingKey.fieldsFirstNameRequired);
        }

        if (asked.key == 'last_name') {
          return t(WordingKey.fieldsLastNameRequired);
        }

        if (custom && asked.type == CanopySignupFieldType.dropdown) {
          return t(WordingKey.fieldsRequiredChoice);
        }

        if (custom && asked.type == CanopySignupFieldType.checkbox) {
          return t(WordingKey.fieldsRequiredCheck);
        }

        return t(WordingKey.fieldsRequired);
      case CanopySignupFieldProblemCode.tooLong:
        final max = problem.maxLength ?? (custom ? asked.maxLength : null) ?? 0;

        return t(WordingKey.fieldsTooLong, {'max': value(max.toDouble())});
      case CanopySignupFieldProblemCode.notANumber:
        return t(WordingKey.fieldsNotANumber);
      case CanopySignupFieldProblemCode.tooLow ||
          CanopySignupFieldProblemCode.tooHigh:
        final min = asked.min;
        final max = asked.max;

        if (custom && min != null && max != null) {
          return t(WordingKey.fieldsNumberBetween, {
            'min': value(min),
            'max': value(max),
          });
        }

        if (problem.code == CanopySignupFieldProblemCode.tooLow) {
          return t(WordingKey.fieldsNumberMin, {
            'min': value(problem.min ?? min ?? 0),
          });
        }

        return t(WordingKey.fieldsNumberMax, {
          'max': value(problem.max ?? max ?? 0),
        });
      case CanopySignupFieldProblemCode.notAChoice:
        return t(WordingKey.fieldsNotAChoice);
      case CanopySignupFieldProblemCode.notOneLine:
        return t(WordingKey.fieldsOneLine);
      case CanopySignupFieldProblemCode.pattern:
        return (custom ? asked.patternMessage : null) ??
            t(WordingKey.fieldsFormat);
      default:
        return t(WordingKey.fieldsFormat);
    }
  }

  /// The line under a number field that states its range, where it has one.
  String? signupRangeText(LocalizedField asked) {
    final min = asked.min;
    final max = asked.max;
    WordValue value(double number) => WordValue.of(formats.number(number));

    if (min != null && max != null) {
      return t(WordingKey.fieldsRangeBetween, {
        'min': value(min),
        'max': value(max),
      });
    }

    if (min != null) {
      return t(WordingKey.fieldsRangeMin, {'min': value(min)});
    }

    if (max != null) {
      return t(WordingKey.fieldsRangeMax, {'max': value(max)});
    }

    return null;
  }
}

/// The drawn fields, the two names sharing a row where one follows the other.
List<Block> _paired(List<(String, Block)> drawn) {
  const names = {'first_name', 'last_name'};
  final blocks = <Block>[];
  var index = 0;

  while (index < drawn.length) {
    final current = drawn[index];
    final next = index + 1 < drawn.length ? drawn[index + 1] : null;
    final start = current.$2;
    final end = next?.$2;

    if (names.contains(current.$1) &&
        names.contains(next?.$1) &&
        start is SignupFieldBlock &&
        end is SignupFieldBlock) {
      blocks.add(PairBlock(start, end));
      index += 2;

      continue;
    }

    blocks.add(current.$2);
    index += 1;
  }

  return blocks;
}

/// A `[words](https://address)` link in a checkbox's label.
final RegExp labelLink = RegExp(r'\[([^\[\]]+)]\(([^()\s]+)\)');

/// Whether a label link's address is one the form opens: an https one.
bool opensLink(String address) =>
    Uri.tryParse(address)?.scheme.toLowerCase() == 'https';

/// A checkbox's label as words alone, for wherever it is named rather than
/// drawn: each `[words](https://address)` as its words.
String labelText(String label) => label.replaceAllMapped(
  labelLink,
  (match) => opensLink(match.group(2) ?? '')
      ? match.group(1) ?? ''
      : match.group(0) ?? '',
);

final RegExp _number = RegExp(r'^-?\d+(\.\d+)?$');

/// The answers a form holds for the Environment's own fields the person
/// sees, as the API takes them: a box as ticked or not, text trimmed, a
/// number where the text reads as one (otherwise the text, for the API to
/// refuse with the field named), and nothing for text left empty.
Map<String, CanopySignupAnswer> signupAnswers(
  List<CanopySignupField> list,
  Map<String, String> typed,
) {
  final answers = <String, CanopySignupAnswer>{};

  for (final asked in list) {
    if (asked.type == CanopySignupFieldType.builtIn ||
        asked.personCanSee != true) {
      continue;
    }

    final value = typed[asked.key] ?? '';

    if (asked.type == CanopySignupFieldType.checkbox) {
      answers[asked.key] = CanopySignupFlag(value == FormFields.ticked);

      continue;
    }

    final text = value.trim();

    if (text.isEmpty) {
      continue;
    }

    final number = _number.hasMatch(text) ? double.tryParse(text) : null;

    answers[asked.key] =
        asked.type == CanopySignupFieldType.number && number != null
        ? CanopySignupNumber(number)
        : CanopySignupText(text.replaceAll('\r\n', '\n'));
  }

  return answers;
}
