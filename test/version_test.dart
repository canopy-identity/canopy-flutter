import 'dart:io';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('canopySdkVersion', () {
    test('is the version in pubspec.yaml', () {
      // `flutter test` runs from the package root.
      final pubspec = File('pubspec.yaml').readAsLinesSync();
      final versions = [
        for (final line in pubspec)
          if (RegExp(r'^version:\s*(\S+)\s*$').firstMatch(line)
              case final match?)
            match.group(1),
      ];

      expect(versions, [canopySdkVersion]);
    });

    test('is a plain MAJOR.MINOR.PATCH below 1.0', () {
      expect(canopySdkVersion, matches(RegExp(r'^0\.\d+\.\d+$')));
    });
  });
}
