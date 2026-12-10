import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/resolved_theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_fixtures.dart';

/// The look the form is drawn in: the app's appearance over the
/// Environment's, light or dark by the first that decides, and the card or
/// none by the layout.
void main() {
  final theme = FormFixtures.theme;
  const red = Color(0xFFCC0000);
  const blue = Color(0xFF0000CC);

  group('light or dark', () {
    bool dark(
      CanopyColorScheme? chosen,
      CanopyColorScheme environment, {
      required bool deviceDark,
    }) => ResolvedTheme.schemeIsDark(
      chosen: chosen,
      environment: environment,
      deviceDark: deviceDark,
    );

    test("the appearance's scheme decides first", () {
      expect(
        dark(
          CanopyColorScheme.dark,
          CanopyColorScheme.light,
          deviceDark: false,
        ),
        isTrue,
      );
      expect(
        dark(CanopyColorScheme.light, CanopyColorScheme.dark, deviceDark: true),
        isFalse,
      );
    });

    test("then the Environment's fixed scheme", () {
      expect(dark(null, CanopyColorScheme.dark, deviceDark: false), isTrue);
      expect(dark(null, CanopyColorScheme.light, deviceDark: true), isFalse);
    });

    test("then the device's setting", () {
      expect(dark(null, CanopyColorScheme.system, deviceDark: true), isTrue);
      expect(
        dark(
          CanopyColorScheme.system,
          CanopyColorScheme.system,
          deviceDark: false,
        ),
        isFalse,
      );
    });
  });

  group('the appearance', () {
    test("the widget's values come before the scope's, value by value", () {
      const widget = CanopyFormAppearance(accent: CanopyColorPair.both(red));
      const scoped = CanopyFormAppearance(
        accent: CanopyColorPair.both(blue),
        cardRadius: 4,
      );
      final over = widget.over(scoped);

      expect(over.accent, const CanopyColorPair.both(red));
      expect(over.cardRadius, 4);
      expect(widget.over(null), widget);
    });

    test('the accent colors the button, the links and the focus ring', () {
      final colors = ResolvedTheme(
        theme,
        dark: false,
        width: 390,
        appearance: const CanopyFormAppearance(
          accent: CanopyColorPair(light: red, dark: blue),
        ),
      ).colors;
      final darkColors = ResolvedTheme(
        theme,
        dark: true,
        width: 390,
        appearance: const CanopyFormAppearance(
          accent: CanopyColorPair(light: red, dark: blue),
        ),
      ).colors;

      expect([colors.button, colors.link, colors.focus], [red, red, red]);
      expect([darkColors.button, darkColors.link], [blue, blue]);
    });

    test('a pressed button shades the color in use, as the theme does', () {
      int channel(double value) => (value * 255).round();
      List<int> rgb(Color color) => [
        channel(color.r),
        channel(color.g),
        channel(color.b),
      ];
      final plain = ResolvedTheme(theme, dark: false, width: 390).colors;
      ResolvedColors accented(Color accent) => ResolvedTheme(
        theme,
        dark: false,
        width: 390,
        appearance: CanopyFormAppearance(accent: CanopyColorPair.both(accent)),
      ).colors;

      // The Environment's own hover color is its button's, derived the same
      // way: #0066cc pressed is #297ed4.
      expect(rgb(pressedShade(plain.button)), rgb(plain.buttonPressed));
      // A dark accent is lightened, a light one darkened, never left in the
      // Environment's color.
      expect(rgb(accented(red).buttonPressed), [0xD4, 0x29, 0x29]);
      expect(rgb(accented(const Color(0xFFFFCC00)).buttonPressed), [
        0xE0,
        0xB4,
        0x00,
      ]);
      expect(accented(red).buttonPressed, isNot(plain.buttonPressed));
    });

    test("with nothing set the Environment's look stands", () {
      final plain = ResolvedTheme(theme, dark: false, width: 390);
      final empty = ResolvedTheme(
        theme,
        dark: false,
        width: 390,
        appearance: const CanopyFormAppearance(),
      );

      expect(empty.colors.button, plain.colors.button);
      expect(empty.radius.control, plain.radius.control);
    });

    test('radii and fonts come before the Environment', () {
      final resolved = ResolvedTheme(
        theme,
        dark: false,
        width: 900,
        appearance: const CanopyFormAppearance(
          controlRadius: 3,
          cardRadius: 21,
          headingFontFamily: 'Georgia',
          bodyFontFamily: 'Menlo',
        ),
      );

      expect(resolved.radius.control, 3);
      expect(resolved.radius.card, 21);
      expect(resolved.headingFont, 'Georgia');
      expect(resolved.bodyFont, 'Menlo');
    });
  });

  group('the layout', () {
    final breakpoint = theme.metrics.compact.breakpoint.toDouble();

    test('decides the card by the width when automatic', () {
      expect(
        ResolvedTheme(theme, dark: false, width: breakpoint - 1).isCompact,
        isTrue,
      );
      expect(
        ResolvedTheme(theme, dark: false, width: breakpoint).isCompact,
        isFalse,
      );
    });

    test('keeps the card at every width when asked', () {
      expect(
        ResolvedTheme(
          theme,
          dark: false,
          width: 320,
          layout: CanopySignInLayout.card,
        ).isCompact,
        isFalse,
      );
    });

    test('draws no card, edge, corners or shadow when bare', () {
      final bare = ResolvedTheme(
        theme,
        dark: false,
        width: 900,
        layout: CanopySignInLayout.bare,
      );

      expect(bare.radius.card, 0);
      expect(bare.card.borderWidth, 0);
      expect(bare.card.shadow, isEmpty);
      expect(bare.colors.background, bare.colors.surface);
    });
  });
}
