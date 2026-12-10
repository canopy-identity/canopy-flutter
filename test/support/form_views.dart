import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/appearance.dart';
import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/footer.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/resolved_theme.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'form_fixtures.dart';

/// What a drawn screen did: each edit and each action, in order.
class Drawn {
  final List<(FieldKey, String)> edits = [];
  final List<FormAction> actions = [];
  final List<String> opened = [];
}

/// A phone's size, in logical pixels.
const Size phone = Size(390, 844);

/// Draws [content] as the form does, [width] wide (a phone's unless given),
/// tall enough to hold all of it, and answers what it did.
Future<Drawn> drawScreen(
  WidgetTester tester,
  ScreenContent content, {
  FormFields fields = const FormFields(),
  CanopyDirectAuthTheme? theme,
  CanopyFormAppearance appearance = const CanopyFormAppearance(),
  bool dark = false,
  TextDirection direction = TextDirection.ltr,
  double textScale = 1,
  double width = 390,
  double height = 3200,
  int focusRequest = 0,
  CanopyFormLayout layout = CanopyFormLayout.automatic,
}) async {
  final drawn = Drawn();

  await tester.binding.setSurfaceSize(Size(width, height));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, height),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Localizations(
        locale: const Locale('en'),
        delegates: const [DefaultWidgetsLocalizations.delegate],
        child: Directionality(
          textDirection: direction,
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => DefaultTextStyle(
                  style: const TextStyle(),
                  child: ScreenView(
                    content: content,
                    theme: theme ?? FormFixtures.theme,
                    appearance: appearance,
                    dark: dark,
                    fields: fields,
                    focusRequest: focusRequest,
                    edit: (key, value) => drawn.edits.add((key, value)),
                    perform: drawn.actions.add,
                    open: drawn.opened.add,
                    layout: layout,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  return drawn;
}

/// Takes the drawn screen away and lets its timers and animations end.
Future<void> clearScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
}

/// A finder for what a screen reader hears as exactly [label].
Finder heard(String label) => find.bySemanticsLabel(
  RegExp('^${RegExp.escape(label)}\$', multiLine: true),
);

/// A finder for what a screen reader hears with [label] in it.
Finder heardWith(String label) =>
    find.bySemanticsLabel(RegExp(RegExp.escape(label)));

/// Everything [content] says a reader can see or hear, each checked on the
/// drawn screen: every heading, field, button, link, row and line of text,
/// by the words drawn or the name a screen reader hears.
void expectDrawn(
  ScreenContent content, {
  FormFields fields = const FormFields(),
}) {
  void words(String text) => expect(
    find.textContaining(text, findRichText: true),
    findsWidgets,
    reason: text,
  );
  void named(String label) =>
      expect(heardWith(label), findsWidgets, reason: label);

  if (content.heading case final heading?) {
    words(heading);
  }

  if (content.subtitle case final subtitle?) {
    words(subtitle);
  }

  if (content.context case final line?) {
    words(line);
  }

  if (content.alert case final alert?) {
    named(alert.text);
  }

  if (content.progress case final progress?) {
    named(progress.accessibilityLabel);
  }

  void link(LinkBlock link) => named(link.accessibilityLabel);

  if (content.back case final back?) {
    link(back);
  }

  if (content.tabs case final tabs?) {
    for (final tab in tabs.tabs) {
      named(tab.label);
    }
  }

  List<Block> shown(List<Block> blocks) => [
    for (final block in blocks)
      ...switch (block) {
        DisclosureBlock(:final isOpen, :final blocks) => [
          block,
          if (isOpen) ...shown(blocks),
        ],
        GroupBlock(:final blocks) => shown(blocks),
        SectionBlock(:final blocks) => [block, ...shown(blocks)],
        FieldsetBlock(:final blocks) => [block, ...shown(blocks)],
        BodyBlock(:final blocks) => shown(blocks),
        PairBlock(:final start, :final end) => [start, end],
        _ => [block],
      },
  ];

  for (final section in content.drawnSections) {
    for (final block in shown(section)) {
      switch (block) {
        case FieldBlock():
          named(block.accessibilityLabel);
          words(block.label);

          if (block.error case final error?) {
            words(error);
          }

          if (block.under case final under?) {
            link(under);
          }
        case ButtonBlock():
          named(
            block.busy
                ? block.busyLabel ?? block.label
                : block.accessibilityLabel,
          );
        case LinksBlock(:final links):
          links.forEach(link);
        case DividerBlock(:final text) || ParagraphBlock(:final text):
          words(text);
        case ConsentBlock(:final text):
          words(text);
        case ProvidersBlock(:final buttons):
          for (final button in buttons) {
            named(button.accessibilityLabel);
          }
        case FootnoteBlock(:final text, link: final footnoteLink):
          words(text);
          link(footnoteLink);
        case SummaryBlock(:final items):
          for (final item in items) {
            words(item.term);
            words(item.value);
          }
        case WhoLineBlock(:final text, link: final whoLink):
          words(text);

          if (whoLink != null) {
            link(whoLink);
          }
        case ErrorSummaryBlock(:final title, :final items):
          words(title);

          for (final item in items) {
            named(item.text);
          }
        case SignupFieldBlock():
          named(block.accessibilityLabel);

          if (block.error case final error?) {
            words(error);
          }
        case PairBlock():
          break;
        case ActionsBlock(:final buttons):
          for (final button in buttons) {
            named(button.accessibilityLabel);
          }
        case MethodRowsBlock(:final rows):
          for (final row in rows) {
            named('${row.title}, ${row.detail}');
          }
        case CopyBoxBlock(:final value, :final copy):
          words(value);
          named(copy);
        case CodeGridBlock(:final codes, :final accessibilityLabel):
          named(accessibilityLabel);

          for (final code in codes) {
            words(code);
          }
        case GroupBlock():
          break;
        case StepBlock(:final title):
          words(title);
        case NoticeBlock(:final message):
          named(message.text);
        case DisclosureBlock(:final title):
          named(title);
        case SectionBlock(:final title, :final detail, :final badge):
          words(title);

          if (detail != null) {
            words(detail);
          }

          if (badge != null) {
            words(badge.text);
          }
        case RowsBlock(:final rows, :final footer):
          for (final row in rows) {
            words(row.title);

            if (row.detail case final detail?) {
              words(detail);
            }

            for (final badge in row.badges) {
              words(badge.text);
            }

            switch (row.action) {
              case RowButton(:final label) ||
                  RowLink(:final label) ||
                  RowMenu(:final label):
                named(label);
              case null:
                break;
            }
          }

          for (final action in footer?.actions ?? const <SectionButton>[]) {
            named(action.label);
          }
        case EmptyStateBlock(:final title, :final detail, :final action):
          words(title);

          if (detail != null) {
            words(detail);
          }

          if (action != null) {
            named(action.label);
          }
        case SaveBarBlock(:final note, :final discard, :final save):
          words(note);

          for (final button in [?discard, ?save]) {
            named(
              button.busy
                  ? button.busyLabel ?? button.label
                  : button.accessibilityLabel,
            );
          }
        case DetailBlock(:final text) || HintBlock(:final text):
          words(text);
        case FieldsetBlock(:final legend):
          words(legend);
        case RadioChoicesBlock(:final items):
          for (final item in items) {
            named(item.text);
          }
        case ChoiceBlock(:final title):
          named(title);
        case BodyBlock():
          break;
      }
    }
  }

  for (final item in content.footer?.items ?? const <FooterItem>[]) {
    switch (item) {
      case FooterLink(:final label):
        named(label);
      case FooterAttribution(:final label):
        named(label);
    }
  }
}
