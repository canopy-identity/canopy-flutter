import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'resolved_theme.dart';
import 'stylesheet.dart';

/// What every block reads: the look, what has been typed, focus, and the
/// form's actions.
class BlockContext {
  /// A context with these parts.
  const BlockContext({
    required this.theme,
    required this.fields,
    required this.edit,
    required this.focus,
    required this.summaryFocus,
    required this.next,
    required this.focusChanged,
    required this.perform,
    required this.open,
  });

  /// The look.
  final ResolvedTheme theme;

  /// What has been typed.
  final FormFields fields;

  /// Types a value into a field.
  final void Function(FieldKey key, String value) edit;

  /// Each field's focus.
  final FormFocusNodes focus;

  /// The list of refused fields' focus, which it takes when a screen is
  /// drawn with it.
  final FocusNode summaryFocus;

  /// Each typed field's next field, which its keyboard's Return moves to, by
  /// the drawn order; `null` where Return submits.
  final Map<FieldBlock, FieldKey?> next;

  /// A field took or lost focus.
  final void Function(FieldKey key, {required bool focused}) focusChanged;

  /// Runs what a control does.
  final void Function(FormAction action) perform;

  /// Opens a web address in the browser, as a link in a label does.
  final void Function(String url) open;
}

/// Each field's focus, made the first time it is asked for and kept for as
/// long as the screen is drawn: one for each field and the form it submits,
/// as a screen may draw the same field in two of its forms.
class FormFocusNodes {
  final Map<(FieldKey, FormAction?), FocusNode> _made = {};

  /// The focus of the field [key] in the form that [submit]s.
  FocusNode node(FieldKey key, FormAction? submit) =>
      _made.putIfAbsent((key, submit), () => FocusNode(debugLabel: '$key'));

  /// The focus of the field [key] drawn first, or `null` while none is
  /// drawn.
  FocusNode? operator [](FieldKey key) {
    final drawn = [
      for (final MapEntry(key: (made, _), :value) in _made.entries)
        if (made == key && value.context != null) value,
    ];

    return drawn.firstOrNull;
  }

  /// Lets every focus go.
  void dispose() {
    for (final node in _made.values) {
      node.dispose();
    }

    _made.clear();
  }
}

/// A size in CSS pixels at the reader's text scale: what Dynamic Type and
/// Android's font scale both enlarge, for the controls that hold text.
double scaled(BuildContext context, double size) =>
    MediaQuery.textScalerOf(context).scale(size);

/// The space between a text of size [above] and the one of size [below] under
/// it, for the CSS [lineHeight] both have: half of what each one's line height
/// adds, which a text takes only between its own lines ([Sheet.textHeight]).
double lineSpacing(
  BuildContext context, {
  required double above,
  required double below,
  required double lineHeight,
}) => scaled(
  context,
  (above + below) / 2 * math.max(0, lineHeight - Sheet.naturalLineHeight),
);

/// Each drawn field's next field, which its keyboard's Return moves to: the
/// next field drawn that submits the same way, as the web form's Enter stays
/// within one form. A field with none submits instead.
Map<FieldBlock, FieldKey?> nextFields(List<Block> blocks) {
  final drawn = drawnFields(blocks);

  return {
    for (final (index, field) in drawn.indexed)
      field: drawn
          .skip(index + 1)
          .where((it) => it.submit == field.submit)
          .firstOrNull
          ?.key,
  };
}

/// The fields a person types into on one line, in the order drawn: every
/// text and code field but one that only shows a value, the sign-up fields
/// that take a line or a number (both halves of a pair among them), and
/// those inside open disclosures and groups.
List<FieldBlock> drawnFields(List<Block> blocks) => [
  for (final block in blocks)
    ...switch (block) {
      FieldBlock(:final readOnly, :final code) =>
        readOnly && !code ? const <FieldBlock>[] : [block],
      SignupFieldBlock() => [if (typedOnOneLine(block)) block.asField],
      PairBlock(:final start, :final end) => [
        for (final half in [start, end])
          if (typedOnOneLine(half)) half.asField,
      ],
      DisclosureBlock(:final isOpen, :final blocks) =>
        isOpen ? drawnFields(blocks) : const <FieldBlock>[],
      GroupBlock(:final blocks) => drawnFields(blocks),
      _ => const <FieldBlock>[],
    },
];

/// Whether a sign-up field is typed into on one line, where Return moves on.
bool typedOnOneLine(SignupFieldBlock block) =>
    block.control == PlainControl.text || block.control == PlainControl.number;

/// A sign-up field that takes a line, a number or several lines, as the
/// field it is drawn as.
extension SignupFieldAsField on SignupFieldBlock {
  /// The field this is drawn as.
  FieldBlock get asField => FieldBlock(
    key: key,
    role: role,
    label: label,
    hint: hint,
    note: note,
    error: error,
    optional: optional,
    readOnly: readOnly,
    disabled: disabled,
    maxLength: maxLength,
    locked: locked,
    submit: submit,
    accessibilityLabel: accessibilityLabel,
    accessibilityHint: accessibilityHint,
  );
}
