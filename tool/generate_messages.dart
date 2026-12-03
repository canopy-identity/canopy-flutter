// Generates the channel's Dart, Kotlin and Swift sides from
// pigeons/messages.dart, then removes the one line of the Dart side that would
// make the package depend on `meta`.
//
// Run it from the repository root after changing pigeons/messages.dart:
//
//   dart run tool/generate_messages.dart
//
// CI runs it and fails when the committed files differ from what it writes.
import 'dart:io';

const String _input = 'pigeons/messages.dart';
const String _dartOut = 'lib/src/messages.g.dart';

// Pigeon imports `package:meta` in every Dart file it writes, for annotations
// it uses only on generated proxy classes, which this channel has none of. The
// package depends on nothing beyond the Flutter SDK, so the unused import is
// removed rather than adding `meta` as a dependency.
const String _metaImport =
    "import 'package:meta/meta.dart' show immutable, protected, visibleForTesting;";

Future<void> main() async {
  await _run('dart', ['run', 'pigeon', '--input', _input]);

  final file = File(_dartOut);
  final lines = file.readAsLinesSync();
  final kept = [
    for (final line in lines)
      if (line.trim() != _metaImport) line,
  ];

  if (kept.length == lines.length) {
    stderr.writeln('$_dartOut no longer imports package:meta as expected.');
    exit(1);
  }

  if (kept.any((line) => line.contains('package:meta'))) {
    stderr.writeln('$_dartOut still refers to package:meta.');
    exit(1);
  }

  file.writeAsStringSync('${kept.join('\n')}\n');

  await _run('dart', ['format', _dartOut]);
}

Future<void> _run(String executable, List<String> arguments) async {
  final process = await Process.start(
    executable,
    arguments,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;

  if (code != 0) {
    stderr.writeln('$executable ${arguments.join(' ')} exited with $code.');
    exit(code);
  }
}
