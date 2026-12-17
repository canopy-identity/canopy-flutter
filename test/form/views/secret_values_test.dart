import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/secret_value.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_views.dart';

/// Recovery codes and an authenticator app's key are hidden while the app is
/// not active, in the same place, and the native side is told while one is
/// on the screen.
void main() {
  const codes = ['aaaa-bbbb', 'cccc-dddd'];
  const key = 'JBSWY3DPEHPK3PXP';
  const content = ScreenContent(
    heading: 'Save your recovery codes',
    sections: [
      [
        CodeGridBlock(codes, 'Recovery codes'),
        CopyBoxBlock(key, 'Copy', 'Copied'),
      ],
    ],
  );

  /// How opaque [text] is drawn: the product of the opacities above it.
  double opacityOf(WidgetTester tester, String text) {
    var opacity = 1.0;

    for (final widget in tester.widgetList<Opacity>(
      find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
    )) {
      opacity *= widget.opacity;
    }

    return opacity;
  }

  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    testWidgets('they are hidden while the app is ${state.name}, and nothing '
        'moves', (tester) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await drawScreen(tester, content);

      final before = [
        for (final text in [...codes, key]) tester.getRect(find.text(text)),
      ];

      for (final text in [...codes, key]) {
        expect(opacityOf(tester, text), 1);
      }

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);

      if (state != AppLifecycleState.inactive) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }

      await tester.pump();

      for (final text in [...codes, key]) {
        expect(opacityOf(tester, text), 0, reason: text);
      }

      expect([
        for (final text in [...codes, key]) tester.getRect(find.text(text)),
      ], before);
      // What is around them is drawn as before.
      expect(opacityOf(tester, 'Copy'), 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      for (final text in [...codes, key]) {
        expect(opacityOf(tester, text), 1);
      }
    });
  }

  testWidgets('the native side is told while a secret is on the screen, '
      'once however many there are', (tester) async {
    final told = <bool>[];
    final shown = SecretsShown(told.add);

    Widget screen(int count) => Directionality(
      textDirection: TextDirection.ltr,
      child: SecretsScope(
        secrets: shown,
        child: Column(
          children: [
            for (var index = 0; index < count; index += 1)
              SecretValue(child: Text('code $index')),
          ],
        ),
      ),
    );

    await tester.pumpWidget(screen(0));
    expect(told, isEmpty);

    await tester.pumpWidget(screen(2));
    expect(told, [true]);

    await tester.pumpWidget(screen(1));
    expect(told, [true]);

    await tester.pumpWidget(screen(0));
    expect(told, [true, false]);

    await tester.pumpWidget(screen(1));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(told, [true, false, true, false]);
  });
}
