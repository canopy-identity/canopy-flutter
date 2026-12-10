import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:canopy_flutter/src/form/signup_views.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/platform.dart';
// The form is tried in each kind of app.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoApp;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform.dart';
import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/message_json.dart';

/// The public widget: it draws in any kind of app, lays the app's appearance
/// over the Environment's look, keeps its screen across rebuilds and restoration, and
/// moves through its fields with the keyboard.
void main() {
  late FakePlatform platform;
  late FakeCalls calls;
  late List<CanopySignInOutcome> outcomes;
  final words = FormFixtures.words;
  final heading = words.get(WordingKey.loginSignInHeading);
  final emailLabel = words.get(WordingKey.loginEmailLabel);

  setUp(() {
    platform = FakePlatform();
    platform.form.written = (language, value) => null;
    CanopyPlatform.instance = platform;
    calls = FakeCalls();
    outcomes = [];
  });

  CanopySignIn form({
    CanopySignInStart start = CanopySignInStart.signIn,
    CanopyFormAppearance? appearance,
    String? restorationId,
  }) => CanopySignIn(
    client: calls,
    start: start,
    appearance: appearance,
    restorationId: restorationId,
    onOutcome: outcomes.add,
  );

  Future<void> loaded(WidgetTester tester) async {
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(EditableText),
  );

  group('in each kind of app', () {
    final apps = <String, Widget Function(Widget)>{
      'MaterialApp': (child) => MaterialApp(home: Scaffold(body: child)),
      'CupertinoApp': (child) => CupertinoApp(home: child),
      'WidgetsApp': (child) => WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => child,
      ),
    };

    for (final MapEntry(key: name, value: app) in apps.entries) {
      testWidgets('it draws, takes typing and signs in, in a $name', (
        tester,
      ) async {
        await tester.pumpWidget(app(form()));
        await loaded(tester);

        expect(find.text(heading), findsWidgets);

        await tester.enterText(field(emailLabel), CatalogStates.email);
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        await tester.enterText(
          find.byType(EditableText).at(1),
          'correct horse',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await loaded(tester);

        expect(
          calls.made,
          contains(startsWith('signInWithPassword(${CatalogStates.email}')),
        );
        expect(outcomes.single, isA<CanopySignInOutcomeSignedIn>());
        expect(tester.takeException(), isNull);
      });

      testWidgets('a long-press selects a word and opens the copy and paste '
          'menu, in a $name', (tester) async {
        await tester.pumpWidget(app(form()));
        await loaded(tester);
        await tester.enterText(field(emailLabel), 'hello world');
        await tester.pump();
        await tester.longPressAt(
          tester.getTopLeft(field(emailLabel)) + const Offset(4, 4),
        );
        await tester.pumpAndSettle();

        final editable = tester.widget<EditableText>(field(emailLabel));

        expect(
          editable.controller.selection.textInside('hello world'),
          'hello',
        );
        expect(find.text('Cut'), findsOneWidget);
        expect(find.text('Copy'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  /// The recorded look with the Environment's scheme set to [scheme].
  CanopyDirectAuthTheme themeIn(String scheme) {
    final json = FormFixtures.recorded('config-theme-reads', 0);

    json['color_scheme'] = scheme;

    return directAuthThemeOf(directAuthThemeMessageFromJson(json));
  }

  group('the look', () {
    const red = CanopyColorPair.both(Color(0xFFCC0000));
    const blue = CanopyColorPair.both(Color(0xFF0000CC));

    Future<ScreenView> drawn(WidgetTester tester, Widget app) async {
      await tester.pumpWidget(app);
      await loaded(tester);

      return tester.widget<ScreenView>(find.byType(ScreenView));
    }

    Widget bare(Widget child) => WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => child,
    );

    testWidgets("the widget's values come before the scope's, value by value", (
      tester,
    ) async {
      final view = await drawn(
        tester,
        bare(
          CanopyFormAppearanceScope(
            appearance: const CanopyFormAppearance(
              accent: blue,
              controlRadius: 3,
            ),
            child: form(appearance: const CanopyFormAppearance(accent: red)),
          ),
        ),
      );

      expect(view.appearance.accent, red);
      expect(view.appearance.controlRadius, 3);
      expect(view.appearance.cardRadius, isNull);
      expect(view.theme.radius.card, FormFixtures.theme.radius.card);
    });

    testWidgets('the nearest scope comes before one further out', (
      tester,
    ) async {
      final view = await drawn(
        tester,
        bare(
          CanopyFormAppearanceScope(
            appearance: const CanopyFormAppearance(accent: blue, cardRadius: 9),
            child: CanopyFormAppearanceScope(
              appearance: const CanopyFormAppearance(accent: red),
              child: form(),
            ),
          ),
        ),
      );

      // Only the nearest scope is read: a scope sets the whole appearance.
      expect(view.appearance, const CanopyFormAppearance(accent: red));
    });

    testWidgets('with no appearance the Environment keeps its look', (
      tester,
    ) async {
      final view = await drawn(tester, bare(form()));

      expect(view.appearance, const CanopyFormAppearance());
    });

    testWidgets('a changed scope draws the form anew', (tester) async {
      Widget app(CanopyColorPair accent) => bare(
        CanopyFormAppearanceScope(
          appearance: CanopyFormAppearance(accent: accent),
          child: form(),
        ),
      );

      expect((await drawn(tester, app(blue))).appearance.accent, blue);
      expect((await drawn(tester, app(red))).appearance.accent, red);
      expect(calls.made.where((it) => it == 'getConfig'), hasLength(1));
    });

    test('a scope tells its readers only when its appearance changes', () {
      const scope = CanopyFormAppearanceScope(
        appearance: CanopyFormAppearance(accent: red),
        child: SizedBox(),
      );

      expect(
        scope.updateShouldNotify(
          const CanopyFormAppearanceScope(
            appearance: CanopyFormAppearance(accent: red),
            child: SizedBox(),
          ),
        ),
        isFalse,
      );
      expect(
        scope.updateShouldNotify(
          const CanopyFormAppearanceScope(
            appearance: CanopyFormAppearance(accent: blue),
            child: SizedBox(),
          ),
        ),
        isTrue,
      );
    });

    testWidgets("the app's Material theme is never read", (tester) async {
      calls.theme = themeIn('system');

      final view = await drawn(
        tester,
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            textTheme: const TextTheme(
              bodyLarge: TextStyle(fontFamily: 'AppFont', letterSpacing: 9),
            ),
          ),
          home: Scaffold(body: form()),
        ),
      );
      final typed = tester
          .widget<EditableText>(find.byType(EditableText).first)
          .style;

      expect(view.dark, isFalse);
      expect(view.appearance, const CanopyFormAppearance());
      expect(typed.fontFamily, isNot('AppFont'));
      expect(typed.letterSpacing, isNot(9));
    });

    testWidgets('it draws in a bare WidgetsApp with no Material above it', (
      tester,
    ) async {
      final view = await drawn(
        tester,
        bare(
          CanopyFormAppearanceScope(
            appearance: const CanopyFormAppearance(accent: red),
            child: form(),
          ),
        ),
      );

      expect(
        find.ancestor(
          of: find.byType(ScreenView),
          matching: find.byType(Material),
        ),
        findsNothing,
      );
      expect(view.appearance.accent, red);
      expect(find.text(heading), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    group('light or dark', () {
      const schemes = [
        null,
        CanopyColorScheme.light,
        CanopyColorScheme.dark,
        CanopyColorScheme.system,
      ];
      const environments = {
        'light': CanopyColorScheme.light,
        'dark': CanopyColorScheme.dark,
        'system': CanopyColorScheme.system,
      };

      for (final chosen in schemes) {
        for (final MapEntry(key: environment, value: fixed)
            in environments.entries) {
          for (final deviceDark in [false, true]) {
            // The appearance's light or dark, its system meaning the
            // device's; else the Environment's light or dark; else the
            // device's.
            final expected = switch (chosen ?? fixed) {
              CanopyColorScheme.dark => true,
              CanopyColorScheme.light => false,
              _ => deviceDark,
            };

            testWidgets(
              'appearance ${chosen?.rawValue}, Environment $environment, '
              'device ${deviceDark ? 'dark' : 'light'}: '
              '${expected ? 'dark' : 'light'}',
              (tester) async {
                calls.theme = themeIn(environment);
                tester.platformDispatcher.platformBrightnessTestValue =
                    deviceDark ? Brightness.dark : Brightness.light;
                addTearDown(
                  tester.platformDispatcher.clearPlatformBrightnessTestValue,
                );

                final view = await drawn(
                  tester,
                  bare(
                    CanopyFormAppearanceScope(
                      appearance: CanopyFormAppearance(colorScheme: chosen),
                      child: form(),
                    ),
                  ),
                );

                expect(view.dark, expected);
              },
            );
          }
        }
      }

      testWidgets('the form follows the device as its setting changes', (
        tester,
      ) async {
        calls.theme = themeIn('system');
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        final first = await drawn(tester, bare(form()));

        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        await tester.pump();

        final second = tester.widget<ScreenView>(find.byType(ScreenView));

        expect([first.dark, second.dark], [false, true]);
      });
    });
  });

  testWidgets('Back closes an open select and stays on the screen', (
    tester,
  ) async {
    calls.config = CatalogStates(words).config({
      'allow_self_signup': true,
      'signup_fields': CatalogStates.everyKind(),
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: form(start: CanopySignInStart.signUp)),
      ),
    );
    await loaded(tester);

    final select = find.descendant(
      of: find.byType(ChoiceView),
      matching: find.byType(GestureDetector),
    );

    await tester.ensureVisible(select.first);
    await tester.tap(select.first);
    await tester.pumpAndSettle();

    expect(find.text('Engineering'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Engineering'), findsNothing);
    expect(find.byType(CanopySignIn), findsOneWidget);
  });

  testWidgets('a rebuild keeps the screen and what was typed', (tester) async {
    Widget app(Color color) => MaterialApp(
      home: ColoredBox(color: color, child: form()),
    );

    await tester.pumpWidget(app(const Color(0xFFFFFFFF)));
    await loaded(tester);
    await tester.enterText(field(emailLabel), CatalogStates.email);
    await tester.pumpWidget(app(const Color(0xFFEEEEEE)));
    await tester.pump();

    expect(find.text(CatalogStates.email), findsOneWidget);
    expect(calls.made.where((it) => it == 'getConfig'), hasLength(1));
  });

  testWidgets('state restoration opens where the person was', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        restorationScopeId: 'app',
        home: form(restorationId: 'form'),
      ),
    );
    await loaded(tester);
    await tester.enterText(field(emailLabel), CatalogStates.email);
    await tester.pump();

    await tester.restartAndRestore();
    await loaded(tester);

    expect(find.text(CatalogStates.email), findsOneWidget);
  });
}
