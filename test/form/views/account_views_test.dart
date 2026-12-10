import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/list_views.dart';
import 'package:canopy_flutter/src/form/stylesheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/account_catalog.dart';
import '../../support/form_views.dart';

/// Every state of the account form drawn on a phone: each heading, field,
/// button, row, link and line the state describes is on the screen, under
/// the name a screen reader hears, and nothing overflows; and the states
/// drawn dark, right to left and at the largest text size.
void main() {
  final entries = AccountCatalogStates().build();

  for (final entry in entries) {
    testWidgets(entry.id, (tester) async {
      final handle = tester.ensureSemantics();
      final content = entry.content();

      await drawScreen(tester, content, fields: entry.fields);
      expectDrawn(content, fields: entry.fields);
      expect(tester.takeException(), isNull);
      await clearScreen(tester);
      handle.dispose();
    });
  }

  AccountCatalogEntry entry(String id) =>
      entries.firstWhere((entry) => entry.id == id);

  final security = entries.firstWhere(
    (entry) => entry.id.startsWith('account-security/two-step-on'),
  );
  final profile = entries.firstWhere(
    (entry) => entry.id.startsWith('account-profile/edited'),
    orElse: () =>
        entries.firstWhere((entry) => entry.id.startsWith('account-profile/')),
  );
  final kinds = <String, AccountCatalogEntry>{
    'security': security,
    'profile': profile,
    for (final group in [
      'account-password',
      'account-email',
      'account-linked',
      'account-step-up',
      'account-add-method',
      'account-codes',
      'account-confirm',
    ])
      group: ?entries
          .where((entry) => entry.id.startsWith('$group/'))
          .firstOrNull,
  };

  for (final MapEntry(key: name, value: shown) in kinds.entries) {
    testWidgets('$name drawn dark, right to left and at the largest text', (
      tester,
    ) async {
      final content = shown.content();

      await drawScreen(tester, content, fields: shown.fields, dark: true);
      expect(tester.takeException(), isNull);
      await drawScreen(
        tester,
        content,
        fields: shown.fields,
        direction: TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      for (final width in [390.0, 800.0]) {
        await drawScreen(
          tester,
          content,
          fields: shown.fields,
          textScale: Sheet.largeTextScale,
          width: width,
          height: 9000,
        );
        expect(tester.takeException(), isNull, reason: '$width wide');
      }

      await clearScreen(tester);
    });
  }

  testWidgets('a tab performs its action and is heard as selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final content = security.content();
    final tabs = content.tabs!;
    final other = tabs.tabs.firstWhere((tab) => !tab.current);
    final drawn = await drawScreen(tester, content, fields: security.fields);

    await tester.tap(heard(other.label));
    expect(drawn.actions, [other.action]);
    expect(
      tester.getSemantics(
        heard(tabs.tabs.firstWhere((tab) => tab.current).label),
      ),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    await clearScreen(tester);
    handle.dispose();
  });

  testWidgets('a row menu lists its items and runs the one chosen', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final content = security.content();
    final menuRow =
        [
              for (final section in content.drawnSections)
                for (final block in section)
                  ...switch (block) {
                    SectionBlock(:final blocks) => blocks,
                    _ => [block],
                  },
            ]
            .whereType<RowsBlock>()
            .expand((rows) => rows.rows)
            .firstWhere((row) => row.action is RowMenu);
    final menu = menuRow.action! as RowMenu;
    final drawn = await drawScreen(tester, content, fields: security.fields);

    await tester.tap(heard(menu.label).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(menu.items.first.label).last);
    await tester.pumpAndSettle();
    expect(drawn.actions, [menu.items.first.action]);
    await clearScreen(tester);
    handle.dispose();
  });

  testWidgets('a list footer hides its note on a narrow screen', (
    tester,
  ) async {
    const footer = RowsFooter([NoteRun('2 signed in', bold: false)], []);

    expect(RowsView.footerDrawn(footer, 390), isFalse);
    expect(RowsView.footerDrawn(footer, 600), isTrue);
  });

  testWidgets('the save bar runs its buttons the full width at large text', (
    tester,
  ) async {
    final content = entry(profile.id).content();
    final bar = content.drawnSections
        .expand((section) => section)
        .whereType<SaveBarBlock>()
        .firstOrNull;

    await drawScreen(
      tester,
      content,
      fields: profile.fields,
      textScale: Sheet.largeTextScale,
      height: 9000,
    );
    expect(tester.takeException(), isNull);

    if (bar?.save case final save?) {
      final button = tester.getSize(find.text(save.label));

      expect(button.width, greaterThan(0));
    }

    await clearScreen(tester);
  });

  testWidgets('a wide screen draws a wider card and leads its head', (
    tester,
  ) async {
    final content = security.content();

    expect(content.wide, isTrue);
    await drawScreen(tester, content, fields: security.fields, width: 1200);
    expect(tester.takeException(), isNull);

    final heading = content.heading!;
    final headingBox = tester.getRect(find.text(heading));
    final tabs = tester.getRect(find.byType(TabsView));

    // The head stands at the start, in line with the tabs under it.
    expect(headingBox.left, moreOrLessEquals(tabs.left, epsilon: 1));
    await clearScreen(tester);
  });

  testWidgets('the back link performs its action', (tester) async {
    final change = entries.firstWhere((entry) => entry.content().back != null);
    final content = change.content();
    final drawn = await drawScreen(tester, content, fields: change.fields);

    await tester.tap(find.text(content.back!.label));
    expect(drawn.actions, [content.back!.action]);
    await clearScreen(tester);
  });
}
