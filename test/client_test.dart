import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_platform.dart';

void main() {
  late FakePlatform platform;

  CanopyClient makeClient({void Function(CanopyException)? onSessionEnd}) =>
      CanopyClient(
        issuer: 'https://auth.example.com/environments/env-1',
        clientId: 'client-1',
        redirectUri: 'com.example.app:/callback',
        postLogoutRedirectUri: 'com.example.app:/signed-out',
        onSessionEnd: onSessionEnd,
      );

  setUp(() {
    platform = FakePlatform();
    CanopyPlatform.instance = platform;
  });

  tearDown(() async {
    await platform.close();
  });

  group('opening', () {
    test('opens the native client with the configuration', () async {
      final client = CanopyClient(
        issuer: 'https://auth.example.com/environments/env-1',
        clientId: 'client-1',
        redirectUri: 'com.example.app:/callback',
        scopes: const ['openid', 'email', 'permissions'],
        postLogoutRedirectUri: 'com.example.app:/signed-out',
      );

      await client.restoreSession();

      final configuration =
          platform.calls.first.arguments.single! as ConfigurationMessage;

      expect(platform.calls.first.method, 'open');
      expect(configuration.issuer, client.issuer);
      expect(configuration.clientId, 'client-1');
      expect(configuration.redirectUri, 'com.example.app:/callback');
      expect(configuration.scopes, ['openid', 'email', 'permissions']);
      expect(
        configuration.postLogoutRedirectUri,
        'com.example.app:/signed-out',
      );
    });

    test('asks for the default scopes when none are given', () async {
      makeClient();
      await pumpEventQueue();

      final configuration =
          platform.calls.first.arguments.single! as ConfigurationMessage;

      expect(configuration.scopes, CanopyClient.defaultScopes);
      expect(CanopyClient.defaultScopes, ['openid', 'profile', 'email']);
    });

    test('reads the session once it is open', () async {
      platform.snapshot = SnapshotMessage(status: StatusMessage.signedOut);

      final client = makeClient();

      expect(client.snapshot.status, CanopySessionStatus.loading);

      await pumpEventQueue();

      expect(client.snapshot.status, CanopySessionStatus.signedOut);
      expect(platform.calls.map((call) => call.method), [
        'open',
        'getSnapshot',
      ]);
    });
  });

  group('every call reaches the native client', () {
    test('restoreSession, signOut and refresh', () async {
      final client = makeClient();

      await client.restoreSession();
      await client.signOut();
      await client.refresh();

      final names = platform.calls.map((call) => call.method).toList();

      expect(
        names,
        containsAllInOrder(['restoreSession', 'signOut', 'refresh']),
      );
      expect(
        platform.calls
            .where((call) => call.method != 'open')
            .every((call) => call.arguments.first == platform.handle),
        isTrue,
      );
    });

    test('signIn with no options sends none', () async {
      await makeClient().signIn();

      final options =
          platform.calls
                  .firstWhere((call) => call.method == 'signIn')
                  .arguments[1]!
              as SignInMessage;

      expect(options.prompt, isNull);
      expect(options.organization, isNull);
      expect(options.loginHint, isNull);
      expect(options.uiLocales, isNull);
    });

    test('signIn forcing the form into a named organization', () async {
      await makeClient().signIn(
        prompt: CanopyPrompt.login,
        organization: 'org-1',
        loginHint: 'noor@example.com',
        uiLocales: 'es fr',
      );

      final options =
          platform.calls
                  .firstWhere((call) => call.method == 'signIn')
                  .arguments[1]!
              as SignInMessage;

      expect(options.prompt, PromptMessage.login);
      expect(options.organization, 'org-1');
      expect(options.loginHint, 'noor@example.com');
      expect(options.uiLocales, 'es fr');
    });

    test('signIn without a page', () async {
      await makeClient().signIn(prompt: CanopyPrompt.none);

      final options =
          platform.calls
                  .firstWhere((call) => call.method == 'signIn')
                  .arguments[1]!
              as SignInMessage;

      expect(options.prompt, PromptMessage.none);
    });

    test('getAccessToken returns what the native side gives', () async {
      final client = makeClient();

      expect(await client.getAccessToken(), isNull);

      platform.accessToken = 'access-token';

      expect(await client.getAccessToken(), 'access-token');
    });

    test('getSnapshot maps the status, the claims and the error', () async {
      platform.snapshot = SnapshotMessage(
        status: StatusMessage.signedIn,
        claims: {
          'sub': 'identity-1',
          'iss': 'https://auth.example.com/environments/env-1',
          'email': 'noor@example.com',
          'email_verified': true,
          'name': 'Noor',
          'org_id': 'org-1',
          'org_roles': <Object?>['Deals Editor'],
          'amr': <Object?>['pwd', 'mfa'],
          'plan': 'pro',
        },
        error: ErrorMessage(kind: ErrorKind.refused, code: 'login_required'),
      );

      final snapshot = await makeClient().getSnapshot();
      final claims = snapshot.claims!;

      expect(snapshot.status, CanopySessionStatus.signedIn);
      expect(snapshot.isSignedIn, isTrue);
      expect(claims.subject, 'identity-1');
      expect(claims.issuer, 'https://auth.example.com/environments/env-1');
      expect(claims.email, 'noor@example.com');
      expect(claims.emailVerified, isTrue);
      expect(claims.name, 'Noor');
      expect(claims.organizationId, 'org-1');
      expect(claims.organizationRoles, ['Deals Editor']);
      expect(claims.authenticationMethods, ['pwd', 'mfa']);
      expect(claims['plan'], 'pro');
      expect(snapshot.error, isA<CanopyRefusedException>());
      expect(snapshot.error!.needsSignIn, isTrue);
    });

    test('each status maps', () async {
      final client = makeClient();

      for (final (message, status) in [
        (StatusMessage.loading, CanopySessionStatus.loading),
        (StatusMessage.signedIn, CanopySessionStatus.signedIn),
        (StatusMessage.signedOut, CanopySessionStatus.signedOut),
      ]) {
        platform.snapshot = SnapshotMessage(status: message);

        expect((await client.getSnapshot()).status, status);
      }
    });

    test('isSignedIn', () async {
      platform.snapshot = SnapshotMessage(status: StatusMessage.signedIn);

      expect(await makeClient().isSignedIn(), isTrue);
    });

    test('getClaims and getAccessTokenClaims', () async {
      final client = makeClient();

      expect(await client.getClaims(), isNull);
      expect(await client.getAccessTokenClaims(), isNull);

      platform.claims = {'sub': 'identity-1', 'email': 'noor@example.com'};
      platform.accessTokenClaims = {
        'sub': 'identity-1',
        'permissions': <Object?>['deals.read'],
        'permissions_overflow': true,
        'org_id': 'org-1',
        'org_roles': <Object?>['Deals Editor'],
        'org_permissions': <Object?>['deals.write'],
        'org_permissions_overflow': false,
      };

      final claims = (await client.getClaims())!;
      final access = (await client.getAccessTokenClaims())!;

      expect(claims.email, 'noor@example.com');
      expect(access.subject, 'identity-1');
      expect(access.permissions, ['deals.read']);
      expect(access.permissionsOverflow, isTrue);
      expect(access.organizationId, 'org-1');
      expect(access.organizationRoles, ['Deals Editor']);
      expect(access.organizationPermissions, ['deals.write']);
      expect(access.organizationPermissionsOverflow, isFalse);
      expect(access['org_id'], 'org-1');
    });

    test('getPermissionState maps every state', () async {
      final client = makeClient();

      platform.permissionState = PermissionStateMessage(
        kind: PermissionStateKind.loading,
      );

      expect(
        await client.getPermissionState('deals.read'),
        isA<CanopyPermissionLoading>(),
      );

      platform.permissionState = PermissionStateMessage(
        kind: PermissionStateKind.allowed,
      );

      expect(
        await client.getPermissionState('deals.read', nodeId: 'node-1'),
        isA<CanopyPermissionAllowed>(),
      );

      platform.permissionState = PermissionStateMessage(
        kind: PermissionStateKind.denied,
        reason: 'not_in_token',
      );

      final denied = await client.getPermissionState('deals.read');

      expect((denied as CanopyPermissionDenied).reason, 'not_in_token');

      platform.permissionState = PermissionStateMessage(
        kind: PermissionStateKind.error,
        error: ErrorMessage(
          kind: ErrorKind.refused,
          code: 'request.rate_limited',
          status: 429,
          retryAfterSeconds: 30,
        ),
      );

      final failed = await client.getPermissionState('deals.read');
      final error = (failed as CanopyPermissionFailed).error;

      expect(error.code, 'request.rate_limited');
      expect(error.status, 429);
      expect(error.retryAfterSeconds, 30);

      final check =
          platform.calls
                  .where((call) => call.method == 'getPermissionState')
                  .elementAt(1)
                  .arguments[1]!
              as CheckMessage;

      expect(check.permission, 'deals.read');
      expect(check.nodeId, 'node-1');
    });

    test('listPermissions', () async {
      platform.permissions = ['deals.read', 'deals.write'];

      expect(await makeClient().listPermissions(), [
        'deals.read',
        'deals.write',
      ]);
    });

    test('listOrganizations and getOrganizationsState', () async {
      final acme = OrganizationMessage(
        id: 'org-1',
        name: 'Acme',
        slug: 'acme',
        roles: [RoleMessage(id: 'role-1', name: 'Deals Editor')],
        administers: true,
        portalAccess: false,
      );
      final client = makeClient();

      platform.organizations = [acme];

      final organizations = await client.listOrganizations();

      expect(organizations.single.id, 'org-1');
      expect(organizations.single.name, 'Acme');
      expect(organizations.single.slug, 'acme');
      expect(organizations.single.roles.single.id, 'role-1');
      expect(organizations.single.roles.single.name, 'Deals Editor');
      expect(organizations.single.administers, isTrue);
      expect(organizations.single.portalAccess, isFalse);

      expect(
        await client.getOrganizationsState(),
        isA<CanopyOrganizationsLoading>(),
      );

      platform.organizationsState = OrganizationsStateMessage(
        kind: OrganizationsStateKind.loaded,
        organizations: [acme],
      );

      final loaded = await client.getOrganizationsState();

      expect(
        (loaded as CanopyOrganizationsLoaded).organizations.single.name,
        'Acme',
      );

      platform.organizationsState = OrganizationsStateMessage(
        kind: OrganizationsStateKind.error,
        error: ErrorMessage(kind: ErrorKind.unreachable, url: 'u', reason: 'r'),
      );

      final failed = await client.getOrganizationsState();

      expect(
        (failed as CanopyOrganizationsFailed).error,
        isA<CanopyUnreachableException>(),
      );
    });
  });

  group('errors', () {
    test('a refusal carries its code, description, status and wait', () async {
      platform.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.refused,
          code: 'request.rate_limited',
          detail: 'Too many requests.',
          status: 429,
          retryAfterSeconds: 12.5,
        ),
      );

      final error = await _thrownBy(makeClient().refresh());

      expect(error, isA<CanopyRefusedException>());

      final refused = error as CanopyRefusedException;

      expect(refused.code, 'request.rate_limited');
      expect(refused.description, 'Too many requests.');
      expect(refused.status, 429);
      expect(refused.retryAfterSeconds, 12.5);
      expect(refused.needsSignIn, isFalse);
    });

    test('needsSignIn for the codes that need the person', () async {
      for (final code in [
        'login_required',
        'interaction_required',
        'consent_required',
      ]) {
        platform.failure = canopyFailure(
          ErrorMessage(kind: ErrorKind.refused, code: code),
        );

        final error = await _thrownBy(
          makeClient().signIn(prompt: CanopyPrompt.none),
        );

        expect(error.needsSignIn, isTrue, reason: code);
        expect(error.code, code);
      }
    });

    test('unreachable carries the address and the reason', () async {
      platform.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.unreachable,
          url: 'https://auth.example.com/.well-known/openid-configuration',
          reason: 'Connection refused',
        ),
      );

      final error = await _thrownBy(makeClient().signIn());
      final unreachable = error as CanopyUnreachableException;

      expect(
        unreachable.url,
        'https://auth.example.com/.well-known/openid-configuration',
      );
      expect(unreachable.reason, 'Connection refused');
      expect(unreachable.code, isNull);
      expect(unreachable.status, isNull);
      expect(unreachable.needsSignIn, isFalse);
    });

    test('cancelled', () async {
      platform.failure = canopyFailure(ErrorMessage(kind: ErrorKind.cancelled));

      expect(
        await _thrownBy(makeClient().signIn()),
        isA<CanopyCancelledException>(),
      );
    });

    test('unsupported redirect address', () async {
      platform.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.unsupportedRedirectUri,
          url: 'http://example.com/callback',
        ),
      );

      final error = await _thrownBy(makeClient().signOut());

      expect(
        (error as CanopyUnsupportedRedirectException).uri,
        'http://example.com/callback',
      );
    });

    test('every call maps the failure', () async {
      final client = makeClient();

      platform.failure = canopyFailure(
        ErrorMessage(kind: ErrorKind.refused, code: 'server_error'),
      );

      final thrown = await Future.wait([
        for (final call in <Future<Object?> Function()>[
          client.restoreSession,
          client.signIn,
          client.signOut,
          client.getAccessToken,
          client.refresh,
          client.getSnapshot,
          client.isSignedIn,
          client.getClaims,
          client.getAccessTokenClaims,
          () => client.checkPermission('deals.read'),
          () => client.checkPermissions([
            const CanopyPermissionCheck('deals.read'),
          ]),
          () => client.getPermissionState('deals.read'),
          client.listPermissions,
          client.listOrganizations,
          client.getOrganizationsState,
        ])
          _thrownBy(call()),
      ]);

      expect(thrown, hasLength(15));
      expect(thrown, everyElement(isA<CanopyRefusedException>()));
    });

    test('a channel failure that is not Canopy\'s is passed on', () async {
      platform.failure = PlatformException(code: 'channel-error');

      await expectLater(
        makeClient().restoreSession(),
        throwsA(isA<PlatformException>()),
      );
    });

    test('a failed check throws its own error', () async {
      platform.answers['deals.write@node-1'] = CheckResultMessage(
        error: ErrorMessage(kind: ErrorKind.refused, code: 'server_error'),
      );

      final error = await _thrownBy(
        makeClient().checkPermission('deals.write', nodeId: 'node-1'),
      );

      expect(error.code, 'server_error');
    });
  });

  group('changes', () {
    test('a change updates the snapshot and is delivered', () async {
      final client = makeClient();

      await pumpEventQueue();

      final delivered = <CanopySessionSnapshot>[];
      final subscription = client.changes.listen(delivered.add);

      platform.sendChange(
        SnapshotMessage(
          status: StatusMessage.signedIn,
          claims: {'email': 'noor@example.com'},
        ),
      );
      await pumpEventQueue();

      expect(delivered.single.status, CanopySessionStatus.signedIn);
      expect(client.snapshot.claims!.email, 'noor@example.com');

      await subscription.cancel();
    });

    test('a change of another client is not delivered', () async {
      final client = makeClient();

      await pumpEventQueue();

      final delivered = <CanopySessionSnapshot>[];
      final subscription = client.changes.listen(delivered.add);

      platform.sendChange(
        SnapshotMessage(status: StatusMessage.signedIn),
        client: platform.handle + 1,
      );
      await pumpEventQueue();

      expect(delivered, isEmpty);

      await subscription.cancel();
    });

    test('onSessionEnd is called with the error', () async {
      final ended = <CanopyException>[];

      makeClient(onSessionEnd: ended.add);
      await pumpEventQueue();

      platform.sendSessionEnd(
        ErrorMessage(
          kind: ErrorKind.refused,
          code: 'invalid_grant',
          status: 400,
        ),
      );

      expect(ended.single.code, 'invalid_grant');
      expect(ended.single.status, 400);
    });

    test('a session that ends while the client opens is reported once it '
        'has, in order, and only its own', () async {
      final ended = <CanopyException>[];
      final opening = Completer<void>();
      final changes = <CanopySessionStatus>[];

      platform.openGate = opening;

      final client = makeClient(onSessionEnd: ended.add);

      client.changes.listen((snapshot) => changes.add(snapshot.status));
      await pumpEventQueue();
      platform
        ..sendChange(SnapshotMessage(status: StatusMessage.signedIn))
        ..sendSessionEnd(
          ErrorMessage(kind: ErrorKind.refused, code: 'login_required'),
          client: platform.handle + 1,
        )
        ..sendSessionEnd(
          ErrorMessage(kind: ErrorKind.refused, code: 'invalid_grant'),
        )
        ..sendChange(SnapshotMessage(status: StatusMessage.signedOut));
      await pumpEventQueue();

      expect(ended, isEmpty);

      opening.complete();
      await pumpEventQueue();

      expect(ended.single.code, 'invalid_grant');
      expect(changes, [
        CanopySessionStatus.signedIn,
        CanopySessionStatus.signedOut,
      ]);
      expect(client.snapshot.status, CanopySessionStatus.signedOut);
    });

    test('nothing is held when opening fails', () async {
      final ended = <CanopyException>[];
      final opening = Completer<void>();

      platform
        ..openGate = opening
        ..openFailure = PlatformException(code: 'open_failed');
      makeClient(onSessionEnd: ended.add);
      await pumpEventQueue();
      platform.sendSessionEnd(
        ErrorMessage(kind: ErrorKind.refused, code: 'invalid_grant'),
      );
      opening.complete();
      await pumpEventQueue();

      expect(ended, isEmpty);
    });

    test('dispose stops delivery', () async {
      final client = makeClient();

      await pumpEventQueue();
      await client.dispose();

      platform.sendChange(SnapshotMessage(status: StatusMessage.signedIn));
      await pumpEventQueue();

      expect(client.snapshot.status, CanopySessionStatus.loading);
    });
  });

  group('permission checks', () {
    test('the checks asked together cross in one message', () async {
      final client = makeClient();

      platform.answers['deals.write@node-1'] = CheckResultMessage(
        allowed: true,
      );

      final answers = await Future.wait([
        client.checkPermission('deals.write', nodeId: 'node-1'),
        client.checkPermission('deals.read'),
        client.checkPermission('deals.write', nodeId: 'node-2'),
      ]);

      expect(answers, [true, false, false]);
      expect(platform.checkMessages, hasLength(1));
      expect(platform.checkMessages.single.map(FakePlatform.key), [
        'deals.write@node-1',
        'deals.read@null',
        'deals.write@node-2',
      ]);
    });

    test('the same check asked twice crosses once', () async {
      final client = makeClient();

      await Future.wait([
        client.checkPermission('deals.read'),
        client.checkPermission('deals.read'),
      ]);

      expect(platform.checkMessages.single, hasLength(1));
    });

    test('checks asked later cross in a message of their own', () async {
      final client = makeClient();

      await client.checkPermission('deals.read');
      await client.checkPermission('deals.write');

      expect(platform.checkMessages, hasLength(2));
    });

    test('checkPermissions answers in order, in one message', () async {
      final client = makeClient();

      platform.answers['deals.read@null'] = CheckResultMessage(allowed: true);

      final answers = await client.checkPermissions(const [
        CanopyPermissionCheck('deals.write', nodeId: 'node-1'),
        CanopyPermissionCheck('deals.read'),
      ]);

      expect(answers, [false, true]);
      expect(platform.checkMessages, hasLength(1));
    });

    test('nothing is asked on a timer', () {
      fakeAsync((async) {
        final client = makeClient();

        unawaited(client.checkPermission('deals.read'));
        async.flushMicrotasks();

        expect(platform.checkMessages, hasLength(1));
        expect(async.pendingTimers, isEmpty);

        async.elapse(const Duration(hours: 1));

        expect(platform.checkMessages, hasLength(1));
        expect(async.pendingTimers, isEmpty);
        expect(platform.calls.map((call) => call.method), [
          'open',
          'getSnapshot',
          'checkPermissions',
        ]);
      });
    });
  });
}

/// What `future` threw, which must be a [CanopyException].
Future<CanopyException> _thrownBy(Future<Object?> future) async {
  try {
    await future;
  } on CanopyException catch (error) {
    return error;
  }

  throw StateError('Nothing was thrown.');
}
