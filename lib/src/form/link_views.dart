import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'form_action.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'screen_content.dart';
import 'stylesheet.dart';

/// Something pressed that a screen reader hears as a button called [label]:
/// its own words and marks are not read again.
class Pressable extends StatelessWidget {
  /// [child], running [onTap] when pressed; not pressable while [onTap] is
  /// `null`.
  const Pressable({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
    this.hint,
    this.selected,
    this.expanded,
    this.liveRegion = false,
    this.focusNode,
  });

  /// What a screen reader calls it.
  final String label;

  /// What a screen reader says after its name.
  final String? hint;

  /// Runs what it does.
  final VoidCallback? onTap;

  /// Whether it is the chosen one, where it can be.
  final bool? selected;

  /// Whether what it opens is open, where it opens something.
  final bool? expanded;

  /// A screen reader reads its new name when it changes.
  final bool liveRegion;

  /// Its focus, where it takes focus.
  final FocusNode? focusNode;

  /// What it draws.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final pressable = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      selected: selected,
      expanded: expanded,
      liveRegion: liveRegion,
      label: label,
      hint: hint,
      onTap: onTap,
      excludeSemantics: true,
      child: focusNode == null
          ? pressable
          : Focus(focusNode: focusNode, child: pressable),
    );
  }
}

/// A link that runs an action in the form: `.hp-link`, underlined in the
/// link color.
class LinkView extends StatelessWidget {
  /// [link], at [size] or the theme's link size.
  const LinkView(
    this.theme,
    this.link,
    this.perform, {
    super.key,
    this.size,
    this.centred = true,
  });

  /// The look.
  final ResolvedTheme theme;

  /// The link.
  final LinkBlock link;

  /// Runs what it does.
  final void Function(FormAction action) perform;

  /// Its text size, where not the theme's.
  final double? size;

  /// Its words are centred.
  final bool centred;

  @override
  Widget build(BuildContext context) {
    final links = theme.metrics.links;
    final style = theme
        .body(
          size ?? links.fontSize,
          theme.colors.link,
          weight: links.fontWeight,
        )
        .copyWith(decoration: TextDecoration.underline);
    final words = WholeWords(
      child: Text(
        link.label,
        style: style,
        textAlign: centred ? TextAlign.center : TextAlign.start,
      ),
    );

    return Pressable(
      label: link.accessibilityLabel,
      onTap: () => perform(link.action),
      child: !link.back
          ? words
          // `.hp-link` with the back arrow before the words, turned around in
          // a right-to-left language.
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StrokedMark(
                  FormIcons.shapes(FormIcon.back),
                  size: scaled(context, SheetLink.iconSize),
                  color: theme.colors.link,
                  mirrored: FormIcons.mirrors(FormIcon.back),
                ),
                const SizedBox(width: SheetLink.iconGap),
                Flexible(child: words),
              ],
            ),
    );
  }
}

/// Links one under the other, centred: `.hp-links`.
class LinksView extends StatelessWidget {
  /// [links] in [theme].
  const LinksView(this.theme, this.links, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The links.
  final List<LinkBlock> links;

  /// Runs what each does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      for (final (index, link) in links.indexed)
        Padding(
          padding: EdgeInsets.only(
            top: index == 0 ? 0 : theme.metrics.links.gap,
          ),
          child: LinkView(theme, link, perform),
        ),
    ],
  );
}

/// A one-pixel rule in the line color. Screen readers skip it.
class Rule extends StatelessWidget {
  /// A rule in [theme].
  const Rule(this.theme, {super.key});

  /// The look.
  final ResolvedTheme theme;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: Sheet.hairline,
      child: ColoredBox(color: theme.colors.line),
    ),
  );
}

/// The "or" between two ways in: `.hp-divider`, a rule each side.
class DividerView extends StatelessWidget {
  /// [text] between two rules.
  const DividerView(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The word between.
  final String text;

  @override
  Widget build(BuildContext context) {
    final links = theme.metrics.links;

    return Row(
      children: [
        Expanded(child: Rule(theme)),
        SizedBox(width: links.dividerGap),
        Text(
          text,
          style: theme.body(links.dividerFontSize, theme.colors.textMuted),
        ),
        SizedBox(width: links.dividerGap),
        Expanded(child: Rule(theme)),
      ],
    );
  }
}

/// A sentence and its link under a rule: `.hp-sep`. The link wraps under the
/// sentence when narrow.
class FootnoteView extends StatelessWidget {
  /// [block] in [theme].
  const FootnoteView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The sentence and its link.
  final FootnoteBlock block;

  /// Runs what the link does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Rule(theme),
      Padding(
        padding: const EdgeInsets.only(top: SheetLink.footnotePaddingTop),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${block.text} ',
              textAlign: TextAlign.center,
              style: theme.body(
                SheetLink.footnoteFontSize,
                theme.colors.textMuted,
              ),
            ),
            LinkView(
              theme,
              block.link,
              perform,
              size: SheetLink.footnoteFontSize,
            ),
          ],
        ),
      ),
    ],
  );
}

/// A paragraph in the secondary text color: `.hp-p`.
class ParagraphView extends StatelessWidget {
  /// [text] in [theme].
  const ParagraphView(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// What it says.
  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Text(
      text,
      style: theme.body(
        theme.metrics.text.fontSize,
        theme.colors.textSecondary,
      ),
    ),
  );
}

/// A statement the reader agrees to by acting, set apart from the form as
/// `.hp-consent` draws it: a rule on the start side and the words in the
/// secondary text color.
class ConsentView extends StatelessWidget {
  /// [text] in [theme].
  const ConsentView(this.theme, this.text, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// What it says.
  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: BorderDirectional(
        start: BorderSide(
          color: theme.colors.line,
          width: SheetConsent.ruleWidth,
        ),
      ),
    ),
    child: Padding(
      padding: const EdgeInsetsDirectional.only(
        start: SheetConsent.indent - SheetConsent.ruleWidth,
      ),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          style: theme.body(
            SheetConsent.fontSize,
            theme.colors.textSecondary,
            lineHeight: SheetConsent.lineHeight,
          ),
        ),
      ),
    ),
  );
}

/// Who is signed in, as `.hp-who` draws it: a boxed line with its icon, in
/// the success tint when it is the right person, and the link after it (such
/// as Sign out) on the same line where it fits, else under it.
class WhoLineView extends StatelessWidget {
  /// [block] in [theme].
  const WhoLineView(this.theme, this.block, this.perform, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// Who.
  final WhoLineBlock block;

  /// Runs what the link does.
  final void Function(FormAction action) perform;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final ok = block.ok;
    final radius = BorderRadius.circular(theme.radius.panel);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ok ? colors.green.tint : colors.surface,
        borderRadius: radius,
        border: Border.all(
          color: ok ? colors.green.line : colors.line,
          width: Sheet.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SheetWho.paddingInline,
          vertical: SheetWho.paddingBlock,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: SheetWho.iconLift),
              child: StrokedMark(
                FormIcons.shapes(block.icon),
                size: scaled(context, SheetWho.iconSize),
                color: ok ? colors.green.accent : colors.textMuted,
              ),
            ),
            const SizedBox(width: SheetWho.gap),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    block.link == null ? block.text : '${block.text} ',
                    style: theme.body(
                      SheetWho.fontSize,
                      colors.textSecondary,
                      lineHeight: SheetWho.lineHeight,
                    ),
                  ),
                  if (block.link case final link?)
                    LinkView(
                      theme,
                      link,
                      perform,
                      size: SheetWho.fontSize,
                      centred: false,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A part that opens and closes: `.hp-other-factor`, its title in the link
/// color.
class DisclosureView extends StatelessWidget {
  /// [block], drawn in [blockContext], with what it holds drawn by [column].
  const DisclosureView(
    this.block,
    this.blockContext, {
    super.key,
    required this.column,
  });

  /// The disclosure.
  final DisclosureBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  /// Draws what it holds while open.
  final Widget Function(List<Block> blocks) column;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    void toggle() => blockContext.perform(block.toggle);

    return Padding(
      padding: const EdgeInsets.only(top: SheetDisclosure.paddingTop),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            label: block.title,
            expanded: block.isOpen,
            onTap: toggle,
            child: Text(
              block.title,
              style: theme.body(
                theme.metrics.text.fontSize,
                theme.colors.link,
                weight: SheetWeight.semibold,
              ),
            ),
          ),
          if (block.isOpen)
            Padding(
              padding: const EdgeInsets.only(top: SheetDisclosure.openGap),
              child: column(block.blocks),
            ),
        ],
      ),
    );
  }
}
