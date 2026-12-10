import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/button_views.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/link_views.dart';
import 'package:canopy_flutter/src/form/resolved_theme.dart';
import 'package:canopy_flutter/src/form/stylesheet.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// iOS's largest text size: the body's 53 points over its 17.
const double largest = 53 / 17;

/// A button's, a method row's or a link's words at the largest text size:
/// they wrap between words, and a word wider than the space shrinks the words
/// until it fits, never breaking inside it.
void main() {
  const style = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

  /// How [label] is drawn in a box [width] wide at [scale]: the scale it is
  /// painted at and the lines it takes.
  Future<({double scale, int lines})> drawn(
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
              child: WholeWords(
                child: Text(label, textAlign: TextAlign.center, style: style),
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
}
