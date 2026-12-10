import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/link_parts.dart';
import 'package:canopy_flutter/src/form/saved_sign_in.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';
import '../support/form_models.dart';

/// Stands in for the app's restoration storage: what the form saves is
/// written into [values] as [SavedSignIn.toMap] writes it, and read back as a
/// new process would.
class _Bucket {
  final Map<String, Object> values = {};

  void save(SavedSignIn? saved) {
    values
      ..clear()
      ..addAll(saved?.toMap() ?? const {});
  }

  SavedSignIn? restored() => SavedSignIn.fromMap(values);

  String dump() => values.toString();
}

/// What the form saves for the app's process ending, and nothing it must
/// not.
void main() {
  const company = <String, Object?>{
    'key': 'company',
    'type': 'short_text',
    'required': true,
    'label': 'Company',
    'person_can_see': true,
  };

  test("a disposed form's outcome goes nowhere", () {
    final outcomes = <CanopySignInOutcome>[];
    final model = FormModels.model(FakeCalls(), outcomes: outcomes);

    model.dispose();
    model.cancel();

    expect(outcomes, isEmpty);
  });

  test('the sign-in screen and address are kept for the process ending', () {
    final bucket = _Bucket()
      ..save(
        const SavedSignIn(
          SavedLogin(LoginPage(LoginView.sso, ssoEmail: 'ada@corp.example')),
          'ada@corp.example',
        ),
      );

    expect(bucket.values.keys.toSet(), {
      'screen',
      'login.view',
      'login.otpSent',
      'login.signupView',
      'login.ssoEmail',
      'login.ssoRecoveryOpen',
      'email',
    });
    expect(bucket.values['login.view'], 'sso');
  });

  test('every saved screen comes back after the process ending', () {
    const screens = [
      SavedSignIn(
        SavedLogin(
          LoginPage(
            LoginView.code,
            otpSent: true,
            signupView: true,
            ssoEmail: 'ada@corp.example',
            ssoRecoveryOpen: true,
          ),
        ),
        'ada@example.test',
      ),
      SavedSignIn(
        SavedSignUp(),
        'ada@example.test',
        firstName: 'Ada',
        lastName: 'Lovelace',
        profile: {'company': 'Analytical Engines', 'terms': FormFields.ticked},
      ),
      SavedSignIn(SavedVerifyFirst(VerifyReason.signUp), 'ada@example.test'),
      SavedSignIn(SavedVerifyFirst(VerifyReason.signIn), 'ada@example.test'),
      SavedSignIn(SavedForgotPassword(), 'ada@example.test'),
      SavedSignIn(SavedResetPasswordCode(updated: false), 'ada@example.test'),
      SavedSignIn(SavedResetPasswordCode(updated: true), 'ada@example.test'),
    ];

    for (final saved in screens) {
      final bucket = _Bucket()..save(saved);

      expect(bucket.restored(), saved);
    }
  });

  test('values with no screen, or an unknown one, restore nothing', () {
    expect(SavedSignIn.fromMap(const {}), isNull);
    expect(
      SavedSignIn.fromMap(const {
        'screen': 'somewhere',
        'email': 'ada@example.test',
      }),
      isNull,
    );
  });

  test('no password, code or token is ever saved', () async {
    final bucket = _Bucket();
    final calls = FakeCalls();
    const secrets = [
      'Secret-Password-1',
      '654321',
      'hold-secret',
      'link-secret',
    ];
    final dumps = <String>[];

    calls.config = FormFixtures.config({
      ...FormFixtures.everyWay,
      'signup_fields': [
        {'key': 'first_name', 'type': 'built_in', 'required': true},
        {'key': 'email', 'type': 'built_in', 'required': true},
        {'key': 'password', 'type': 'built_in', 'required': true},
        company,
      ],
    });

    SignInModel opened(CanopySignInStart start) =>
        FormModels.model(calls, start: start)
          ..onSave = (saved) {
            bucket.save(saved);
            dumps.add(bucket.dump());
          };

    void typeSecrets(SignInModel model) {
      model.edit(FieldName.password, secrets[0]);
      model.edit(FieldName.confirmPassword, secrets[0]);
      model.edit(FieldName.code, secrets[1]);
      dumps.add(bucket.dump());
    }

    // Signing up, then the code that verifies the address.
    final signUp = opened(CanopySignInStart.signUp);

    calls.signUpStep = () async =>
        const CanopyVerifyEmailStep(email: 'ada@example.test');
    calls.emailVerification = () async =>
        throw FormFixtures.refused('auth.verification_code_invalid');
    await signUp.load();
    await settle();
    signUp.edit(FieldName.email, 'ada@example.test');
    signUp.edit(FieldName.firstName, 'Ada');
    signUp.edit(const ProfileField('company'), 'Analytical Engines');
    typeSecrets(signUp);
    await signUp.run(FormCommand.submitSignUp);
    typeSecrets(signUp);
    await signUp.run(FormCommand.verifyEmailCode);

    expect(bucket.values['screen'], 'verifyFirst');

    // The reset by code, refused so the code typed stays on screen.
    signUp.perform(FormCommand.openSignIn);
    signUp.perform(FormCommand.showForgotPassword);
    signUp.edit(FieldName.email, 'ada@example.test');
    await signUp.run(FormCommand.requestPasswordReset);
    calls.resetWithCode = () async =>
        throw FormFixtures.refused('request.rate_limited', status: 429);
    typeSecrets(signUp);
    await signUp.run(FormCommand.resetPasswordWithCode);

    expect(bucket.values['screen'], 'resetPasswordCode');
    expect(signUp.fields.code, secrets[1]);

    // A held sign-in, whose token is a secret.
    calls.signIn = () async => CanopyProfileCompletionRequiredStep(
      completionToken: secrets[2],
      fields: FormFixtures.signupFields([company]),
      expiresAt: '',
      identity: FormFixtures.identity,
    );
    signUp.perform(FormCommand.openSignIn);
    signUp.edit(FieldName.email, FormFixtures.identity.email);
    typeSecrets(signUp);
    await signUp.run(FormCommand.signInWithPassword);
    await settle();

    expect(signUp.state?.page, isA<FinishProfilePage>());

    // Each emailed link, whose token is a secret.
    for (final page in [
      LinkParts.verifyEmail,
      LinkParts.resetPassword,
      LinkParts.acceptInvite,
    ]) {
      final linked = opened(FormModels.link(page, secrets[3]));

      await linked.load();
      await settle();
      typeSecrets(linked);
    }

    expect(dumps.length, greaterThan(10));

    for (final dump in dumps) {
      for (final secret in secrets) {
        expect(dump, isNot(contains(secret)));
      }
    }
  });

  test('a link screen saves nothing, so the link is read again', () async {
    final bucket = _Bucket()
      ..save(const SavedSignIn(SavedForgotPassword(), 'ada@example.test'));

    for (final page in [
      LinkParts.verifyEmail,
      LinkParts.resetPassword,
      LinkParts.acceptInvite,
    ]) {
      final model = FormModels.model(
        FakeCalls(),
        start: FormModels.link(page, 'abc'),
      )..onSave = bucket.save;

      await model.load();
      await settle();

      expect(bucket.values, isEmpty, reason: page);
      expect(bucket.restored(), isNull);
    }
  });

  test('a held sign-in falls back to signing in with its address', () async {
    final bucket = _Bucket();
    final calls = FakeCalls();
    final model = FormModels.model(calls)..onSave = bucket.save;

    calls.signIn = () async => CanopyProfileCompletionRequiredStep(
      completionToken: 'hold',
      fields: FormFixtures.signupFields([company]),
      expiresAt: '',
      identity: FormFixtures.identity,
    );
    await model.load();
    await settle();
    model.edit(FieldName.email, 'someone-typed@example.test');
    model.edit(FieldName.password, 'secret');
    await model.run(FormCommand.signInWithPassword);
    await settle();

    expect(model.state?.page, isA<FinishProfilePage>());
    expect(
      bucket.restored(),
      SavedSignIn(
        SavedLogin(LoginPage(model.flow!.openingView())),
        FormFixtures.identity.email,
      ),
    );
  });

  test(
    'a second factor or its setup falls back to signing in with its address',
    () async {
      const totp = CanopyMfaEnrollmentTotp(
        otpauthUri: 'otpauth://totp/Example:ada?secret=SETUPSECRET',
        manualEntryKey: 'SETUPSECRET',
      );

      for (final step in const [
        CanopyMfaRequiredStep(
          challengeToken: 'challenge',
          factors: ['totp'],
          expiresAt: '',
          identity: FormFixtures.identity,
        ),
        CanopyMfaEnrollmentRequiredStep(
          enrollmentToken: 'enrol',
          factors: ['totp'],
          totp: totp,
          identity: FormFixtures.identity,
        ),
      ]) {
        final bucket = _Bucket();
        final calls = FakeCalls();
        final model = FormModels.model(calls)..onSave = bucket.save;

        calls.signIn = () async => step;
        await model.load();
        await settle();
        model.edit(FieldName.email, 'someone-typed@example.test');
        model.edit(FieldName.password, 'secret');
        await model.run(FormCommand.signInWithPassword);
        await settle();
        model.edit(FieldName.code, '654321');

        expect(
          model.state?.page,
          anyOf(isA<MfaChallengePage>(), isA<MfaEnrollPage>()),
        );
        // The address the person signed in with, as typed: the challenge and
        // the setup hold no identity of their own.
        expect(
          bucket.restored(),
          SavedSignIn(
            SavedLogin(LoginPage(model.flow!.openingView())),
            'someone-typed@example.test',
          ),
        );

        final dump = bucket.dump();

        for (final secret in [
          'challenge',
          'enrol',
          'SETUPSECRET',
          '654321',
          'secret',
        ]) {
          expect(dump, isNot(contains(secret)));
        }
      }
    },
  );

  test('recovery codes save nothing', () async {
    final bucket = _Bucket();
    final calls = FakeCalls();
    final model = FormModels.model(calls)..onSave = bucket.save;

    calls.signIn = () async => const CanopyMfaEnrollmentRequiredStep(
      enrollmentToken: 'enrol',
      factors: ['totp'],
      totp: CanopyMfaEnrollmentTotp(
        otpauthUri: 'otpauth://totp/Example:ada?secret=KEY',
        manualEntryKey: 'KEY',
      ),
      identity: FormFixtures.identity,
    );
    calls.enrollStep = () async => const CanopySignedInStep(
      identity: FormFixtures.identity,
      recoveryCodes: ['AAAA-BBBB'],
    );
    await model.load();
    await settle();
    model.edit(FieldName.email, 'ada@example.test');
    model.edit(FieldName.password, 'secret');
    await model.run(FormCommand.signInWithPassword);
    await settle();
    model.edit(FieldName.code, '123456');
    await model.run(FormCommand.enrollTotp);
    await settle();

    expect(model.state?.page, isA<MfaEnrollmentCodesPage>());
    expect(bucket.values, isEmpty);
    expect(bucket.restored(), isNull);
  });

  test('signed in saves nothing', () async {
    final bucket = _Bucket();
    final model = FormModels.model(FakeCalls())..onSave = bucket.save;

    await model.load();
    await settle();
    model.edit(FieldName.email, 'ada@example.test');
    model.edit(FieldName.password, 'secret');

    expect(bucket.values['screen'], 'login');

    await model.run(FormCommand.signInWithPassword);
    await settle();

    expect(model.state?.page, isA<SignedInPage>());
    expect(bucket.values, isEmpty);
  });
}
