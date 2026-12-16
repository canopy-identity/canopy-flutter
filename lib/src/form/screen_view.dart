import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../direct_api_types.dart';
import 'appearance.dart';
import 'block_context.dart';
import 'block_view.dart';
import 'button_views.dart';
import 'fields.dart';
import 'footer.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'link_views.dart';
import 'list_views.dart';
import 'marks.dart';
import 'message_views.dart';
import 'resolved_theme.dart';
import 'save_bar_pin.dart';
import 'screen_content.dart';
import 'stylesheet.dart';

/// One screen, in the Environment's look: the background, the card with the
/// brand, the head, the alert and the screen's parts, and the footer under
/// the card, scrolling, clear of the system's bars and above the keyboard.
///
/// Each time [focusRequest] changes, as the screen is drawn anew or an
/// action ends, focus moves to the screen's target, and only then, so typing
/// never moves it.
class ScreenView extends StatefulWidget {
  /// [content] in [theme].
  const ScreenView({
    super.key,
    required this.content,
    required this.theme,
    required this.appearance,
    required this.dark,
    required this.fields,
    required this.focusRequest,
    required this.edit,
    required this.perform,
    required this.open,
    this.layout = CanopyFormLayout.automatic,
    this.avoidsInsets = true,
  });

  /// The screen.
  final ScreenContent content;

  /// The Environment's look.
  final CanopyDirectAuthTheme theme;

  /// What the app lays over it.
  final CanopyFormAppearance appearance;

  /// Drawn dark.
  final bool dark;

  /// What has been typed.
  final FormFields fields;

  /// Rises each time focus should move to the screen's target.
  final int focusRequest;

  /// Types a value into a field.
  final void Function(FieldKey key, String value) edit;

  /// Runs what a control does.
  final void Function(FormAction action) perform;

  /// Opens a web address in the browser.
  final void Function(String url) open;

  /// Card, no card, or as the width decides.
  final CanopyFormLayout layout;

  /// The content keeps clear of the system's bars, the display cutout and
  /// the keyboard; `false` where the app already keeps the form clear of
  /// them.
  final bool avoidsInsets;

  @override
  State<ScreenView> createState() => _ScreenViewState();
}

class _ScreenViewState extends State<ScreenView> {
  final FormFocusNodes _focus = FormFocusNodes();
  final FocusNode _summaryFocus = FocusNode(debugLabel: 'error summary');
  bool _onEmail = false;
  int _focusing = 0;

  @override
  void initState() {
    super.initState();
    _moveFocus();
  }

  @override
  void didUpdateWidget(ScreenView old) {
    super.didUpdateWidget(old);

    if (old.focusRequest != widget.focusRequest) {
      _moveFocus();
    }
  }

  @override
  void dispose() {
    _focusing += 1;
    _focus.dispose();
    _summaryFocus.dispose();
    super.dispose();
  }

  /// Once the frame that draws the screen is done, focus moves to its
  /// target; a field only just drawn, or only just enabled again after a
  /// request, takes it a moment later.
  void _moveFocus() {
    final request = _focusing += 1;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      for (var attempt = 0; attempt < Sheet.focusAttempts; attempt += 1) {
        if (!mounted || request != _focusing) {
          return;
        }

        final FocusNode? target;

        switch (widget.content.focus) {
          case FieldFocus(:final key):
            target = _focus[key];
          case ErrorSummaryFocus():
            target = _summaryFocus.context == null ? null : _summaryFocus;
          case ButtonFocus() || null:
            return;
        }

        if (target != null && target.canRequestFocus) {
          target.requestFocus();

          return;
        }

        await Future<void>.delayed(Sheet.focusStep);
      }
    });
  }

  void _focusChanged(FieldKey key, {required bool focused}) {
    // Leaving the email field asks for its address to be looked up, as the
    // field's `change` does on the web.
    if (key != FieldName.email) {
      return;
    }

    if (_onEmail && !focused) {
      widget.perform(FormCommand.leftEmail);
    }

    _onEmail = focused;
  }

  void _perform(FormAction action) {
    // A refusal in the error summary moves focus to its field.
    if (action case FocusField(:final key)) {
      _focus[key]?.requestFocus();

      return;
    }

    widget.perform(action);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final resolved = ResolvedTheme(
        widget.theme,
        dark: widget.dark,
        width: constraints.maxWidth,
        appearance: widget.appearance,
        platform: defaultTargetPlatform,
        textScaler: MediaQuery.textScalerOf(context),
        layout: widget.layout,
      );
      final blockContext = BlockContext(
        theme: resolved,
        fields: widget.fields,
        edit: widget.edit,
        focus: _focus,
        summaryFocus: _summaryFocus,
        next: nextFields([
          for (final section in widget.content.drawnSections) ...section,
        ]),
        focusChanged: _focusChanged,
        perform: _perform,
        open: widget.open,
      );

      // A line's height spaces the lines of a text, not the text from
      // what is above and below it, as each phone's own text does.
      return DefaultTextHeightBehavior(
        textHeightBehavior: Sheet.textHeight,
        child: _Page(
          resolved,
          widget.content,
          blockContext,
          widget.open,
          avoidsInsets: widget.avoidsInsets,
        ),
      );
    },
  );
}

/// The page: the card, then the footer under it (`.hp-col`), centred on a
/// wide screen.
class _Page extends StatelessWidget {
  const _Page(
    this.theme,
    this.content,
    this.blockContext,
    this.open, {
    required this.avoidsInsets,
  });

  final ResolvedTheme theme;
  final ScreenContent content;
  final BlockContext blockContext;
  final void Function(String url) open;
  final bool avoidsInsets;

  @override
  Widget build(BuildContext context) {
    final card = theme.card;
    final media = avoidsInsets
        ? MediaQuery.of(context)
        : const MediaQueryData();
    // The system bars, the display cutout and the keyboard, less whatever
    // an ancestor already kept the form clear of: the background fills the
    // space given, the content stays clear, and an inset is never taken
    // twice.
    final clear = EdgeInsets.fromLTRB(
      media.padding.left,
      media.padding.top,
      media.padding.right,
      math.max(media.padding.bottom, media.viewInsets.bottom),
    );
    final column = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: theme.isCompact
            ? double.infinity
            : content.wide
            ? card.wideMaxWidth
            : card.maxWidth,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          card.pagePaddingInline,
          card.pagePaddingTop,
          card.pagePaddingInline,
          card.pagePaddingBottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardView(theme, child: _CardBody(theme, content, blockContext)),
            if (content.footer case final footer?) ...[
              SizedBox(height: card.columnGap),
              FooterView(theme, footer, open),
            ],
          ],
        ),
      ),
    );

    return ColoredBox(
      color: theme.colors.background,
      child: Stack(
        children: [
          // On a phone the card runs from the top edge, as the hosted page's
          // does, so the strip under the status bar wears the card's surface.
          // It is always drawn, with no height on a wide screen, so turning
          // the phone keeps the form below it, with what is typed, focused
          // and scrolled, rather than drawing it anew.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: theme.isCompact ? clear.top : 0,
            child: ColoredBox(color: theme.colors.surface),
          ),
          Positioned.fill(
            child: Padding(
              padding: clear,
              child: LayoutBuilder(
                builder: (context, viewport) => SaveBarPinScope(
                  child: SingleChildScrollView(
                    // On iOS a drag lowers the keyboard, as the native form's
                    // does: a number pad has no key that lowers it.
                    keyboardDismissBehavior:
                        defaultTargetPlatform == TargetPlatform.iOS
                        ? ScrollViewKeyboardDismissBehavior.onDrag
                        : ScrollViewKeyboardDismissBehavior.manual,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: viewport.maxHeight,
                        minWidth: viewport.maxWidth,
                      ),
                      child: Align(
                        alignment: theme.isCompact
                            ? Alignment.topCenter
                            : Alignment.center,
                        child: column,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The card: its fill, border, shadow, and the padding the theme sets.
class CardView extends StatelessWidget {
  /// A card in [theme] holding [child].
  const CardView(this.theme, {super.key, required this.child});

  /// The look.
  final ResolvedTheme theme;

  /// What it holds.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final card = theme.card;
    final edge = card.bordered ? theme.colors.line : theme.colors.surface;
    // A side the theme gives no width is not drawn (a zero width would be a
    // hairline).
    BorderSide sideOf(double width) =>
        width <= 0 ? BorderSide.none : BorderSide(color: edge, width: width);
    final side = sideOf(card.borderWidth);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        card.paddingInline,
        card.paddingTop,
        card.paddingInline,
        card.paddingBottom,
      ),
      decoration: BoxDecoration(
        color: theme.colors.surface,
        borderRadius: BorderRadius.circular(theme.radius.card),
        border: card.borderWidth <= 0 && card.borderBottomWidth <= 0
            ? null
            // The compact card's bottom edge is heavier than its sides
            // (`border-bottom-width`).
            : Border(
                left: side,
                top: side,
                right: side,
                bottom: sideOf(card.borderBottomWidth),
              ),
        boxShadow: [for (final layer in card.shadow) layer.box],
      ),
      child: child,
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody(this.theme, this.content, this.blockContext);

  final ResolvedTheme theme;
  final ScreenContent content;
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final spacing = theme.metrics.spacing;
    final brand = theme.showsBrand;
    final hasHead =
        content.heading != null ||
        content.subtitle != null ||
        content.mark != null ||
        content.context != null ||
        content.progress != null ||
        content.back != null ||
        brand;
    final sections = content.drawnSections;
    final onCard = content.sectionsOnCard;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (brand)
          Padding(
            padding: EdgeInsets.only(bottom: theme.metrics.brand.marginBottom),
            child: BrandMark(theme),
          ),
        if (content.progress case final progress?)
          // `.hp-progress{margin:-6px 0 24px}`: drawn into the card's top
          // padding.
          Transform.translate(
            offset: const Offset(0, SheetProgress.lift),
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: SheetProgress.marginBottom + SheetProgress.lift,
              ),
              child: StepProgressView(theme, progress),
            ),
          ),
        if (content.back case final back?)
          Padding(
            padding: const EdgeInsets.only(bottom: SheetBack.marginBottom),
            child: BackLinkView(theme, back, blockContext.perform),
          ),
        _ScreenHead(theme, content),
        if (content.tabs case final tabs?)
          Padding(
            padding: EdgeInsets.only(
              top: hasHead ? theme.metrics.tabs.marginTop : 0,
            ),
            child: TabsView(theme, tabs, blockContext.perform),
          ),
        if (content.alert case final alert?)
          // Under the tabs (`.hp-tabs+.hp-slot{margin-top:24px}`), or under
          // the head.
          Padding(
            padding: EdgeInsets.only(
              top: content.tabs != null
                  ? SheetTabs.alertGap
                  : hasHead
                  ? spacing.alertGap
                  : 0,
            ),
            child: AlertView(theme, alert),
          ),
        if (sections.isNotEmpty)
          // A section standing on the card keeps its own margin; a form
          // stands under the alert, or under the head or the tabs.
          Padding(
            padding: EdgeInsets.only(
              top: onCard
                  ? SheetSection.marginTop
                  : content.alert != null
                  ? spacing.alertBodyGap
                  : hasHead || content.tabs != null
                  ? spacing.bodyGap
                  : 0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, section) in sections.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      top: index == 0
                          ? 0
                          : onCard
                          ? SheetSection.marginTop
                          : spacing.bodyGap,
                    ),
                    child: BlockColumn(section, blockContext, onCard: onCard),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The mark, the context line, the heading and the subtitle, centred; a
/// wide screen's head stands at the start, but an outcome's, with its mark,
/// stays centred (`.hp-col--wide .hp-head{align-items:flex-start}`,
/// `.hp-col--wide .hp-head--outcome`).
class _ScreenHead extends StatelessWidget {
  const _ScreenHead(this.theme, this.content);

  final ResolvedTheme theme;
  final ScreenContent content;

  @override
  Widget build(BuildContext context) {
    final heading = theme.metrics.heading;
    final leading = content.wide && content.mark == null;
    final align = leading ? TextAlign.start : TextAlign.center;

    return Column(
      crossAxisAlignment: leading
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (content.mark case final mark?)
          Padding(
            padding: EdgeInsets.only(bottom: heading.markGap),
            child: _ScreenMarkView(theme, mark),
          ),
        if (content.context case final line?)
          Padding(
            padding: EdgeInsets.only(bottom: heading.contextGap),
            child: _ContextLine(theme, line),
          ),
        if (content.heading case final title?)
          Semantics(
            header: true,
            child: WholeWords(
              child: Text(
                title,
                textAlign: align,
                style: theme.body(
                  theme.headingFontSize,
                  theme.colors.text,
                  weight: heading.fontWeight,
                  lineHeight: heading.lineHeight,
                  family: theme.headingFont,
                  letterSpacing: heading.letterSpacing * theme.headingFontSize,
                ),
              ),
            ),
          ),
        if (content.subtitle case final subtitle?)
          Padding(
            padding: EdgeInsets.only(
              top: content.heading == null ? 0 : heading.subtitleGap,
            ),
            child: Text(
              subtitle,
              textAlign: align,
              style: theme.body(
                theme.metrics.text.fontSize,
                theme.colors.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

/// The line above the heading, such as what an invitation is to
/// (`.hp-context`).
class _ContextLine extends StatelessWidget {
  const _ContextLine(this.theme, this.text);

  final ResolvedTheme theme;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: SheetContext.paddingInline,
      vertical: SheetContext.paddingBlock,
    ),
    decoration: ShapeDecoration(
      color: theme.colors.surface2,
      shape: StadiumBorder(
        side: BorderSide(color: theme.colors.line, width: Sheet.hairline),
      ),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: theme.body(
        theme.metrics.heading.contextFontSize,
        theme.colors.textSecondary,
      ),
    ),
  );
}

/// Where the person is in the steps of signing in (`.hp-progress`): the
/// count on the end side, a segment per step, done ones faded, and on a wide
/// card each step's name under its segment.
class StepProgressView extends StatelessWidget {
  /// [progress] in [theme].
  const StepProgressView(this.theme, this.progress, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The steps.
  final StepProgress progress;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final spoken = [
      for (final step in progress.steps) step.accessibilityLabel,
      progress.count,
    ].join(', ');
    final last = progress.steps.length - 1;

    return Semantics(
      container: true,
      label: progress.accessibilityLabel,
      value: spoken,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: scaled(context, SheetProgress.topMinHeight),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                progress.count,
                style: theme
                    .body(
                      SheetProgress.countFontSize,
                      colors.textMuted,
                      weight: SheetWeight.semibold,
                    )
                    .copyWith(
                      fontFeatures: const [
                        FontFeature(SheetFonts.tabularFigures),
                      ],
                    ),
              ),
            ),
          ),
          const SizedBox(height: SheetProgress.gap),
          Row(
            children: [
              for (final (index, step) in progress.steps.indexed) ...[
                if (index > 0) const SizedBox(width: SheetProgress.segmentGap),
                Expanded(
                  child: Opacity(
                    opacity: step.status == ProgressStatus.done
                        ? SheetProgress.doneOpacity
                        : Sheet.opaque,
                    child: Container(
                      height: SheetProgress.segmentHeight,
                      decoration: BoxDecoration(
                        color: step.status == ProgressStatus.upcoming
                            ? colors.line
                            : colors.link,
                        borderRadius: BorderRadius.circular(
                          SheetProgress.segmentRadius,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (!theme.isCompact) ...[
            const SizedBox(height: SheetProgress.gap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (final (index, step) in progress.steps.indexed) ...[
                  if (index > 0) const SizedBox(width: SheetProgress.labelGap),
                  // The first name stands on the start side, the last on the
                  // end side, any between in the middle; a lone one on the
                  // start side.
                  Expanded(
                    child: Align(
                      alignment: index == 0 || last == 0
                          ? AlignmentDirectional.centerStart
                          : index == last
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.center,
                      child: _StepLabel(theme, step),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StepLabel extends StatelessWidget {
  const _StepLabel(this.theme, this.step);

  final ResolvedTheme theme;
  final ProgressStep step;

  @override
  Widget build(BuildContext context) {
    final current = step.status == ProgressStatus.current;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (step.status == ProgressStatus.done) ...[
          StrokedMark(
            FormIcons.tick,
            size: scaled(context, SheetProgress.labelIconSize),
            color: theme.colors.link,
          ),
          const SizedBox(width: SheetProgress.labelIconGap),
        ],
        Flexible(
          child: Text(
            step.title,
            style: theme.body(
              SheetProgress.labelFontSize,
              current ? theme.colors.text : theme.colors.textMuted,
              weight: current ? SheetWeight.semibold : SheetWeight.regular,
            ),
          ),
        ),
      ],
    );
  }
}

/// The mark above a heading, in a panel of its tone.
class _ScreenMarkView extends StatelessWidget {
  const _ScreenMarkView(this.theme, this.mark);

  final ResolvedTheme theme;
  final ScreenMark mark;

  @override
  Widget build(BuildContext context) {
    final heading = theme.metrics.heading;
    final colors = theme.colors;
    final (fill, ink, edge) = switch (mark.tone) {
      MarkTone.success => (
        colors.green.tint,
        colors.green.accent,
        colors.green.line,
      ),
      MarkTone.quiet => (colors.surface2, colors.textSecondary, colors.line),
      null => (colors.tint, colors.link, colors.tintStrong),
    };
    final size = scaled(context, heading.markSize);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(theme.radius.mark),
        border: Border.all(color: edge, width: Sheet.hairline),
      ),
      child: StrokedMark(
        FormIcons.shapes(mark.icon),
        size: scaled(context, heading.markIconSize),
        color: ink,
      ),
    );
  }
}

/// The brand above the heading: the app's logo, else the theme's (a full
/// logo, or an icon beside the name), else the name alone. A logo that is
/// still loading, or cannot be read, is drawn as what stands without it: the
/// name, where the theme has one.
class BrandMark extends StatelessWidget {
  /// The brand in [theme].
  const BrandMark(this.theme, {super.key});

  /// The look.
  final ResolvedTheme theme;

  @override
  Widget build(BuildContext context) {
    final brand = theme.metrics.brand;
    final logo = theme.logo;
    final bounds = BoxConstraints(
      maxWidth: brand.logoMaxWidth,
      maxHeight: brand.logoMaxHeight,
    );

    if (theme.appLogo case final image?) {
      return Center(
        child: ConstrainedBox(
          constraints: bounds,
          child: Image(
            image: image,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      );
    }

    final name = _name();

    if (logo == null) {
      return Center(child: name);
    }

    if (logo.kind == CanopyLogoKind.full) {
      return Center(
        child: _RemoteLogo(
          logo.url,
          constraints: bounds,
          alt: logo.alt,
          without: name,
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RemoteLogo(
          logo.url,
          constraints: BoxConstraints.tight(Size.square(brand.iconSize)),
          alt: theme.brandName == null ? logo.alt : null,
          trailingGap: theme.brandName == null ? 0 : brand.iconGap,
          without: const SizedBox.shrink(),
        ),
        Flexible(child: name),
      ],
    );
  }

  Widget _name() {
    final brand = theme.metrics.brand;

    return switch (theme.brandName) {
      final name? => Text(
        name,
        textAlign: TextAlign.center,
        style: theme.body(
          brand.wordmarkFontSize,
          theme.colors.text,
          weight: brand.wordmarkFontWeight,
          family: theme.headingFont,
          letterSpacing: brand.wordmarkLetterSpacing * brand.wordmarkFontSize,
        ),
      ),
      null => const SizedBox.shrink(),
    };
  }
}

/// An image read from [url], drawn as [without] until it is read and when it
/// cannot be.
class _RemoteLogo extends StatelessWidget {
  const _RemoteLogo(
    this.url, {
    required this.constraints,
    required this.alt,
    required this.without,
    this.trailingGap = 0,
  });

  final String url;
  final BoxConstraints constraints;
  final String? alt;
  final Widget without;
  final double trailingGap;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);

    if (uri == null || !uri.hasScheme) {
      return without;
    }

    return Image.network(
      url,
      fit: BoxFit.contain,
      semanticLabel: alt,
      excludeFromSemantics: alt == null,
      frameBuilder: (context, child, frame, synchronous) =>
          frame == null && !synchronous
          ? without
          : Padding(
              padding: EdgeInsetsDirectional.only(end: trailingGap),
              child: ConstrainedBox(constraints: constraints, child: child),
            ),
      errorBuilder: (context, error, stack) => without,
    );
  }
}

/// The support, terms and privacy links and the attribution mark under the
/// card.
class FooterView extends StatelessWidget {
  /// [footer] in [theme], opening its links with [open].
  const FooterView(this.theme, this.footer, this.open, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// The links and the mark.
  final FormFooter footer;

  /// Opens a link.
  final void Function(String url) open;

  @override
  Widget build(BuildContext context) {
    final metrics = theme.metrics.footer;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: theme.card.paddingInline),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: metrics.columnGap,
        runSpacing: metrics.rowGap,
        children: [
          for (final item in footer.items)
            switch (item) {
              FooterLink(:final label, :final url) => Pressable(
                label: label,
                onTap: () => open(url),
                child: Text(
                  label,
                  style: theme
                      .body(metrics.fontSize, theme.colors.footer)
                      .copyWith(decoration: TextDecoration.underline),
                ),
              ),
              FooterAttribution(:final label) => Semantics(
                container: true,
                image: true,
                label: label,
                child: StrokedMark(
                  FormIcons.attribution,
                  size: scaled(context, metrics.attributionSize),
                  color: theme.colors.footer,
                  viewBox: SheetAttribution.viewBox,
                  strokeWidth: SheetAttribution.branchWidth,
                ),
              ),
            },
        ],
      ),
    );
  }
}

/// The form before it has a look to draw a screen in: a spinner while
/// loading, or the failed load in the system's colors with the platforms'
/// own spacing: the sentence, Try again, and Cancel when asked.
class PlainStatusView extends StatelessWidget {
  /// The spinner, or [failure] when the load failed.
  const PlainStatusView({
    super.key,
    required this.dark,
    this.failure,
    this.retry,
    this.cancel,
    this.retryLabel,
    this.cancelLabel,
  });

  /// Drawn dark.
  final bool dark;

  /// Why the form could not load, or `null` while it loads.
  final String? failure;

  /// What Try again says.
  final String? retryLabel;

  /// What Cancel says, when it is drawn.
  final String? cancelLabel;

  /// Loads the form again.
  final VoidCallback? retry;

  /// Cancels.
  final VoidCallback? cancel;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final ground = dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final style = TextStyle(
      color: ink,
      fontSize: kDefaultFontSize,
      letterSpacing: ResolvedTheme.systemTracking(
        defaultTargetPlatform,
        MediaQuery.textScalerOf(context).scale(kDefaultFontSize),
      ),
    );
    final failure = this.failure;

    return ColoredBox(
      color: ground,
      child: SafeArea(
        child: Center(
          child: failure == null
              ? Spinner(
                  size: scaled(
                    context,
                    SheetButton.spinnerSize * SheetButton.loadingSpinnerScale,
                  ),
                  color: ink,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(SheetPlainFailure.padding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          failure,
                          textAlign: TextAlign.center,
                          style: style,
                        ),
                      ),
                      const SizedBox(height: SheetPlainFailure.gap),
                      Pressable(
                        label: retryLabel ?? '',
                        onTap: retry,
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: SheetPlainFailure.minHeight,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: SheetPlainFailure.paddingInline,
                            vertical: SheetPlainFailure.paddingBlock,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              SheetPlainFailure.radius,
                            ),
                            border: Border.all(
                              color: ink,
                              width: SheetPlainFailure.edge,
                            ),
                          ),
                          child: Text(
                            retryLabel ?? '',
                            textAlign: TextAlign.center,
                            style: style,
                          ),
                        ),
                      ),
                      if (cancelLabel case final label?) ...[
                        const SizedBox(height: SheetPlainFailure.gap),
                        Pressable(
                          label: label,
                          onTap: cancel,
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: style.copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: ink,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
