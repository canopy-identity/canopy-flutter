import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/marks.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// Every state of the form drawn on a phone: each heading, field, button,
/// link and line the state describes is on the screen, under the name a
/// screen reader hears, and nothing overflows.
void main() {
  final words = FormFixtures.words;
  final entries = CatalogStates(words).build();

  test('the catalog holds every state', () {
    expect(entries, hasLength(120));
  });

  for (final entry in entries) {
    testWidgets(entry.id, (tester) async {
      final handle = tester.ensureSemantics();

      switch (entry) {
        case CatalogScreen():
          final content = entry.content(words);

          await drawScreen(tester, content, fields: entry.fields);
          expectDrawn(content, fields: entry.fields);
        case CatalogFailed(themed: true):
          final content = entry.content(words);

          await drawScreen(tester, content);
          expectDrawn(content);
        case CatalogFailed(themed: false, :final cancels):
          final failure = entry.failure(words);
          final actions = <FormCommand>[];

          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: PlainStatusView(
                dark: false,
                failure: failure.message,
                retryLabel: failure.retry,
                retry: () => actions.add(FormCommand.retryLoad),
                cancelLabel: cancels ? failure.cancel : null,
                cancel: () => actions.add(FormCommand.cancel),
              ),
            ),
          );
          expect(heardWith(failure.message), findsOneWidget);
          expect(
            heard(failure.cancel),
            cancels ? findsOneWidget : findsNothing,
          );
          await tester.tap(heard(failure.retry));

          if (cancels) {
            await tester.tap(heard(failure.cancel));
          }

          expect(actions, [
            FormCommand.retryLoad,
            if (cancels) FormCommand.cancel,
          ]);
        case CatalogLoading():
          await tester.pumpWidget(
            const Directionality(
              textDirection: TextDirection.ltr,
              child: PlainStatusView(dark: false),
            ),
          );
          expect(find.byType(Spinner), findsOneWidget);
      }

      expect(tester.takeException(), isNull);
      await clearScreen(tester);
      handle.dispose();
    });
  }
}
