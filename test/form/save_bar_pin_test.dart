import 'package:canopy_flutter/src/form/save_bar_pin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pinnedKept', () {
    test('keeps the bar with its gap while it takes half the room or less', () {
      expect(pinnedKept(71, 8, 313), 79);
      expect(pinnedKept(142, 8, 300), 150);
    });

    test('leaves the bar in its place where it takes more than half', () {
      expect(pinnedKept(108, 8, 87), 0);
      expect(pinnedKept(143, 8, 300), 0);
    });

    test('keeps nothing before the bar is measured', () {
      expect(pinnedKept(0, 8, 313), 0);
    });
  });

  group('pinnedLift', () {
    test('lifts the bar only while its place is below the foot', () {
      expect(pinnedLift(200, 313, 8), 0);
      expect(pinnedLift(305, 313, 8), 0);
      expect(pinnedLift(420, 313, 8), 115);
    });
  });
}
