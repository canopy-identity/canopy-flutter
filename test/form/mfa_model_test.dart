import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/form_system.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';
import '../support/form_models.dart';

/// Opens what it is asked to with [answer], noting each address.
class _System implements FormSystem {
  final List<String> opened = [];
  bool answer = false;

  @override
  Future<bool> openUrl(String url) async {
    opened.add(url);

    return answer;
  }

  @override
  Future<void> copy(String text) async {}

  @override
  Future<void> share(String text) async {}
}

// The model on the screens after the first sign-in step: answering the second
// factor, setting one up, and the recovery codes of a factor just set up.
void main() {
  late FakeCalls calls;
  late List<CanopySignInOutcome> outcomes;

  setUp(() {
    calls = FakeCalls();
    outcomes = [];
  });

  const challenge = CanopyMfaRequiredStep(
    challengeToken: 'challenge',
    factors: ['totp', 'email_otp', 'recovery_code'],
    expiresAt: '',
    identity: FormFixtures.identity,
  );

  const enrolment = CanopyMfaEnrollmentRequiredStep(
    enrollmentToken: 'enrol',
    factors: ['totp'],
    totp: CanopyMfaEnrollmentTotp(
      otpauthUri: 'otpauth://totp/Example:ada?secret=JBSWY3DPEHPK3PXP',
      manualEntryKey: 'JBSWY3DPEHPK3PXP',
    ),
    identity: FormFixtures.identity,
  );

  CanopySignInStep signedIn([List<String>? codes]) =>
      CanopySignedInStep(identity: FormFixtures.identity, recoveryCodes: codes);

  // A model signed in with a password whose answer is [first].
  Future<SignInModel> after(CanopySignInStep first, {int days = 0}) async {
    calls.config = FormFixtures.config({
      ...FormFixtures.everyWay,
      'mfa_trusted_device_days': days,
    });
    calls.signIn = () async => first;

    final model = FormModels.model(calls, outcomes: outcomes);

    await model.load();
    await settle();
    model
      ..edit(FieldName.email, 'ada@example.test')
      ..edit(FieldName.password, 'secret');
    await model.run(FormCommand.signInWithPassword);
    await settle();
    calls.made.clear();

    return model;
  }

  MfaChallengePage challengePage(SignInModel model) =>
      model.state!.page as MfaChallengePage;

  MfaEnrollPage enrollPage(SignInModel model) =>
      model.state!.page as MfaEnrollPage;

  group('the second factor', () {
    test(
      'a code signs in, with remember this device sent when ticked',
      () async {
        final model = await after(challenge, days: 30);

        calls.mfaStep = () async => signedIn();
        model
          ..edit(FieldName.code, '123456')
          ..edit(FieldName.rememberDevice, FormFields.ticked);
        await model.run(FormCommand.verifyMfaCode);
        await settle();

        expect(calls.made, ['verifyMfaCode(challenge, totp, 123456, true)']);
        expect(
          model.state,
          const SignInState(SignedInPage(FormFixtures.identity)),
        );
        expect(outcomes.last, isA<CanopySignInOutcomeSignedIn>());
      },
    );

    test('an empty code is marked and nothing sent', () async {
      final model = await after(challenge);

      await model.run(FormCommand.verifyMfaCode);
      await settle();

      expect(calls.made, isEmpty);
      expect(model.state?.invalid.map((it) => it.key), [FieldName.code]);
    });

    test('a wrong code marks the field and keeps the challenge', () async {
      final model = await after(challenge);

      calls.mfaStep = () async =>
          throw FormFixtures.refused('mfa.totp_code_invalid', status: 401);
      model.edit(FieldName.code, '000000');
      await model.run(FormCommand.verifyMfaCode);
      await settle();

      expect(challengePage(model).fieldError, isTrue);
      expect(challengePage(model).ended, isFalse);
      expect(
        model.state?.alert,
        model.flow?.refusal(
          FormFixtures.refused('mfa.totp_code_invalid', status: 401),
        ),
      );
      expect(model.fields.code, '');
    });

    test('a locked challenge ends', () async {
      final model = await after(challenge);

      calls.mfaStep = () async =>
          throw FormFixtures.refused('mfa.challenge_locked', status: 401);
      model.edit(FieldName.code, '000000');
      await model.run(FormCommand.verifyMfaCode);
      await settle();

      expect(challengePage(model).ended, isTrue);
      expect(
        model.state?.alert?.text,
        model.flow!.words.get(WordingKey.mfaChallengeLocked),
      );
    });

    test('the emailed code is chosen, sent, then typed', () async {
      final model = await after(challenge);

      model.perform(const ChooseFactor(MfaFactor.emailOtp));
      await model.run(FormCommand.sendMfaEmailCode);
      await settle();

      expect(challengePage(model).active, MfaFactor.emailOtp);
      expect(challengePage(model).emailOtpSent, isTrue);
      expect(model.content?.focus, const FieldFocus(FieldName.code));

      model.edit(FieldName.code, '12345678');
      await model.run(FormCommand.verifyMfaCode);
      await settle();

      expect(calls.made, [
        'sendMfaEmailCode(challenge, en)',
        'verifyMfaCode(challenge, email_otp, 12345678, null)',
      ]);
    });

    test('choosing another factor clears what the last one marked', () async {
      final model = await after(challenge);

      calls.mfaStep = () async =>
          throw FormFixtures.refused('mfa.totp_code_invalid', status: 401);
      model.edit(FieldName.code, '000000');
      await model.run(FormCommand.verifyMfaCode);
      await settle();
      model.perform(const ChooseFactor(MfaFactor.recoveryCode));

      expect(challengePage(model).active, MfaFactor.recoveryCode);
      expect(challengePage(model).fieldError, isFalse);
    });

    test(
      'a step held partway and refused keeps the step, with the refusal',
      () async {
        final refusals = [
          FormFixtures.refused(
            'auth.organization_membership_required',
            status: 403,
          ),
          FormFixtures.refused('organization.staff_entry_refused', status: 403),
          FormFixtures.refused('auth.account_deactivated', status: 401),
          FormFixtures.refused(
            'request.rate_limited',
            status: 429,
            retryAfter: 60,
          ),
          FormFixtures.refused('request.validation_failed'),
        ];

        for (final refused in refusals) {
          final held = await after(challenge);

          calls.mfaStep = () async => throw refused;
          held.edit(FieldName.code, '123456');
          await held.run(FormCommand.verifyMfaCode);
          await settle();

          expect(
            challengePage(held).fieldError && !challengePage(held).ended,
            isTrue,
            reason: refused.code,
          );
          expect(held.state?.alert, held.flow?.refusal(refused));

          final enrol = await after(enrolment);

          calls.enrollStep = () async => throw refused;
          enrol.edit(FieldName.code, '123456');
          await enrol.run(FormCommand.enrollTotp);
          await settle();

          expect(enrollPage(enrol).expired, isFalse, reason: refused.code);
          expect(enrol.state?.alert, enrol.flow?.refusal(refused));
        }
      },
    );
  });

  group('setting up a second factor', () {
    test(
      'setting up signs in after the first code, through the recovery codes',
      () async {
        final model = await after(enrolment);
        final name = model.flow!.words.get(WordingKey.mfaEnrollTotpDefaultName);

        expect(model.fields.factorLabel, name);

        calls.enrollStep = () async => signedIn(['AAAA-BBBB']);
        model.edit(FieldName.code, '123456');
        await model.run(FormCommand.enrollTotp);
        await settle();

        expect(calls.made, ['enrollTotp(enrol, 123456, $name)']);
        expect(model.state?.page, isA<MfaEnrollmentCodesPage>());
        expect(outcomes.whereType<CanopySignInOutcomeSignedIn>(), isEmpty);

        await model.run(FormCommand.acknowledgeRecoveryCodes);
        await settle();

        expect((model.state!.page as MfaEnrollmentCodesPage).ackError, isTrue);
        expect(outcomes.whereType<CanopySignInOutcomeSignedIn>(), isEmpty);

        model.edit(FieldName.acknowledgement, FormFields.ticked);
        await model.run(FormCommand.acknowledgeRecoveryCodes);
        await settle();

        expect(
          model.state,
          const SignInState(SignedInPage(FormFixtures.identity)),
        );
        expect(outcomes.last, isA<CanopySignInOutcomeSignedIn>());
      },
    );

    test('an empty factor name is marked and nothing sent', () async {
      final model = await after(enrolment);

      model
        ..edit(FieldName.factorLabel, '')
        ..edit(FieldName.code, '123456');
      await model.run(FormCommand.enrollTotp);
      await settle();

      expect(calls.made, isEmpty);
      expect(model.state?.invalid.map((it) => it.key), [FieldName.factorLabel]);
    });

    test('a rejected code is refused with the same key', () async {
      final model = await after(enrolment);
      final before = model.state;

      calls.enrollStep = () async =>
          throw FormFixtures.refused('mfa.totp_code_invalid');
      model.edit(FieldName.code, '000000');
      await model.run(FormCommand.enrollTotp);
      await settle();

      expect(model.state?.page, before?.page);
      expect(
        model.state?.alert,
        model.flow?.refusal(FormFixtures.refused('mfa.totp_code_invalid')),
      );
    });

    test('an expired setup ends', () async {
      final model = await after(enrolment);

      calls.enrollStep = () async => throw FormFixtures.refused(
        'mfa.enrollment_token_invalid',
        status: 401,
      );
      model.edit(FieldName.code, '000000');
      await model.run(FormCommand.enrollTotp);
      await settle();

      expect(enrollPage(model).expired, isTrue);
    });

    test(
      'no authenticator app opened is said, and gone once one opens',
      () async {
        final model = await after(enrolment);
        final system = _System();

        model.system = system;
        await model.run(const OpenAuthenticator('otpauth://totp/x'));
        await settle();

        expect(system.opened, ['otpauth://totp/x']);
        expect(enrollPage(model).appNotOpened, isTrue);

        system.answer = true;
        await model.run(const OpenAuthenticator('otpauth://totp/x'));
        await settle();

        expect(enrollPage(model).appNotOpened, isFalse);
      },
    );

    test('a refused key is said in its panel, not the alert', () async {
      final model = await after(
        const CanopyMfaEnrollmentRequiredStep(
          enrollmentToken: 'enrol',
          factors: ['webauthn'],
          identity: FormFixtures.identity,
        ),
      );

      calls.enrollStep = () async => throw const CanopyCancelledException();
      await model.run(FormCommand.enrollWebAuthn);
      await settle();

      expect(enrollPage(model).webauthnFailed, isTrue);
      expect(model.state?.alert, isNull);
    });
  });

  group('recovery codes', () {
    test(
      'the profile follows the recovery codes of a factor set up on the way',
      () async {
        final model = await after(enrolment);
        final hold = CanopyProfileCompletionRequiredStep(
          completionToken: 'hold',
          fields: FormFixtures.signupFields([
            {
              'key': 'company',
              'type': 'short_text',
              'required': true,
              'label': 'Company',
              'person_can_see': true,
            },
          ]),
          expiresAt: '',
          identity: FormFixtures.identity,
          recoveryCodes: const ['AAAA-BBBB'],
        );

        calls.enrollStep = () async => hold;
        model.edit(FieldName.code, '123456');
        await model.run(FormCommand.enrollTotp);
        await settle();
        model.edit(FieldName.acknowledgement, FormFields.ticked);
        await model.run(FormCommand.acknowledgeRecoveryCodes);
        await settle();

        final page = model.state!.page as FinishProfilePage;

        expect(page.hold.recoveryCodes, isNull);
      },
    );
  });

  test('an action carrying a secret never prints it', () {
    const secret = 'JBSWY3DPEHPK3PXP';
    const otpauth = 'otpauth://totp/Canopy:ada?secret=$secret&issuer=Canopy';

    for (final action in const [
      OpenAuthenticator(otpauth),
      CopyText(secret),
      ShareText(secret),
    ]) {
      expect('$action', isNot(contains(secret)));
      expect('$action', isNot(contains('otpauth')));
    }
  });
}
