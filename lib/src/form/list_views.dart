import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'block_view.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'form_action.dart';
import 'form_menu.dart';
import 'link_views.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'save_bar_pin.dart';
import 'screen_content.dart';
import 'stylesheet.dart';

/// Whether the reader's text size is one of the largest, where a row's
/// action goes under its words and a list's footer and the save bar stack,
/// as iOS lays them out at its accessibility sizes.
bool largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) >= Sheet.largeTextScale;

/// A panel: [fill] inside a hairline [line], rounded [radius].
BoxDecoration formPanel(Color fill, Color line, double radius) => BoxDecoration(
  color: fill,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: line, width: Sheet.hairline),
);

/// The way back above a change screen's heading (`.hp-back`): the back
/// arrow and the words in the link color, on the start side.
class BackLinkView extends StatelessWidget {
  /// [link] in [theme].
  const BackLinkView(this.theme, this.link, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The way back.
  final LinkBlock link;

  /// Runs what it does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final color = theme.colors.link;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Pressable(
        label: link.accessibilityLabel,
        onTap: () => perform(link.action),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StrokedMark(
              FormIcons.shapes(FormIcon.back),
              size: scaled(context, SheetBack.iconSize),
              color: color,
              mirrored: FormIcons.mirrors(FormIcon.back),
            ),
            const SizedBox(width: SheetBack.gap),
            Flexible(
              child: WholeWords(
                child: Text(
                  link.label,
                  style: theme.body(
                    SheetBack.fontSize,
                    color,
                    weight: SheetWeight.semibold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tabs between sibling screens (`.hp-tabs`): equal tabs in a panel,
/// the current one raised on the card's surface.
class TabsView extends StatelessWidget {
  /// [block] in [theme].
  const TabsView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The tabs.
  final TabsBlock block;

  /// Runs what each does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final tabs = theme.metrics.tabs;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: block.accessibilityLabel,
      child: Container(
        padding: EdgeInsets.all(tabs.padding),
        decoration: formPanel(
          theme.colors.surface2,
          theme.colors.line,
          theme.radius.panel,
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, tab) in block.tabs.indexed) ...[
                if (index > 0) SizedBox(width: tabs.gap),
                Expanded(child: _TabView(theme, tab, perform)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TabView extends StatelessWidget {
  const _TabView(this.theme, this.tab, this.perform);

  final ResolvedTheme theme;
  final FormTab tab;
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final tabs = theme.metrics.tabs;
    final color = tab.current ? theme.colors.text : theme.colors.textMuted;
    final radius = BorderRadius.circular(theme.radius.control);

    return Pressable(
      label: tab.label,
      selected: tab.current,
      onTap: () => perform(tab.action),
      child: Container(
        constraints: BoxConstraints(minHeight: scaled(context, tabs.minHeight)),
        padding: const EdgeInsets.symmetric(
          horizontal: SheetTabs.paddingInline,
          vertical: SheetTabs.paddingBlock,
        ),
        decoration: tab.current
            ? BoxDecoration(
                color: theme.colors.surface,
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF000000)
                        .withValues(alpha: SheetTabs.shadowOpacity),
                    offset: const Offset(0, SheetTabs.shadowY),
                    blurRadius: SheetTabs.shadowBlur,
                  ),
                ],
              )
            : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StrokedMark(
              FormIcons.shapes(tab.icon),
              size: scaled(context, SheetTabs.iconSize),
              color: color,
            ),
            const SizedBox(width: SheetTabs.iconGap),
            Flexible(
              child: WholeWords(
                oneLine: true,
                child: Text(
                  tab.label,
                  maxLines: 1,
                  style: theme.body(
                    tabs.fontSize,
                    color,
                    weight: tabs.fontWeight,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A pill beside a title (`.hp-badge`): in the link color on its tint, or
/// amber for a warning.
class BadgeView extends StatelessWidget {
  /// [badge] in [theme].
  const BadgeView(this.theme, this.badge, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The badge.
  final BadgeBlock badge;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final (fill, ink, edge) = switch (badge.tone) {
      BadgeTone.warning => (
        colors.amber.tint,
        colors.amber.ink,
        colors.amber.line,
      ),
      BadgeTone.plain => (colors.tint, colors.link, colors.tintStrong),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SheetBadge.paddingInline,
        vertical: SheetBadge.paddingBlock,
      ),
      decoration: ShapeDecoration(
        color: fill,
        shape: StadiumBorder(
          side: BorderSide(color: edge, width: Sheet.hairline),
        ),
      ),
      child: WholeWords(
        child: Text(
          badge.text,
          style: theme.body(
            SheetBadge.fontSize,
            ink,
            weight: SheetWeight.semibold,
          ),
        ),
      ),
    );
  }
}

/// A title and the badges after it, as a wrapping flex line lays them out
/// (`.hp-row__title{display:flex;gap:8px;flex-wrap:wrap}`): on one line
/// while they fit, else the badges under the title, [gap] apart either way.
class _TitleWithBadges extends StatelessWidget {
  const _TitleWithBadges(this.theme, this.badges, this.gap, this.title);

  final ResolvedTheme theme;
  final List<BadgeBlock> badges;
  final double gap;
  final Widget title;

  @override
  Widget build(BuildContext context) {
    if (badges.isEmpty) {
      return title;
    }

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [title, for (final badge in badges) BadgeView(theme, badge)],
    );
  }
}

/// A titled section of a settings screen (`.hp-section`): the icon, the
/// title and its badge, the line saying what it holds set in line with the
/// title, then its blocks.
class SectionView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const SectionView(this.block, this.blockContext, {super.key});

  /// The section.
  final SectionBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    final icon = block.icon;
    final detail = block.detail;
    final badge = block.badge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TitleWithBadges(
          theme,
          [?badge],
          SheetSection.titleGap,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                StrokedMark(
                  FormIcons.shapes(icon),
                  size: scaled(context, SheetSection.iconSize),
                  color: theme.colors.link,
                  mirrored: FormIcons.mirrors(icon),
                ),
                const SizedBox(width: SheetSection.titleGap),
              ],
              Flexible(
                child: Semantics(
                  header: true,
                  child: WholeWords(
                    child: Text(
                      block.title,
                      style: theme.body(
                        SheetSection.titleFontSize,
                        theme.colors.text,
                        weight: SheetWeight.bold,
                        family: theme.headingFont,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (detail != null)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: SheetSection.detailGap,
              start: icon == null ? 0 : SheetSection.detailInset,
            ),
            child: DetailLineView(theme, detail),
          ),
        const SizedBox(height: SheetSection.gap),
        BlockColumn(block.blocks, blockContext),
      ],
    );
  }
}

/// A muted line under what a section holds (`.hp-section__detail`).
class DetailLineView extends StatelessWidget {
  /// [text] in [theme].
  const DetailLineView(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The line.
  final String text;

  @override
  Widget build(BuildContext context) => WholeWords(
    child: Text(
      text,
      style: theme.body(
        SheetSection.detailFontSize,
        theme.colors.textMuted,
        lineHeight: SheetSection.detailLineHeight,
      ),
    ),
  );
}

/// A section's own button, drawn small: inside a list's footer a danger
/// button is outlined rather than filled.
class SectionButtonView extends StatelessWidget {
  /// [button] in [theme].
  const SectionButtonView(
    this.theme,
    this.button,
    this.perform, {
    super.key,
    this.inFooter = false,
    this.stretched = false,
  });

  /// The look.
  final ResolvedTheme theme;

  /// The button.
  final SectionButton button;

  /// Runs what it does.
  final void Function(FormAction action) perform;

  /// It stands in a list's footer.
  final bool inFooter;

  /// It runs the full width, as on a narrow screen.
  final bool stretched;

  @override
  Widget build(BuildContext context) => ButtonView(
    theme,
    ButtonBlock(
      label: button.label,
      action: button.action,
      style: switch (button.style) {
        SectionButtonStyle.primary => FormButtonStyle.primary,
        SectionButtonStyle.secondary => FormButtonStyle.secondary,
        SectionButtonStyle.danger =>
          inFooter ? FormButtonStyle.dangerOutline : FormButtonStyle.danger,
      },
      isMain: false,
      icon: button.icon,
      accessibilityLabel: button.label,
    ),
    perform,
    small: true,
    stretched: stretched,
  );
}

/// Rows in one bordered list (`.hp-rows`), a line between each two, ending
/// in the footer when there is one.
class RowsView extends StatelessWidget {
  /// [block] in [theme].
  const RowsView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The rows.
  final RowsBlock block;

  /// Runs what each does.
  final void Function(FormAction action) perform;

  /// Whether [footer] has anything to show at [width]: below the narrow
  /// breakpoint the note hides
  /// (`@media (max-width:479px){.hp-rows__note{display:none}}`), so a
  /// footer with no actions holds nothing there, and neither it nor its top
  /// border is drawn.
  static bool footerDrawn(RowsFooter footer, double width) =>
      footer.actions.isNotEmpty ||
      (width >= SheetRows.narrowBelow && footer.note.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final line = theme.colors.line;
    final radius = BorderRadius.circular(theme.radius.panel);
    final footer = block.footer;
    final rule = BorderSide(color: line, width: Sheet.hairline);

    return Container(
      decoration: BoxDecoration(
        color: theme.colors.surface,
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.fromBorderSide(rule),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in block.rows.indexed)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: index > 0 ? Border(top: rule) : null,
                ),
                child: ListRowView(theme, row, perform),
              ),
            if (footer != null && footerDrawn(footer, theme.width))
              DecoratedBox(
                decoration: BoxDecoration(border: Border(top: rule)),
                child: RowsFooterView(theme, footer, perform),
              ),
          ],
        ),
      ),
    );
  }
}

/// One row (`.hp-row`): the icon tile, the title with its badges and the
/// detail under it, and the row's action at the end. At the largest text
/// sizes the action goes under the words.
class ListRowView extends StatelessWidget {
  /// [row] in [theme].
  const ListRowView(this.theme, this.row, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The row.
  final ListRow row;

  /// Runs what it does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final mark = row.mark;
    final action = row.action;
    final head = Row(
      children: [
        if (mark != null) ...[
          _RowMarkView(theme, mark),
          const SizedBox(width: SheetRows.columnGap),
        ],
        Expanded(child: _RowWords(theme, row)),
        if (action != null && !largeText(context)) ...[
          const SizedBox(width: SheetRows.columnGap),
          _RowActionView(theme, action, perform),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: SheetRows.paddingLeading,
        end: SheetRows.paddingTrailing,
        top: SheetRows.paddingBlock,
        bottom: SheetRows.paddingBlock,
      ),
      child: action == null || !largeText(context)
          ? head
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                head,
                const SizedBox(height: SheetRows.rowGap),
                _RowActionView(theme, action, perform),
              ],
            ),
    );
  }
}

/// The tile at a row's start (`.hp-row__icon`): an icon, or a provider's
/// mark.
class _RowMarkView extends StatelessWidget {
  const _RowMarkView(this.theme, this.mark);

  final ResolvedTheme theme;
  final RowMark mark;

  @override
  Widget build(BuildContext context) {
    final glyph = scaled(context, SheetRows.iconGlyph);
    final side = scaled(context, SheetRows.iconSize);
    final mark = this.mark;

    return ExcludeSemantics(
      child: Container(
        width: side,
        height: side,
        alignment: Alignment.center,
        decoration: formPanel(
          theme.colors.surface3,
          theme.colors.line,
          theme.radius.icon,
        ),
        child: switch (mark) {
          RowIcon(:final icon) => StrokedMark(
            FormIcons.shapes(icon),
            size: glyph,
            color: theme.colors.textMuted,
            mirrored: FormIcons.mirrors(icon),
          ),
          RowProvider(:final mark) => ProviderMarkView(
            mark,
            size: glyph,
            color: theme.colors.text,
          ),
        },
      ),
    );
  }
}

/// A row's title with its badges, and the detail under it, read as one.
class _RowWords extends StatelessWidget {
  const _RowWords(this.theme, this.row);

  final ResolvedTheme theme;
  final ListRow row;

  @override
  Widget build(BuildContext context) {
    final detail = row.detail;

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TitleWithBadges(
            theme,
            row.badges,
            SheetRows.titleGap,
            WholeWords(
              child: Text(
                row.title,
                style: theme.body(
                  SheetRows.titleFontSize,
                  theme.colors.text,
                  weight: SheetWeight.semibold,
                ),
              ),
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: SheetRows.detailGap),
            WholeWords(
              child: Text(
                detail,
                style: theme.body(
                  SheetRows.detailFontSize,
                  theme.colors.textMuted,
                  lineHeight: SheetRows.detailLineHeight,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What stands at a row's end: a small button, a quiet text action, or the
/// "⋯" menu.
class _RowActionView extends StatelessWidget {
  const _RowActionView(this.theme, this.action, this.perform);

  final ResolvedTheme theme;
  final RowAction action;
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) => switch (action) {
    RowButton(:final label, :final action) => ButtonView(
      theme,
      ButtonBlock(
        label: label,
        action: action,
        style: FormButtonStyle.secondary,
        isMain: false,
        accessibilityLabel: label,
      ),
      perform,
      small: true,
    ),
    RowLink(:final label, :final action) => Pressable(
      label: label,
      onTap: () => perform(action),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SheetRows.linkPaddingInline,
          vertical: SheetRows.linkPaddingBlock,
        ),
        child: WholeWords(
          child: Text(
            label,
            style: theme.body(
              SheetRows.linkFontSize,
              theme.colors.link,
              weight: SheetWeight.semibold,
            ),
          ),
        ),
      ),
    ),
    RowMenu(:final label, :final items) => RowMenuView(
      theme,
      label,
      items,
      perform,
    ),
  };
}

/// A row's "⋯" menu (`.hp-menu`), drawn with the form's own popup: an item
/// that ends or removes something is red, and one that acts cannot be
/// chosen while a request is out.
class RowMenuView extends StatefulWidget {
  /// [items] under [label], in [theme].
  const RowMenuView(
    this.theme,
    this.label,
    this.items,
    this.perform, {
    super.key,
  });

  /// The look.
  final ResolvedTheme theme;

  /// What the menu is called.
  final String label;

  /// What it offers.
  final List<MenuItem> items;

  /// Runs what each does.
  final void Function(FormAction action) perform;

  @override
  State<RowMenuView> createState() => _RowMenuViewState();
}

class _RowMenuViewState extends State<RowMenuView> {
  final OverlayPortalController _menu = OverlayPortalController();
  bool _pressed = false;

  void _press(bool pressed) {
    if (pressed != _pressed) {
      setState(() => _pressed = pressed);
    }
  }

  void _open() {
    setState(_menu.show);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final lit = _menu.isShowing || _pressed;
    final side = scaled(context, SheetRows.menuSize);

    return FormMenu(
      theme: theme,
      title: widget.label,
      items: [
        for (final item in widget.items)
          FormMenuItem(
            item.label,
            danger: item.danger,
            enabled: !item.disabled,
          ),
      ],
      edge: FormMenuEdge.end,
      controller: _menu,
      dismissed: () => setState(() {}),
      chosen: (index) {
        setState(() {});
        widget.perform(widget.items[index].action);
      },
      child: Pressable(
        label: widget.label,
        expanded: _menu.isShowing,
        onTap: _open,
        child: Listener(
          onPointerDown: (_) => _press(true),
          onPointerUp: (_) => _press(false),
          onPointerCancel: (_) => _press(false),
          child: Container(
            width: side,
            height: side,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lit ? theme.colors.surface2 : null,
              borderRadius: BorderRadius.circular(theme.radius.control),
            ),
            child: StrokedMark(
              FormIcons.shapes(FormIcon.more),
              size: scaled(context, SheetRows.menuGlyph),
              color: lit ? theme.colors.text : theme.colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// A list's footer (`.hp-rows__foot`): the note with its counts bold, and
/// the section's buttons at the end; on a narrow screen the note hides and
/// the buttons run the full width.
class RowsFooterView extends StatelessWidget {
  /// [footer] in [theme].
  const RowsFooterView(this.theme, this.footer, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The footer.
  final RowsFooter footer;

  /// Runs what each button does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final narrow = theme.width < SheetRows.narrowBelow;
    final stacked = narrow || largeText(context);
    final colors = theme.colors;
    final fill = Color.alphaBlend(
      colors.surface2.withValues(
        alpha: colors.surface2.a * SheetRows.footPanelShare,
      ),
      colors.surface,
    );
    final padding = narrow
        ? const EdgeInsets.symmetric(
            horizontal: SheetRows.narrowFootPaddingInline,
            vertical: SheetRows.narrowFootPaddingBlock,
          )
        : const EdgeInsetsDirectional.only(
            start: SheetRows.footPaddingLeading,
            end: SheetRows.footPaddingTrailing,
            top: SheetRows.footPaddingBlock,
            bottom: SheetRows.footPaddingBlock,
          );

    return Container(
      constraints: const BoxConstraints(minHeight: SheetRows.footMinHeight),
      color: fill,
      padding: padding,
      alignment: AlignmentDirectional.centerStart,
      child: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!narrow) ...[
                  _FooterNote(theme, footer),
                  const SizedBox(height: SheetRows.footRowGap),
                ],
                _FooterActions(theme, footer, perform, stretched: narrow),
              ],
            )
          : Row(
              children: [
                Expanded(child: _FooterNote(theme, footer)),
                const SizedBox(width: SheetRows.footColumnGap),
                _FooterActions(theme, footer, perform, stretched: false),
              ],
            ),
    );
  }
}

/// A footer's note, each count bold in the second text color.
class _FooterNote extends StatelessWidget {
  const _FooterNote(this.theme, this.footer);

  final ResolvedTheme theme;
  final RowsFooter footer;

  @override
  Widget build(BuildContext context) {
    final plain = theme.body(
      SheetRows.noteFontSize,
      theme.colors.textMuted,
      lineHeight: SheetRows.noteLineHeight,
    );
    final bold = TextStyle(
      color: theme.colors.textSecondary,
      fontWeight: ResolvedTheme.weightOf(SheetWeight.semibold),
    );

    return WholeWords(
      child: Text.rich(
        TextSpan(
          style: plain,
          children: [
            for (final run in footer.note)
              TextSpan(text: run.text, style: run.bold ? bold : null),
          ],
        ),
      ),
    );
  }
}

class _FooterActions extends StatelessWidget {
  const _FooterActions(
    this.theme,
    this.footer,
    this.perform, {
    required this.stretched,
  });

  final ResolvedTheme theme;
  final RowsFooter footer;
  final void Function(FormAction action) perform;
  final bool stretched;

  @override
  Widget build(BuildContext context) {
    if (footer.actions.isEmpty) {
      return const SizedBox.shrink();
    }

    Widget button(SectionButton button) => SectionButtonView(
      theme,
      button,
      perform,
      inFooter: true,
      stretched: stretched,
    );

    if (!stretched) {
      // Buttons too wide for one line, at the largest text sizes, run onto
      // the next (`.hp-rows__actions{flex-wrap:wrap}`).
      return Wrap(
        spacing: SheetRows.actionsGap,
        runSpacing: SheetRows.actionsGap,
        children: [for (final action in footer.actions) button(action)],
      );
    }

    return Row(
      children: [
        for (final (index, action) in footer.actions.indexed) ...[
          if (index > 0) const SizedBox(width: SheetRows.actionsGap),
          Expanded(child: button(action)),
        ],
      ],
    );
  }
}

/// An empty list's placeholder (`.hp-empty`): the icon in its tile, the
/// title, the line, and its action, centred on the quiet panel.
class EmptyStateView extends StatelessWidget {
  /// [block] in [theme].
  const EmptyStateView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The placeholder.
  final EmptyStateBlock block;

  /// Runs what its button does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final icon = block.icon;
    final detail = block.detail;
    final action = block.action;
    final side = scaled(context, SheetEmptyState.iconSize);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SheetEmptyState.paddingInline,
        vertical: SheetEmptyState.paddingBlock,
      ),
      decoration: formPanel(
        theme.colors.surface3,
        theme.colors.line,
        theme.radius.panel,
      ),
      child: Column(
        children: [
          if (icon != null) ...[
            ExcludeSemantics(
              child: Container(
                width: side,
                height: side,
                alignment: Alignment.center,
                decoration: formPanel(
                  theme.colors.surface,
                  theme.colors.line,
                  theme.radius.icon,
                ),
                child: StrokedMark(
                  FormIcons.shapes(icon),
                  size: scaled(context, SheetEmptyState.iconGlyph),
                  color: theme.colors.textMuted,
                  mirrored: FormIcons.mirrors(icon),
                ),
              ),
            ),
            const SizedBox(
              height: SheetEmptyState.iconGap + SheetEmptyState.gap,
            ),
          ],
          WholeWords(
            child: Text(
              block.title,
              textAlign: TextAlign.center,
              style: theme.body(
                SheetEmptyState.titleFontSize,
                theme.colors.text,
                weight: SheetWeight.semibold,
              ),
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: SheetEmptyState.gap),
            ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SheetEmptyState.detailMaxWidth,
              ),
              child: WholeWords(
                child: Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: theme.body(
                    SheetEmptyState.detailFontSize,
                    theme.colors.textMuted,
                    lineHeight: SheetEmptyState.detailLineHeight,
                  ),
                ),
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(
              height: SheetEmptyState.gap + SheetEmptyState.actionsGap,
            ),
            SectionButtonView(theme, action, perform),
          ],
        ],
      ),
    );
  }
}

/// The foot of a form that saves several fields at once (`.hp-save-bar`):
/// where the changes stand, in amber while something is unsaved or saving,
/// green once saved and red when refused, and Discard and Save while there
/// is something to save.
class SaveBarView extends StatelessWidget {
  /// [block] in [theme].
  const SaveBarView(
    this.theme,
    this.block,
    this.perform, {
    super.key,
    this.pinned = false,
  });

  /// The look.
  final ResolvedTheme theme;

  /// The bar.
  final SaveBarBlock block;

  /// Runs what each button does.
  final void Function(FormAction action) perform;

  /// The copy the form draws at the foot of the room ([PinnedToRoom]),
  /// rather than the bar in its place.
  final bool pinned;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final pending = block.state == SaveBarState.unsaved || block.saving;
    final fullWidth =
        theme.width < SheetSaveBar.fullWidthBelow || largeText(context);
    final (fill, edge) = pending
        ? (colors.amber.tint, colors.amber.line)
        : block.state == SaveBarState.refused
        ? (colors.red.tint, colors.red.line)
        : (colors.surface2, colors.line);
    final note = _SaveBarNote(theme, block, pending: pending);
    final buttons = [?block.discard, ?block.save];

    Widget button(ButtonBlock button) =>
        ButtonView(theme, button, perform, small: true, stretched: fullWidth);

    final actions = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final (index, each) in buttons.indexed) ...[
          if (index > 0) const SizedBox(width: SheetSaveBar.actionsGap),
          if (fullWidth) Expanded(child: button(each)) else button(each),
        ],
      ],
    );

    final bar = Container(
      constraints: BoxConstraints(
        minHeight: scaled(context, SheetSaveBar.minHeight),
      ),
      padding: const EdgeInsetsDirectional.only(
        start: SheetSaveBar.paddingLeading,
        end: SheetSaveBar.paddingTrailing,
        top: SheetSaveBar.paddingBlock,
        bottom: SheetSaveBar.paddingBlock,
      ),
      alignment: AlignmentDirectional.centerStart,
      decoration: formPanel(fill, edge, theme.radius.panel),
      child: fullWidth
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                note,
                if (buttons.isNotEmpty) ...[
                  const SizedBox(height: SheetSaveBar.rowGap),
                  actions,
                ],
              ],
            )
          : Row(
              children: [
                Expanded(child: note),
                if (buttons.isNotEmpty) ...[
                  const SizedBox(width: SheetSaveBar.columnGap),
                  actions,
                ],
              ],
            ),
    );

    if (pinned) {
      return bar;
    }

    return PinnedToRoom(
      pins: buttons.isNotEmpty || block.saving,
      surface: colors.surface,
      copy: SaveBarView(theme, block, perform, pinned: true),
      child: bar,
    );
  }
}

class _SaveBarNote extends StatelessWidget {
  const _SaveBarNote(this.theme, this.block, {required this.pending});

  final ResolvedTheme theme;
  final SaveBarBlock block;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final ink = pending
        ? colors.amber.ink
        : switch (block.state) {
            SaveBarState.saved => colors.green.accent,
            SaveBarState.refused => colors.error,
            _ => colors.textMuted,
          };
    final strong = pending || block.state != SaveBarState.clean;
    final icon = pending
        ? null
        : switch (block.state) {
            SaveBarState.saved => FormIcon.success,
            SaveBarState.refused => FormIcon.error,
            _ => null,
          };

    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        children: [
          if (pending) ...[
            ExcludeSemantics(
              child: Container(
                width: SheetSaveBar.dotSize,
                height: SheetSaveBar.dotSize,
                decoration: BoxDecoration(
                  color: colors.amber.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: SheetSaveBar.noteGap),
          ],
          if (icon != null) ...[
            StrokedMark(
              FormIcons.shapes(icon),
              size: scaled(context, SheetSaveBar.iconSize),
              color: ink,
            ),
            const SizedBox(width: SheetSaveBar.noteGap),
          ],
          Flexible(
            child: WholeWords(
              child: Text(
                block.note,
                style: theme.body(
                  SheetSaveBar.fontSize,
                  ink,
                  weight: strong ? SheetWeight.semibold : SheetWeight.regular,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
