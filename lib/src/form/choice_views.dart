import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'block_view.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'form_action.dart';
import 'link_views.dart';
import 'list_views.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'stylesheet.dart';

/// Controls under a legend in a bordered panel, as `.hp-fieldset` draws
/// "Verify it's you": the legend stands in the top border, which breaks for
/// it, the panel's ground begins at the legend's middle, and what it holds
/// stands `padding` inside, `gap` apart.
class FieldsetView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const FieldsetView(this.block, this.blockContext, {super.key});

  /// The fieldset.
  final FieldsetBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    final style = theme.body(
      SheetFieldset.legendFontSize,
      theme.colors.text,
      weight: SheetWeight.strong,
    );
    final direction = Directionality.of(context);
    final legend = TextPainter(
      text: TextSpan(text: block.legend, style: style),
      textDirection: direction,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    const indent = SheetFieldset.padding - SheetFieldset.legendPadding;

    return CustomPaint(
      painter: _FieldsetPainter(
        fill: theme.colors.surface3,
        line: theme.colors.line,
        radius: theme.radius.panel,
        top: legend.height / 2,
        gapStart: indent,
        gapWidth: legend.width + SheetFieldset.legendPadding * 2,
        direction: direction,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: indent + SheetFieldset.legendPadding,
            ),
            child: Semantics(
              header: true,
              child: Text(block.legend, style: style),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(SheetFieldset.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, inner) in block.blocks.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      top:
                          (index == 0 ? 0 : SheetFieldset.gap) +
                          (inner is HintBlock
                              ? theme.metrics.fields.hintGap
                              : 0),
                    ),
                    child: BlockView(inner, blockContext),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldsetPainter extends CustomPainter {
  const _FieldsetPainter({
    required this.fill,
    required this.line,
    required this.radius,
    required this.top,
    required this.gapStart,
    required this.gapWidth,
    required this.direction,
  });

  final Color fill;
  final Color line;
  final double radius;
  final double top;
  final double gapStart;
  final double gapWidth;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromLTRB(0, top, size.width, size.height);
    final corner = [
      radius,
      box.width / 2,
      box.height / 2,
    ].reduce((a, b) => a < b ? a : b).clamp(0, double.infinity).toDouble();
    const half = Sheet.hairline / 2;

    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(corner)),
        Paint()..color = fill,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            half,
            top + half,
            size.width - half,
            size.height - half,
          ),
          Radius.circular(corner),
        ),
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = Sheet.hairline,
      );

    // The legend's gap: the panel's ground over the border's top edge, in
    // reading order.
    final start = gapStart < corner ? corner : gapStart;
    final limit = box.width - corner;
    final end = gapStart + gapWidth > limit ? limit : gapStart + gapWidth;
    final rtl = direction == TextDirection.rtl;
    final from = rtl ? size.width - end : start;
    final to = rtl ? size.width - start : end;

    if (to > from) {
      canvas.drawRect(
        Rect.fromLTWH(from, top, to - from, Sheet.hairline),
        Paint()..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_FieldsetPainter old) =>
      old.fill != fill ||
      old.line != line ||
      old.radius != radius ||
      old.top != top ||
      old.gapStart != gapStart ||
      old.gapWidth != gapWidth ||
      old.direction != direction;
}

/// Several choices under one name, one chosen, as `.hp-choices` lists radio
/// buttons: each the button, then its words. A screen reader hears the
/// group's name, then each choice as a radio button that is selected when
/// chosen.
class RadioChoicesView extends StatelessWidget {
  /// [block] in [theme].
  const RadioChoicesView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The choices.
  final RadioChoicesBlock block;

  /// Runs what each does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: block.accessibilityLabel,
    child: Opacity(
      opacity: block.disabled ? SheetButton.disabledOpacity : Sheet.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, item) in block.items.indexed)
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : SheetRadios.gap),
              child: Semantics(
                container: true,
                inMutuallyExclusiveGroup: true,
                checked: item.selected,
                enabled: !block.disabled,
                label: item.text,
                onTap: block.disabled ? null : () => _choose(item),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: block.disabled ? null : () => _choose(item),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: SheetRadios.lift),
                        child: _RadioMark(theme, chosen: item.selected),
                      ),
                      const SizedBox(width: SheetRadios.itemGap),
                      Expanded(
                        child: WholeWords(
                          child: Text(
                            item.text,
                            style: theme.body(
                              SheetRadios.fontSize,
                              theme.colors.text,
                            ),
                          ),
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

  void _choose(RadioItem item) {
    if (!item.selected) {
      perform(item.action);
    }
  }
}

/// The radio button itself: a ring, with a dot in the link color while
/// chosen.
class _RadioMark extends StatelessWidget {
  const _RadioMark(this.theme, {required this.chosen});

  final ResolvedTheme theme;
  final bool chosen;

  @override
  Widget build(BuildContext context) {
    final side = scaled(context, SheetRadios.size);

    return CustomPaint(
      size: Size.square(side),
      painter: _RadioPainter(
        ground: theme.colors.fieldBackground,
        ring: chosen ? theme.colors.link : theme.colors.fieldBorder,
        dot: chosen ? theme.colors.link : null,
      ),
    );
  }
}

class _RadioPainter extends CustomPainter {
  const _RadioPainter({required this.ground, required this.ring, this.dot});

  final Color ground;
  final Color ring;
  final Color? dot;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    const edge = SheetCheckbox.edge;

    canvas
      ..drawCircle(centre, radius, Paint()..color = ground)
      ..drawCircle(
        centre,
        radius - edge / 2,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = edge,
      );

    if (dot case final dot?) {
      canvas.drawCircle(
        centre,
        radius * SheetRadios.dotShare,
        Paint()..color = dot,
      );
    }
  }

  @override
  bool shouldRepaint(_RadioPainter old) =>
      old.ground != ground || old.ring != ring || old.dot != dot;
}

/// A large choice that leads onward, as `.hp-choice` draws it: the icon in
/// its tile, the title and a line about it, and the chevron, on a bordered
/// panel that takes the link color's tint while pressed
/// (`.hp-choice:hover`).
class ChoiceCardView extends StatefulWidget {
  /// [block] in [theme].
  const ChoiceCardView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The choice.
  final ChoiceBlock block;

  /// Runs what it does.
  final void Function(FormAction action) perform;

  @override
  State<ChoiceCardView> createState() => _ChoiceCardViewState();
}

class _ChoiceCardViewState extends State<ChoiceCardView> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (pressed != _pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final block = widget.block;
    final colors = theme.colors;
    final tile = scaled(context, SheetChoice.iconSize);

    return Pressable(
      label: '${block.title}, ${block.detail}',
      onTap: () => widget.perform(block.action),
      child: Listener(
        onPointerDown: (_) => _press(true),
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: Container(
          padding: const EdgeInsets.all(SheetChoice.padding),
          decoration: formPanel(
            _pressed ? colors.tint : colors.surface,
            _pressed ? colors.link : colors.fieldBorder,
            theme.radius.panel,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: tile,
                height: tile,
                alignment: Alignment.center,
                decoration: formPanel(
                  colors.tint,
                  colors.tintStrong,
                  theme.radius.panel,
                ),
                child: StrokedMark(
                  FormIcons.shapes(block.icon),
                  size: scaled(context, SheetChoice.iconGlyph),
                  color: colors.link,
                  mirrored: FormIcons.mirrors(block.icon),
                ),
              ),
              const SizedBox(width: SheetChoice.gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWords(
                      child: Text(
                        block.title,
                        style: theme.body(
                          theme.metrics.text.fontSize,
                          colors.text,
                          weight: SheetWeight.strong,
                        ),
                      ),
                    ),
                    const SizedBox(height: SheetChoice.detailGap),
                    WholeWords(
                      child: Text(
                        block.detail,
                        style: theme.body(
                          SheetChoice.detailFontSize,
                          colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SheetChoice.gap),
              Padding(
                padding: const EdgeInsets.only(top: SheetChoice.chevronLift),
                child: StrokedMark(
                  FormIcons.chevronForward,
                  size: scaled(context, SheetChoice.chevronSize),
                  color: colors.textMuted,
                  mirrored: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
