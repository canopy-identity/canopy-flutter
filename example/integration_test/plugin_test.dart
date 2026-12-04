import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The plugin on a real device, against the native SDK, with no Canopy server:
/// every answer here is one the native SDK gives on its own, or gives for an
/// issuer that cannot be reached or that refuses.
///
/// Each test names its own issuer, so each opens its own native client with
/// its own empty store.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  CanopyClient clientFor(String issuer) => CanopyClient(
    issuer: issuer,
    clientId: 'client-1',
    redirectUri: 'com.canopyio.flutter.example:/callback',
  );

  // Xcode's test runner turns the device's accessibility on as a run starts,
  // and the test framework fails a test during which that happens. A build
  // for Xcode's runner says so (--dart-define=XCODE_TEST_RUNNER=true), and
  // the first test then waits until it has happened.
  setUpAll(() async {
    if (!const bool.fromEnvironment('XCODE_TEST_RUNNER')) {
      return;
    }

    final deadline = DateTime.now().add(const Duration(seconds: 30));

    while (!PlatformDispatcher.instance.semanticsEnabled &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  });

  /// An issuer nothing listens on: port 1 on the device's own loopback.
  String unreachable(String name) => 'https://localhost:1/environments/$name';

  testWidgets('the plugin registers and opens a native client', (_) async {
    expect(CanopyPlatform.instance, isA<PigeonCanopyPlatform>());

    final client = clientFor(unreachable('registers'));

    expect(await client.isSignedIn(), isFalse);
    await client.dispose();
  });

  testWidgets('restoring with nothing stored reports signed out', (_) async {
    final client = clientFor(unreachable('restore'));

    await client.restoreSession();

    final snapshot = await client.getSnapshot();

    expect(snapshot.status, CanopySessionStatus.signedOut);
    expect(snapshot.claims, isNull);
    expect(client.snapshot.status, CanopySessionStatus.signedOut);
    expect(await client.getAccessToken(), isNull);
    await client.dispose();
  });

  testWidgets('a check while signed out answers as the native SDK does', (
    _,
  ) async {
    final client = clientFor(unreachable('check'));

    await client.restoreSession();

    expect(
      await client.getPermissionState('deals.write'),
      isA<CanopyPermissionLoading>(),
    );
    expect(await client.checkPermission('deals.write'), isFalse);
    expect(
      await client.checkPermissions(const [
        CanopyPermissionCheck('deals.write'),
        CanopyPermissionCheck('deals.read', nodeId: 'node-1'),
      ]),
      [false, false],
    );

    final state = await client.getPermissionState('deals.write');

    expect(state, isA<CanopyPermissionDenied>());
    expect((state as CanopyPermissionDenied).reason, 'signed_out');
    await client.dispose();
  });

  testWidgets('an issuer that cannot be reached throws unreachable', (_) async {
    final client = clientFor(unreachable('sign-in'));

    await expectLater(
      client.signIn(),
      throwsA(
        isA<CanopyUnreachableException>().having(
          (error) => error.url,
          'url',
          contains('localhost:1'),
        ),
      ),
    );
    expect((await client.getSnapshot()).status, CanopySessionStatus.signedOut);
    await client.dispose();
  });

  testWidgets('an issuer that refuses throws refused, with its status', (
    _,
  ) async {
    // A server on the device's own loopback, on a port the system picks, that
    // answers every request 404.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

    server.listen((request) {
      request.response.statusCode = HttpStatus.notFound;
      unawaited(request.response.close());
    });

    final client = clientFor(
      'http://localhost:${server.port}/environments/refused',
    );

    try {
      await expectLater(
        client.signIn(),
        throwsA(
          isA<CanopyRefusedException>()
              .having((error) => error.code, 'code', 'invalid_issuer')
              .having((error) => error.status, 'status', 404)
              .having((error) => error.needsSignIn, 'needsSignIn', isFalse),
        ),
      );
    } finally {
      await client.dispose();
      await server.close(force: true);
    }
  });

  testWidgets('a refresh with no session throws refused invalid_grant', (
    _,
  ) async {
    final client = clientFor(unreachable('refresh'));

    await client.restoreSession();
    await expectLater(
      client.refresh(),
      throwsA(
        isA<CanopyRefusedException>().having(
          (error) => error.code,
          'code',
          'invalid_grant',
        ),
      ),
    );
    await client.dispose();
  });

  testWidgets('the change stream delivers what the native SDK yields', (
    _,
  ) async {
    final client = clientFor(unreachable('changes'));

    await client.restoreSession();

    // A check's answer arriving is a change in the native SDK.
    final change = client.changes.first.timeout(const Duration(seconds: 10));

    expect(await client.checkPermission('deals.write'), isFalse);

    final snapshot = await change;

    expect(snapshot.status, CanopySessionStatus.signedOut);
    await client.dispose();
  });
}
