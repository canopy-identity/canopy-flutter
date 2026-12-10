import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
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

  // The Direct API client, against the native SDK. Each test names its own
  // publishable key or base URL, so each opens its own native client with its
  // own empty store.

  CanopyDirectClient directClientFor(String baseUrl, String name) =>
      CanopyDirectClient(publishableKey: 'pk_test_$name', baseUrl: baseUrl);

  /// Pumps [tester] until [done] holds, for up to ten seconds of the
  /// device's own time.
  Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));

    while (!done() && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// A server on the device's own loopback, on a port the system picks, that
  /// answers each request with what [answer] returns for its method and path:
  /// a status and a JSON body.
  Future<HttpServer> serve(
    (int, Object?) Function(String method, String path) answer,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

    server.listen((request) async {
      await request.drain<void>();

      final (status, body) = answer(request.method, request.uri.path);

      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await request.response.close();
    });

    return server;
  }

  testWidgets('a Direct client starts signed out with nothing stored', (
    _,
  ) async {
    final client = directClientFor('https://localhost:1', 'start');

    expect(await client.start(), const CanopyDirectSignedOut());
    expect((await client.getSnapshot()).status, CanopySessionStatus.signedOut);
    expect(await client.isSignedIn(), isFalse);
    expect(await client.getIdentity(), isNull);
    expect(await client.getAccessToken(), isNull);
    expect(await client.getAccessTokenClaims(), isNull);
    expect(await client.checkPermission('deals.write'), isFalse);
    expect(await client.listOrganizations(), isEmpty);
    await client.dispose();
  });

  testWidgets('a Direct API that cannot be reached throws unreachable', (
    _,
  ) async {
    final client = directClientFor('https://localhost:1', 'unreachable');

    await expectLater(
      client.getConfig(),
      throwsA(isA<CanopyUnreachableException>()),
    );
    await client.dispose();
  });

  testWidgets('a Direct refresh with no session throws refused', (_) async {
    final client = directClientFor('https://localhost:1', 'refresh');

    await client.start();
    await expectLater(client.refresh(), throwsA(isA<CanopyRefusedException>()));
    await client.dispose();
  });

  testWidgets('a refused sign-up carries the fields it names', (_) async {
    final server = await serve(
      (method, path) => (
        400,
        {
          'error': {
            'statusCode': 400,
            'code': 'auth.signup_fields_invalid',
            'message': 'Some fields are refused',
            'data': {
              'fields': [
                {
                  'key': 'company',
                  'code': 'required',
                  'message': 'company is required',
                },
              ],
            },
          },
        },
      ),
    );
    final client = directClientFor(
      'http://localhost:${server.port}',
      'sign-up',
    );

    try {
      await expectLater(
        client.signUp(email: 'ada@example.com', password: 'made-up-password'),
        throwsA(
          isA<CanopyRefusedException>()
              .having(
                (error) => error.code,
                'code',
                'auth.signup_fields_invalid',
              )
              .having((error) => error.status, 'status', 400)
              .having(
                (error) => error.signupFieldProblems.single.key,
                'field',
                'company',
              ),
        ),
      );
    } finally {
      await client.dispose();
      await server.close(force: true);
    }
  });

  testWidgets('an ended invitation carries when its access ended', (_) async {
    final server = await serve(
      (method, path) => (
        400,
        {
          'error': {
            'statusCode': 400,
            'code': 'invite.window_ended',
            'message': "The invitation's access has ended",
            'data': {'effective_to': '2026-11-30T00:00:00.000Z'},
          },
        },
      ),
    );
    final client = directClientFor(
      'http://localhost:${server.port}',
      'invitation',
    );

    try {
      await expectLater(
        client.acceptInvitation(token: 'made-up-invitation'),
        throwsA(
          isA<CanopyRefusedException>()
              .having((error) => error.code, 'code', 'invite.window_ended')
              .having(
                (error) => error.effectiveTo,
                'effectiveTo',
                '2026-11-30T00:00:00.000Z',
              ),
        ),
      );
    } finally {
      await client.dispose();
      await server.close(force: true);
    }
  });

  testWidgets('the test devices can run a passkey', (_) async {
    // The test emulator and simulator run systems past the Android 9 and
    // iOS 16 a passkey needs.
    final client = directClientFor('https://localhost:1', 'passkeys');

    expect(await client.deviceSupportsPasskeys(), isTrue);
    await client.dispose();
  });

  testWidgets('a Direct sign-in opens a session the change stream reports', (
    _,
  ) async {
    String encode(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

    final expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    final accessToken = [
      encode({'alg': 'none', 'typ': 'JWT'}),
      encode({'sub': 'identity-1', 'type': 'identity', 'exp': expires}),
      'signature',
    ].join('.');
    final server = await serve(
      (method, path) => switch (path) {
        '/v1/identity/auth/login' => (
          200,
          {
            'data': {
              'requires_mfa_challenge': false,
              'expires_in': 900,
              'identity': {
                'id': 'identity-1',
                'email': 'ada@example.com',
                'first_name': 'Ada',
                'last_name': 'Lovelace',
              },
              'access_token': accessToken,
              'token_type': 'Bearer',
              'refresh_token': 'made-up-refresh-token',
            },
          },
        ),
        _ => (
          404,
          {
            'error': {'code': 'not_found'},
          },
        ),
      },
    );
    final client = directClientFor(
      'http://localhost:${server.port}',
      'sign-in',
    );

    try {
      final signedIn = client.changes
          .firstWhere((snapshot) => snapshot.isSignedIn)
          .timeout(const Duration(seconds: 10));
      final step = await client.signInWithPassword(
        email: 'ada@example.com',
        password: 'made-up-password',
      );

      expect(step, isA<CanopySignedInStep>());
      expect((step as CanopySignedInStep).identity.firstName, 'Ada');
      expect((await signedIn).identity?.email, 'ada@example.com');
      expect(await client.getAccessToken(), accessToken);
      expect((await client.getAccessTokenClaims())?.subject, 'identity-1');

      // Whatever Canopy answers, signing out forgets the session here.
      await client.signOut();
      expect(await client.isSignedIn(), isFalse);
    } finally {
      await client.dispose();
      await server.close(force: true);
    }
  });

  testWidgets('an account call while signed out throws login_required', (
    _,
  ) async {
    final client = directClientFor('https://localhost:1', 'account');

    await client.start();
    await expectLater(
      client.getProfile(),
      throwsA(
        isA<CanopyRefusedException>().having(
          (error) => error.code,
          'code',
          'login_required',
        ),
      ),
    );
    await client.dispose();
  });

  testWidgets('a profile saved over a newer one throws version mismatch', (
    _,
  ) async {
    String encode(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

    final expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    final accessToken = [
      encode({'alg': 'none', 'typ': 'JWT'}),
      encode({'sub': 'identity-1', 'type': 'identity', 'exp': expires}),
      'signature',
    ].join('.');
    final server = await serve(
      (method, path) => switch ((method, path)) {
        ('POST', '/v1/identity/auth/login') => (
          200,
          {
            'data': {
              'requires_mfa_challenge': false,
              'expires_in': 900,
              'identity': {
                'id': 'identity-1',
                'email': 'ada@example.com',
                'first_name': 'Ada',
                'last_name': 'Lovelace',
              },
              'access_token': accessToken,
              'token_type': 'Bearer',
              'refresh_token': 'made-up-refresh-token',
            },
          },
        ),
        ('GET', '/v1/identity/auth/me') => (
          200,
          {
            'data': {
              'id': 'identity-1',
              'email': 'ada@example.com',
              'first_name': 'Ada',
              'last_name': 'Lovelace',
              'email_verified': true,
              'has_password': true,
              'email_managed_by_sso': false,
              'name_managed': false,
              'profile': {'team': 'engines'},
              'version': 7,
              'created_at': '2026-01-02T03:04:05.000Z',
            },
          },
        ),
        ('PATCH', '/v1/identity/auth/me') => (
          409,
          {
            'error': {
              'statusCode': 409,
              'code': 'version_mismatch',
              'message': 'The profile changed',
            },
          },
        ),
        _ => (
          404,
          {
            'error': {'code': 'not_found'},
          },
        ),
      },
    );
    final client = directClientFor(
      'http://localhost:${server.port}',
      'profile',
    );

    try {
      await client.signInWithPassword(
        email: 'ada@example.com',
        password: 'made-up-password',
      );

      final profile = await client.getProfile();

      expect(profile.version, 7);
      expect(profile.profile['team'], const CanopySignupText('engines'));
      await expectLater(
        client.updateProfile(firstName: 'Augusta', version: profile.version),
        throwsA(
          isA<CanopyVersionMismatchException>().having(
            (error) => error.status,
            'status',
            409,
          ),
        ),
      );
    } finally {
      await client.signOut();
      await client.dispose();
      await server.close(force: true);
    }
  });

  testWidgets('the account form with no Direct API says so, and tries '
      'again', (tester) async {
    final client = directClientFor('https://localhost:1', 'account-form');
    final outcomes = <CanopyAccountOutcome>[];

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) =>
            CanopyAccount(client: client, onOutcome: outcomes.add),
      ),
    );
    await pumpUntil(tester, () => find.text('Try again').evaluate().isNotEmpty);

    expect(find.text('Something went wrong. Please try again.'), findsOne);

    await tester.tap(find.text('Try again'));
    await pumpUntil(tester, () => find.text('Try again').evaluate().isNotEmpty);

    expect(outcomes, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await client.dispose();
  });

  testWidgets("the sign-in form's values are written in its language", (
    _,
  ) async {
    final english = await CanopyPlatform.instance.form.format(
      FormFormatsMessage(
        language: 'en',
        orLists: [
          FormListMessage(names: ['a password', 'a code', 'SSO']),
        ],
        numbers: [5000, 2.5],
        // 3 November 2026 at midnight in UTC.
        days: [1793664000000],
        // 3 November 2026 at noon in UTC, the same day in every zone near it.
        times: [1793707200000],
      ),
    );
    final german = await CanopyPlatform.instance.form.format(
      FormFormatsMessage(
        language: 'de',
        orLists: [],
        numbers: [5000],
        days: [],
        times: [],
      ),
    );

    expect(english.numbers, ['5,000', '2.5']);
    expect(english.days, ['3 November 2026']);
    expect(english.times, ['Nov 3, 2026']);
    // Android writes lists itself from 13; before, the form writes its own.
    expect(english.orLists.single, anyOf(isNull, 'a password, a code, or SSO'));
    expect(german.numbers, ['5.000']);
  });

  testWidgets('a link no app opens answers false', (_) async {
    expect(
      await CanopyPlatform.instance.form.openUrl('canopy-nothing-opens://x'),
      isFalse,
    );
  });

  testWidgets("a value the form copies is on the device's clipboard", (
    _,
  ) async {
    await CanopyPlatform.instance.form.copy('JBSWY3DPEHPK3PXP');

    final copied = await Clipboard.getData(Clipboard.kTextPlain);

    expect(copied?.text, 'JBSWY3DPEHPK3PXP');
  });
}
