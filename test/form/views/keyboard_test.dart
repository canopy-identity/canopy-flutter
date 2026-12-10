import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// The keyboard on the drawn screens: what each field asks the system for,
/// and a code field that takes only digits, typed, pasted or filled in.
void main() {
  final words = FormFixtures.words;
  final screens = {
    for (final entry in CatalogStates(words).screens()) entry.id: entry,
  };

  testWidgets('the address and password fields ask for what autofill fills', (
    tester,
  ) async {
    await drawScreen(tester, screens['sign-in/login-password']!.content(words));

    final fields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();

    expect(fields[0].autofillHints, contains(AutofillHints.username));
    expect(fields[0].keyboardType, TextInputType.emailAddress);
    expect(fields[0].textInputAction, TextInputAction.next);
    expect(fields[1].autofillHints, contains(AutofillHints.password));
    expect(fields[1].obscureText, isTrue);
    expect(fields[1].textInputAction, TextInputAction.done);
  });

  testWidgets('a new password asks for a new password', (tester) async {
    await drawScreen(tester, screens['sign-up/register']!.content(words));

    final hints = [
      for (final field in tester.widgetList<EditableText>(
        find.byType(EditableText),
      ))
        ...?field.autofillHints,
    ];

    expect(hints, contains(AutofillHints.newPassword));
  });

  testWidgets('a code field takes only digits, as the code arrives by SMS '
      'or email', (tester) async {
    final entry = screens['verify/code-sign_up']!;
    final drawn = await drawScreen(tester, entry.content(words));
    final code = find.byWidgetPredicate(
      (it) =>
          it is EditableText &&
          (it.autofillHints?.contains(AutofillHints.oneTimeCode) ?? false),
    );

    expect(code, findsOneWidget);
    expect(
      tester.widget<EditableText>(code).keyboardType,
      TextInputType.number,
    );

    // A pasted code with its spaces and words.
    await tester.enterText(code, 'Code: 123 456');

    expect(drawn.edits.last.$2, '123456');
  });

  testWidgets('a focused field is brought into view', (tester) async {
    await drawScreen(
      tester,
      screens['sign-up/register']!.content(words),
      height: 640,
    );

    final last = find.byType(EditableText).last;

    await tester.showKeyboard(last);
    await tester.pumpAndSettle();

    final rect = tester.getRect(last);

    expect(rect.bottom, lessThanOrEqualTo(640));
    expect(rect.top, greaterThanOrEqualTo(0));
  });
}
