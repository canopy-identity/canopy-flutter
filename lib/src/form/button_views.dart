import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'form_action.dart';
import 'link_views.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'stylesheet.dart';

/// A button, as `.hp-button` and its kinds draw it: busy with a spinner,
/// faded while a request is out, and saying its done label for a moment
/// after it did its work.
class ButtonView extends StatefulWidget {
  /// [block] in [theme].
  const ButtonView(
    this.theme,
    this.block,
    this.perform, {
    super.key,
    this.small = false,
    this.stretched = false,
  });

  /// The look.
  final ResolvedTheme theme;

  /// The button.
  final ButtonBlock block;

  /// Runs what it does.
  final void Function(FormAction action) perform;

  /// Drawn small, as wide as its words (`.hp-button--small`).
  final bool small;

  /// A small button that runs the full width, as on a narrow screen.
  final bool stretched;

  @override
  State<ButtonView> createState() => _ButtonViewState();
}

class _ButtonViewState extends State<ButtonView> {
  bool _pressed = false;
  bool _done = false;
  Timer? _undo;

  @override
  void dispose() {
    _undo?.cancel();
    super.dispose();
  }

  void _press(bool pressed) {
    if (pressed != _pressed) {
      setState(() => _pressed = pressed);
    }
  }

  void _tap() {
    final block = widget.block;

    widget.perform(block.action);

    final done = block.doneLabel;

    if (done == null) {
      return;
    }

    setState(() => _done = true);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        done,
        Directionality.of(context),
      ),
    );
    _undo?.cancel();
    _undo = Timer(SheetCopy.copiedFor, () {
      if (mounted) {
        setState(() => _done = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final block = widget.block;
    final buttons = theme.metrics.buttons;
    final colors = theme.colors;
    final inactive = block.disabled || block.busy;
    final pressed = _pressed && !inactive;
    final (fill, text, edge) = switch (block.style) {
      FormButtonStyle.primary => (
        pressed ? colors.buttonPressed : colors.button,
        colors.buttonText,
        null,
      ),
      FormButtonStyle.secondary => (
        pressed ? colors.tint : colors.surface,
        colors.text,
        pressed ? colors.link : colors.fieldBorder,
      ),
      FormButtonStyle.social => (
        pressed ? colors.surface2 : colors.surface,
        colors.text,
        pressed ? colors.textSecondary : colors.fieldBorder,
      ),
      FormButtonStyle.danger => (
        colors.dangerButton,
        colors.dangerButtonText,
        null,
      ),
      FormButtonStyle.dangerOutline => (
        pressed ? colors.red.tint : const Color(0x00000000),
        colors.error,
        colors.red.line,
      ),
    };
    final small = widget.small;
    final fontSize = small ? SheetSmallButton.fontSize : buttons.fontSize;
    final done = _done && block.doneLabel != null;
    final spoken = block.busy
        ? block.busyLabel ?? block.accessibilityLabel
        : done
        ? block.doneLabel!
        : block.accessibilityLabel;
    Widget words(String label, {double? lineHeight}) => WholeWords(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: theme.body(
          fontSize,
          text,
          weight: buttons.fontWeight,
          lineHeight: lineHeight,
        ),
      ),
    );
    Widget marked(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: buttons.gap),
        Flexible(child: words(label)),
      ],
    );
    final Widget label;

    if (block.busy) {
      label = marked(
        Spinner(size: scaled(context, SheetButton.spinnerSize), color: text),
        block.busyLabel ?? block.label,
      );
    } else if (block.style == FormButtonStyle.social) {
      // The mark, the words centred, and a column as wide as the mark on the
      // end side.
      final mark = scaled(context, buttons.socialIconSize);

      label = Row(
        children: [
          ProviderMarkView(
            block.mark ?? ProviderMark.generic,
            size: mark,
            color: colors.text,
          ),
          SizedBox(width: buttons.socialIconGap),
          Expanded(
            child: words(block.label, lineHeight: SheetButton.socialLineHeight),
          ),
          SizedBox(width: buttons.socialIconGap),
          SizedBox.square(dimension: mark),
        ],
      );
    } else if (done) {
      label = marked(
        StrokedMark(
          FormIcons.tick,
          size: scaled(context, SheetLink.iconSize),
          color: text,
        ),
        block.doneLabel!,
      );
    } else if (block.icon case final icon?) {
      label = marked(
        StrokedMark(
          FormIcons.shapes(icon),
          size: scaled(context, SheetLink.iconSize),
          color: text,
          mirrored: FormIcons.mirrors(icon),
        ),
        block.label,
      );
    } else {
      label = words(block.label);
    }

    return Pressable(
      label: spoken,
      liveRegion: block.busy,
      onTap: inactive ? null : _tap,
      child: Listener(
        onPointerDown: (_) => _press(true),
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: Opacity(
          opacity: inactive ? SheetButton.disabledOpacity : Sheet.opaque,
          child: Container(
            width: small && !widget.stretched ? null : double.infinity,
            constraints: BoxConstraints(
              minHeight: scaled(
                context,
                small ? SheetSmallButton.minHeight : buttons.height,
              ),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: small
                  ? SheetSmallButton.paddingInline
                  : buttons.paddingInline,
              vertical: small
                  ? SheetSmallButton.paddingBlock
                  : buttons.paddingBlock,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(theme.radius.control),
              border: edge == null
                  ? null
                  : Border.all(color: edge, width: buttons.borderWidth),
            ),
            child: label,
          ),
        ),
      ),
    );
  }
}

/// Words that wrap only between words: where the longest word is wider than
/// the space, all of [child] is drawn smaller, down to
/// [SheetButton.leastScale], so that word stays whole. A button's or a
/// link's words, as a person reads them at the largest text sizes, never
/// break inside a word such as "Contin" over "ue".
///
/// Its least width is its child's, unscaled, so a row of buttons stacks
/// where a word would not fit at its full size.
///
/// With [oneLine], the words never wrap: all of them are the "word" kept
/// whole, so a tab's label shrinks as far as it must to stay whole on its one
/// line, with no least scale.
class WholeWords extends SingleChildRenderObjectWidget {
  /// [child], usually a [Text].
  const WholeWords({super.key, this.oneLine = false, required super.child});

  /// Whether all the words stay on one line, shrinking together to fit.
  final bool oneLine;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderWholeWords(oneLine: oneLine);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderWholeWords renderObject,
  ) => renderObject.oneLine = oneLine;
}

/// Lays its child out as wide as the space over the scale that keeps its
/// longest word (with [oneLine], all its words) whole, and paints it at that
/// scale.
class RenderWholeWords extends RenderProxyBox {
  /// Words kept whole, on one line where [oneLine] says so.
  RenderWholeWords({this._oneLine = false});

  bool _oneLine;

  /// Whether all the words stay on one line, shrinking together to fit.
  bool get oneLine => _oneLine;

  set oneLine(bool value) {
    if (value == _oneLine) {
      return;
    }

    _oneLine = value;
    markNeedsLayout();
  }

  /// The width that must fit unbroken: the longest word, or with [oneLine]
  /// all the words.
  double _unbroken(RenderBox child) => _oneLine
      ? child.getMaxIntrinsicWidth(double.infinity)
      : child.getMinIntrinsicWidth(double.infinity);

  /// The scale [child] is drawn at when [width] is the space.
  double scaleFor(double width) {
    final child = this.child;

    if (child == null || !width.isFinite) {
      return 1;
    }

    final longest = _unbroken(child);

    if (longest <= width || longest <= 0) {
      return 1;
    }

    final scale = width / longest;

    return _oneLine ? scale : scale.clamp(SheetButton.leastScale, 1.0);
  }

  double _scale = 1;

  /// [constraints] over [scale]; where the scale shrinks the words to fit,
  /// never narrower than what must stay unbroken, which the division can
  /// round below by a fraction of a pixel.
  BoxConstraints _scaled(BoxConstraints constraints, double scale) {
    final longest = scale < 1 && (_oneLine || scale > SheetButton.leastScale)
        ? _unbroken(child!)
        : 0.0;
    final maxWidth = math.max(constraints.maxWidth / scale, longest);

    return BoxConstraints(
      minWidth: math.min(constraints.minWidth / scale, maxWidth),
      maxWidth: maxWidth,
      minHeight: constraints.minHeight / scale,
      maxHeight: constraints.maxHeight / scale,
    );
  }

  /// The height of [child] laid out for [width] of space, at its scale.
  double _heightFor(
    double width,
    double Function(RenderBox child, double width) height,
  ) {
    final child = this.child;

    if (child == null) {
      return 0;
    }

    final scale = scaleFor(width);

    return height(
          child,
          _scaled(BoxConstraints(maxWidth: width), scale).maxWidth,
        ) *
        scale;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightFor(width, (child, width) => child.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightFor(width, (child, width) => child.getMaxIntrinsicHeight(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;

    if (child == null) {
      return constraints.smallest;
    }

    final scale = scaleFor(constraints.maxWidth);

    return constraints.constrain(
      child.getDryLayout(_scaled(constraints, scale)) * scale,
    );
  }

  @override
  void performLayout() {
    final child = this.child;

    if (child == null) {
      size = constraints.smallest;

      return;
    }

    _scale = scaleFor(constraints.maxWidth);
    child.layout(_scaled(constraints, _scale), parentUsesSize: true);
    size = constraints.constrain(child.size * _scale);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;

    if (child == null) {
      return;
    }

    if (_scale == 1) {
      context.paintChild(child, offset);

      return;
    }

    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            child?.hitTest(result, position: position) ?? false,
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);
}

/// The passkey and provider buttons, one under the other, read as one group.
class ProvidersView extends StatelessWidget {
  /// [block] in [theme].
  const ProvidersView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The buttons.
  final ProvidersBlock block;

  /// Runs what each does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: block.accessibilityLabel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, button) in block.buttons.indexed)
          Padding(
            padding: EdgeInsets.only(
              top: index == 0 ? 0 : theme.metrics.buttons.socialGap,
            ),
            child: ButtonView(theme, button, perform),
          ),
      ],
    ),
  );
}

/// How an actions row lays out (`.hp-actions{display:flex;gap:8px}`,
/// `.hp-actions .hp-button{flex:1}`): the row never wraps, so the buttons
/// stand side by side in equal shares of the width with their words wrapping
/// inside them. They stack one under the other only where a button cannot
/// hold its longest word in its share.
@immutable
class ActionsLayout {
  /// A layout with these parts.
  const ActionsLayout({required this.inRow, required this.width});

  /// The layout for buttons that are at least [narrowest] wide each (their
  /// longest word and their padding), in [available] logical pixels.
  factory ActionsLayout.of(
    List<double> narrowest,
    double available,
    double gap,
  ) {
    final count = math.max(narrowest.length, 1);
    final share = math.max(available - gap * (count - 1), 0) / count;

    return narrowest.every((it) => it <= share)
        ? ActionsLayout(inRow: true, width: share)
        : ActionsLayout(inRow: false, width: available);
  }

  /// The buttons stand side by side.
  final bool inRow;

  /// Each button's width: an equal share of the row, or the whole width
  /// stacked.
  final double width;

  @override
  bool operator ==(Object other) =>
      other is ActionsLayout && other.inRow == inRow && other.width == width;

  @override
  int get hashCode => Object.hash(inRow, width);

  @override
  String toString() => 'ActionsLayout(inRow: $inRow, width: $width)';
}

/// Buttons of equal weight side by side (`.hp-actions .hp-button{flex:1}`):
/// each an equal share of the width, its words wrapping inside it, and all
/// of them the height of the tallest; one under the other only when a
/// button's longest word does not fit its share.
class ActionsView extends StatelessWidget {
  /// [buttons] drawn in [blockContext].
  const ActionsView(this.buttons, this.blockContext, {super.key});

  /// The buttons.
  final List<ButtonBlock> buttons;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) => _ActionsRow(
    gap: SheetActions.gap,
    textDirection: Directionality.of(context),
    children: [
      for (final button in buttons)
        ButtonView(blockContext.theme, button, blockContext.perform),
    ],
  );
}

class _ActionsRow extends MultiChildRenderObjectWidget {
  const _ActionsRow({
    required this.gap,
    required this.textDirection,
    required super.children,
  });

  final double gap;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderActions(gap, textDirection);

  @override
  void updateRenderObject(BuildContext context, _RenderActions renderObject) {
    renderObject
      ..gap = gap
      ..textDirection = textDirection;
  }
}

class _ActionsData extends ContainerBoxParentData<RenderBox> {}

class _RenderActions extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ActionsData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ActionsData> {
  _RenderActions(this._gap, this._textDirection);

  double _gap;
  TextDirection _textDirection;

  set gap(double value) {
    if (value != _gap) {
      _gap = value;
      markNeedsLayout();
    }
  }

  set textDirection(TextDirection value) {
    if (value != _textDirection) {
      _textDirection = value;
      markNeedsLayout();
    }
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ActionsData) {
      child.parentData = _ActionsData();
    }
  }

  List<RenderBox> get _children {
    final children = <RenderBox>[];
    var child = firstChild;

    while (child != null) {
      children.add(child);
      child = childAfter(child);
    }

    return children;
  }

  ActionsLayout _layoutFor(double available) => ActionsLayout.of(
    [
      for (final child in _children)
        child.getMinIntrinsicWidth(double.infinity),
    ],
    available,
    _gap,
  );

  double _heightFor(double width) {
    final children = _children;

    if (children.isEmpty) {
      return 0;
    }

    final layout = _layoutFor(width);
    final heights = [
      for (final child in children) child.getMinIntrinsicHeight(layout.width),
    ];

    return layout.inRow
        ? heights.reduce(math.max)
        : heights.fold<double>(0, (sum, it) => sum + it) +
              _gap * (children.length - 1);
  }

  @override
  double computeMinIntrinsicWidth(double height) => _children.fold(
    0,
    (widest, child) => math.max(widest, child.getMinIntrinsicWidth(height)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) {
    final children = _children;

    return children.fold<double>(
          0,
          (sum, child) => sum + child.getMaxIntrinsicWidth(height),
        ) +
        _gap * math.max(children.length - 1, 0);
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    Size(constraints.maxWidth, _heightFor(constraints.maxWidth)),
  );

  @override
  void performLayout() {
    final available = constraints.maxWidth;
    final children = _children;
    final layout = _layoutFor(available);

    if (children.isEmpty) {
      size = constraints.constrain(Size(available, 0));

      return;
    }

    if (layout.inRow) {
      // The row takes the height of its tallest button, and each button
      // fills it.
      final height = [
        for (final child in children) child.getMinIntrinsicHeight(layout.width),
      ].reduce(math.max);

      for (final (index, child) in children.indexed) {
        child.layout(
          BoxConstraints.tight(Size(layout.width, height)),
          parentUsesSize: true,
        );

        final x = index * (layout.width + _gap);

        (child.parentData! as _ActionsData).offset = Offset(
          _textDirection == TextDirection.rtl
              ? available - x - layout.width
              : x,
          0,
        );
      }

      size = constraints.constrain(Size(available, height));

      return;
    }

    var y = 0.0;

    for (final child in children) {
      child.layout(
        BoxConstraints.tightFor(width: layout.width),
        parentUsesSize: true,
      );
      (child.parentData! as _ActionsData).offset = Offset(0, y);
      y += child.size.height + _gap;
    }

    size = constraints.constrain(Size(available, y - _gap));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
