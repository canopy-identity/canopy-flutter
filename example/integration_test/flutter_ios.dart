import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../../test/snapshots/screen_snapshots.dart';

/// Every state of the forms drawn on the iPhone simulator by the engine, in
/// the phone's own system font, at the largest text size the simulator is
/// set to. The catalogs read their recordings from the repository the
/// define `CANOPY_SNAPSHOTS_ROOT` names, on the computer the simulator runs
/// on, and the images are read and written there.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const root = String.fromEnvironment('CANOPY_SNAPSHOTS_ROOT');

  if (root.isNotEmpty) {
    Directory.current = root;
  }

  setUpAll(() {
    expect(
      PlatformDispatcher.instance.textScaleFactor,
      greaterThan(3),
      reason: 'the simulator is set to the largest accessibility text size',
    );
  });

  defineScreenSnapshots(
    SnapshotLook(name: 'flutter-ios', largestText: (device) => device),
  );
}
