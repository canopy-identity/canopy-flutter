import 'package:canopy_flutter/src/form/button_views.dart';
import 'package:flutter_test/flutter_test.dart';

/// The actions row: buttons side by side take equal shares of the width,
/// whatever their words, their words wrapping inside them, and stack at the
/// full width only when a button's longest word does not fit its share.
void main() {
  test('buttons that fit share the width equally', () {
    // Copy and Save or share on a 400 point card with an 8 point gap.
    expect(
      ActionsLayout.of([90, 150], 400, 8),
      const ActionsLayout(inRow: true, width: 196),
    );
  });

  test('a short label gets the same share as a long one', () {
    final layout = ActionsLayout.of([10, 196], 400, 8);

    expect(layout.inRow, isTrue);
    expect(layout.width, 196);
  });

  test('a longest word too wide for a share stacks the buttons', () {
    expect(
      ActionsLayout.of([90, 197], 400, 8),
      const ActionsLayout(inRow: false, width: 400),
    );
  });

  test('one button takes the whole width', () {
    expect(
      ActionsLayout.of([120], 400, 8),
      const ActionsLayout(inRow: true, width: 400),
    );
  });

  test('a label longer than its share wraps inside its button', () {
    // Cancel beside Verify and regenerate: the longer label's one line would
    // need 260 points, but its longest word with the padding needs 150,
    // which its 156 point share holds.
    expect(
      ActionsLayout.of([90, 150], 320, 8),
      const ActionsLayout(inRow: true, width: 156),
    );
  });
}
