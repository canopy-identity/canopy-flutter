import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_direct_host.dart';
import 'support/fake_platform.dart';
import 'support/schema_samples.dart';

void main() {
  late FakePlatform platform;
  late FakeDirectHost host;

  CanopyDirectClient makeClient({
    void Function(CanopyException)? onSessionEnd,
  }) => CanopyDirectClient(
    publishableKey: 'pk_test_native',
    baseUrl: 'https://auth.example.com',
    onSessionEnd: onSessionEnd,
  );

  final identity = sampleDirectIdentityMessage();
  final signedInStep = SignInStepMessage(
    kind: SignInStepKind.signedIn,
    identity: identity,
    mfaEnrollmentPending: '2026-12-31T00:00:00Z',
    recoveryCodes: ['code-1', 'code-2'],
    deviceRemembered: true,
  );

  void expectSignedIn(CanopySignInStep step) {
    final signedIn = step as CanopySignedInStep;

    expectDirectIdentityMessage(signedIn.identity, identity);
    expect(signedIn.mfaEnrollmentPending, '2026-12-31T00:00:00Z');
    expect(signedIn.recoveryCodes, ['code-1', 'code-2']);
    expect(signedIn.deviceRemembered, isTrue);
  }

  setUp(() {
    platform = FakePlatform();
    host = platform.direct;
    CanopyPlatform.instance = platform;
  });

  tearDown(() async {
    await platform.close();
  });

  group('opening', () {
    test('opens the native client with the configuration', () async {
      final client = makeClient();

      await client.signOut();

      final configuration =
          host.calls.first.arguments.single! as DirectConfigurationMessage;

      expect(host.calls.first.method, 'open');
      expect(configuration.publishableKey, 'pk_test_native');
      expect(configuration.baseUrl, 'https://auth.example.com');
      expect(host.last('signOut'), [host.handle]);
    });

    test('opens nothing on the hosted channel', () async {
      final client = makeClient();

      await client.signOut();

      expect(platform.calls, isEmpty);
    });

    test('every call throws the failure to open', () async {
      host.openFailure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.unreachable,
          url: 'https://auth.example.com',
          reason: 'The base URL is not a URL.',
        ),
      );

      final client = makeClient();

      await expectLater(
        client.getConfig(),
        throwsA(isA<CanopyUnreachableException>()),
      );
      expect(client.snapshot, CanopyDirectSessionSnapshot.loading);
    });
  });

  group('starting', () {
    test('passes the address and reads a step', () async {
      host.answers['start'] = DirectSignInResultMessage(
        kind: DirectSignInResultKind.step,
        step: signedInStep,
      );

      final client = makeClient();
      final result = await client.start(
        url: 'com.example.app:/sso?state=s&sso_token=t',
      );

      expect(host.last('start'), [
        host.handle,
        'com.example.app:/sso?state=s&sso_token=t',
      ]);
      expectSignedIn((result as CanopyDirectSignInStep).step);
    });

    test('passes no address when given none', () async {
      host.answers['start'] = DirectSignInResultMessage(
        kind: DirectSignInResultKind.signedOut,
      );

      final result = await makeClient().start();

      expect(host.last('start'), [host.handle, null]);
      expect(result, const CanopyDirectSignedOut());
    });

    test('reads a linked account', () async {
      host.answers['start'] = DirectSignInResultMessage(
        kind: DirectSignInResultKind.linked,
        account: sampleLinkedAccountMessage(),
      );

      final result = await makeClient().start(url: 'com.example.app:/link');

      expectLinkedAccountMessage(
        (result as CanopyDirectLinked).account,
        sampleLinkedAccountMessage(),
      );
    });

    test('reads a refused return as a result, not a throw', () async {
      host.answers['start'] = DirectSignInResultMessage(
        kind: DirectSignInResultKind.error,
        error: ErrorMessage(
          kind: ErrorKind.refused,
          code: 'state_mismatch',
          detail: 'No sign-in started here answers this state.',
        ),
      );

      final result = await makeClient().start(url: 'com.example.app:/sso');
      final error = (result as CanopyDirectSignInFailed).error;

      expect(error, isA<CanopyRefusedException>());
      expect(error.code, 'state_mismatch');
    });
  });

  group('the Environment', () {
    test('reads the configuration', () async {
      host.answers['getConfig'] = sampleDirectAuthConfigMessage();

      final config = await makeClient().getConfig();

      expectDirectAuthConfigMessage(config, sampleDirectAuthConfigMessage());
      expect(config.nativePasskeysAvailable, isTrue);
    });

    test('says whether this device can run a passkey', () async {
      final client = makeClient();

      host.devicePasskeys = false;
      expect(await client.deviceSupportsPasskeys(), isFalse);
      host.devicePasskeys = true;
      expect(await client.deviceSupportsPasskeys(), isTrue);
      expect(
        host.calls.where((call) => call.method == 'deviceSupportsPasskeys'),
        hasLength(2),
      );
    });

    test('reads the words of a form in a language', () async {
      host.answers['getText'] = sampleDirectAuthTextMessage();

      final text = await makeClient().getText(
        language: 'es',
        form: CanopyEmbeddedForm.account,
      );

      expect(host.last('getText'), [host.handle, 'es', 'account']);
      expectDirectAuthTextMessage(text, sampleDirectAuthTextMessage());
    });

    test('asks for the default words with nothing named', () async {
      host.answers['getText'] = sampleDirectAuthTextMessage();

      await makeClient().getText();

      expect(host.last('getText'), [host.handle, null, null]);
    });

    test('names the sign-in form as the API does', () {
      expect(CanopyEmbeddedForm.signIn.rawValue, 'sign-in');
      expect(const CanopyEmbeddedForm('profile').rawValue, 'profile');
    });

    test('reads the theme', () async {
      host.answers['getTheme'] = sampleDirectAuthThemeMessage();

      final theme = await makeClient().getTheme();

      expectDirectAuthThemeMessage(theme, sampleDirectAuthThemeMessage());
    });

    test('solves a CAPTCHA', () async {
      host.answers['solveCaptcha'] = 'captcha-answer';

      expect(await makeClient().solveCaptcha(), 'captcha-answer');
    });
  });

  group('signing in', () {
    test('signs in with a password', () async {
      host.answers['signInWithPassword'] = signedInStep;

      final step = await makeClient().signInWithPassword(
        email: 'ada@example.com',
        password: 'made-up-password',
        captchaToken: 'captcha-answer',
        organization: 'org-1',
      );

      expect(host.last('signInWithPassword'), [
        host.handle,
        'ada@example.com',
        'made-up-password',
        'captcha-answer',
        'org-1',
      ]);
      expectSignedIn(step);
    });

    test('reads a second-factor challenge', () async {
      host.answers['signInWithPassword'] = SignInStepMessage(
        kind: SignInStepKind.mfaRequired,
        identity: identity,
        challengeToken: 'challenge-1',
        factors: ['totp', 'webauthn'],
        expiresAt: '2026-12-09T10:05:00Z',
      );

      final step = await makeClient().signInWithPassword(
        email: 'ada@example.com',
        password: 'made-up-password',
      );

      expect(host.last('signInWithPassword'), [
        host.handle,
        'ada@example.com',
        'made-up-password',
        null,
        null,
      ]);

      final challenge = step as CanopyMfaRequiredStep;

      expect(challenge.challengeToken, 'challenge-1');
      expect(challenge.factors, ['totp', 'webauthn']);
      expect(challenge.expiresAt, '2026-12-09T10:05:00Z');
      expectDirectIdentityMessage(challenge.identity, identity);
    });

    test('reads an enrollment, with and without a secret', () async {
      host.answers['signInWithEmailCode'] = SignInStepMessage(
        kind: SignInStepKind.mfaEnrollmentRequired,
        identity: identity,
        enrollmentToken: 'enrollment-1',
        factors: ['totp'],
        totp: sampleMfaEnrollmentTotpMessage(),
      );

      final client = makeClient();
      final step = await client.signInWithEmailCode(
        email: 'ada@example.com',
        code: '123456',
        organization: 'org-1',
      );

      expect(host.last('signInWithEmailCode'), [
        host.handle,
        'ada@example.com',
        '123456',
        'org-1',
      ]);

      final enrollment = step as CanopyMfaEnrollmentRequiredStep;

      expect(enrollment.enrollmentToken, 'enrollment-1');
      expect(enrollment.factors, ['totp']);
      expectMfaEnrollmentTotpMessage(
        enrollment.totp!,
        sampleMfaEnrollmentTotpMessage(),
      );

      host.answers['signInWithEmailCode'] = SignInStepMessage(
        kind: SignInStepKind.mfaEnrollmentRequired,
        identity: identity,
        enrollmentToken: 'enrollment-2',
        factors: ['webauthn'],
      );

      final keyOnly = await client.signInWithEmailCode(
        email: 'ada@example.com',
        code: '1',
      ) as CanopyMfaEnrollmentRequiredStep;

      expect(keyOnly.totp, isNull);
    });

    test('reads a profile completion', () async {
      host.answers['signInWithSsoRecoveryCode'] = SignInStepMessage(
        kind: SignInStepKind.profileCompletionRequired,
        identity: identity,
        completionToken: 'completion-1',
        fields: [sampleSignupFieldMessage()],
        expiresAt: '2026-12-09T11:00:00Z',
        recoveryCodes: ['code-1'],
      );

      final step = await makeClient().signInWithSsoRecoveryCode(
        email: 'admin@example.com',
        code: 'recovery-1',
      );

      expect(host.last('signInWithSsoRecoveryCode'), [
        host.handle,
        'admin@example.com',
        'recovery-1',
      ]);

      final completion = step as CanopyProfileCompletionRequiredStep;

      expect(completion.completionToken, 'completion-1');
      expect(completion.expiresAt, '2026-12-09T11:00:00Z');
      expect(completion.recoveryCodes, ['code-1']);
      expectSignupFieldMessage(
        completion.fields.single,
        sampleSignupFieldMessage(),
      );
    });

    test('reads a step that asks to verify the address', () async {
      host.answers['signInWithPasskey'] = SignInStepMessage(
        kind: SignInStepKind.verifyEmail,
      );

      final step = await makeClient().signInWithPasskey(organization: 'org-1');

      expect(host.last('signInWithPasskey'), [host.handle, 'org-1']);
      expect(step, const CanopyVerifyEmailStep());
    });

    test('signs up with every kind of answer', () async {
      host.answers['signUp'] = SignInStepMessage(
        kind: SignInStepKind.verifyEmail,
        email: 'ada@example.com',
      );

      final step = await makeClient().signUp(
        email: 'ada@example.com',
        password: 'made-up-password',
        firstName: 'Ada',
        lastName: 'Lovelace',
        profile: const {
          'team': CanopySignupText('engines'),
          'seats': CanopySignupNumber(4),
          'terms': CanopySignupFlag(true),
        },
        captchaToken: 'captcha-answer',
        language: 'en',
      );
      final arguments = host.last('signUp');
      final profile = arguments[5]! as Map<String, SignupAnswerMessage>;

      expect(arguments.take(5), [
        host.handle,
        'ada@example.com',
        'made-up-password',
        'Ada',
        'Lovelace',
      ]);
      expect(arguments.skip(6), ['captcha-answer', 'en']);
      expect(profile['team']!.text, 'engines');
      expect(profile['team']!.number, isNull);
      expect(profile['seats']!.number, 4);
      expect(profile['terms']!.flag, isTrue);
      expect(step, const CanopyVerifyEmailStep(email: 'ada@example.com'));
    });

    test('signs up with no answers', () async {
      host.answers['signUp'] = SignInStepMessage(
        kind: SignInStepKind.verifyEmail,
        email: 'ada@example.com',
      );

      await makeClient().signUp(
        email: 'ada@example.com',
        password: 'made-up-password',
      );

      expect(host.last('signUp'), [
        host.handle,
        'ada@example.com',
        'made-up-password',
        null,
        null,
        null,
        null,
        null,
      ]);
    });

    test('requests an emailed code', () async {
      await makeClient().requestEmailCode(
        email: 'ada@example.com',
        captchaToken: 'captcha-answer',
        language: 'fr',
      );

      expect(host.last('requestEmailCode'), [
        host.handle,
        'ada@example.com',
        'captcha-answer',
        'fr',
      ]);
    });

    test('answers a challenge with each kind of code', () async {
      host.answers['verifyMfaCode'] = signedInStep;

      final client = makeClient();
      final kinds = {
        CanopyMfaCodeFactor.totp: MfaCodeFactorMessage.totp,
        CanopyMfaCodeFactor.recoveryCode: MfaCodeFactorMessage.recoveryCode,
        CanopyMfaCodeFactor.emailOtp: MfaCodeFactorMessage.emailOtp,
      };

      for (final MapEntry(key: factor, value: message) in kinds.entries) {
        final step = await client.verifyMfaCode(
          challengeToken: 'challenge-1',
          factor: factor,
          code: '123456',
          rememberDevice: true,
        );

        expect(host.last('verifyMfaCode'), [
          host.handle,
          'challenge-1',
          message,
          '123456',
          true,
        ]);
        expectSignedIn(step);
      }
    });

    test('answers a challenge with a key', () async {
      host.answers['verifyMfaWebAuthn'] = signedInStep;

      final step = await makeClient().verifyMfaWebAuthn(
        challengeToken: 'challenge-1',
      );

      expect(host.last('verifyMfaWebAuthn'), [
        host.handle,
        'challenge-1',
        null,
      ]);
      expectSignedIn(step);
    });

    test('emails a challenge code', () async {
      await makeClient().sendMfaEmailCode(
        challengeToken: 'challenge-1',
        language: 'de',
      );

      expect(host.last('sendMfaEmailCode'), [host.handle, 'challenge-1', 'de']);
    });

    test('enrolls an authenticator app and a key', () async {
      host.answers['enrollTotp'] = signedInStep;
      host.answers['enrollWebAuthn'] = signedInStep;

      final client = makeClient();

      expectSignedIn(
        await client.enrollTotp(
          enrollmentToken: 'enrollment-1',
          code: '123456',
          label: 'Phone',
        ),
      );
      expect(host.last('enrollTotp'), [
        host.handle,
        'enrollment-1',
        '123456',
        'Phone',
      ]);
      expectSignedIn(
        await client.enrollWebAuthn(enrollmentToken: 'enrollment-1'),
      );
      expect(host.last('enrollWebAuthn'), [host.handle, 'enrollment-1', null]);
    });

    test('completes a profile', () async {
      host.answers['completeProfile'] = signedInStep;

      final step = await makeClient().completeProfile(
        completionToken: 'completion-1',
        firstName: 'Ada',
        profile: const {'terms': CanopySignupFlag(false)},
      );
      final arguments = host.last('completeProfile');

      expect(arguments.take(4), [host.handle, 'completion-1', 'Ada', null]);
      expect(
        (arguments[4]! as Map<String, SignupAnswerMessage>)['terms']!.flag,
        isFalse,
      );
      expectSignedIn(step);
    });

    test('switches organization', () async {
      host.answers['switchOrganization'] = signedInStep;

      expectSignedIn(await makeClient().switchOrganization('org-2'));
      expect(host.last('switchOrganization'), [host.handle, 'org-2']);
    });

    test('signs out', () async {
      await makeClient().signOut();

      expect(host.last('signOut'), [host.handle]);
    });
  });

  group('email verification and password reset', () {
    test('passes each call through', () async {
      host.answers['checkEmailVerificationLink'] =
          sampleEmailVerificationLinkMessage();
      host.answers['checkPasswordResetLink'] = samplePasswordResetLinkMessage();

      final client = makeClient();

      await client.verifyEmail('verify-token');
      await client.verifyEmailCode(email: 'ada@example.com', code: '123456');
      await client.resendVerificationEmail(
        email: 'ada@example.com',
        language: 'es',
      );
      expectEmailVerificationLinkMessage(
        await client.checkEmailVerificationLink('verify-token'),
        sampleEmailVerificationLinkMessage(),
      );
      await client.resendVerificationLink(token: 'verify-token');
      await client.requestPasswordReset(email: 'ada@example.com');
      await client.requestPasswordResetCode(
        email: 'ada@example.com',
        language: 'it',
      );
      expectPasswordResetLinkMessage(
        await client.checkPasswordResetLink('reset-token'),
        samplePasswordResetLinkMessage(),
      );
      await client.resetPassword(
        token: 'reset-token',
        password: 'made-up-password',
      );
      await client.resetPasswordWithCode(
        email: 'ada@example.com',
        code: '654321',
        password: 'made-up-password',
      );

      expect(
        [
          for (final call in host.calls)
            if (call.method != 'open' && call.method != 'getSnapshot')
              call.toString(),
        ],
        [
          'verifyEmail[${host.handle}, verify-token]',
          'verifyEmailCode[${host.handle}, ada@example.com, 123456]',
          'resendVerificationEmail[${host.handle}, ada@example.com, es]',
          'checkEmailVerificationLink[${host.handle}, verify-token]',
          'resendVerificationLink[${host.handle}, verify-token, null]',
          'requestPasswordReset[${host.handle}, ada@example.com, null]',
          'requestPasswordResetCode[${host.handle}, ada@example.com, it]',
          'checkPasswordResetLink[${host.handle}, reset-token]',
          'resetPassword[${host.handle}, reset-token, made-up-password]',
          'resetPasswordWithCode[${host.handle}, ada@example.com, 654321, '
              'made-up-password]',
        ],
      );
    });
  });

  group('the session', () {
    test('reads the access token, and nothing when signed out', () async {
      final client = makeClient();

      host.answers['getAccessToken'] = 'made-up-access-token';
      expect(await client.getAccessToken(), 'made-up-access-token');

      host.answers['getAccessToken'] = null;
      expect(await client.getAccessToken(), isNull);
    });

    test('refreshes', () async {
      await makeClient().refresh();

      expect(host.last('refresh'), [host.handle]);
    });

    test('reads the session, the person and the claims', () async {
      final client = makeClient();

      host.answers['getSnapshot'] = DirectSnapshotMessage(
        status: StatusMessage.signedIn,
        identity: identity,
      );
      host.answers['isSignedIn'] = true;
      host.answers['getIdentity'] = identity;
      host.answers['getAccessTokenClaims'] = <String, Object?>{
        'sub': 'identity-1',
        'org_id': 'org-1',
      };

      final snapshot = await client.getSnapshot();

      expect(snapshot.isSignedIn, isTrue);
      expectDirectIdentityMessage(snapshot.identity!, identity);
      expect(snapshot.error, isNull);
      expect(await client.isSignedIn(), isTrue);
      expectDirectIdentityMessage((await client.getIdentity())!, identity);

      final claims = await client.getAccessTokenClaims();

      expect(claims!.subject, 'identity-1');
      expect(claims.organizationId, 'org-1');
    });

    test('reads nobody when signed out', () async {
      final client = makeClient();

      host.answers['getSnapshot'] = DirectSnapshotMessage(
        status: StatusMessage.signedOut,
        error: ErrorMessage(kind: ErrorKind.refused, code: 'invalid_grant'),
      );

      final snapshot = await client.getSnapshot();

      expect(snapshot.status, CanopySessionStatus.signedOut);
      expect(snapshot.identity, isNull);
      expect(snapshot.error, isA<CanopyRefusedException>());
      expect(await client.getIdentity(), isNull);
      expect(await client.getAccessTokenClaims(), isNull);
    });

    test('holds the session the native side had when opened', () async {
      host.answers['getSnapshot'] = DirectSnapshotMessage(
        status: StatusMessage.signedIn,
        identity: identity,
      );

      final client = makeClient();

      expect(client.snapshot.status, CanopySessionStatus.loading);
      await pumpEventQueue();
      expect(client.snapshot.status, CanopySessionStatus.signedIn);
    });

    test('follows each change the native side reports', () async {
      host.answers['getSnapshot'] = DirectSnapshotMessage(
        status: StatusMessage.signedOut,
      );

      final client = makeClient();
      final seen = <CanopyDirectSessionSnapshot>[];
      final subscription = client.changes.listen(seen.add);

      await pumpEventQueue();
      platform.sendDirectChange(
        DirectSnapshotMessage(
          status: StatusMessage.signedIn,
          identity: identity,
        ),
      );
      // Another client's change, and a hosted client's, are not this one's.
      platform.sendDirectChange(
        DirectSnapshotMessage(status: StatusMessage.loading),
        client: host.handle + 1,
      );
      platform.sendChange(SnapshotMessage(status: StatusMessage.loading));
      await pumpEventQueue();

      expect(seen.map((snapshot) => snapshot.status), [
        CanopySessionStatus.signedOut,
        CanopySessionStatus.signedIn,
      ]);
      expect(client.snapshot.identity!.email, identity.email);
      await subscription.cancel();
    });

    test('follows changes when the first read fails', () async {
      host.answers['getSnapshot'] = null;

      final client = makeClient();

      await pumpEventQueue();
      expect(client.snapshot, CanopyDirectSessionSnapshot.loading);
      platform.sendDirectChange(
        DirectSnapshotMessage(
          status: StatusMessage.signedIn,
          identity: identity,
        ),
      );
      expect(client.snapshot.isSignedIn, isTrue);
    });

    test('calls onSessionEnd when the session ends on its own', () async {
      final ended = <CanopyException>[];

      makeClient(onSessionEnd: ended.add);
      await pumpEventQueue();
      platform.sendDirectSessionEnd(
        ErrorMessage(kind: ErrorKind.refused, code: 'session_revoked'),
      );
      platform.sendDirectSessionEnd(
        ErrorMessage(kind: ErrorKind.refused, code: 'invalid_grant'),
        client: host.handle + 1,
      );

      expect(ended.single.code, 'session_revoked');
    });

    test('stops listening when disposed', () async {
      final client = makeClient();
      final ended = <CanopyDirectSessionSnapshot>[];

      client.changes.listen(ended.add);
      await pumpEventQueue();
      ended.clear();
      await client.dispose();
      platform.sendDirectChange(
        DirectSnapshotMessage(
          status: StatusMessage.signedIn,
          identity: identity,
        ),
      );

      expect(ended, isEmpty);
    });
  });

  group('permissions', () {
    test('sends one frame of checks in one message', () async {
      host.answers['checkPermissions'] = [
        CheckResultMessage(allowed: true),
        CheckResultMessage(allowed: false),
      ];

      final client = makeClient();
      final answers = await Future.wait([
        client.checkPermission('deals.view', nodeId: 'node-1'),
        client.checkPermission('deals.edit'),
        client.checkPermission('deals.view', nodeId: 'node-1'),
      ]);
      final checks = host.last('checkPermissions')[1]! as List<CheckMessage>;

      expect(answers, [true, false, true]);
      expect(
        host.calls.where((call) => call.method == 'checkPermissions'),
        hasLength(1),
      );
      expect(
        [for (final check in checks) check.permission],
        ['deals.view', 'deals.edit'],
      );
      expect(checks.first.nodeId, 'node-1');
    });

    test('checks several at once, and throws a failed check', () async {
      final client = makeClient();

      host.answers['checkPermissions'] = [
        CheckResultMessage(allowed: true),
        CheckResultMessage(allowed: true),
      ];
      expect(
        await client.checkPermissions(const [
          CanopyPermissionCheck('a'),
          CanopyPermissionCheck('b', nodeId: 'node-1'),
        ]),
        [true, true],
      );

      host.answers['checkPermissions'] = [
        CheckResultMessage(
          error: ErrorMessage(
            kind: ErrorKind.unreachable,
            url: 'u',
            reason: 'r',
          ),
        ),
      ];
      await expectLater(
        client.checkPermission('a'),
        throwsA(isA<CanopyUnreachableException>()),
      );
    });

    test('reads a permission state', () async {
      host.answers['getPermissionState'] = PermissionStateMessage(
        kind: PermissionStateKind.allowed,
      );

      final state = await makeClient().getPermissionState(
        'deals.view',
        nodeId: 'node-1',
      );
      final check = host.last('getPermissionState')[1]! as CheckMessage;

      expect(state, isA<CanopyPermissionAllowed>());
      expect(check.permission, 'deals.view');
      expect(check.nodeId, 'node-1');
    });

    test('lists permissions', () async {
      host.answers['listPermissions'] = ['deals.view'];

      expect(await makeClient().listPermissions(), ['deals.view']);
    });
  });

  group('organizations', () {
    final acme = OrganizationMessage(
      id: 'org-1',
      name: 'Acme',
      slug: 'acme',
      roles: [RoleMessage(id: 'role-1', name: 'Deals Editor')],
      administers: true,
      portalAccess: false,
    );

    test('lists them and reads their state', () async {
      host.answers['listOrganizations'] = [acme];
      host.answers['getOrganizationsState'] = OrganizationsStateMessage(
        kind: OrganizationsStateKind.loaded,
        organizations: [acme],
      );

      final client = makeClient();
      final organizations = await client.listOrganizations();
      final state = await client.getOrganizationsState();

      expect(organizations.single.name, 'Acme');
      expect(organizations.single.roles.single.name, 'Deals Editor');
      expect(
        (state as CanopyOrganizationsLoaded).organizations.single.id,
        'org-1',
      );
    });
  });

  group('invitations', () {
    test('reads an invitation and accepts it', () async {
      host.answers['getInvitation'] = sampleInvitationInfoMessage();
      host.answers['acceptInvitation'] = sampleAcceptedInvitationMessage();

      final client = makeClient();

      expectInvitationInfoMessage(
        await client.getInvitation('invite-token'),
        sampleInvitationInfoMessage(),
      );
      expect(host.last('getInvitation'), [host.handle, 'invite-token']);

      final accepted = await client.acceptInvitation(
        token: 'invite-token',
        firstName: 'Ada',
        lastName: 'Lovelace',
        profile: const {'team': CanopySignupText('engines')},
        password: 'made-up-password',
        language: 'en',
      );
      final arguments = host.last('acceptInvitation');

      expectAcceptedInvitationMessage(
        accepted,
        sampleAcceptedInvitationMessage(),
      );
      expect(arguments.take(4), [
        host.handle,
        'invite-token',
        'Ada',
        'Lovelace',
      ]);
      expect(
        (arguments[4]! as Map<String, SignupAnswerMessage>)['team']!.text,
        'engines',
      );
      expect(arguments.skip(5), ['made-up-password', 'en']);
    });
  });

  group('single sign-on and social sign-in', () {
    test('resolves an address', () async {
      host.answers['resolveSso'] = sampleSsoRouteMessage();

      expectSsoRouteMessage(
        await makeClient().resolveSso('ada@example.com'),
        sampleSsoRouteMessage(),
      );
      expect(host.last('resolveSso'), [host.handle, 'ada@example.com']);
    });

    test('builds the addresses that start a sign-in', () async {
      host.answers['ssoSignInUrl'] = 'https://auth.example.com/sso/start';
      host.answers['socialSignInUrl'] = 'https://auth.example.com/social/start';

      final client = makeClient();

      expect(
        await client.ssoSignInUrl(
          connectionId: 'connection-1',
          type: CanopySsoType.saml,
          returnUrl: 'com.example.app:/sso',
          organization: 'org-1',
          language: 'en',
        ),
        'https://auth.example.com/sso/start',
      );
      expect(host.last('ssoSignInUrl'), [
        host.handle,
        'connection-1',
        SsoTypeMessage.saml,
        'com.example.app:/sso',
        'org-1',
        'en',
      ]);
      expect(
        await client.socialSignInUrl(
          provider: 'google',
          returnUrl: 'com.example.app:/sso',
        ),
        'https://auth.example.com/social/start',
      );
      expect(host.last('socialSignInUrl'), [
        host.handle,
        'google',
        'com.example.app:/sso',
        null,
        null,
      ]);
    });

    test('signs in through the browser', () async {
      host.answers['signInWithSso'] = DirectSignInResultMessage(
        kind: DirectSignInResultKind.step,
        step: signedInStep,
      );
      host.answers['signInWithSocial'] = DirectSignInResultMessage(
        kind: DirectSignInResultKind.error,
        error: ErrorMessage(kind: ErrorKind.refused, code: 'access_denied'),
      );

      final client = makeClient();
      final sso = await client.signInWithSso(
        connectionId: 'connection-1',
        type: CanopySsoType.oidc,
        returnUrl: 'com.example.app:/sso',
      );

      expect(host.last('signInWithSso'), [
        host.handle,
        'connection-1',
        SsoTypeMessage.oidc,
        'com.example.app:/sso',
        null,
        null,
      ]);
      expectSignedIn((sso as CanopyDirectSignInStep).step);

      final social = await client.signInWithSocial(
        provider: 'github',
        returnUrl: 'com.example.app:/sso',
        organization: 'org-1',
        language: 'pt',
      );

      expect(host.last('signInWithSocial'), [
        host.handle,
        'github',
        'com.example.app:/sso',
        'org-1',
        'pt',
      ]);
      expect((social as CanopyDirectSignInFailed).error.code, 'access_denied');
    });

    test('throws a closed browser as cancelled', () async {
      host.failure = canopyFailure(ErrorMessage(kind: ErrorKind.cancelled));

      await expectLater(
        makeClient().signInWithSocial(
          provider: 'google',
          returnUrl: 'com.example.app:/sso',
        ),
        throwsA(isA<CanopyCancelledException>()),
      );
    });
  });

  group('errors', () {
    test('throws a refusal with the sign-up fields it names', () async {
      host.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.refused,
          code: 'auth.signup_fields_invalid',
          detail: 'Some answers were refused.',
          status: 400,
          signupFieldProblems: [sampleSignupFieldProblemMessage()],
        ),
      );

      final error = await makeClient()
          .signUp(email: 'ada@example.com', password: 'made-up-password')
          .then<Object?>((_) => null, onError: (Object error) => error);
      final refused = error! as CanopyRefusedException;

      expect(refused.code, 'auth.signup_fields_invalid');
      expect(refused.status, 400);
      expectSignupFieldProblemMessage(
        refused.signupFieldProblems.single,
        sampleSignupFieldProblemMessage(),
      );
    });

    test('throws an ended invitation with when its access ended', () async {
      host.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.refused,
          code: 'invite.window_ended',
          status: 400,
          effectiveTo: '2026-11-30T00:00:00.000Z',
        ),
      );

      final error = await makeClient()
          .acceptInvitation(token: 'made-up-invitation')
          .then<Object?>((_) => null, onError: (Object error) => error);
      final refused = error! as CanopyRefusedException;

      expect(refused.code, 'invite.window_ended');
      expect(refused.effectiveTo, '2026-11-30T00:00:00.000Z');
      expect((error as CanopyException).effectiveTo, refused.effectiveTo);
    });

    test('a refusal that names no fields has none', () async {
      host.failure = canopyFailure(
        ErrorMessage(kind: ErrorKind.refused, code: 'passkey_cancelled'),
      );

      final error = await makeClient().signInWithPasskey().then<Object?>(
        (_) => null,
        onError: (Object error) => error,
      );

      expect((error! as CanopyException).signupFieldProblems, isEmpty);
      expect((error as CanopyException).effectiveTo, isNull);
      expect(error, isA<CanopyRefusedException>());
    });

    test('throws an unreachable Canopy and an unusable address', () async {
      final client = makeClient();

      host.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.unreachable,
          url: 'https://auth.example.com/v1/identity/auth/login',
          reason: 'offline',
        ),
      );
      await expectLater(
        client.signInWithPassword(email: 'a@example.com', password: 'p'),
        throwsA(
          isA<CanopyUnreachableException>().having(
            (error) => error.reason,
            'reason',
            'offline',
          ),
        ),
      );

      host.failure = canopyFailure(
        ErrorMessage(
          kind: ErrorKind.unsupportedRedirectUri,
          url: 'not an address',
        ),
      );
      await expectLater(
        client.signInWithSso(
          connectionId: 'connection-1',
          type: CanopySsoType.saml,
          returnUrl: 'not an address',
        ),
        throwsA(isA<CanopyUnsupportedRedirectException>()),
      );
    });

    test('passes on a failure that is not a Canopy error', () async {
      host.failure = PlatformException(code: 'no_client');

      await expectLater(
        makeClient().getConfig(),
        throwsA(
          isA<PlatformException>().having(
            (error) => error.code,
            'code',
            'no_client',
          ),
        ),
      );
    });
  });

  group('values', () {
    test('steps and results compare by value', () {
      expect(
        const CanopyVerifyEmailStep(email: 'a@example.com'),
        const CanopyVerifyEmailStep(email: 'a@example.com'),
      );
      expect(const CanopySignupNumber(1), isNot(const CanopySignupNumber(2)));
      expect(
        const CanopyDirectSignInStep(CanopyVerifyEmailStep()).hashCode,
        const CanopyDirectSignInStep(CanopyVerifyEmailStep()).hashCode,
      );
    });

    test('an open set reads a value no constant names', () {
      expect(const CanopySocialProviderKind('gitlab').rawValue, 'gitlab');
      expect(
        CanopySocialProviderKind.google,
        const CanopySocialProviderKind('google'),
      );
    });
  });
}
