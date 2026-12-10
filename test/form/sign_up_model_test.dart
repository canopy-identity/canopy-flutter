import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/link_parts.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';
import '../support/form_models.dart';

/// The model on the screens beyond signing in: signing up, verifying the
/// address by code or by link, finishing a profile, and what a request out
/// does to the screens it leads to.
void main() {
  late FakeCalls calls;
  late List<CanopySignInOutcome> outcomes;

  setUp(() {
    calls = FakeCalls();
    outcomes = [];
  });

  Future<SignInModel> opened([
    CanopySignInStart start = CanopySignInStart.signIn,
  ]) async {
    final model = FormModels.model(calls, start: start, outcomes: outcomes);

    await model.load();
    await settle();

    return model;
  }

  void signUpFields([List<Map<String, Object?>> extra = const []]) {
    calls.config = FormFixtures.config({
      ...FormFixtures.everyWay,
      'signup_fields': [
        {'key': 'first_name', 'type': 'built_in', 'required': true},
        {'key': 'last_name', 'type': 'built_in', 'required': false},
        {'key': 'email', 'type': 'built_in', 'required': true},
        {'key': 'password', 'type': 'built_in', 'required': true},
        ...extra,
      ],
    });
  }

  const company = <String, Object?>{
    'key': 'company',
    'type': 'short_text',
    'required': true,
    'label': 'Company',
    'person_can_see': true,
  };

  void typeSignUp(SignInModel model) {
    model.edit(FieldName.email, 'ada@example.test');
    model.edit(FieldName.password, 'Analytical-Engine-1843');
    model.edit(FieldName.firstName, 'Ada');
    model.edit(const ProfileField('company'), 'Analytical Engines');
  }

  group('signing up', () {
    test(
      'sends the names and answers the list asks for, then the code',
      () async {
        signUpFields([company]);
        calls.signUpStep = () async =>
            const CanopyVerifyEmailStep(email: 'ada@example.test');

        final model = await opened(CanopySignInStart.signUp);

        typeSignUp(model);
        await model.run(FormCommand.submitSignUp);

        final signUp = calls.made.singleWhere((it) => it.startsWith('signUp('));

        expect(signUp, startsWith('signUp(ada@example.test, Ada, null, '));
        expect(calls.answers?.keys.toSet(), {'company'});
        expect(
          model.state,
          const SignInState(
            VerifyFirstPage('ada@example.test', VerifyReason.signUp),
          ),
        );
        // Signing up sends the first code itself: nothing is resent.
        expect(
          calls.made.any((it) => it.startsWith('resendVerificationEmail')),
          isFalse,
        );
        expect(model.fields.password, '');
      },
    );

    test('required fields left empty are each marked by their kind, the first '
        'focused', () async {
      signUpFields([
        {
          'key': 'team',
          'type': 'dropdown',
          'required': true,
          'label': 'Team',
          'person_can_see': true,
          'choices': [
            {'value': 'eng', 'label': 'Engineering'},
          ],
        },
        {
          'key': 'seats',
          'type': 'number',
          'required': true,
          'label': 'Seats',
          'person_can_see': true,
          'min': 1,
          'max': 9,
        },
        {
          'key': 'about',
          'type': 'long_text',
          'required': false,
          'label': 'About',
          'person_can_see': true,
        },
        {
          'key': 'terms',
          'type': 'checkbox',
          'required': true,
          'label': 'Terms',
          'person_can_see': true,
        },
      ]);

      final model = await opened(CanopySignInStart.signUp);

      model.edit(FieldName.email, 'ada@example.test');
      model.edit(const ProfileField('terms'), 'false');
      await model.run(FormCommand.submitSignUp);

      final required = model.word(WordingKey.fieldsRequired);

      expect(model.signupField(FieldName.firstName).error, required);
      expect(model.signupField(FieldName.lastName).error, isNull);
      expect(model.field(FieldName.email).error, isNull);
      expect(model.field(FieldName.password).error, required);
      expect(
        model.signupField(const ProfileField('team')).error,
        model.word(WordingKey.fieldsRequiredChoice),
      );
      expect(model.signupField(const ProfileField('seats')).error, required);
      expect(model.signupField(const ProfileField('seats')).note, isNull);
      expect(model.signupField(const ProfileField('about')).error, isNull);
      expect(
        model.signupField(const ProfileField('terms')).error,
        model.word(WordingKey.fieldsRequiredCheck),
      );
      expect(model.content?.focus, const FieldFocus(FieldName.firstName));
      expect(model.state?.page, const RegisterPage());
      expect(calls.made.any((it) => it.startsWith('signUp(')), isFalse);
    });

    test('fields refused are each marked, with no alert', () async {
      signUpFields([company]);

      final problems = FormFixtures.problems([('company', 'required')]);

      calls.signUpStep = () async => throw FormFixtures.refused(
        'auth.signup_fields_invalid',
        problems: problems,
      );

      final model = await opened(CanopySignInStart.signUp);

      typeSignUp(model);
      await model.run(FormCommand.submitSignUp);

      expect(model.state?.page, RegisterPage(problems: problems));
      expect(model.state?.alert, isNull);
      expect(model.fields.profile['company'], 'Analytical Engines');
    });

    test('refused otherwise, it says why above', () async {
      signUpFields([company]);

      final refusal = FormFixtures.refused('request.rate_limited', status: 429);

      calls.signUpStep = () async => throw refusal;

      final model = await opened(CanopySignInStart.signUp);

      typeSignUp(model);
      await model.run(FormCommand.submitSignUp);

      expect(model.state?.page, const RegisterPage());
      expect(model.state?.alert, model.flow?.refusal(refusal));
    });
  });

  group('verifying the address first', () {
    /// Signed in with a password to an address not verified yet: the screen
    /// that takes the code.
    Future<SignInModel> verifyFirst() async {
      calls.signIn = () async =>
          const CanopyVerifyEmailStep(email: 'ada@example.test');

      final model = await opened();

      model.edit(FieldName.email, 'ada@example.test');
      model.edit(FieldName.password, 'secret');
      await model.run(FormCommand.signInWithPassword);
      await settle();

      return model;
    }

    test('an unverified sign-in sends a fresh code and takes it', () async {
      final model = await verifyFirst();

      expect(
        model.state?.page,
        const VerifyFirstPage('ada@example.test', VerifyReason.signIn),
      );
      expect(
        calls.made,
        contains('resendVerificationEmail(ada@example.test, en)'),
      );
    });

    test('confirming the email with the code empty marks it', () async {
      final model = await verifyFirst();

      await model.run(FormCommand.verifyEmailCode);

      expect(
        model.field(FieldName.code).error,
        model.word(WordingKey.fieldsRequired),
      );
      expect(calls.made.any((it) => it.startsWith('verifyEmailCode')), isFalse);
    });

    test(
      'a code that verifies leads to signing in with the address filled in',
      () async {
        final model = await verifyFirst();

        model.edit(FieldName.code, '123456');
        await model.run(FormCommand.verifyEmailCode);

        expect(
          calls.made,
          contains('verifyEmailCode(ada@example.test, 123456)'),
        );
        expect(model.state?.page, const LoginPage(LoginView.password));
        expect(
          model.state?.alert?.text,
          model.word(WordingKey.verifyEmailSuccess),
        );
        expect(model.state?.alert?.tone, MessageTone.success);
        expect(model.fields.email, 'ada@example.test');
        expect(model.fields.code, '');
      },
    );

    test('a wrong code says so and keeps the screen', () async {
      final model = await verifyFirst();

      calls.emailVerification = () async =>
          throw FormFixtures.refused('auth.verification_code_invalid');
      model.edit(FieldName.code, '000000');
      await model.run(FormCommand.verifyEmailCode);

      expect(model.state?.page, isA<VerifyFirstPage>());
      expect(
        model.state?.alert?.text,
        model.word(WordingKey.formVerifyCodeInvalid),
      );
      expect(model.fields.code, '');
    });

    test('a new code is sent to the same address', () async {
      final model = await verifyFirst();

      calls.made.clear();
      await model.run(FormCommand.resendVerificationCode);

      expect(calls.made, ['resendVerificationEmail(ada@example.test, en)']);
      expect(model.state?.alert?.tone, MessageTone.success);
      expect(model.state?.page, isA<VerifyFirstPage>());

      final text = model.state?.alert?.text ?? '';

      // The sentence names the address the code went to, with no placeholder
      // left.
      expect(text, contains('ada@example.test'));
      expect(text, isNot(contains('{{')));
    });
  });

  group('an emailed verification link', () {
    test('opens on the button without spending it', () async {
      final model = await opened(FormModels.link(LinkParts.verifyEmail, 'abc'));

      expect(model.state, const SignInState(VerifyEmailPage('abc')));
      expect(calls.made, contains('checkEmailVerificationLink(abc)'));
      expect(calls.made, isNot(contains('verifyEmail(abc)')));

      await model.run(FormCommand.verifyEmailLink);

      expect(calls.made, contains('verifyEmail(abc)'));
      expect(
        model.state,
        const SignInState(VerifyEmailPage('abc', VerifyOutcome.verified)),
      );
    });

    test('a link already used opens on verified', () async {
      calls.verifyLink = () async => FormFixtures.verifyLink('verified');

      final model = await opened(FormModels.link(LinkParts.verifyEmail, 'abc'));

      expect(
        model.state,
        const SignInState(VerifyEmailPage('abc', VerifyOutcome.already)),
      );
    });

    test('a link with no token opens as not valid, asking nothing', () async {
      final model = await opened(FormModels.link(LinkParts.verifyEmail));

      expect(
        model.state,
        const SignInState(VerifyEmailPage('', VerifyOutcome.invalid)),
      );
      expect(
        calls.made.any((it) => it.startsWith('checkEmailVerificationLink')),
        isFalse,
      );
    });

    test('an expired link offers a new one', () async {
      calls.verifyLink = () async => FormFixtures.verifyLink('expired');

      final model = await opened(FormModels.link(LinkParts.verifyEmail, 'abc'));

      expect(
        model.state?.page,
        const VerifyEmailPage('abc', VerifyOutcome.expired),
      );

      await model.run(FormCommand.resendVerificationLink);

      expect(calls.made, contains('resendVerificationLink(abc, en)'));
      expect(
        model.state?.page,
        const VerifyEmailPage('abc', VerifyOutcome.resent),
      );
    });

    test('a link refused on pressing says why', () async {
      calls.linkVerification = () async =>
          throw FormFixtures.refused('auth.verification_token_replaced');

      final model = await opened(FormModels.link(LinkParts.verifyEmail, 'abc'));

      await model.run(FormCommand.verifyEmailLink);

      expect(
        model.state?.page,
        const VerifyEmailPage('abc', VerifyOutcome.replaced),
      );
    });

    test('a valid link is not resent', () async {
      final model = await opened(FormModels.link(LinkParts.verifyEmail, 'abc'));

      await model.run(FormCommand.resendVerificationLink);

      expect(
        calls.made.any((it) => it.startsWith('resendVerificationLink')),
        isFalse,
      );
    });

    test('a link to no page opens on signing in', () async {
      final model = await opened(FormModels.link('somewhere-else', 'abc'));

      expect(model.state, model.flow?.opening(CanopySignInStart.signIn));
    });
  });

  group('finishing a profile', () {
    const ada = CanopyDirectIdentity(
      id: '00000000-0000-4000-8000-000000000001',
      email: 'ada@example.test',
      firstName: 'Ada',
      lastName: 'Lovelace',
    );

    /// Signed in with a password, held for the answers the Environment's list
    /// still asks for.
    Future<SignInModel> held() async {
      calls.signIn = () async => CanopyProfileCompletionRequiredStep(
        completionToken: 'hold',
        fields: FormFixtures.signupFields([company]),
        expiresAt: '',
        identity: ada,
      );

      final model = await opened();

      model.edit(FieldName.email, 'ada@example.test');
      model.edit(FieldName.password, 'secret');
      await model.run(FormCommand.signInWithPassword);
      await settle();
      calls.made.clear();

      return model;
    }

    test('finishing the profile signs in after the answers', () async {
      final model = await held();

      expect(model.state?.page, isA<FinishProfilePage>());

      model.edit(const ProfileField('company'), 'Analytical Engines');
      await model.run(FormCommand.completeProfile);

      expect(calls.made, ['completeProfile(hold, null, null)']);
      expect(calls.answers?.keys.toSet(), {'company'});
      expect(
        [
          for (final it in outcomes.whereType<CanopySignInOutcomeSignedIn>())
            it.identity.email,
        ],
        [FormFixtures.identity.email],
      );
    });

    test('a required answer left empty is marked and nothing sent', () async {
      final model = await held();

      await model.run(FormCommand.completeProfile);

      expect(calls.made, isEmpty);
      expect(
        [for (final it in model.state!.invalid) it.key],
        [const ProfileField('company')],
      );
    });

    test('a profile changed meanwhile says so and keeps the hold', () async {
      final model = await held();

      calls.profileStep = () async =>
          throw FormFixtures.refused('version_mismatch', status: 409);
      model.edit(const ProfileField('company'), 'Analytical Engines');
      await model.run(FormCommand.completeProfile);

      expect(model.state?.page, isA<FinishProfilePage>());
      expect(model.state?.alert?.text, model.word(WordingKey.profileChanged));
    });

    test('answers refused are each marked on the hold', () async {
      final model = await held();
      final problems = FormFixtures.problems([('company', 'too_long')]);

      calls.profileStep = () async => throw FormFixtures.refused(
        'auth.signup_fields_invalid',
        problems: problems,
      );
      model.edit(const ProfileField('company'), 'Analytical Engines');
      await model.run(FormCommand.completeProfile);

      expect((model.state?.page as FinishProfilePage?)?.problems, problems);
      expect(model.state?.alert, isNull);
    });

    test(
      'an expired hold leads to signing in again with the address filled in',
      () async {
        final model = await held();

        calls.profileStep = () async => throw FormFixtures.refused(
          'auth.profile_completion_invalid',
          status: 401,
        );
        model.edit(const ProfileField('company'), 'Analytical Engines');
        await model.run(FormCommand.completeProfile);

        expect(
          model.state?.page,
          model.flow?.opening(CanopySignInStart.signIn).page,
        );
        expect(
          model.state?.alert?.text,
          model.word(WordingKey.mfaChallengeExpired),
        );
        expect(model.fields.email, 'ada@example.test');
      },
    );

    test('signing out of the profile signs in again with the address, nothing '
        'sent', () async {
      final model = await held();

      model.perform(FormCommand.signOutOfProfile);

      expect(model.state, model.flow?.opening(CanopySignInStart.signIn));
      expect(model.fields.email, 'ada@example.test');
      // Only the lookup the sign-in screen makes of the address it shows.
      expect(calls.made.where((it) => !it.startsWith('resolveSso(')), isEmpty);
    });
  });

  group('a request out', () {
    test('a screen a request led to is drawn ready while a second press is '
        'still refused', () async {
      final model = await opened();
      final release = Completer<void>();

      model.perform(FormCommand.showForgotPassword);

      // A request that moves to the code screen and is still out there.
      final out = model.act(FormCommand.requestPasswordReset, () async {
        model.go(const SignInState(ResetPasswordCodePage('ada@example.test')));
        await release.future;
      });

      await settle();

      expect(model.busy, isTrue);
      expect(model.state?.page, isA<ResetPasswordCodePage>());
      expect(model.buttons.any((it) => it.busy), isFalse);

      model.edit(FieldName.code, '123456');
      model.edit(FieldName.password, 'new-secret');
      model.edit(FieldName.confirmPassword, 'new-secret');
      await model.run(FormCommand.resetPasswordWithCode);
      await model.run(FormCommand.resendPasswordResetCode);

      expect(
        calls.made.any((it) => it.startsWith('resetPasswordWithCode')),
        isFalse,
      );
      expect(
        calls.made.any((it) => it.startsWith('requestPasswordResetCode')),
        isFalse,
      );

      release.complete();
      await out;

      expect(model.busy, isFalse);
    });

    test('the screen a request was made from is drawn busy', () async {
      final model = await opened();
      final release = Completer<void>();

      model.perform(FormCommand.showForgotPassword);
      model.edit(FieldName.email, 'ada@example.test');
      calls.resetRequest = () => release.future;
      model.perform(FormCommand.requestPasswordReset);
      await settle();

      final main = model.buttons
          .where((it) => it.action == FormCommand.requestPasswordReset)
          .firstOrNull;

      expect(main, isNotNull);
      expect(main!.busy, isTrue);

      release.complete();
      await settle();

      expect(model.state?.page, isA<ResetPasswordCodePage>());
    });
  });
}
