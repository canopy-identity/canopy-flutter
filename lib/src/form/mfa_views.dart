import 'dart:async';

import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'field_views.dart';
import 'form_action.dart';
import 'link_views.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'screen_content.dart';
import 'secret_value.dart';
import 'stylesheet.dart';

/// The ways to answer a challenge or set up a factor, one row each, as
/// `.hp-methods` lists them: an icon tile, the way's name and a line about
/// it, the chosen one ringed in the link color. A screen reader hears each
/// row as a button that is selected when chosen.
class MethodRowsView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const MethodRowsView(this.block, this.blockContext, {super.key});

  /// The rows.
  final MethodRowsBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: block.accessibilityLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in block.rows.indexed)
            Padding(
              padding: EdgeInsets.only(
                top: index == 0 ? 0 : theme.metrics.methodRows.gap,
              ),
              child: _MethodRowView(theme, row, blockContext.perform),
            ),
        ],
      ),
    );
  }
}

/// One way to answer a challenge (`.hp-method`).
class _MethodRowView extends StatefulWidget {
  const _MethodRowView(this.theme, this.row, this.perform);

  final ResolvedTheme theme;
  final MethodRow row;
  final void Function(FormAction action) perform;

  @override
  State<_MethodRowView> createState() => _MethodRowViewState();
}

class _MethodRowViewState extends State<_MethodRowView> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (pressed != _pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final row = widget.row;
    final rows = theme.metrics.methodRows;
    final colors = theme.colors;
    final lit = row.selected || _pressed;
    // The chosen row's edge and its inner ring, drawn as one line their
    // width together.
    final edge = Sheet.hairline + (row.selected ? SheetMethod.selectedRing : 0);
    final tile = scaled(context, rows.iconSize);

    return Pressable(
      label: '${row.title}, ${row.detail}',
      selected: row.selected,
      onTap: () => widget.perform(row.action),
      child: Listener(
        onPointerDown: (_) => _press(true),
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: Container(
          constraints: BoxConstraints(
            minHeight: scaled(context, rows.minHeight),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: rows.paddingInline,
            vertical: rows.paddingBlock,
          ),
          decoration: BoxDecoration(
            color: lit ? colors.tint : colors.surface,
            borderRadius: BorderRadius.circular(theme.radius.panel),
            border: Border.all(
              color: lit ? colors.link : colors.fieldBorder,
              width: edge,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: tile,
                height: tile,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: row.selected ? colors.surface : colors.tint,
                  borderRadius: BorderRadius.circular(theme.radius.icon),
                  border: Border.all(
                    color: colors.tintStrong,
                    width: Sheet.hairline,
                  ),
                ),
                child: StrokedMark(
                  FormIcons.shapes(row.icon),
                  size: scaled(context, rows.iconGlyphSize),
                  color: colors.link,
                  mirrored: FormIcons.mirrors(row.icon),
                ),
              ),
              SizedBox(width: rows.contentGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWords(
                      child: Text(
                        row.title,
                        style: theme.body(
                          rows.titleFontSize,
                          colors.text,
                          weight: rows.titleFontWeight,
                        ),
                      ),
                    ),
                    SizedBox(
                      height:
                          SheetMethod.detailGap +
                          lineSpacing(
                            context,
                            above: rows.titleFontSize,
                            below: rows.detailFontSize,
                            lineHeight: theme.metrics.text.lineHeight,
                          ),
                    ),
                    WholeWords(
                      child: Text(
                        row.detail,
                        style: theme.body(
                          rows.detailFontSize,
                          colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A value shown in full with its Copy control, as `.hp-copy` draws it: the
/// value in the monospaced face on the second surface, and the control on
/// the end side, which says the value was copied for as long as the web
/// form's does. The value reads left to right in every language
/// (`.hp-copy code{direction:ltr}`).
class CopyBoxView extends StatefulWidget {
  /// [block] drawn in [blockContext].
  const CopyBoxView(this.block, this.blockContext, {super.key});

  /// The value.
  final CopyBoxBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  State<CopyBoxView> createState() => _CopyBoxViewState();
}

class _CopyBoxViewState extends State<CopyBoxView> {
  bool _copied = false;
  Timer? _undo;

  @override
  void didUpdateWidget(CopyBoxView old) {
    super.didUpdateWidget(old);

    if (old.block.value != widget.block.value) {
      _undo?.cancel();
      _copied = false;
    }
  }

  @override
  void dispose() {
    _undo?.cancel();
    super.dispose();
  }

  void _copy() {
    widget.blockContext.perform(CopyText(widget.block.value));
    setState(() => _copied = true);
    _undo?.cancel();
    _undo = Timer(SheetCopy.copiedFor, () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    final theme = widget.blockContext.theme;
    final codes = theme.metrics.codes;
    final colors = theme.colors;
    final radius = Radius.circular(theme.radius.control);
    final said = _copied ? block.copied : block.copy;
    final box = Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.all(radius),
      ),
      // The edge goes round the value's cell too, so it is drawn over it.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.all(radius),
        border: Border.all(color: colors.fieldBorder, width: Sheet.hairline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: codes.keyPaddingInline,
                  vertical: codes.keyPaddingBlock,
                ),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: colors.surface2,
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: radius,
                    bottomStart: radius,
                  ),
                ),
                child: SecretValue(
                  child: Text(
                    block.value,
                    textDirection: TextDirection.ltr,
                    style: theme.body(
                      codes.keyFontSize,
                      colors.text,
                      monospace: true,
                      letterSpacing: codes.keyLetterSpacing * codes.keyFontSize,
                    ),
                  ),
                ),
              ),
            ),
            Pressable(
              label: said,
              liveRegion: true,
              onTap: _copy,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // The rule between the value and the control.
                  border: BorderDirectional(
                    start: BorderSide(
                      color: colors.fieldBorder,
                      width: Sheet.hairline,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SheetCopy.buttonPaddingInline,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StrokedMark(
                        _copied
                            ? FormIcons.tick
                            : FormIcons.shapes(FormIcon.copy),
                        size: scaled(context, SheetCopy.iconSize),
                        color: colors.link,
                      ),
                      const SizedBox(width: SheetCopy.buttonGap),
                      Text(
                        said,
                        style: theme.body(
                          SheetCopy.buttonFontSize,
                          colors.link,
                          weight: SheetWeight.semibold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (block.label case final label?) ...[
          FieldLabelLine(theme, label),
          const SizedBox(height: SheetCopy.lead),
        ],
        box,
      ],
    );
  }
}

/// Codes in a grid, such as the recovery codes, as `.hp-codes` lists them:
/// the theme's columns, each code centred on one line in the monospaced
/// face, in a panel on the second surface. The codes read left to right in
/// every language (`.hp-codes{direction:ltr}`).
class CodeGridView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const CodeGridView(this.block, this.blockContext, {super.key});

  /// The codes.
  final CodeGridBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    final codes = theme.metrics.codes;
    final columns = theme.codesColumns < SheetCodes.leastColumns
        ? SheetCodes.leastColumns
        : theme.codesColumns;
    final style = theme
        .body(
          theme.codesFontSize,
          theme.colors.text,
          monospace: true,
          letterSpacing: theme.codesLetterSpacing * theme.codesFontSize,
        )
        .copyWith(fontFeatures: const [FontFeature(SheetFonts.tabularFigures)]);
    final lines = [
      for (var at = 0; at < block.codes.length; at += columns)
        block.codes.sublist(at, (at + columns).clamp(0, block.codes.length)),
    ];

    return Semantics(
      container: true,
      label: block.accessibilityLabel,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: theme.codesPaddingInline,
            vertical: theme.codesPaddingBlock,
          ),
          decoration: BoxDecoration(
            color: theme.colors.surface2,
            borderRadius: BorderRadius.circular(theme.radius.panel),
            border: Border.all(color: theme.colors.line, width: Sheet.hairline),
          ),
          child: SecretValue(
            child: Column(
              children: [
                for (final (index, line) in lines.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      top: index == 0 ? 0 : codes.rowGap,
                    ),
                    child: Row(
                      children: [
                        for (var column = 0; column < columns; column += 1) ...[
                          if (column > 0) SizedBox(width: codes.columnGap),
                          // A short last line keeps its codes in their columns.
                          Expanded(
                            child: column < line.length
                                ? _Code(line[column], style)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One code, on one line, shrunk to stay on it at the largest text sizes.
class _Code extends StatelessWidget {
  const _Code(this.code, this.style);

  final String code;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final painter = TextPainter(
        text: TextSpan(text: code, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: SheetCodes.lines,
      )..layout();
      final fits = painter.width <= constraints.maxWidth;
      final scale = fits
          ? 1.0
          : (constraints.maxWidth / painter.width).clamp(
              SheetCodes.leastScale,
              1.0,
            );

      painter.dispose();

      return Text(
        code,
        textAlign: TextAlign.center,
        maxLines: SheetCodes.lines,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: style.copyWith(fontSize: style.fontSize! * scale),
      );
    },
  );
}

/// Blocks that belong together inside a form (`.hp-group`), below a rule
/// after another group.
class GroupView extends StatelessWidget {
  /// [block] drawn in [blockContext], each of its blocks drawn by [blockView].
  const GroupView(
    this.block,
    this.blockContext, {
    super.key,
    required this.blockView,
  });

  /// The group.
  final GroupBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  /// Draws one block.
  final Widget Function(Block block) blockView;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, inner) in block.blocks.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : SheetGroup.gap),
            child: blockView(inner),
          ),
      ],
    );

    if (!block.ruled) {
      return column;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: blockContext.theme.colors.line,
            width: Sheet.hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: SheetGroup.ruleGap),
        child: column,
      ),
    );
  }
}

/// A numbered step's heading (`.hp-step`): the number in a tinted ring, then
/// the title.
class StepView extends StatelessWidget {
  /// Step [number], [title], in [theme].
  const StepView(this.theme, this.number, this.title, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// Its number.
  final int number;

  /// Its title.
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final badge = scaled(context, SheetStep.badgeSize);

    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: badge,
            height: badge,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.tint,
              shape: BoxShape.circle,
              border: Border.all(
                color: colors.tintStrong,
                width: Sheet.hairline,
              ),
            ),
            child: Text(
              '$number',
              style: theme.body(
                SheetStep.badgeFontSize,
                colors.link,
                weight: SheetWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: SheetStep.gap),
        Expanded(
          child: Semantics(
            header: true,
            child: WholeWords(
              child: Text(
                title,
                style: theme.body(
                  SheetStep.fontSize,
                  colors.text,
                  weight: SheetWeight.strong,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
