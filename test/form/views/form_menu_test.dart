import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_menu.dart';
import 'package:canopy_flutter/src/form/signup_views.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// The form's menu: placed against what opened it, inside the window less
/// its bars, heard as a titled list of items, and closed by a choice, a tap
/// outside it, Escape and Back.
void main() {
  group('where the menu stands', () {
    // A 1080 by 2400 window with a 100 point status bar and a 150 point
    // navigation bar.
    const bounds = Rect.fromLTRB(0, 100, 1080, 2250);
    const menu = Size(400, 300);

    Offset place(
      Rect anchor, {
      FormMenuEdge edge = FormMenuEdge.end,
      TextDirection direction = TextDirection.ltr,
      Size size = menu,
    }) => placeMenu(
      anchor: anchor,
      bounds: bounds,
      menu: size,
      gap: 10,
      edge: edge,
      direction: direction,
    );

    test('a row menu opens under its toggle, their end edges lined up', () {
      expect(
        place(const Rect.fromLTRB(900, 400, 980, 480)),
        const Offset(980 - 400, 490),
      );
    });

    test('in a right-to-left language the end edge is the left', () {
      expect(
        place(
          const Rect.fromLTRB(100, 400, 180, 480),
          direction: TextDirection.rtl,
        ),
        const Offset(100, 490),
      );
    });

    test('a menu with no room below flips above its toggle', () {
      expect(
        place(const Rect.fromLTRB(900, 2100, 980, 2180)),
        const Offset(580, 2100 - 10 - 300),
      );
    });

    test('with room neither below nor above it stays inside the window', () {
      expect(
        place(
          const Rect.fromLTRB(900, 1000, 980, 1080),
          size: const Size(400, 2000),
        ),
        const Offset(580, 2250 - 2000),
      );
    });

    test("a menu never crosses the window's sides", () {
      expect(
        place(const Rect.fromLTRB(20, 400, 100, 480)),
        const Offset(0, 490),
      );
      expect(
        place(
          const Rect.fromLTRB(1000, 400, 1070, 480),
          direction: TextDirection.rtl,
        ),
        const Offset(1080 - 400, 490),
      );
    });

    test("a select's list starts at its field", () {
      const field = Rect.fromLTRB(60, 800, 1020, 900);

      expect(place(field, edge: FormMenuEdge.start), const Offset(60, 910));
      expect(
        place(field, edge: FormMenuEdge.start, direction: TextDirection.rtl),
        const Offset(1020 - 400, 910),
      );
    });
  });

  test("a screen reader hears the menu's title and each item in its place", () {
    final spoken = SpokenMenu.of('Pixel actions', [
      const FormMenuItem('Rename'),
      const FormMenuItem('Remove', danger: true, enabled: false),
    ]);

    expect(spoken.title, 'Pixel actions');
    expect(spoken.items, [
      const SpokenMenuItem('Rename', 0, 2, enabled: true),
      const SpokenMenuItem('Remove', 1, 2, enabled: false),
    ]);
  });

  group('the select', () {
    final words = FormFixtures.words;
    final register = CatalogStates(words)
        .screens()
        .firstWhere((it) => it.id == 'sign-up/register');
    const team = ProfileField('team');
    final select = find.descendant(
      of: find.byType(ChoiceView),
      matching: find.byType(GestureDetector),
    );

    Future<Drawn> open(WidgetTester tester) async {
      final drawn = await drawScreen(tester, register.content(words));

      await tester.ensureVisible(select.first);
      await tester.tap(select.first);
      await tester.pumpAndSettle();

      return drawn;
    }

    testWidgets('opens its list, heard as a list titled by its field', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await open(tester);

      expect(find.text('Engineering'), findsOneWidget);
      expect(find.text('Operations'), findsOneWidget);
      expect(
        tester.getSemantics(
          find.byWidgetPredicate(
            (it) => it is Semantics && it.properties.scopesRoute == true,
          ),
        ),
        isSemantics(label: 'Team', scopesRoute: true, namesRoute: true),
      );
      expect(
        tester.getSemantics(heard('Engineering')),
        isSemantics(label: 'Engineering', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('a choice fills the field and closes the list', (tester) async {
      final drawn = await open(tester);

      await tester.tap(find.text('Operations'));
      await tester.pumpAndSettle();

      expect(drawn.edits, [(team, 'ops')]);
      expect(find.text('Engineering'), findsNothing);
    });

    testWidgets('a tap outside closes it with no choice', (tester) async {
      final drawn = await open(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(find.text('Engineering'), findsNothing);
      expect(drawn.edits, isEmpty);
    });

    testWidgets('its list stays under the field, as wide as the field', (
      tester,
    ) async {
      await open(tester);

      final field = tester.getRect(select.first);
      final list = tester.getRect(find.text('Engineering'));

      expect(list.top, greaterThan(field.bottom));
      expect(list.left, greaterThanOrEqualTo(field.left));
      expect(list.right, lessThanOrEqualTo(field.right));
    });

    testWidgets('Escape closes it', (tester) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Engineering'), findsNothing);
    });
  });
}
