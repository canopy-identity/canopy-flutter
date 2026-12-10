import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'form_value.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'wording_key.dart';
import 'words.dart';

/// Why an input stops an action before anything is sent.
enum InputProblem {
  /// Nothing was typed.
  required,

  /// What was typed is not an address.
  format,
}

/// An input that stopped an action, as the browser's own checks stop a form.
class InvalidInput extends FormValue {
  /// The field [key] stopped [action] for [problem].
  const InvalidInput(this.key, this.problem, this.action);

  /// The field.
  final FieldKey key;

  /// What is wrong with it.
  final InputProblem problem;

  /// The action it stopped.
  final FormAction action;

  @override
  List<Object?> get props => [key, problem, action];

  @override
  String toString() => 'InvalidInput($key, ${problem.name}, $action)';
}

/// What one field must hold before its action is sent: something, and an
/// address where it takes one.
class InputRule extends FormValue {
  /// The field [key] holding [value].
  const InputRule(
    this.key,
    this.value, {
    this.required = true,
    this.email = false,
  });

  /// The field.
  final FieldKey key;

  /// What it holds.
  final String value;

  /// It must hold something.
  final bool required;

  /// It must hold an address.
  final bool email;

  /// What is wrong with the value, as the browser's `required` and
  /// `type=email` checks find it, or `null`.
  InputProblem? get problem {
    final checked = email ? value.trim() : value;

    if (checked.isEmpty) {
      return required ? InputProblem.required : null;
    }

    if (!email) {
      return null;
    }

    final parts = checked.split('@');
    final spaced = checked.contains(RegExp(r'\s'));

    if (parts.length >= 2 &&
        parts.first.isNotEmpty &&
        parts.last.isNotEmpty &&
        !spaced) {
      return null;
    }

    return InputProblem.format;
  }

  /// The inputs among [rules] that stop [action].
  static List<InvalidInput> check(List<InputRule> rules, FormAction action) => [
    for (final rule in rules)
      if (rule.problem case final problem?)
        InvalidInput(rule.key, problem, action),
  ];

  @override
  List<Object?> get props => [key, value, required, email];

  @override
  String toString() => 'InputRule($key, required: $required, email: $email)';
}

/// The checks the fields drawn for [action] ask for, in the order drawn,
/// those inside a disclosure or a pair included: each one the action submits,
/// required unless it is optional or read-only, and an address where it takes
/// one. A box counts as filled only when ticked.
List<InputRule> inputRules(
  ScreenContent content,
  FormAction action,
  FormFields fields,
) => [
  for (final block in content.blocks)
    ?switch (block) {
      FieldBlock() => _fieldRule(block, action, fields),
      SignupFieldBlock() => _signupRule(block, action, fields),
      _ => null,
    },
];

InputRule? _fieldRule(FieldBlock field, FormAction action, FormFields fields) =>
    field.submit != action
    ? null
    : InputRule(
        field.key,
        fields[field.key],
        required: field.optional == null && !field.readOnly,
        email: field.role.isAddress,
      );

InputRule? _signupRule(
  SignupFieldBlock field,
  FormAction action,
  FormFields fields,
) {
  if (field.submit != action) {
    return null;
  }

  final value = field.control == PlainControl.checkbox
      ? (fields.checked(field.key) ? FormFields.ticked : '')
      : fields[field.key];

  return InputRule(
    field.key,
    value,
    required: field.required && !field.readOnly,
  );
}

/// [content] with each field [invalid] names showing why, in [words], and
/// focus on the first.
ScreenContent marked(
  Words words,
  ScreenContent content,
  List<InvalidInput> invalid,
) {
  if (invalid.isEmpty) {
    return content;
  }

  return content.copyWith(
    sections: [
      for (final section in content.sections)
        [for (final block in section) _mark(words, block, invalid)],
    ],
    focus: FieldFocus(invalid.first.key),
  );
}

Block _mark(Words words, Block block, List<InvalidInput> invalid) =>
    switch (block) {
      FieldBlock() => _markField(words, block, invalid),
      SignupFieldBlock() => _markSignupField(words, block, invalid),
      PairBlock() => PairBlock(
        _markSignupField(words, block.start, invalid),
        _markSignupField(words, block.end, invalid),
      ),
      DisclosureBlock() => block.withBlocks([
        for (final inner in block.blocks) _mark(words, inner, invalid),
      ]),
      GroupBlock() => GroupBlock([
        for (final inner in block.blocks) _mark(words, inner, invalid),
      ], ruled: block.ruled),
      FieldsetBlock() => FieldsetBlock(block.legend, [
        for (final inner in block.blocks) _mark(words, inner, invalid),
      ]),
      BodyBlock() => BodyBlock([
        for (final inner in block.blocks) _mark(words, inner, invalid),
      ]),
      SectionBlock() => SectionBlock(
        title: block.title,
        detail: block.detail,
        icon: block.icon,
        badge: block.badge,
        blocks: [
          for (final inner in block.blocks) _mark(words, inner, invalid),
        ],
      ),
      _ => block,
    };

FieldBlock _markField(
  Words words,
  FieldBlock field,
  List<InvalidInput> invalid,
) {
  if (field.error != null || field.readOnly) {
    return field;
  }

  InputProblem? found;

  for (final input in invalid) {
    if (input.key == field.key &&
        (field.submit == null || field.submit == input.action)) {
      found = input.problem;

      break;
    }
  }

  if (found == null) {
    return field;
  }

  final error = words.get(
    found == InputProblem.format
        ? WordingKey.fieldsFormat
        : WordingKey.fieldsRequired,
  );

  return field.copyWith(
    error: error,
    accessibilityHint: Screens.described([error, field.hint, field.note]),
  );
}

SignupFieldBlock _markSignupField(
  Words words,
  SignupFieldBlock field,
  List<InvalidInput> invalid,
) {
  if (field.error != null || field.readOnly) {
    return field;
  }

  InputProblem? found;

  for (final input in invalid) {
    if (input.key == field.key) {
      found = input.problem;

      break;
    }
  }

  if (found == null) {
    return field;
  }

  final error = words.get(switch (field.control) {
    _ when found == InputProblem.format => WordingKey.fieldsFormat,
    PlainControl.checkbox => WordingKey.fieldsRequiredCheck,
    DropdownControl() => WordingKey.fieldsRequiredChoice,
    _ => WordingKey.fieldsRequired,
  });
  // The range is what an error stands beside, so it is not said under the
  // field too.
  final note = field.control == PlainControl.number ? null : field.note;

  return field.copyWith(
    error: error,
    note: note,
    accessibilityHint: Screens.described([error, field.hint, note]),
  );
}
