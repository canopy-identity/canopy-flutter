import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/button_views.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/link_views.dart';
import 'package:canopy_flutter/src/form/resolved_theme.dart';
import 'package:canopy_flutter/src/form/stylesheet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/account_catalog.dart';
import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// iOS's largest text size: the body's 53 points over its 17.
const double largest = 53 / 17;

/// A button's, a method row's, a link's or a heading's words at the largest
/// text size: they wrap between words, and a word wider than the space
/// shrinks the words until it fits, never breaking inside it; a tab's label
/// stays on its one line, shrinking to fit.
void main() {
  const style = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

  /// How [label] is drawn in a box [width] wide at [scale]: the scale it is
  /// painted at and the lines it takes.
  Future<({double scale, int lines})> drawn(
    WidgetTester tester,
    String label, {
    required double width,
    double scale = largest,
    bool oneLine = false,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: width,
              child: WholeWords(
                oneLine: oneLine,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: oneLine ? 1 : null,
                  style: style,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final box = tester.renderObject<RenderWholeWords>(find.byType(WholeWords));
    final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
    final tops = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: label.length),
        )
        .map((it) => it.top.round())
        .toSet();

    return (scale: box.scaleFor(width), lines: tops.length);
  }

  testWidgets('a word that fits is drawn at its size on one line', (
    tester,
  ) async {
    expect(await drawn(tester, 'Continue', width: 420), (scale: 1, lines: 1));
  });

  testWidgets('a word wider than its button shrinks to fit, whole', (
    tester,
  ) async {
    final word = await drawn(tester, 'Continue', width: 300);

    expect(word.lines, 1);
    expect(word.scale, lessThan(1));
    expect(word.scale, greaterThan(SheetButton.leastScale));
  });

  testWidgets('words that each fit wrap between them at their size', (
    tester,
  ) async {
    expect(await drawn(tester, 'Use a code', width: 260), (scale: 1, lines: 2));
  });

  testWidgets('a word shrinks no further than the least scale', (tester) async {
    final word = await drawn(tester, 'Authentication', width: 200);

    expect(word.scale, SheetButton.leastScale);
  });

  testWidgets('its least width is its longest word at full size', (
    tester,
  ) async {
    await drawn(tester, 'Continue', width: 300);

    final box = tester.renderObject<RenderWholeWords>(find.byType(WholeWords));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('Continue'),
    );

    expect(
      box.getMinIntrinsicWidth(double.infinity),
      paragraph.getMinIntrinsicWidth(double.infinity),
    );
  });

  group('one line', () {
    testWidgets('words that would wrap shrink together onto one line', (
      tester,
    ) async {
      final wrapped = await drawn(tester, 'Sign out', width: 300);

      expect(wrapped, (scale: 1, lines: 2));

      final kept = await drawn(tester, 'Sign out', width: 300, oneLine: true);

      expect(kept.lines, 1);
      expect(kept.scale, lessThan(1));
      expect(kept.scale, greaterThan(SheetButton.leastScale));

      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Sign out'),
      );

      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        tester.getSize(find.byType(WholeWords)).width,
        lessThanOrEqualTo(300),
      );
    });

    testWidgets('words that fit are drawn at their size', (tester) async {
      expect(await drawn(tester, 'Profile', width: 420, oneLine: true), (
        scale: 1,
        lines: 1,
      ));
    });

    testWidgets('a label too wide even at half its size shrinks further, '
        'whole and never cut', (tester) async {
      final kept = await drawn(
        tester,
        'Security settings',
        width: 200,
        oneLine: true,
      );

      expect(kept.lines, 1);
      expect(kept.scale, lessThan(SheetButton.leastScale));

      final box = tester.renderObject<RenderWholeWords>(
        find.byType(WholeWords),
      );
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Security settings'),
      );

      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        paragraph.constraints.maxWidth,
        greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
      );
      expect(box.size.width, lessThanOrEqualTo(200));
    });

    testWidgets('a change to one line lays the words out again', (
      tester,
    ) async {
      await drawn(tester, 'Sign out', width: 300);
      await drawn(tester, 'Sign out', width: 300, oneLine: true);

      final box = tester.renderObject<RenderWholeWords>(
        find.byType(WholeWords),
      );

      expect(box.oneLine, isTrue);
      expect(box.scaleFor(300), lessThan(1));
    });
  });

  group('a link', () {
    /// How a link saying [label] is drawn in a box [width] wide at [scale]:
    /// the scale it is painted at, the lines it takes and its text size.
    Future<({double scale, int lines, double size})> link(
      WidgetTester tester,
      String label, {
      required double width,
      double scale = largest,
    }) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: width,
                child: LinkView(
                  ResolvedTheme(FormFixtures.theme, dark: false, width: 390),
                  LinkBlock(
                    label: label,
                    action: FormCommand.openSignUp,
                    accessibilityLabel: label,
                  ),
                  (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      final box = tester.renderObject<RenderWholeWords>(
        find.byType(WholeWords),
      );
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      final tops = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: label.length),
          )
          .map((it) => it.top.round())
          .toSet();
      final drawnWidth = tester.getSize(find.byType(WholeWords)).width;

      return (scale: box.scaleFor(width), lines: tops.length, size: drawnWidth);
    }

    testWidgets('a long word shrinks to fit, whole', (tester) async {
      final word = await link(tester, 'Registration', width: 300);

      expect(word.lines, 1);
      expect(word.scale, lessThan(1));
      expect(word.scale, greaterThan(SheetButton.leastScale));
      expect(word.size, lessThanOrEqualTo(300));
    });

    testWidgets('words that each fit wrap between them at their size', (
      tester,
    ) async {
      final words = await link(tester, 'Use a code', width: 260);

      expect(words.scale, 1);
      expect(words.lines, greaterThan(1));
    });

    testWidgets('at the default text size it is drawn as before', (
      tester,
    ) async {
      final words = await link(
        tester,
        'Use a different email',
        width: 390,
        scale: 1,
      );
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Use a different email'),
      );

      expect(words.scale, 1);
      expect(words.lines, 1);
      expect(words.size, paragraph.size.width);
    });
  });

  group('every button and method row at the largest text size', () {
    final words = FormFixtures.words;
    final screens = {
      for (final entry in CatalogStates(words).screens()) entry.id: entry,
    };
    const states = [
      'sign-in/login-password',
      'sign-in/login-password~every-way',
      'sign-up/register',
      'second-factor/totp-choice',
      'set-up/enroll-totp-choice',
      'set-up/codes-then-signed-in-verified',
    ];

    for (final id in states) {
      for (final width in [390.0, 320.0]) {
        testWidgets('$id, $width wide: no word is broken', (tester) async {
          final entry = screens[id]!;

          await drawScreen(
            tester,
            entry.content(words),
            fields: entry.fields,
            textScale: largest,
            width: width,
            height: 9000,
          );

          final boxes = tester
              .renderObjectList<RenderWholeWords>(find.byType(WholeWords))
              .toList();

          expect(boxes, isNotEmpty);

          final shrunkFully = <String>[];

          for (final box in boxes) {
            final paragraph = box.child! as RenderParagraph;
            final longest = paragraph.getMinIntrinsicWidth(double.infinity);
            final text = paragraph.text.toPlainText();

            // The words are laid out at least as wide as their longest
            // word, so the line breaker only breaks between words, unless
            // they shrank as far as they may. The test font draws every
            // letter a square, far wider than a real font's.
            if (box.scaleFor(box.constraints.maxWidth) >
                SheetButton.leastScale) {
              expect(
                paragraph.constraints.maxWidth,
                greaterThanOrEqualTo(longest),
                reason: text,
              );
            } else {
              shrunkFully.add(text);
            }
          }

          // Most words fit once shrunk, even in the test font.
          expect(
            shrunkFully.length,
            lessThan(boxes.length),
            reason: '$shrunkFully',
          );
          expect(tester.takeException(), isNull);
          await clearScreen(tester);
        });
      }
    }
  });

  group(
    'every heading and tab of the account form at the largest text size',
    () {
      final entries = AccountCatalogStates().build();
      final firsts = <String, AccountCatalogEntry>{};

      for (final entry in entries) {
        firsts.putIfAbsent(entry.id.split('/').first, () => entry);
      }

      for (final entry in firsts.values) {
        for (final width in [390.0, 320.0]) {
          testWidgets('${entry.id}, $width wide: no word is broken', (
            tester,
          ) async {
            final content = entry.content();

            await drawScreen(
              tester,
              content,
              fields: entry.fields,
              textScale: largest,
              width: width,
              height: 9000,
            );

            final boxes = tester
                .renderObjectList<RenderWholeWords>(find.byType(WholeWords))
                .toList();
            final byText = {
              for (final box in boxes)
                (box.child! as RenderParagraph).text.toPlainText(): box,
            };

            // The heading wraps between its words; each tab's label stays on
            // its line.
            if (content.heading case final heading?) {
              expect(byText[heading]?.oneLine, isFalse, reason: heading);
            }

            // Each tab's label is whole on its line, however far it shrank.
            for (final tab in content.tabs?.tabs ?? const <FormTab>[]) {
              final box = byText[tab.label]!;
              final paragraph = box.child! as RenderParagraph;

              expect(box.oneLine, isTrue, reason: tab.label);
              expect(paragraph.didExceedMaxLines, isFalse, reason: tab.label);
              expect(
                paragraph.constraints.maxWidth,
                greaterThanOrEqualTo(
                  paragraph.getMaxIntrinsicWidth(double.infinity),
                ),
                reason: tab.label,
              );
            }

            for (final box in boxes) {
              final paragraph = box.child! as RenderParagraph;
              final text = paragraph.text.toPlainText();
              final unbroken = box.oneLine
                  ? paragraph.getMaxIntrinsicWidth(double.infinity)
                  : paragraph.getMinIntrinsicWidth(double.infinity);

              // Shrunk as far as they may, the test font's square letters can
              // still be wider than the space; short of that they fit.
              if (box.scaleFor(box.constraints.maxWidth) >
                  SheetButton.leastScale) {
                expect(
                  paragraph.constraints.maxWidth,
                  greaterThanOrEqualTo(unbroken),
                  reason: text,
                );

                if (box.oneLine) {
                  expect(paragraph.didExceedMaxLines, isFalse, reason: text);
                }
              }
            }

            expect(tester.takeException(), isNull);
            await clearScreen(tester);
          });
        }
      }

      for (final entry in firsts.values) {
        testWidgets('${entry.id} at the default text size: nothing shrinks', (
          tester,
        ) async {
          await drawScreen(
            tester,
            entry.content(),
            fields: entry.fields,
            textScale: 1,
            width: 390,
            height: 9000,
          );

          final content = entry.content();
          final boxes = tester
              .renderObjectList<RenderWholeWords>(find.byType(WholeWords))
              .where((box) {
                final text = (box.child! as RenderParagraph).text.toPlainText();

                return text == content.heading ||
                    (content.tabs?.tabs ?? const <FormTab>[]).any(
                      (tab) => tab.label == text,
                    );
              })
              .toList();

          if (content.heading != null || content.tabs != null) {
            expect(boxes, isNotEmpty);
          }

          for (final box in boxes) {
            expect(
              box.scaleFor(box.constraints.maxWidth),
              1,
              reason: (box.child! as RenderParagraph).text.toPlainText(),
            );
          }

          expect(tester.takeException(), isNull);
          await clearScreen(tester);
        });
      }
    },
  );
}
