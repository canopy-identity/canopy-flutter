import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_phase.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/input_checks.dart';
import 'package:canopy_flutter/src/form/saved_sign_in.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';
import '../support/form_models.dart';

/// The form's model over calls the test answers: loading, every way in, and
/// what it reports.
void main() {
  late FakeCalls calls;
  late List<CanopySignInOutcome> outcomes;
  late List<CanopySignInScreen> screens;
  late List<String> logged;

  setUp(() {
    calls = FakeCalls();
    outcomes = [];
    screens = [];
    logged = [];
  });

  SignInModel model({
    CanopySignInStart start = CanopySignInStart.signIn,
    String? returnUrl = 'com.example.app://signed-in',
    String? language,
    SavedSignIn? restored,
    List<String> device = const [],
  }) => SignInModel(
    client: calls,
    start: start,
    options: CanopySignInOptions(
      language: language,
      returnUrl: returnUrl,
      onScreenChange: screens.add,
    ),
    platform: const FormPlatform(passkeys: true, webAuthn: true),
    deviceLanguages: device,
    onMissingReturnUrl: logged.add,
    onOutcome: outcomes.add,
    restored: restored,
  );

  Future<SignInModel> loaded(SignInModel model) async {
    await model.begin(CanopySignInStart.signIn);
    await settle();

    return model;
  }

  LoginPage? login(SignInModel model) => switch (model.state?.page) {
    final LoginPage page => page,
    _ => null,
  };

  test('loads the configuration, then the words and the look', () async {
    final form = await loaded(model());

    expect(form.phase, const FormReady());
    expect(calls.made.take(3).toList()..sort(), [
      'getConfig',
      'getText(en)',
      'getTheme',
    ]);
    expect(calls.made.first, 'getConfig');
    expect(login(form)?.view, LoginView.password);
    expect(screens, [CanopySignInScreen.login]);
    expect(form.content, isNotNull);
  });

  test("the device's language is shown when offered", () async {
    calls.config = FormFixtures.config({
      ...FormFixtures.everyWay,
      'languages': ['en', 'fr'],
    });

    await loaded(model(device: ['fr-FR']));

    expect(calls.made, contains('getText(fr)'));
  });

  test('a new language redraws the same screen', () async {
    calls.config = FormFixtures.config({
      ...FormFixtures.everyWay,
      'languages': ['en', 'fr'],
    });

    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.code));
    await form.changeLanguage('fr');

    expect(form.language, 'fr');
    expect(login(form)?.view, LoginView.code);
  });

  test('a failed load reports once and retries', () async {
    calls.configError = const CanopyUnreachableException(
      url: 'https://example.test',
      reason: 'offline',
    );

    final form = await loaded(model());
    final phase = form.phase;

    expect(phase, isA<FormFailed>());
    expect((phase as FormFailed).failure.retry, FallbackWords.retry);

    await form.run(FormCommand.retryLoad);

    expect(outcomes, hasLength(1));
    expect(outcomes.single, isA<CanopySignInOutcomeFailed>());

    calls.configError = null;
    await form.run(FormCommand.retryLoad);
    await settle();

    expect(form.phase, const FormReady());
    expect(outcomes, hasLength(1));
  });

  test('a missing return address is logged', () async {
    await loaded(model(returnUrl: null));

    expect(logged, [SignInModel.missingReturnUrl]);
  });

  test('signs in with a password and reports', () async {
    final form = await loaded(model());

    form.edit(FieldName.email, 'ada@example.com');
    form.edit(FieldName.password, 'correct horse');
    await form.run(FormCommand.signInWithPassword);

    expect(
      calls.made,
      contains('signInWithPassword(ada@example.com, null, null)'),
    );
    expect(form.state?.page, isA<SignedInPage>());
    expect(
      outcomes.single,
      const CanopySignInOutcomeSignedIn(FormFixtures.identity, null),
    );
    expect(form.fields.password, '');
  });

  test('empty fields are marked and nothing is sent', () async {
    final form = await loaded(model());
    final before = calls.made.length;

    form.edit(FieldName.email, 'not an address');
    await form.run(FormCommand.signInWithPassword);

    expect(calls.made.length, before);
    expect(
      [for (final it in form.state!.invalid) (it.key, it.problem)],
      [
        (FieldName.email, InputProblem.format),
        (FieldName.password, InputProblem.required),
      ],
    );

    form.edit(FieldName.email, 'ada@example.com');

    expect(
      [for (final it in form.state!.invalid) it.key],
      [FieldName.password],
    );
    expect(
      form.content!.blocks
          .whereType<FieldBlock>()
          .firstWhere((it) => it.key == FieldName.password)
          .error,
      FormFixtures.words.get(WordingKey.fieldsRequired),
    );
  });

  test('a refused password says why and forgets it', () async {
    calls.signIn = () async =>
        throw FormFixtures.refused('auth.invalid_credentials', status: 401);

    final form = await loaded(model());

    form.edit(FieldName.email, 'ada@example.com');
    form.edit(FieldName.password, 'wrong');
    await form.run(FormCommand.signInWithPassword);

    expect(form.state?.alert?.tone, MessageTone.error);
    expect(form.fields.email, 'ada@example.com');
    expect(form.fields.password, '');
    expect(form.activity, isNull);
    expect(outcomes, isEmpty);
  });

  test('an organization that requires SSO opens its step', () async {
    calls.signIn = () async =>
        throw FormFixtures.refused('organization.sso_required', status: 403);

    final form = await loaded(model());

    form.edit(FieldName.email, 'ada@corp.example');
    form.edit(FieldName.password, 'secret');
    await form.run(FormCommand.signInWithPassword);

    expect(login(form)?.view, LoginView.sso);
    expect(login(form)?.ssoEmail, 'ada@corp.example');
  });

  test('an emailed code is requested, then taken', () async {
    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.code));
    form.edit(FieldName.email, 'ada@example.com');
    await form.run(FormCommand.requestCode);

    expect(calls.made, contains('requestEmailCode(ada@example.com, null, en)'));
    expect(login(form)?.otpSent, isTrue);

    form.edit(FieldName.code, '123456');
    await form.run(FormCommand.submitCode);

    expect(
      calls.made,
      contains('signInWithEmailCode(ada@example.com, 123456, null)'),
    );
    expect(outcomes.single, isA<CanopySignInOutcomeSignedIn>());
  });

  test('a refused code keeps the screen taking a code', () async {
    calls.signIn = () async => throw FormFixtures.refused('auth.invalid_code');

    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.code));
    form.edit(FieldName.email, 'ada@example.com');
    await form.run(FormCommand.requestCode);
    form.edit(FieldName.code, '000000');
    await form.run(FormCommand.submitCode);

    expect(login(form)?.otpSent, isTrue);
    expect(form.state?.alert, isNotNull);
  });

  test('changing the address for a code starts over', () async {
    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.code));
    form.edit(FieldName.email, 'ada@example.com');
    await form.run(FormCommand.requestCode);
    form.perform(FormCommand.changeEmailForCode);

    expect(login(form)?.otpSent, isFalse);
  });

  test('single sign-on opens the connection', () async {
    calls.route = (_) async => FormFixtures.route({
      'sso_available': true,
      'connection_id': 'conn-1',
      'type': 'oidc',
    });

    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.sso));
    form.edit(FieldName.email, 'ada@corp.example');
    await form.run(FormCommand.continueWithSso);

    expect(
      calls.made,
      contains('signInWithSso(conn-1, oidc, com.example.app://signed-in, en)'),
    );
    expect(outcomes.single, isA<CanopySignInOutcomeSignedIn>());
  });

  test('single sign-on with no connection says so', () async {
    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.sso));
    form.edit(FieldName.email, 'ada@example.com');
    await form.run(FormCommand.continueWithSso);

    expect(login(form)?.ssoNotFound, isTrue);
  });

  test('a closed browser leaves the person where they were', () async {
    calls.redirect = () async => throw const CanopyCancelledException();

    final form = await loaded(model());
    final before = form.state;

    await form.run(const SignInWithProvider('google'));

    expect(form.state, before);
    expect(outcomes, isEmpty);
    expect(form.activity, isNull);
  });

  test('a social refusal shows on the sign-in screen', () async {
    calls.redirect = () async =>
        CanopyDirectSignInFailed(FormFixtures.refused('social.denied'));

    final form = await loaded(model());

    await form.run(const SignInWithProvider('google'));

    expect(form.state?.alert, isNotNull);
  });

  test('a passkey the Environment cannot run is withdrawn', () async {
    calls.passkey = () async =>
        throw FormFixtures.refused(SignInModel.passkeysUnavailable);

    final form = await loaded(model());

    await form.run(FormCommand.signInWithPasskey);

    expect(form.platform.passkeys, isFalse);
    expect(
      form.content!.blocks.whereType<ProvidersBlock>().any(
        (block) => block.buttons.any(
          (it) => it.action == FormCommand.signInWithPasskey,
        ),
      ),
      isFalse,
    );
  });

  test('a cancelled passkey says it failed', () async {
    calls.passkey = () async => throw FormFixtures.refused('passkey_cancelled');

    final form = await loaded(model());

    await form.run(FormCommand.signInWithPasskey);

    expect(
      form.state?.alert?.text,
      FormFixtures.words.get(WordingKey.refusalsPasskeyFailed),
    );
  });

  test('the SSO recovery code signs in', () async {
    final form = await loaded(model());

    form.perform(const ShowLogin(LoginView.sso));
    form.perform(FormCommand.toggleSsoRecovery);
    form.edit(FieldName.email, 'admin@corp.example');
    form.edit(FieldName.code, 'ABCD-1234');
    await form.run(FormCommand.signInWithSsoRecoveryCode);

    expect(
      calls.made,
      contains('signInWithSsoRecoveryCode(admin@corp.example, ABCD-1234)'),
    );
  });

  test(
    'an unverified sign-in sends a code and shows the verify screen',
    () async {
      calls.signIn = () async => const CanopyVerifyEmailStep();

      final form = await loaded(model());

      form.edit(FieldName.email, 'ada@example.com');
      form.edit(FieldName.password, 'secret');
      await form.run(FormCommand.signInWithPassword);

      expect(form.state?.page, isA<VerifyFirstPage>());
      expect(
        calls.made,
        contains('resendVerificationEmail(ada@example.com, en)'),
      );
      expect(screens.last, CanopySignInScreen.verifyFirst);
    },
  );

  test('Cancel is reported', () async {
    final form = await loaded(model());

    form.perform(FormCommand.cancel);

    expect(outcomes, [const CanopySignInOutcomeCancelled()]);
  });

  test('leaving the email field looks it up and narrows the ways', () async {
    calls.route = (_) async => FormFixtures.route({
      'sso_available': false,
      'allowed_methods': ['email_otp'],
    });

    final form = await loaded(model());

    form.edit(FieldName.email, 'ada@example.com');
    form.perform(FormCommand.leftEmail);
    await settle();

    expect(calls.made, contains('resolveSso(ada@example.com)'));
    expect(login(form)?.view, LoginView.password);
    expect(login(form)?.narrowing, isNotNull);
    expect(form.state?.alert?.tone, MessageTone.error);
  });

  test(
    'an organization that allows only SSO opens its step on lookup',
    () async {
      calls.route = (_) async => FormFixtures.route({
        'sso_available': true,
        'connection_id': 'c',
        'type': 'saml',
        'allowed_methods': ['sso'],
      });

      final form = await loaded(model());

      form.edit(FieldName.email, 'ada@corp.example');
      form.perform(FormCommand.leftEmail);
      await settle();

      expect(login(form)?.view, LoginView.sso);
      expect(login(form)?.ssoEmail, 'ada@corp.example');
      // The password the person goes on to type must not land in the
      // plain-text Work email.
      expect(
        form.content?.focus,
        const ButtonFocus(FormCommand.continueWithSso),
      );
    },
  );

  test('the sign-in screen and address survive the process ending', () async {
    SavedSignIn? saved;
    final first = model();

    first.onSave = (it) => saved = it;
    await loaded(first);
    first.perform(const ShowLogin(LoginView.code));
    first.edit(FieldName.email, 'ada@example.com');

    expect((saved?.screen as SavedLogin?)?.page.view, LoginView.code);

    final second = await loaded(model(restored: saved));

    expect(login(second)?.view, LoginView.code);
    expect(second.fields.email, 'ada@example.com');
  });

  test('sign-up starts on the register screen', () async {
    final form = model(start: CanopySignInStart.signUp);

    await form.begin(CanopySignInStart.signUp);
    await settle();

    expect(form.state?.page, isA<RegisterPage>());
    expect(screens.single, CanopySignInScreen.register);
  });
}
