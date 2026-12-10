import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'field_views.dart';
import 'form_fields.dart';
import 'form_menu.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'signup_fields.dart';
import 'stylesheet.dart';

/// One of the Environment's sign-up fields, drawn as its control: a line or
/// a number as a text field, several lines, a dropdown or a checkbox.
class SignupFieldView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const SignupFieldView(this.block, this.blockContext, {super.key});

  /// The field.
  final SignupFieldBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) => switch (block.control) {
    PlainControl.text || PlainControl.number => FieldView(
      block.asField,
      blockContext,
      count: block.count,
      shown: _shown,
    ),
    PlainControl.longText => FieldView(
      block.asField,
      blockContext,
      count: block.count,
      longText: true,
      shown: _shown,
    ),
    final DropdownControl control => ChoiceView(block, control, blockContext),
    PlainControl.checkbox => CheckboxView(block, blockContext),
  };

  /// What a read-only field shows: its answer, never what is typed.
  String? get _shown => block.readOnly ? block.shown ?? '' : null;
}

/// Two fields side by side (`.hp-pair`), one under the other where the
/// theme's compact layout draws them in one column.
class PairView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const PairView(this.block, this.blockContext, {super.key});

  /// The pair.
  final PairBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    final start = SignupFieldView(block.start, blockContext);
    final end = SignupFieldView(block.end, blockContext);

    if (theme.fieldPairColumns < theme.metrics.fields.pairColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          start,
          SizedBox(height: theme.metrics.spacing.fieldGap),
          end,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: start),
        SizedBox(width: theme.metrics.fields.pairGap),
        Expanded(child: end),
      ],
    );
  }
}

/// A dropdown in a field's frame (`selectField`): the choice made, or the
/// placeholder in the muted color, with the chevron on the end side.
/// Pressing it lists the choices in the form's own menu, from its start edge
/// and as wide as it.
class ChoiceView extends StatefulWidget {
  /// [block], a dropdown of [control], drawn in [blockContext].
  const ChoiceView(this.block, this.control, this.blockContext, {super.key});

  /// The field.
  final SignupFieldBlock block;

  /// Its choices.
  final DropdownControl control;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  State<ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends State<ChoiceView> {
  final OverlayPortalController _menu = OverlayPortalController();
  bool _focused = false;

  void _open() {
    if (!widget.block.disabled) {
      setState(_menu.show);
    }
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final control = widget.control;
    final blockContext = widget.blockContext;
    final theme = blockContext.theme;
    final fields = theme.metrics.fields;
    final value = blockContext.fields[block.key];
    final chosen = control.choices.where((it) => it.value == value).firstOrNull;
    final shown = chosen?.label ?? control.placeholder;
    final node = blockContext.focus.node(block.key, block.submit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabelLine(theme, block.label, optional: block.optional),
        if (block.hint case final hint?)
          Padding(
            padding: EdgeInsets.only(top: fields.hintGap),
            child: HintText(theme, hint),
          ),
        Padding(
          padding: EdgeInsets.only(top: fields.labelGap),
          child: FormMenu(
            theme: theme,
            title: block.label,
            items: [
              for (final choice in control.choices) FormMenuItem(choice.label),
            ],
            edge: FormMenuEdge.start,
            matchWidth: true,
            controller: _menu,
            dismissed: () => setState(() {}),
            chosen: (index) {
              setState(() {});
              blockContext.edit(block.key, control.choices[index].value);
            },
            child: Focus(
              focusNode: node,
              onFocusChange: (focused) {
                setState(() => _focused = focused);

                if (focused) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      context.findRenderObject()?.showOnScreen(
                        duration: Sheet.intoView,
                      );
                    }
                  });
                }
              },
              child: Semantics(
                container: true,
                button: true,
                expanded: _menu.isShowing,
                enabled: !block.disabled,
                label: block.accessibilityLabel,
                value: shown,
                hint: block.error ?? block.accessibilityHint,
                validationResult: block.error == null
                    ? SemanticsValidationResult.none
                    : SemanticsValidationResult.invalid,
                onTap: block.disabled ? null : _open,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: block.disabled ? null : _open,
                  child: FieldBox(
                    theme,
                    focused: _focused || _menu.isShowing,
                    refused: block.error != null,
                    readOnly: false,
                    minHeight: fields.height,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: fields.paddingInline,
                        vertical: fields.paddingBlock,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              shown,
                              maxLines: SheetField.choiceLines,
                              overflow: TextOverflow.ellipsis,
                              style: theme.body(
                                fields.fontSize,
                                chosen == null
                                    ? theme.colors.textMuted
                                    : theme.colors.text,
                                lineHeight: Sheet.naturalLineHeight,
                              ),
                            ),
                          ),
                          SizedBox(width: fields.paddingInline),
                          StrokedMark(
                            FormIcons.chevronDown,
                            size: scaled(context, SheetField.chevronSize),
                            color: theme.colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (block.error case final error?) FieldErrorLine(theme, error),
        if (block.note case final note?)
          Padding(
            padding: EdgeInsets.only(top: fields.hintGap),
            child: HintText(theme, note),
          ),
      ],
    );
  }
}

/// A box to tick and its label, as the web form's `checkbox` draws it: the
/// box on the start side, the label beside it with `[words](https://address)`
/// drawn as links, the word that says it may be left unticked, the hint
/// under the label, and the refusal in a red panel around it all
/// (`.hp-check-wrap--error`).
class CheckboxView extends StatefulWidget {
  /// [block] drawn in [blockContext].
  const CheckboxView(this.block, this.blockContext, {super.key});

  /// The field.
  final SignupFieldBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  State<CheckboxView> createState() => _CheckboxViewState();
}

class _CheckboxViewState extends State<CheckboxView> {
  final List<TapGestureRecognizer> _links = [];

  @override
  void dispose() {
    _disposeLinks();
    super.dispose();
  }

  void _disposeLinks() {
    for (final link in _links) {
      link.dispose();
    }

    _links.clear();
  }

  /// The label's words, any `[words](https://address)` as a link that opens
  /// in the browser, and the word that says it may be left unticked.
  InlineSpan _label(ResolvedTheme theme) {
    _disposeLinks();

    final block = widget.block;
    final label = block.label;
    final colors = theme.colors;
    final spans = <InlineSpan>[];
    var from = 0;

    for (final match in labelLink.allMatches(label)) {
      spans.add(TextSpan(text: label.substring(from, match.start)));

      final address = match.group(2)!;

      if (opensLink(address)) {
        final tap = TapGestureRecognizer()
          ..onTap = () => widget.blockContext.open(address);

        _links.add(tap);
        spans.add(
          TextSpan(
            text: match.group(1),
            recognizer: tap,
            style: TextStyle(
              color: colors.link,
              fontWeight: ResolvedTheme.weightOf(SheetWeight.semibold),
              decoration: TextDecoration.underline,
              decorationColor: colors.link,
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: match.group(0)));
      }

      from = match.end;
    }

    spans.add(TextSpan(text: label.substring(from)));

    if (block.optional case final optional?) {
      spans.add(
        TextSpan(
          text: ' $optional',
          style: TextStyle(color: colors.textMuted),
        ),
      );
    }

    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final blockContext = widget.blockContext;
    final theme = blockContext.theme;
    final checkbox = theme.metrics.checkbox;
    final colors = theme.colors;
    final checked = block.readOnly
        ? block.shown == FormFields.ticked
        : blockContext.fields.checked(block.key);
    final refused = block.error != null;
    final inactive = block.disabled || block.readOnly;
    void toggle() {
      if (!inactive) {
        blockContext.edit(block.key, checked ? '' : FormFields.ticked);
      }
    }

    final box = scaled(context, checkbox.size);
    final label = Text.rich(
      _label(theme),
      style: theme.body(checkbox.fontSize, colors.text),
    );
    final node = blockContext.focus.node(block.key, block.submit);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          checked: checked,
          enabled: !inactive,
          label: block.accessibilityLabel,
          hint: block.error ?? block.accessibilityHint,
          validationResult: refused
              ? SemanticsValidationResult.invalid
              : SemanticsValidationResult.none,
          onTap: inactive ? null : toggle,
          child: Focus(
            focusNode: node,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: inactive ? null : toggle,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: SheetCheckbox.lift),
                    child: _CheckBoxMark(theme, checked: checked, size: box),
                  ),
                  SizedBox(width: checkbox.gap),
                  // The box is named by its label; a link in the label stays
                  // reachable on its own.
                  Expanded(
                    child: _links.isEmpty
                        ? ExcludeSemantics(child: label)
                        : label,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (block.hint case final hint?)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: SheetCheckbox.hintGap,
              start: box + checkbox.gap,
            ),
            child: HintText(theme, hint),
          ),
        if (block.error case final error?) FieldErrorLine(theme, error),
        if (block.locked case final locked?)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: theme.metrics.fields.hintGap,
              start: SheetLocked.checkboxInset,
            ),
            child: LockedLine(theme, locked),
          ),
      ],
    );

    return Opacity(
      opacity: block.disabled && block.locked == null
          ? SheetButton.disabledOpacity
          : Sheet.opaque,
      child: refused
          ? Container(
              padding: const EdgeInsets.all(SheetCheckbox.errorPadding),
              decoration: BoxDecoration(
                color: colors.red.tint,
                borderRadius: BorderRadius.circular(theme.radius.control),
                border: Border.all(color: colors.error, width: Sheet.hairline),
              ),
              child: content,
            )
          : content,
    );
  }
}

/// The box itself, as the browser draws a checkbox the stylesheet colours
/// (`.hp-check input{accent-color}`): an edge in the field border's color,
/// filled in the link color with a tick while ticked.
class _CheckBoxMark extends StatelessWidget {
  const _CheckBoxMark(this.theme, {required this.checked, required this.size});

  final ResolvedTheme theme;
  final bool checked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final radius = BorderRadius.circular(SheetCheckbox.radius);

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: checked
            ? BoxDecoration(color: colors.link, borderRadius: radius)
            : BoxDecoration(
                color: colors.fieldBackground,
                borderRadius: radius,
                border: Border.all(
                  color: colors.fieldBorder,
                  width: SheetCheckbox.edge,
                ),
              ),
        child: checked
            ? StrokedMark(FormIcons.tick, size: size, color: colors.buttonText)
            : null,
      ),
    );
  }
}

/// Read-only label and value rows, such as what an invitation offers, as
/// `.hp-sum` draws them: a panel on the second surface, a rule between rows,
/// the term muted in a column of its own and the value in the text color. On
/// a narrow screen (`@media(max-width:420px)`) the value stands under its
/// term.
class SummaryView extends StatelessWidget {
  /// [block] in [theme].
  const SummaryView(this.theme, this.block, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The rows.
  final SummaryBlock block;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final stacked = theme.width < SheetSummary.stackBelow;
    final term = theme.body(SheetSummary.termFontSize, colors.textMuted);
    final value = theme.body(
      SheetSummary.fontSize,
      colors.text,
      weight: SheetWeight.semibold,
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: block.accessibilityLabel,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: SheetSummary.paddingInline,
          vertical: SheetSummary.paddingBlock,
        ),
        decoration: BoxDecoration(
          color: colors.surface2,
          borderRadius: BorderRadius.circular(theme.radius.panel),
          border: Border.all(color: colors.line, width: Sheet.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, item) in block.items.indexed)
              MergeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: SheetSummary.rowPadding,
                  ),
                  decoration: index == 0
                      ? null
                      : BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: colors.line,
                              width: Sheet.hairline,
                            ),
                          ),
                        ),
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.term, style: term),
                            const SizedBox(height: SheetSummary.stackedGap),
                            Text(item.value, style: value),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: scaled(context, SheetSummary.termWidth),
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  top: SheetSummary.termLift,
                                ),
                                child: Text(item.term, style: term),
                              ),
                            ),
                            const SizedBox(width: SheetSummary.columnGap),
                            Expanded(child: Text(item.value, style: value)),
                          ],
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
