import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/block_context.dart';
import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';

extension on ScreenContent {
  List<ButtonBlock> get buttons => [
    for (final block in blocks)
      ...switch (block) {
        ButtonBlock() => [block],
        ProvidersBlock() => block.buttons,
        _ => <ButtonBlock>[],
      },
  ];

  List<FieldBlock> get fields => blocks.whereType<FieldBlock>().toList();

  List<LinkBlock> get links => [
    for (final block in blocks)
      ...switch (block) {
        LinksBlock() => block.links,
        FootnoteBlock() => [block.link],
        FieldBlock(:final under?) => [under],
        _ => <LinkBlock>[],
      },
    ?cancel,
  ];
}

// Every state of the sign-in screen, as the web form draws it, built from the
// configuration.
void main() {
  final words = FormFixtures.words;
  String t(WordingKey key) => words.get(key);

  CanopyDirectAuthConfig config([Map<String, Object?> changes = const {}]) =>
      FormFixtures.config({...FormFixtures.everyWay, ...changes});

  ScreenContent draw(
    LoginPage page, {
    CanopyDirectAuthConfig? config,
    FormFields fields = const FormFields(),
    bool returnUrl = true,
    bool passkeys = true,
    FormMessage? alert,
    bool showsCancel = false,
  }) {
    final flow = FormFixtures.flow(
      config: config ?? FormFixtures.config(FormFixtures.everyWay),
      returnUrl: returnUrl,
      platform: FormPlatform(passkeys: passkeys, webAuthn: passkeys),
    );

    return FormFixtures.screens(
      flow: flow,
      fields: fields,
      showsCancel: showsCancel,
    ).describe(SignInState(page, alert: alert));
  }

  test('the form opens on the password when it is on', () {
    expect(
      FormFixtures.flow(config: config()).openingView(),
      LoginView.password,
    );
    expect(
      FormFixtures.flow(config: config({'password_login_enabled': false}))
          .openingView(),
      LoginView.code,
    );
    expect(
      FormFixtures.flow(
        config: config({
          'password_login_enabled': false,
          'email_otp_login_enabled': false,
          'sso_login_enabled': false,
        }),
      ).openingView(),
      LoginView.providers,
    );
    expect(
      FormFixtures.flow(
        config: config({
          'password_login_enabled': false,
          'email_otp_login_enabled': false,
        }),
      ).openingView(),
      LoginView.sso,
    );
  });

  test('password view', () {
    final content = draw(const LoginPage(LoginView.password));

    expect(content.heading, t(WordingKey.loginSignInHeading));
    expect(content.fields.map((it) => it.key), [
      FieldName.email,
      FieldName.password,
    ]);
    expect(content.fields[1].role, FieldRole.currentPassword);
    expect(content.fields[1].reveal, isNotNull);
    expect(content.buttons.map((it) => it.action), [
      FormCommand.signInWithPasskey,
      const SignInWithProvider('google'),
      FormCommand.signInWithPassword,
    ]);
    expect(content.links.map((it) => it.action), [
      FormCommand.showForgotPassword,
      const ShowLogin(LoginView.code),
      const ShowLogin(LoginView.sso),
      FormCommand.openSignUp,
    ]);
    expect(content.focus, const FieldFocus(FieldName.email));
  });

  test('password view focuses the password once the address is typed', () {
    final content = draw(
      const LoginPage(LoginView.password),
      fields: const FormFields(email: 'ada@example.com'),
    );

    expect(content.focus, const FieldFocus(FieldName.password));
  });

  test('code view asks for the address', () {
    final content = draw(const LoginPage(LoginView.code));

    expect(content.fields.map((it) => it.key), [FieldName.email]);
    expect(content.buttons.last.action, FormCommand.requestCode);
    expect(
      content.links.any(
        (it) => it.action == const ShowLogin(LoginView.password),
      ),
      isTrue,
    );
  });

  test('code view once sent takes the code', () {
    final content = draw(
      const LoginPage(LoginView.code, otpSent: true),
      fields: const FormFields(email: 'ada@example.com'),
    );

    expect(content.alert?.tone, MessageTone.success);
    expect(content.fields[0].readOnly, isTrue);
    expect(content.fields[1].role, FieldRole.oneTimeCode);
    expect(content.fields[1].maxLength, 6);
    expect(content.buttons.map((it) => it.action), [
      FormCommand.submitCode,
      FormCommand.resendCode,
    ]);
    expect(content.links.map((it) => it.action), [
      FormCommand.changeEmailForCode,
    ]);
    expect(content.focus, const FieldFocus(FieldName.code));
  });

  test('SSO view with its recovery closed and open', () {
    final closed = draw(const LoginPage(LoginView.sso));
    final open = draw(const LoginPage(LoginView.sso, ssoRecoveryOpen: true));

    expect(closed.fields[0].label, t(WordingKey.loginWorkEmailLabel));
    expect(
      closed.links.any((it) => it.action == FormCommand.openSignIn),
      isTrue,
    );

    List<FieldKey> drawn(ScreenContent content) =>
        nextFields([for (final section in content.drawnSections) ...section])
            .keys
            .map((it) => it.key)
            .toList();

    expect(drawn(closed), [FieldName.email]);
    expect(drawn(open), [FieldName.email, FieldName.email, FieldName.code]);
    expect(open.fields.last.role, FieldRole.recoveryCode);
  });

  test('SSO view for an address that requires it', () {
    final content = draw(
      const LoginPage(LoginView.sso, ssoEmail: 'ada@corp.example'),
    );

    expect(content.fields[0].note, t(WordingKey.loginSsoRequiredHint));
    expect(content.links.map((it) => it.action), [
      FormCommand.useDifferentEmail,
    ]);
  });

  test('SSO view for an address with no connection', () {
    final content = draw(const LoginPage(LoginView.sso, ssoNotFound: true));

    expect(content.fields[0].error, t(WordingKey.loginSsoNotSetUp));
  });

  test('SSO view focuses Work email only while it is empty or refused', () {
    const filled = FormFields(email: 'ada@corp.example');

    expect(
      draw(const LoginPage(LoginView.sso)).focus,
      const FieldFocus(FieldName.email),
    );
    expect(
      draw(
        const LoginPage(LoginView.sso, ssoEmail: 'ada@corp.example'),
        fields: filled,
      ).focus,
      const ButtonFocus(FormCommand.continueWithSso),
    );
    expect(
      draw(
        const LoginPage(LoginView.sso, ssoNotFound: true),
        fields: filled,
      ).focus,
      const FieldFocus(FieldName.email),
    );
    expect(
      draw(
        const LoginPage(LoginView.sso, ssoRecoveryOpen: true),
        fields: filled,
      ).focus,
      const FieldFocus(FieldName.code),
    );
  });

  test('providers view offers the buttons and sign-up', () {
    final content = draw(
      const LoginPage(LoginView.providers),
      config: config({
        'password_login_enabled': false,
        'email_otp_login_enabled': false,
        'sso_login_enabled': false,
      }),
    );

    expect(content.fields, isEmpty);
    expect(content.buttons.map((it) => it.action), [
      FormCommand.signInWithPasskey,
      const SignInWithProvider('google'),
    ]);
    expect(content.buttons[1].mark, ProviderMark.google);
  });

  test('no passkey where the device or app cannot use one', () {
    final noDevice = draw(const LoginPage(LoginView.password), passkeys: false);
    final noApp = draw(
      const LoginPage(LoginView.password),
      config: config({'native_passkeys_available': false}),
    );

    expect(
      noDevice.buttons.any((it) => it.action == FormCommand.signInWithPasskey),
      isFalse,
    );
    expect(
      noApp.buttons.any((it) => it.action == FormCommand.signInWithPasskey),
      isFalse,
    );
  });

  test('no social or SSO without a return address', () {
    final content = draw(const LoginPage(LoginView.password), returnUrl: false);

    expect(
      content.buttons.any((it) => it.action is SignInWithProvider),
      isFalse,
    );
    expect(
      content.links.any((it) => it.action == const ShowLogin(LoginView.sso)),
      isFalse,
    );
  });

  test('nothing to sign in with', () {
    final content = draw(
      const LoginPage(LoginView.sso),
      config: config({
        'password_login_enabled': false,
        'email_otp_login_enabled': false,
        'passkey_login_enabled': false,
        'sso_login_enabled': false,
        'social_providers': <Object?>[],
      }),
    );

    expect(content.alert?.text, t(WordingKey.loginUnavailable));
    expect(content.drawnSections, isEmpty);
  });

  test('passwordless sign-up is the code view', () {
    final passwordless = config({'password_login_enabled': false});
    final opening = FormFixtures.flow(config: passwordless)
        .opening(CanopySignInStart.signUp);
    final page = opening.page as LoginPage;
    final content = draw(page, config: passwordless);

    expect(page.signupView, isTrue);
    expect(content.heading, t(WordingKey.loginSignupHeading));
    expect(content.links.last.action, FormCommand.openSignIn);
  });

  test('sign-up without self sign-up is unavailable', () {
    final opening = FormFixtures.flow(
      config: config({'allow_self_signup': false}),
    ).opening(CanopySignInStart.signUp);

    expect(opening.page, const RegisterPage(unavailable: true));
  });

  test('Cancel only when the app asks', () {
    expect(draw(const LoginPage(LoginView.password)).cancel, isNull);
    expect(
      draw(
        const LoginPage(LoginView.password),
        showsCancel: true,
      ).cancel?.action,
      FormCommand.cancel,
    );
  });

  test('the alert is kept', () {
    const alert = FormMessage(MessageTone.error, 'No.');

    expect(
      draw(const LoginPage(LoginView.password), alert: alert).alert,
      alert,
    );
  });

  test('a busy button says what it is doing', () {
    final content = FormFixtures.screens(
      flow: FormFixtures.flow(config: config()),
      activity: const Activity(FormCommand.signInWithPassword),
    ).describe(const SignInState(LoginPage(LoginView.password)));
    final busy = content.buttons.firstWhere(
      (it) => it.action == FormCommand.signInWithPassword,
    );

    expect(busy.busy, isTrue);
    expect(
      content.buttons
          .where((it) => !identical(it, busy))
          .every((it) => it.disabled),
      isTrue,
    );
  });

  test("the email field's return key moves to the password", () {
    final content = draw(const LoginPage(LoginView.password));
    final next = nextFields([
      for (final section in content.drawnSections) ...section,
    ]);

    expect(next[content.fields[0]], FieldName.password);
    expect(next[content.fields[1]], isNull);
  });
}
