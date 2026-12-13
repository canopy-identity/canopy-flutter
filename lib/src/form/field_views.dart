import 'dart:math' as math;
import 'dart:ui' show SemanticsValidationResult;

// The text field, its selection handles, its magnifier and its copy and paste
// menu are Material's (Cupertino's words name the menu's items on iOS): the
// widgets layer draws no handle, no magnifier and no menu on Android. The
// field, and the menu it opens in the app's overlay, supply the Material
// ancestor, theme and localizations they need.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart'
    show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'field_echo.dart';
import 'fields.dart';
import 'form_action.dart';
import 'link_views.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'save_bar_pin.dart';
import 'screen_content.dart';
import 'stylesheet.dart';

/// The keyboard, autofill and corrections a field's role asks for.
@immutable
class FieldInput {
  /// An input with these parts.
  const FieldInput(
    this.keyboard, {
    this.autofill = const [],
    this.capitalization = TextCapitalization.none,
    this.corrects = false,
    this.digitsOnly = false,
  });

  /// What a field in [role] takes.
  factory FieldInput.of(FieldRole role) => switch (role) {
    FieldRole.username => const FieldInput(
      TextInputType.emailAddress,
      autofill: [AutofillHints.username],
    ),
    FieldRole.email => const FieldInput(
      TextInputType.emailAddress,
      autofill: [AutofillHints.email],
    ),
    FieldRole.currentPassword => const FieldInput(
      TextInputType.visiblePassword,
      autofill: [AutofillHints.password],
    ),
    FieldRole.newPassword => const FieldInput(
      TextInputType.visiblePassword,
      autofill: [AutofillHints.newPassword],
    ),
    // A code is not a secret (`autocomplete="one-time-code"`,
    // `inputmode="numeric"`): the number pad, the code the system read from
    // a message offered above it, and only its digits taken from a paste.
    FieldRole.oneTimeCode => const FieldInput(
      TextInputType.number,
      autofill: [AutofillHints.oneTimeCode],
      digitsOnly: true,
    ),
    FieldRole.recoveryCode => const FieldInput(TextInputType.visiblePassword),
    FieldRole.givenName => const FieldInput(
      TextInputType.name,
      autofill: [AutofillHints.givenName],
      capitalization: TextCapitalization.words,
    ),
    FieldRole.familyName => const FieldInput(
      TextInputType.name,
      autofill: [AutofillHints.familyName],
      capitalization: TextCapitalization.words,
    ),
    FieldRole.longText => const FieldInput(
      TextInputType.multiline,
      capitalization: TextCapitalization.sentences,
      corrects: true,
    ),
    FieldRole.text || FieldRole.choice || FieldRole.check => const FieldInput(
      TextInputType.text,
      capitalization: TextCapitalization.sentences,
      corrects: true,
    ),
    // The decimal pad, as the native forms give it: a minus would turn
    // the iOS pad into the full keyboard.
    FieldRole.number => const FieldInput(
      TextInputType.numberWithOptions(decimal: true),
    ),
  };

  /// The keyboard.
  final TextInputType keyboard;

  /// What autofill offers it.
  final List<String> autofill;

  /// How the keyboard capitalizes.
  final TextCapitalization capitalization;

  /// The keyboard corrects and suggests.
  final bool corrects;

  /// Only digits are taken, typed or pasted.
  final bool digitsOnly;
}

/// A field, as `.hp-field` draws it: the label, the hint, the box, the
/// error, the note and the link under it. Addresses and codes are written
/// left to right in every language. A field that takes a most shows its
/// [count] in the box while focused or near the most, or, for [longText],
/// always under the box.
class FieldView extends StatefulWidget {
  /// [block], drawn in [blockContext].
  const FieldView(
    this.block,
    this.blockContext, {
    super.key,
    this.count,
    this.longText = false,
    this.shown,
  });

  /// The field.
  final FieldBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  /// The most characters it takes, counted.
  final CharacterCount? count;

  /// It takes several lines.
  final bool longText;

  /// What a read-only field shows in place of what is typed.
  final String? shown;

  /// What the field holds: what it shows, or what is typed.
  String get value => shown ?? blockContext.fields[block.key];

  @override
  State<FieldView> createState() => _FieldViewState();
}

class _FieldViewState extends State<FieldView> {
  late final TextEditingController _text = TextEditingController(
    text: widget.value,
  );
  final FieldEcho _echo = FieldEcho();
  bool _revealed = false;
  bool _focused = false;
  (double, Size, double)? _room;
  final GlobalKey _boxKey = GlobalKey();
  final GlobalKey _errorKey = GlobalKey();
  late FocusNode _node;
  SaveBarPin? _pinned;
  double _kept = 0;

  @override
  void initState() {
    super.initState();
    _node = _nodeOf(widget)..addListener(_focus);
    _focused = _node.hasFocus;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // The save bar pinning to the foot of the room, or leaving it, changes
    // the room the field shows in.
    final pinned = SaveBarPinScope.of(context);

    if (!identical(pinned, _pinned)) {
      _pinned?.removeListener(_keptChanged);
      _pinned = pinned?..addListener(_keptChanged);
      _kept = pinned?.kept ?? 0;
    }

    // The keyboard opening, the phone turning or the text size changing
    // moves the field: keep it in view above the keyboard.
    final room = (
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.sizeOf(context),
      MediaQuery.textScalerOf(context).scale(1),
    );

    if (room != _room) {
      _room = room;
      _keepInView();
    }
  }

  @override
  void didUpdateWidget(FieldView old) {
    super.didUpdateWidget(old);

    final node = _nodeOf(widget);

    if (!identical(node, _node)) {
      _node.removeListener(_focus);
      _node = node..addListener(_focus);
    }

    final value = widget.value;

    // Only what the model changed for a reason of its own is written into
    // the field, never an echo of what it sent.
    if (_echo.modelHolds(value, _text.text)) {
      _text.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }

    if (old.block.error != widget.block.error) {
      _keepInView();
    }
  }

  @override
  void dispose() {
    _node.removeListener(_focus);
    _pinned?.removeListener(_keptChanged);
    _text.dispose();
    super.dispose();
  }

  /// The room under the pinned save bar changed: scrolling past its place
  /// alone does not move the field.
  void _keptChanged() {
    final kept = _pinned?.kept ?? 0;

    if (kept != _kept) {
      _kept = kept;
      _keepInView();
    }
  }

  static FocusNode _nodeOf(FieldView view) =>
      view.blockContext.focus.node(view.block.key, view.block.submit);

  void _focus() {
    final focused = _node.hasFocus;

    if (focused == _focused) {
      return;
    }

    setState(() => _focused = focused);
    widget.blockContext.focusChanged(widget.block.key, focused: focused);
    _keepInView();
  }

  /// While the field has focus, it is kept in view above the keyboard, as
  /// much of it as fits, in this order: the whole field with the button
  /// that submits it when it is the form's last field, as the native form
  /// keeps it; the whole field, its label down to the link under it; the box
  /// and its error; the box alone.
  ///
  /// It runs a frame after the text field's own, which shows only the caret
  /// and would otherwise leave the label or the error out of view.
  void _keepInView() {
    if (!_node.hasFocus) {
      return;
    }

    final binding = WidgetsBinding.instance;

    binding.addPostFrameCallback((_) {
      if (!mounted || !_node.hasFocus) {
        return;
      }

      binding.addPostFrameCallback((_) => _reveal());
      binding.scheduleFrame();
    });
  }

  void _reveal() {
    if (!mounted || !_node.hasFocus) {
      return;
    }

    final field = context.findRenderObject();
    final scrollable = Scrollable.maybeOf(context);

    if (field is! RenderBox || !field.attached || !field.hasSize) {
      return;
    }

    if (scrollable == null || !scrollable.position.hasViewportDimension) {
      field.showOnScreen(duration: Sheet.intoView);

      return;
    }

    // The pinned save bar keeps the foot of the room, Save in reach there:
    // the field shows above it.
    final pinned = _pinned?.kept ?? 0;
    final room = math.max(0.0, scrollable.position.viewportDimension - pinned);
    final whole = Offset.zero & field.size;
    final box = _within(field, _boxKey);
    final error = _within(field, _errorKey);
    final submit = widget.block.submit;
    final last = widget.blockContext.next[widget.block] == null;
    final button = last && submit != null && pinned == 0
        ? _buttonFor(scrollable, field, submit)
        : null;
    final choices = [
      if (button != null) whole.expandToInclude(button),
      whole,
      if (box != null && error != null) box.expandToInclude(error),
      ?box,
    ];
    const margin = SheetField.revealMargin;
    Rect? shown;

    // The first that fits, with room around it where there is room for it.
    for (final rect in choices) {
      if (rect.height + 2 * margin <= room) {
        shown = Rect.fromLTRB(
          rect.left,
          rect.top - margin,
          rect.right,
          rect.bottom + margin,
        );

        break;
      }

      if (rect.height <= room) {
        shown = rect;

        break;
      }
    }

    // Where not even the box fits with its error, the box and as much under
    // it as there is room for.
    final top = box ?? whole;

    shown ??= Rect.fromLTWH(top.left, top.top, top.width, room);

    field.showOnScreen(
      rect: Rect.fromLTRB(
        shown.left,
        shown.top,
        shown.right,
        shown.bottom + pinned,
      ),
      duration: Sheet.intoView,
    );
  }

  /// Where the part drawn under [key] stands in [field], or `null` while it
  /// is not drawn.
  static Rect? _within(RenderBox field, GlobalKey key) {
    final part = key.currentContext?.findRenderObject();

    if (part is! RenderBox || !part.attached || !part.hasSize) {
      return null;
    }

    return (part.localToGlobal(Offset.zero) -
            field.localToGlobal(Offset.zero)) &
        part.size;
  }

  /// Where the button that runs [action] stands in [field], or `null` when
  /// the screen draws none.
  static Rect? _buttonFor(
    ScrollableState scrollable,
    RenderBox field,
    FormAction action,
  ) {
    RenderBox? found;

    void visit(Element element) {
      if (found != null) {
        return;
      }

      final widget = element.widget;

      if (widget is ButtonView && widget.block.action == action) {
        final drawn = element.findRenderObject();

        if (drawn is RenderBox && drawn.attached && drawn.hasSize) {
          found = drawn;
        }

        return;
      }

      element.visitChildren(visit);
    }

    scrollable.context.visitChildElements(visit);

    final button = found;

    if (button == null) {
      return null;
    }

    return (button.localToGlobal(Offset.zero) -
            field.localToGlobal(Offset.zero)) &
        button.size;
  }

  void _changed(String text) {
    _echo.sent(text);

    if (!widget.block.readOnly) {
      widget.blockContext.edit(widget.block.key, text);
    }
  }

  void _returned() {
    final next = widget.blockContext.next[widget.block];

    if (next != null) {
      widget.blockContext.focus.node(next, widget.block.submit).requestFocus();

      return;
    }

    final submit = widget.block.submit;

    if (submit != null) {
      widget.blockContext.perform(submit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final theme = widget.blockContext.theme;
    final fields = theme.metrics.fields;
    final colors = theme.colors;
    final input = FieldInput.of(block.role);
    final enabled = !block.disabled && !block.readOnly;
    final hidden = block.reveal != null && !_revealed;
    final leftToRight = block.role.isAddress || block.code;
    final next = widget.blockContext.next[block];
    final count = widget.count;
    final direction = Directionality.of(context);
    final length = _text.text.length;
    final countShown =
        count != null &&
        !widget.longText &&
        (_focused || length > count.max * SheetField.countShownFrom);
    final style = theme
        .body(
          fields.fontSize,
          block.readOnly ? colors.textSecondary : colors.text,
          lineHeight: widget.longText
              ? SheetField.longTextLineHeight
              : Sheet.naturalLineHeight,
          monospace: block.code,
        )
        .copyWith(
          letterSpacing: block.code
              ? fields.codeLetterSpacing * fields.fontSize
              : null,
        );
    // The field is heard by its name, with its refusal or its lines after
    // it; the placeholder is drawn, not heard.
    final field = MergeSemantics(
      child: Semantics(
        label: block.accessibilityLabel,
        hint: block.error ?? block.accessibilityHint,
        validationResult: block.error == null
            ? SemanticsValidationResult.none
            : SemanticsValidationResult.invalid,
        // The caret, the selection and its handles in the focus color,
        // never the app's own.
        child: _MaterialSupplied(
          dark: theme.dark,
          child: TextSelectionTheme(
            data: TextSelectionThemeData(
              cursorColor: colors.focus,
              selectionColor: colors.focus.withValues(
                alpha: SheetField.selectionOpacity,
              ),
              selectionHandleColor: colors.focus,
            ),
            child: TextField(
              controller: _text,
              focusNode: _node,
              enabled: enabled,
              readOnly: block.readOnly,
              obscureText: hidden,
              obscuringCharacter: passwordMask,
              keyboardType: input.keyboard,
              autofillHints: block.readOnly ? null : input.autofill,
              textCapitalization: input.capitalization,
              autocorrect: input.corrects,
              enableSuggestions: input.corrects,
              smartDashesType: input.corrects
                  ? SmartDashesType.enabled
                  : SmartDashesType.disabled,
              smartQuotesType: input.corrects
                  ? SmartQuotesType.enabled
                  : SmartQuotesType.disabled,
              inputFormatters: [
                if (input.digitsOnly) FilteringTextInputFormatter.digitsOnly,
                if (block.maxLength case final most?)
                  LengthLimitingTextInputFormatter(most),
              ],
              textInputAction: widget.longText
                  ? TextInputAction.newline
                  : next != null
                  ? TextInputAction.next
                  : TextInputAction.done,
              onChanged: _changed,
              // Return moves on or submits; the keyboard stays up while it
              // moves on.
              onEditingComplete: widget.longText ? null : () {},
              onSubmitted: widget.longText ? null : (_) => _returned(),
              minLines: widget.longText ? null : 1,
              maxLines: widget.longText ? null : 1,
              textDirection: leftToRight ? TextDirection.ltr : null,
              textAlign: TextAlign.start,
              style: style,
              cursorColor: colors.focus,
              // The copy and paste menu is drawn in the app's overlay, where
              // the app's localizations may name no Material or Cupertino
              // words (a CupertinoApp, a WidgetsApp, or an app on another
              // Material package): it is given them, and the form's reading
              // direction, as the field is.
              contextMenuBuilder: (_, editable) => Directionality(
                textDirection: direction,
                child: _MaterialSupplied(
                  dark: theme.dark,
                  child: AdaptiveTextSelectionToolbar.editableText(
                    editableTextState: editable,
                  ),
                ),
              ),
              decoration: const InputDecoration.collapsed(hintText: null)
                  .copyWith(isDense: true),
            ),
          ),
        ),
      ),
    );
    final placeholder = block.placeholder;
    final typed = placeholder == null
        ? field
        : Stack(
            alignment: leftToRight
                ? Alignment.centerLeft
                : AlignmentDirectional.centerStart,
            children: [
              if (length == 0)
                ExcludeSemantics(
                  child: Text(
                    placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    textDirection: leftToRight ? TextDirection.ltr : null,
                    style: style.copyWith(color: colors.textMuted),
                  ),
                ),
              field,
            ],
          );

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
          // A tap anywhere in the box focuses the field, as a native box does:
          // the text inside is one line high until more is typed. A tap on
          // the text or a button inside goes to them.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: enabled ? _node.requestFocus : null,
            child: FieldBox(
              theme,
              key: _boxKey,
              focused: _focused,
              refused: block.error != null,
              readOnly: block.readOnly,
              minHeight: widget.longText
                  ? SheetField.longTextMinHeight
                  : fields.height,
              child: Row(
                crossAxisAlignment: widget.longText
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: fields.paddingInline,
                        vertical: fields.paddingBlock,
                      ),
                      child: typed,
                    ),
                  ),
                  if (countShown)
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: fields.paddingInline,
                      ),
                      child: CharacterCountView(theme, count, length),
                    ),
                  if (block.reveal case final reveal?)
                    RevealButton(
                      theme,
                      reveal,
                      revealed: _revealed,
                      enabled: enabled,
                      toggle: () => setState(() => _revealed = !_revealed),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (block.error case final error?)
          FieldErrorLine(theme, error, key: _errorKey),
        if (widget.longText && count != null)
          Padding(
            padding: const EdgeInsets.only(top: SheetField.countGap),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: CharacterCountView(theme, count, length),
            ),
          ),
        if (block.note case final note?)
          Padding(
            padding: EdgeInsets.only(top: fields.hintGap),
            child: HintText(theme, note),
          ),
        if (block.locked case final locked?)
          Padding(
            padding: EdgeInsets.only(top: fields.hintGap),
            child: LockedLine(theme, locked),
          ),
        if (block.under case final under?)
          Padding(
            padding: const EdgeInsets.only(top: SheetField.underGap),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: LinkView(
                theme,
                under,
                widget.blockContext.perform,
                size: SheetField.underFontSize,
              ),
            ),
          ),
      ],
    );
  }
}

/// The Material ancestor, theme and localizations a Material text field
/// needs. The theme is Material's own, light or dark as the form is drawn,
/// never the app's, so nothing of the app's theme reaches the field; the
/// localizations are the app's, with English Material and Cupertino words for
/// the field's own menu where the app has none. The reading direction stays
/// the form's.
class _MaterialSupplied extends StatelessWidget {
  const _MaterialSupplied({required this.dark, required this.child});

  final bool dark;
  final Widget child;

  static final Map<(TargetPlatform, bool), ThemeData> _themes = {};

  /// Material's own theme for [platform], [dark] or light, made once.
  static ThemeData _theme(TargetPlatform platform, bool dark) =>
      _themes.putIfAbsent(
        (platform, dark),
        () => ThemeData(
          platform: platform,
          brightness: dark ? Brightness.dark : Brightness.light,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final material = Theme(
      data: _theme(defaultTargetPlatform, dark),
      child: Material(
        type: MaterialType.transparency,
        child: Directionality(textDirection: direction, child: child),
      ),
    );

    if (Localizations.maybeLocaleOf(context) == null) {
      return Localizations(
        locale: const Locale('en'),
        delegates: const [
          DefaultWidgetsLocalizations.delegate,
          DefaultMaterialLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
        ],
        child: material,
      );
    }

    final missesMaterial =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ==
        null;
    final missesCupertino =
        Localizations.of<CupertinoLocalizations>(
          context,
          CupertinoLocalizations,
        ) ==
        null;

    if (!missesMaterial && !missesCupertino) {
      return material;
    }

    return Localizations.override(
      context: context,
      delegates: [
        if (missesMaterial) DefaultMaterialLocalizations.delegate,
        if (missesCupertino) DefaultCupertinoLocalizations.delegate,
      ],
      child: material,
    );
  }
}

/// A field's label and, after it, the word that says it may be left empty
/// (`.hp-label`, `.hp-optional`). Screen readers hear it on the field.
class FieldLabelLine extends StatelessWidget {
  /// [label], then [optional] when it is.
  const FieldLabelLine(this.theme, this.label, {super.key, this.optional});

  /// The look.
  final ResolvedTheme theme;

  /// The label.
  final String label;

  /// The word that marks it optional, when it is.
  final String? optional;

  @override
  Widget build(BuildContext context) {
    final fields = theme.metrics.fields;

    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          text: label,
          children: [
            if (optional case final optional?)
              TextSpan(
                text: ' $optional',
                style: TextStyle(
                  color: theme.colors.textMuted,
                  fontWeight: ResolvedTheme.weightOf(SheetWeight.regular),
                ),
              ),
          ],
        ),
        style: theme.body(
          fields.labelFontSize,
          theme.colors.text,
          weight: fields.labelFontWeight,
        ),
      ),
    );
  }
}

/// A line of help in the muted color (`.hp-hint`), which the control it
/// belongs to reads.
class HintText extends StatelessWidget {
  /// [text] in [theme].
  const HintText(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// What it says.
  final String text;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      text,
      style: theme.body(
        theme.metrics.fields.hintFontSize,
        theme.colors.textMuted,
      ),
    ),
  );
}

/// The line under a field the person may not change, saying who may,
/// after the lock (`.hp-hint.hp-locked`).
class LockedLine extends StatelessWidget {
  /// [text] in [theme].
  const LockedLine(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// Who may change it.
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = theme.colors.textMuted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: SheetLocked.iconLift),
          child: StrokedMark(
            FormIcons.shapes(FormIcon.lock),
            size: scaled(context, SheetLocked.iconSize),
            color: color,
          ),
        ),
        const SizedBox(width: SheetLocked.gap),
        Expanded(
          child: Text(
            text,
            style: theme.body(theme.metrics.fields.hintFontSize, color),
          ),
        ),
      ],
    );
  }
}

/// How many characters are typed of the most a field takes (`.hp-count`), in
/// the refusal's color past it.
class CharacterCountView extends StatelessWidget {
  /// [length] of [count]'s most.
  const CharacterCountView(this.theme, this.count, this.length, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The most.
  final CharacterCount count;

  /// How many are typed.
  final int length;

  @override
  Widget build(BuildContext context) {
    final over = length > count.max;

    return ExcludeSemantics(
      child: Text(
        '$length/${count.max}',
        style: theme
            .body(
              SheetField.countFontSize,
              over ? theme.colors.error : theme.colors.textMuted,
              weight: over ? SheetWeight.semibold : SheetWeight.regular,
            )
            .copyWith(
              fontFeatures: const [FontFeature(SheetFonts.tabularFigures)],
            ),
      ),
    );
  }
}

/// Why a field is refused, with the error mark: `.hp-field-error`. Screen
/// readers hear it on the field.
class FieldErrorLine extends StatelessWidget {
  /// [text] in [theme].
  const FieldErrorLine(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// Why.
  final String text;

  @override
  Widget build(BuildContext context) {
    final fields = theme.metrics.fields;

    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.only(top: fields.errorGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: SheetField.errorIconLift),
              child: StrokedMark(
                FormIcons.shapes(FormIcon.error),
                size: scaled(context, fields.errorIconSize),
                color: theme.colors.error,
              ),
            ),
            const SizedBox(width: SheetField.errorIconGap),
            Expanded(
              child: Text(
                text,
                style: theme.body(
                  fields.errorFontSize,
                  theme.colors.error,
                  weight: fields.errorFontWeight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Show and Hide control of a hidden field: `.hp-show`.
class RevealButton extends StatelessWidget {
  /// [reveal], saying Hide while [revealed].
  const RevealButton(
    this.theme,
    this.reveal, {
    super.key,
    required this.revealed,
    required this.enabled,
    required this.toggle,
  });

  /// The look.
  final ResolvedTheme theme;

  /// What it says.
  final RevealControl reveal;

  /// The field is shown.
  final bool revealed;

  /// It can be pressed.
  final bool enabled;

  /// Shows or hides the field.
  final VoidCallback toggle;

  @override
  Widget build(BuildContext context) {
    final label = revealed ? reveal.hide : reveal.show;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? toggle : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? toggle : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SheetField.revealPaddingInline,
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: theme.body(
                SheetField.revealFontSize,
                theme.colors.link,
                weight: SheetWeight.semibold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A field's box: its fill and border, and while focused the ring and the
/// halo outside it, red while refused, as `.hp-input` and its
/// `:focus-within` draw them.
class FieldBox extends StatelessWidget {
  /// A box holding [child].
  const FieldBox(
    this.theme, {
    super.key,
    required this.focused,
    required this.refused,
    required this.readOnly,
    required this.minHeight,
    required this.child,
  });

  /// The look.
  final ResolvedTheme theme;

  /// The field has focus.
  final bool focused;

  /// The field is refused.
  final bool refused;

  /// The field only shows a value.
  final bool readOnly;

  /// Its least height, before the text scale.
  final double minHeight;

  /// What it holds.
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FieldBoxPainter(
      theme,
      focused: focused,
      refused: refused,
      readOnly: readOnly,
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: scaled(context, minHeight),
        minWidth: double.infinity,
      ),
      child: child,
    ),
  );
}

class _FieldBoxPainter extends CustomPainter {
  _FieldBoxPainter(
    this.theme, {
    required this.focused,
    required this.refused,
    required this.readOnly,
  });

  final ResolvedTheme theme;
  final bool focused;
  final bool refused;
  final bool readOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final fields = theme.metrics.fields;
    final colors = theme.colors;
    final radius = theme.radius.control;
    final edge = refused
        ? colors.error
        : focused
        ? colors.focus
        : readOnly
        ? colors.line
        : colors.fieldBorder;
    final box = Offset.zero & size;

    if (focused && !refused) {
      final halo = fields.focusHaloWidth;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          box.inflate(halo),
          Radius.circular(radius + halo),
        ),
        Paint()..color = colors.tintStrong,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(radius)),
      Paint()..color = readOnly ? colors.surface2 : colors.fieldBackground,
    );

    final border = fields.borderWidth;

    // The edge is stroked along a line half its width inside the box, so its
    // corners are that much tighter, and square at a square corner: a
    // negative radius draws nothing on Impeller and spoils what follows.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        box.deflate(border / 2),
        Radius.circular(math.max(0, radius - border / 2)),
      ),
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = border,
    );

    if (focused || refused) {
      final ring = fields.focusRingWidth;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          box.inflate(ring / 2),
          Radius.circular(radius + ring / 2),
        ),
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring,
      );
    }
  }

  @override
  bool shouldRepaint(_FieldBoxPainter old) =>
      old.theme != theme ||
      old.focused != focused ||
      old.refused != refused ||
      old.readOnly != readOnly;
}
