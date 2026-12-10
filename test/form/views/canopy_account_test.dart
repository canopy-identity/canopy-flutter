import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/list_views.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:canopy_flutter/src/form/stylesheet.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/account_catalog.dart';
import '../../support/fake_account_calls.dart';
import '../../support/fake_platform.dart';

/// The public account widget: it draws in a bare `WidgetsApp`, lays the
/// app's appearance over the Environment's look, light or dark, right to
/// left and at the largest text size, keeps its tab and the profile's edits
/// through restoration, and drops the proof the client holds when it goes.
void main() {
  late FakeAccountCalls calls;
  late List<CanopyAccountOutcome> outcomes;

  setUp(() {
    final platform = FakePlatform();

    platform.form.written = (language, value) => null;
    CanopyPlatform.instance = platform;
    calls = FakeAccountCalls(overview: AccountSamples.full());
    outcomes = [];
  });

  CanopyAccount form({
    CanopyAccountStart start = CanopyAccountStart.security,
    CanopyFormAppearance? appearance,
    String? restorationId,
  }) => CanopyAccount(
    client: calls,
    options: CanopyAccountOptions(initialScreen: start),
    appearance: appearance,
    restorationId: restorationId,
    onOutcome: outcomes.add,
  );

  Widget bare(Widget child, {String? restorationScopeId}) => WidgetsApp(
    color: const Color(0xFF000000),
    restorationScopeId: restorationScopeId,
    builder: (context, _) => child,
  );

  Future<ScreenView> drawn(WidgetTester tester, Widget app) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    return tester.widget<ScreenView>(find.byType(ScreenView));
  }

  testWidgets('it draws the security settings in a bare WidgetsApp, and '
      'moves to the profile', (tester) async {
    final view = await drawn(tester, bare(form()));

    expect(find.text(view.content.heading!), findsWidgets);
    expect(find.byType(TabsView), findsOneWidget);
    expect(find.byType(RowsView), findsWidgets);

    final profile = view.content.tabs!.tabs.firstWhere((tab) => !tab.current);

    await tester.tap(find.text(profile.label));
    await tester.pumpAndSettle();

    final next = tester.widget<ScreenView>(find.byType(ScreenView));

    expect(
      next.content.tabs!.tabs.firstWhere((tab) => tab.current).label,
      profile.label,
    );
    expect(calls.made, contains('getProfile'));
    expect(outcomes, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets("the widget's appearance comes before the scope's", (
    tester,
  ) async {
    const red = CanopyColorPair.both(Color(0xFFCC0000));
    const blue = CanopyColorPair.both(Color(0xFF0000CC));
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
  });

  testWidgets('dark, when the appearance says so', (tester) async {
    final view = await drawn(
      tester,
      bare(
        form(
          appearance: const CanopyFormAppearance(
            colorScheme: CanopyColorScheme.dark,
          ),
        ),
      ),
    );

    expect(view.dark, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('right to left when its words read so', (tester) async {
    calls.direction = 'rtl';
    await drawn(tester, bare(form()));

    expect(
      Directionality.of(tester.element(find.byType(ScreenView))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  for (final start in CanopyAccountStart.values) {
    testWidgets('${start.name} at the largest text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = Sheet.largeTextScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await drawn(tester, bare(form(start: start)));

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('state restoration opens on the tab, with the profile edits', (
    tester,
  ) async {
    await drawn(
      tester,
      bare(
        form(start: CanopyAccountStart.profile, restorationId: 'account'),
        restorationScopeId: 'app',
      ),
    );

    final first = find.byType(EditableText).first;

    await tester.enterText(first, 'Augusta');
    await tester.pump();
    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(find.text('Augusta'), findsOneWidget);
  });

  testWidgets('taken away, it drops the proof the client holds', (
    tester,
  ) async {
    await drawn(tester, bare(form()));
    calls.made.clear();
    await tester.pumpWidget(bare(const SizedBox()));
    await tester.pump();

    expect(calls.made, ['clearStepUp']);
  });

  testWidgets('a session ended elsewhere tells the app, once', (tester) async {
    await drawn(tester, bare(form()));
    calls.endSession();
    await tester.pumpAndSettle();

    expect(outcomes, [CanopyAccountOutcome.sessionEnded]);
  });
}
