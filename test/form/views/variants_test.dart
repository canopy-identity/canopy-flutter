import 'package:canopy_flutter/src/form/appearance.dart';
import 'package:canopy_flutter/src/form/resolved_theme.dart';
// The brand appearance below is built from Material colors.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderCustomPaint;
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// A representative dozen states drawn dark, right to left, with the app's
/// brand over the Environment's look, at twice the text size, on a narrow
/// phone, and with no card: everything the state describes is still on the
/// screen and nothing overflows or clips.
void main() {
  final words = FormFixtures.words;
  final screens = {
    for (final entry in CatalogStates(words).screens()) entry.id: entry,
  };
  const representative = [
    'sign-in/login-password',
    'sign-in/login-password~every-way',
    'sign-in/login-password-alert-error',
    'sign-in/login-code-sent',
    'sign-up/register',
    'sign-up/register-problems',
    'verify/code-sign_up',
    'reset/code-field-error',
    'second-factor/totp-choice',
    'set-up/enroll-totp-choice',
    'set-up/codes-then-signed-in-verified',
    'invitation/grant-password+session',
  ];
  final chosen = [for (final id in representative) screens[id]!];

  test('the representative states are in the catalog', () {
    expect(chosen.map((it) => it.id).toSet(), hasLength(representative.length));
  });

  const brand = CanopyFormAppearance(
    accent: CanopyColorPair(light: Color(0xFF7A1FA2), dark: Color(0xFFD08CF0)),
    controlRadius: 2,
    cardRadius: 20,
  );

  final variants =
      <
        String,
        ({
          bool dark,
          TextDirection direction,
          double scale,
          double width,
          CanopyFormAppearance appearance,
          CanopySignInLayout layout,
        })
      >{
        'dark': (
          dark: true,
          direction: TextDirection.ltr,
          scale: 1,
          width: 390,
          appearance: const CanopyFormAppearance(),
          layout: CanopySignInLayout.automatic,
        ),
        'right to left': (
          dark: false,
          direction: TextDirection.rtl,
          scale: 1,
          width: 390,
          appearance: const CanopyFormAppearance(),
          layout: CanopySignInLayout.automatic,
        ),
        'brand': (
          dark: false,
          direction: TextDirection.ltr,
          scale: 1,
          width: 390,
          appearance: brand,
          layout: CanopySignInLayout.card,
        ),
        'large text': (
          dark: false,
          direction: TextDirection.ltr,
          scale: 2,
          width: 390,
          appearance: const CanopyFormAppearance(),
          layout: CanopySignInLayout.automatic,
        ),
        'narrow': (
          dark: false,
          direction: TextDirection.ltr,
          scale: 1,
          width: 320,
          appearance: const CanopyFormAppearance(),
          layout: CanopySignInLayout.automatic,
        ),
        'no card': (
          dark: false,
          direction: TextDirection.ltr,
          scale: 1,
          width: 390,
          appearance: const CanopyFormAppearance(),
          layout: CanopySignInLayout.bare,
        ),
      };

  for (final MapEntry(key: name, value: variant) in variants.entries) {
    group(name, () {
      for (final entry in chosen) {
        testWidgets(entry.id, (tester) async {
          final handle = tester.ensureSemantics();
          final content = entry.content(words);

          await drawScreen(
            tester,
            content,
            fields: entry.fields,
            dark: variant.dark,
            direction: variant.direction,
            textScale: variant.scale,
            width: variant.width,
            appearance: variant.appearance,
            layout: variant.layout,
            height: 6000,
          );
          expectDrawn(content, fields: entry.fields);
          expect(tester.takeException(), isNull);

          if (variant.direction == TextDirection.rtl) {
            final heading = content.heading;

            if (heading != null) {
              // A right-to-left heading starts at the right.
              final drawn = tester.getRect(find.text(heading).first);

              expect(drawn.right, greaterThan(variant.width / 2));
            }
          }

          await clearScreen(tester);
          handle.dispose();
        });
      }
    });
  }

  testWidgets('square controls draw no corner with a negative radius', (
    tester,
  ) async {
    // A negative radius draws nothing on Impeller and spoils what is drawn
    // after it, so every corner the form draws must be zero or more.
    final entry = screens['sign-up/register-problems']!;

    await drawScreen(
      tester,
      entry.content(words),
      fields: entry.fields,
      appearance: const CanopyFormAppearance(controlRadius: 0, cardRadius: 0),
      height: 6000,
    );

    final corners = <double>[];

    for (final element in find.byType(CustomPaint).evaluate()) {
      final paint = element.renderObject! as RenderCustomPaint;

      for (final painter in [paint.painter, paint.foregroundPainter]) {
        if (painter == null) {
          continue;
        }

        final canvas = TestRecordingCanvas();

        painter.paint(canvas, paint.size);

        for (final call in canvas.invocations) {
          for (final argument in call.invocation.positionalArguments) {
            if (argument is RRect) {
              corners.addAll([
                argument.tlRadiusX,
                argument.tlRadiusY,
                argument.trRadiusX,
                argument.brRadiusX,
                argument.blRadiusX,
              ]);
            }
          }
        }
      }
    }

    expect(corners, isNotEmpty);
    expect(corners.where((it) => it < 0), isEmpty);
    await clearScreen(tester);
  });
}
