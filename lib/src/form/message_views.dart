import 'package:flutter/widgets.dart';

import 'block_context.dart';
import 'blocks.dart';
import 'button_views.dart';
import 'form_action.dart';
import 'link_views.dart';
import 'marks.dart';
import 'resolved_theme.dart';
import 'screen_content.dart';
import 'stylesheet.dart';
import 'words.dart';

/// A message in the alert slot, or inside the form, in a panel of its tone,
/// read out when it appears or changes.
class AlertView extends StatelessWidget {
  /// [message] in [theme].
  const AlertView(this.theme, this.message, {super.key});

  /// The look.
  final ResolvedTheme theme;

  /// What it says.
  final FormMessage message;

  @override
  Widget build(BuildContext context) {
    final alerts = theme.metrics.alerts;
    final colors = theme.colors;
    final (status, markColor, icon) = switch (message.tone) {
      MessageTone.error => (colors.red, colors.error, FormIcon.error),
      MessageTone.success => (
        colors.green,
        colors.green.accent,
        FormIcon.success,
      ),
      MessageTone.warning => (
        colors.amber,
        colors.amber.accent,
        FormIcon.warning,
      ),
    };
    final spoken = [?message.title, message.text].join('. ');

    return Semantics(
      container: true,
      liveRegion: true,
      label: spoken,
      excludeSemantics: true,
      child: _Panel(
        theme,
        status,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: SheetAlert.iconLift),
              child: StrokedMark(
                FormIcons.shapes(icon),
                size: scaled(context, alerts.iconSize),
                color: markColor,
              ),
            ),
            SizedBox(width: alerts.gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.title case final title?)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: lineSpacing(
                          context,
                          above: alerts.fontSize,
                          below: alerts.fontSize,
                          lineHeight: alerts.lineHeight,
                        ),
                      ),
                      child: Text(
                        title,
                        style: theme.body(
                          alerts.fontSize,
                          status.ink,
                          weight: alerts.titleFontWeight,
                          lineHeight: alerts.lineHeight,
                        ),
                      ),
                    ),
                  Text(
                    message.text,
                    style: theme.body(
                      alerts.fontSize,
                      status.ink,
                      lineHeight: alerts.lineHeight,
                    ),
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

/// A status's panel: its tint, its edge, and the alerts' padding.
class _Panel extends StatelessWidget {
  const _Panel(this.theme, this.status, {required this.child});

  final ResolvedTheme theme;
  final ResolvedStatus status;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final alerts = theme.metrics.alerts;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: alerts.paddingInline,
        vertical: alerts.paddingBlock,
      ),
      decoration: BoxDecoration(
        color: status.tint,
        borderRadius: BorderRadius.circular(theme.radius.panel),
        border: Border.all(color: status.line, width: Sheet.hairline),
      ),
      child: child,
    );
  }
}

/// The refusals of a screen with several, as `.hp-errors` draws them: a red
/// panel, its title, and each refusal as a link that moves focus to its
/// field. It takes focus itself when the screen is drawn with it, and is read
/// out when it appears.
class ErrorSummaryView extends StatelessWidget {
  /// [block] drawn in [blockContext].
  const ErrorSummaryView(this.block, this.blockContext, {super.key});

  /// The refusals.
  final ErrorSummaryBlock block;

  /// What every block reads.
  final BlockContext blockContext;

  @override
  Widget build(BuildContext context) {
    final theme = blockContext.theme;
    final alerts = theme.metrics.alerts;
    final status = theme.colors.red;

    return Focus(
      focusNode: blockContext.summaryFocus,
      child: Semantics(
        container: true,
        liveRegion: true,
        explicitChildNodes: true,
        child: _Panel(
          theme,
          status,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: SheetAlert.iconLift),
                child: StrokedMark(
                  FormIcons.shapes(FormIcon.error),
                  size: scaled(context, alerts.iconSize),
                  color: theme.colors.error,
                ),
              ),
              SizedBox(width: alerts.gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: WholeWords(
                        child: Text(
                          block.title,
                          style: theme.body(
                            alerts.fontSize,
                            status.ink,
                            weight: alerts.titleFontWeight,
                            lineHeight: alerts.lineHeight,
                          ),
                        ),
                      ),
                    ),
                    for (final (index, item) in block.items.indexed)
                      Padding(
                        padding: EdgeInsets.only(
                          top: index == 0
                              ? SheetAlert.listGap
                              : SheetAlert.itemGap,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // The list's marker, in the indent
                            // (`.hp-errors ul`).
                            SizedBox(
                              width: SheetAlert.listIndent,
                              child: ExcludeSemantics(
                                child: Text(
                                  Sheet.listMarker,
                                  style: theme.body(
                                    alerts.fontSize,
                                    status.ink,
                                  ),
                                ),
                              ),
                            ),
                            Flexible(
                              child: Pressable(
                                label: item.text,
                                onTap: () => blockContext.perform(
                                  FocusField(item.field),
                                ),
                                child: Text(
                                  item.text,
                                  style: theme
                                      .body(
                                        alerts.fontSize,
                                        status.ink,
                                        weight: SheetWeight.semibold,
                                        lineHeight: alerts.lineHeight,
                                      )
                                      .copyWith(
                                        decoration: TextDecoration.underline,
                                      ),
                                ),
                              ),
                            ),
                          ],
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
