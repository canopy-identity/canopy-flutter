import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screen_snapshots.dart';

/// Every state of the forms drawn as on an Android phone, by the test
/// renderer on this computer: the platform Android, the largest text twice
/// the size, and the system's families in fonts the Flutter SDK at
/// `FLUTTER_ROOT` ships, since the renderer has none of its own: the sans
/// serif and the serif in Roboto, the monospace in Roboto Mono.
void main() {
  setUpAll(() async {
    expect(defaultTargetPlatform, TargetPlatform.android);
    await _load('Roboto', 'bin/cache/artifacts/material_fonts', 'Roboto-');
    await _load('serif', 'bin/cache/artifacts/material_fonts', 'Roboto-');
    await _load('monospace', _robotoMono, 'RobotoMono-');
    await _load('Roboto Mono', _robotoMono, 'RobotoMono-');
  });

  defineScreenSnapshots(
    SnapshotLook(
      name: 'flutter-android',
      largestText: (_) => const TextScaler.linear(2),
      systemFont: 'Roboto',
    ),
  );
}

const String _robotoMono =
    'bin/cache/dart-sdk/bin/resources/devtools/assets/fonts/Roboto_Mono';

/// Loads every font in [folder] of the Flutter SDK whose name starts with
/// [prefix] as [family].
Future<void> _load(String family, String folder, String prefix) async {
  const root = String.fromEnvironment('FLUTTER_ROOT');
  final loader = FontLoader(family);
  final files = [
    for (final file in Directory('$root/$folder').listSync())
      if (file is File &&
          file.uri.pathSegments.last.startsWith(prefix) &&
          file.path.endsWith('.ttf'))
        file,
  ];

  expect(files, isNotEmpty, reason: '$prefix fonts in $root/$folder');

  for (final file in files) {
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }

  await loader.load();
}
