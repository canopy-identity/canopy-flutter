import 'package:canopy_flutter/src/form/appearance.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/form_catalog.dart';
import '../../support/form_fixtures.dart';
import '../../support/form_views.dart';

/// The card on a phone, where only its bottom edge has a width, still draws
/// with the rounded corners an app gives it.
void main() {
  testWidgets('a compact card with rounded corners draws its bottom edge', (
    tester,
  ) async {
    final words = FormFixtures.words;
    final login = CatalogStates(words)
        .screens()
        .firstWhere((it) => it.id == 'sign-in/login-password');

    await drawScreen(
      tester,
      login.content(words),
      appearance: const CanopyFormAppearance(cardRadius: 20),
      height: 1200,
    );

    expect(tester.takeException(), isNull);
  });
}
