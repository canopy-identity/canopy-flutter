import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_host.dart';
import 'package:canopy_flutter/src/form/platform_hand_offs.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:canopy_flutter/src/form/signup_views.dart';
import 'package:canopy_flutter/src/platform.dart';
// The form is tried as an app with routes draws it.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/account_catalog.dart';
import '../../support/fake_account_calls.dart';
import '../../support/fake_platform.dart';
import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';

/// The system's back in both forms, on Android: it is taken on exactly the
/// screens that show a way back, the link drawn with the back arrow, and runs
/// what that link runs; Cancel is never one, an open menu closes first, and
/// on the iPhone back is the app's.
void main() {
  final words = FormFixtures.words;

  /// Every link [content] draws, wherever it stands, Cancel included.
  List<LinkBlock> links(ScreenContent content) => [
    ?content.back,
    ?content.cancel,
    for (final block in content.blocks)
      ...switch (block) {
        LinksBlock(:final links) => links,
        FootnoteBlock(:final link) => [link],
        WhoLineBlock(:final link?) => [link],
        FieldBlock(:final under?) => [under],
        _ => const <LinkBlock>[],
      },
  ];

  /// The way back [content] shows, checked to be at most one.
  LinkBlock? shownBack(String id, ScreenContent? content) {
    final shown = content == null
        ? const <LinkBlock>[]
        : links(content).where((link) => link.back).toList();

    expect(shown.length, lessThanOrEqualTo(1), reason: id);

    return shown.firstOrNull;
  }

  group('every catalog state', () {
    test('of the sign-in form takes back exactly when it shows a way back, '
        'and runs it', () {
      final entries = CatalogStates(words).build();
      var taken = 0;

      for (final entry in entries) {
        final content = entry.content(words);
        final shown = shownBack(entry.id, content);

        expect(
          shown?.action,
          shown == null ? isNull : FormCommand.openSignIn,
          reason: entry.id,
        );
        expect(content?.backAction, shown?.action, reason: entry.id);

        if (shown != null) {
          taken += 1;
        }
      }

      expect(taken, greaterThan(0));
      expect(taken, lessThan(entries.length));
    });

    test('of the account form takes back exactly when it shows a way back, '
        'and runs it', () {
      final entries = AccountCatalogStates().build();
      var taken = 0;

      for (final entry in entries) {
        final content = entry.content();
        final shown = shownBack(entry.id, content);

        expect(
          shown?.action,
          shown == null ? isNull : FormCommand.backToSecurity,
          reason: entry.id,
        );
        expect(content.backAction, shown?.action, reason: entry.id);

        if (shown != null) {
          taken += 1;
        }
      }

      expect(taken, greaterThan(0));
      expect(taken, lessThan(entries.length));
    });

    test('with only Cancel leaves back to the app', () {
      final entry = CatalogStates(words)
          .screens()
          .firstWhere((it) => it.showsCancel);
      final content = entry.content(words);

      expect(content.cancel?.action, FormCommand.cancel);
      expect(content.backAction, isNull);
    });
  });

  group('the forms', () {
    late FakeCalls calls;
    late FakeAccountCalls account;

    setUp(() {
      final platform = FakePlatform();

      platform.form.written = (language, value) => null;
      CanopyPlatform.instance = platform;
      calls = FakeCalls();
      account = FakeAccountCalls(overview: AccountSamples.full());
    });

    /// [form] on a route of its own over the app's home, as an app pushes
    /// it.
    Future<void> pushed(WidgetTester tester, Widget form) async {
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/form',
          routes: {
            '/': (context) => const Text('App home'),
            '/form': (context) => Scaffold(body: form),
          },
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    ScreenContent shown(WidgetTester tester) =>
        tester.widget<ScreenView>(find.byType(ScreenView)).content;

    void perform(WidgetTester tester, FormAction action) =>
        tester.widget<ScreenView>(find.byType(ScreenView)).perform(action);

    CanopySignIn signIn() => CanopySignIn(
      client: calls,
      options: const CanopySignInOptions(
        returnUrl: 'com.example.app://signed-in',
      ),
      onOutcome: (_) {},
    );

    CanopyAccount accountForm() =>
        CanopyAccount(client: account, onOutcome: (_) {});

    testWidgets('back on a sign-in screen with a way back goes back to '
        'signing in; on signing in it is the app\'s', (tester) async {
      await pushed(tester, signIn());

      final login = shown(tester).heading;

      perform(tester, FormCommand.showForgotPassword);
      await tester.pumpAndSettle();

      expect(shown(tester).backAction, FormCommand.openSignIn);

      await back(tester);

      expect(shown(tester).heading, login);
      expect(shown(tester).backAction, isNull);

      await back(tester);

      expect(find.byType(CanopySignIn), findsNothing);
      expect(find.text('App home'), findsOneWidget);
    });

    testWidgets('back while a request is out does nothing and stays in the '
        'form', (tester) async {
      final gate = Completer<void>();

      calls.resetRequest = () => gate.future;
      await pushed(tester, signIn());
      perform(tester, FormCommand.showForgotPassword);
      await tester.pumpAndSettle();

      final forgot = shown(tester).heading;

      await tester.enterText(
        find.byType(EditableText).first,
        CatalogStates.email,
      );
      perform(tester, FormCommand.requestPasswordReset);
      await tester.pump();
      // A busy button spins, so the frames are pumped one at a time.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(shown(tester).heading, forgot);
      expect(find.byType(CanopySignIn), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();

      expect(shown(tester).heading, isNot(forgot));
      expect(
        calls.made.where((it) => it.startsWith('requestPasswordResetCode')),
        hasLength(1),
      );
    });

    testWidgets('back on a change screen goes back to the security settings; '
        'on the tabs it is the app\'s', (tester) async {
      await pushed(tester, accountForm());

      expect(shown(tester).tabs, isNotNull);

      perform(tester, const OpenChange(ChangeEmailChange()));
      await tester.pumpAndSettle();

      expect(shown(tester).backAction, FormCommand.backToSecurity);

      await back(tester);

      expect(shown(tester).tabs, isNotNull);
      expect(shown(tester).backAction, isNull);

      await back(tester);

      expect(find.byType(CanopyAccount), findsNothing);
      expect(find.text('App home'), findsOneWidget);
    });

    testWidgets('back on a change screen while a request is out does nothing', (
      tester,
    ) async {
      final gate = Completer<void>();

      account.emailChangeGate = gate;
      await pushed(tester, accountForm());
      perform(tester, const OpenChange(ChangeEmailChange()));
      await tester.pumpAndSettle();

      final change = shown(tester).heading;
      final fields = find.byType(EditableText);

      await tester.enterText(fields.at(0), 'ada@analytical.example');
      await tester.enterText(fields.at(1), 'secret');
      perform(tester, FormCommand.requestEmailChange);
      await tester.pump();
      // A busy button spins, so the frames are pumped one at a time.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(shown(tester).heading, change);
      expect(find.byType(CanopyAccount), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();

      expect(
        account.made,
        contains('requestEmailChange(ada@analytical.example)'),
      );
      expect(shown(tester).backAction, FormCommand.backToSecurity);
    });

    testWidgets('on the iPhone back on a change screen is the app\'s', (
      tester,
    ) async {
      await pushed(tester, accountForm());
      perform(tester, const OpenChange(ChangeEmailChange()));
      await tester.pumpAndSettle();

      expect(shown(tester).backAction, FormCommand.backToSecurity);

      await back(tester);

      expect(find.byType(CanopyAccount), findsNothing);
      expect(find.text('App home'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('an open menu', () {
    final register = CatalogStates(words)
        .screens()
        .firstWhere((it) => it.id == 'sign-up/register');
    final select = find.descendant(
      of: find.byType(ChoiceView),
      matching: find.byType(GestureDetector),
    );

    Future<List<FormAction>> pushed(
      WidgetTester tester,
      FormAction? action,
    ) async {
      final performed = <FormAction>[];

      await tester.binding.setSurfaceSize(const Size(390, 3200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          initialRoute: '/form',
          routes: {
            '/': (context) => const Text('App home'),
            '/form': (context) => Scaffold(
              body: _BackHost(
                content: register.content(words),
                action: action,
                performed: performed,
              ),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(select.first);
      await tester.tap(select.first);
      await tester.pumpAndSettle();

      expect(find.text('Engineering'), findsOneWidget);

      return performed;
    }

    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    testWidgets('closes first, then back runs the way back', (tester) async {
      final performed = await pushed(tester, FormCommand.openSignIn);

      await back(tester);

      expect(find.text('Engineering'), findsNothing);
      expect(performed, isEmpty);
      expect(find.byType(_BackHost), findsOneWidget);

      await back(tester);

      expect(performed, [FormCommand.openSignIn]);
      expect(find.byType(_BackHost), findsOneWidget);
    });

    testWidgets('closes first, then back is the app\'s on a screen with no '
        'way back', (tester) async {
      final performed = await pushed(tester, null);

      await back(tester);

      expect(find.text('Engineering'), findsNothing);
      expect(find.byType(_BackHost), findsOneWidget);

      await back(tester);

      expect(performed, isEmpty);
      expect(find.text('App home'), findsOneWidget);
    });
  });
}

/// A screen drawn under the forms' system back, with [action] as its way
/// back, noting each action back runs in [performed].
class _BackHost extends StatefulWidget {
  const _BackHost({
    required this.content,
    required this.action,
    required this.performed,
  });

  final ScreenContent content;
  final FormAction? action;
  final List<FormAction> performed;

  @override
  State<_BackHost> createState() => _BackHostState();
}

class _BackHostState extends State<_BackHost> with FormHostState {
  @override
  PlatformFormats? get formats => null;

  @override
  Widget drawForm(BuildContext context) => ScreenView(
    content: widget.content,
    theme: FormFixtures.theme,
    appearance: const CanopyFormAppearance(),
    dark: false,
    fields: const FormFields(),
    focusRequest: 0,
    edit: (key, value) {},
    perform: (action) {},
    open: (url) {},
  );

  @override
  Widget build(BuildContext context) => withSystemBack(
    widget.action,
    widget.performed.add,
    DefaultTextStyle(style: const TextStyle(), child: drawForm(context)),
  );
}
