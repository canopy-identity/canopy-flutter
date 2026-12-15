import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/appearance.dart';
import 'package:canopy_flutter/src/form/resolved_theme.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:canopy_flutter/src/form/stylesheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';
import '../../support/message_json.dart';

/// On the iPhone, text in the system font is spaced by the tracking iOS sets
/// it in at the size it is drawn, as a native app's is; text in any other
/// font, and every text on Android, is spaced only as the theme says.
void main() {
  final words = FormFixtures.words;
  final theme = FormFixtures.theme;

  group('the tracking at a size', () {
    test('is the listed tracking at a listed size', () {
      expect(SystemTracking.at(12), 0);
      expect(SystemTracking.at(17), closeTo(-0.026 * 17, 1e-9));
      expect(SystemTracking.at(28), closeTo(0.014 * 28, 1e-9));
    });

    test('runs in a straight line, in ems, between two listed sizes', () {
      expect(SystemTracking.at(14.5), closeTo(-0.0135 * 14.5, 1e-9));
      expect(SystemTracking.at(55), closeTo(0.006 * 55, 1e-9));
    });

    test("is the smallest's below it and none above the largest", () {
      expect(SystemTracking.at(4), closeTo(0.041 * 4, 1e-9));
      expect(SystemTracking.at(120), 0);
    });

    test('is none on Android', () {
      expect(ResolvedTheme.systemTracking(TargetPlatform.android, 17), isNull);
      expect(
        ResolvedTheme.systemTracking(TargetPlatform.iOS, 17),
        SystemTracking.at(17),
      );
    });
  });

  group('a text style', () {
    ResolvedTheme resolved({
      TargetPlatform platform = TargetPlatform.iOS,
      double textScale = 1,
      CanopyFormAppearance appearance = const CanopyFormAppearance(),
    }) => ResolvedTheme(
      theme,
      dark: false,
      width: 390,
      platform: platform,
      textScaler: TextScaler.linear(textScale),
      appearance: appearance,
    );

    test('in the system font on iOS carries its tracking', () {
      expect(
        resolved().body(15, const Color(0xFF000000)).letterSpacing,
        SystemTracking.at(15),
      );
    });

    test('adds the theme\'s spacing to the tracking', () {
      expect(
        resolved()
            .body(24, const Color(0xFF000000), letterSpacing: -0.36)
            .letterSpacing,
        closeTo(SystemTracking.at(24) - 0.36, 1e-9),
      );
    });

    test('is tracked for the size the reader\'s text scale draws', () {
      expect(
        resolved(textScale: 2).body(15, const Color(0xFF000000)).letterSpacing,
        SystemTracking.at(30),
      );
    });

    test('in another font is spaced only as the theme says', () {
      final ios = resolved(
        appearance: const CanopyFormAppearance(bodyFontFamily: 'Georgia'),
      );

      expect(ios.body(15, const Color(0xFF000000)).letterSpacing, isNull);
      expect(
        ios
            .body(
              15,
              const Color(0xFF000000),
              monospace: true,
              letterSpacing: 2,
            )
            .letterSpacing,
        2,
      );
      expect(
        resolved()
            .body(15, const Color(0xFF000000), family: SheetFonts.iosSerif)
            .letterSpacing,
        isNull,
      );
    });

    test('on Android is spaced only as the theme says', () {
      final android = resolved(platform: TargetPlatform.android);

      expect(android.body(15, const Color(0xFF000000)).letterSpacing, isNull);
      expect(
        android
            .body(24, const Color(0xFF000000), letterSpacing: -0.36)
            .letterSpacing,
        -0.36,
      );
    });
  });

  group('a drawn screen', () {
    final screen = CatalogStates(words)
        .screens()
        .firstWhere((it) => it.id == 'verify/code-sign_in');
    final content = screen.content(words);

    /// The letter spacing [text] is drawn with, the same wherever it is.
    double? spacingOf(WidgetTester tester, String text) => tester
        .widgetList<Text>(find.text(text))
        .map((it) => it.style!.letterSpacing)
        .toSet()
        .single;

    /// The recorded look with its heading in the serif kind.
    CanopyDirectAuthTheme serifHeadings() {
      final json = FormFixtures.recorded('config-theme-reads', 0);

      json['fonts'] = {
        'body': null,
        'heading': {'family': 'Playfair Display', 'kind': 'serif'},
      };

      return directAuthThemeOf(directAuthThemeMessageFromJson(json));
    }

    testWidgets('tracks its system-font text on the iPhone', (tester) async {
      await drawScreen(tester, content, textScale: 1.5);

      final heading = theme.metrics.heading;
      final headingSize = ResolvedTheme(
        theme,
        dark: false,
        width: phone.width,
      ).headingFontSize;

      expect(
        spacingOf(tester, content.heading!),
        closeTo(
          SystemTracking.at(headingSize * 1.5) +
              heading.letterSpacing * headingSize,
          1e-9,
        ),
      );
      expect(
        spacingOf(tester, content.subtitle!),
        SystemTracking.at(theme.metrics.text.fontSize * 1.5),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('tracks no text on Android', (tester) async {
      await drawScreen(tester, content);

      final heading = theme.metrics.heading;

      expect(
        spacingOf(tester, content.heading!),
        heading.letterSpacing *
            ResolvedTheme(
              theme,
              dark: false,
              width: phone.width,
            ).headingFontSize,
      );
      expect(spacingOf(tester, content.subtitle!), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('leaves a serif heading as the theme spaces it', (
      tester,
    ) async {
      final serif = serifHeadings();

      await drawScreen(tester, content, theme: serif);

      final heading = serif.metrics.heading;

      expect(
        spacingOf(tester, content.heading!),
        heading.letterSpacing *
            ResolvedTheme(
              serif,
              dark: false,
              width: phone.width,
            ).headingFontSize,
      );
      expect(
        spacingOf(tester, content.subtitle!),
        SystemTracking.at(serif.metrics.text.fontSize),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('tracks the plain failure on the iPhone', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: PlainStatusView(
              dark: false,
              failure: 'The form could not load.',
              retryLabel: 'Try again',
            ),
          ),
        ),
      );

      expect(
        spacingOf(tester, 'Try again'),
        SystemTracking.at(kDefaultFontSize),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
