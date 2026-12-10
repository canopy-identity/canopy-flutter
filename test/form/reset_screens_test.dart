import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/sign_up_screens.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';

extension on ScreenContent {
  List<FieldBlock> get fields => blocks.whereType<FieldBlock>().toList();

  FieldBlock field(FieldKey key) => fields.firstWhere((it) => it.key == key);

  ButtonBlock button(FormAction action) =>
      blocks.whereType<ButtonBlock>().firstWhere((it) => it.action == action);

  List<FormAction> get actions => [
    for (final block in blocks.whereType<LinksBlock>())
      for (final link in block.links) link.action,
  ];
}

// Asking for a password reset, and resetting it by an emailed code or by a
// link, state by state.
void main() {
  const email = 'ada@example.test';
  final words = FormFixtures.words;
  String t(WordingKey key, [WordVars vars = const {}]) => words.get(key, vars);

  Screens screens({
    FormFields fields = const FormFields(),
    FormAction? activity,
  }) => FormFixtures.screens(
    fields: fields,
    activity: activity == null ? null : Activity(activity),
  );

  ScreenContent draw(
    SignInPage page, {
    FormFields fields = const FormFields(),
    FormAction? activity,
    FormMessage? alert,
  }) => screens(
    fields: fields,
    activity: activity,
  ).describe(SignInState(page, alert: alert));

  SignInPage resetCode({bool updated = false, ResetCodeField? errorField}) =>
      ResetPasswordCodePage(email, updated: updated, errorField: errorField);

  test('forgot password asks the email and sends a code', () {
    final content = draw(const ForgotPasswordPage());

    expect(content.heading, t(WordingKey.forgotPasswordTitle));
    expect(content.subtitle, t(WordingKey.formResetSubtitle));
    expect(content.field(FieldName.email).role, FieldRole.email);
    expect(
      content.button(FormCommand.requestPasswordReset).label,
      t(WordingKey.formResetSend),
    );
    expect(content.focus, const FieldFocus(FieldName.email));
    expect(content.actions, [FormCommand.openSignIn]);
  });

  test('a code sent asks the code and the new password for the address it '
      'went to', () {
    final shown = screens();
    final content = shown.describe(SignInState(resetCode()));

    expect(
      content.subtitle,
      t(WordingKey.formResetCodeBody, {'email': WordValue.of(email)}),
    );
    expect(content.subtitle, contains(email));
    expect(
      content.field(FieldName.code).label,
      t(WordingKey.formResetCodeLabel),
    );
    expect(content.fields.map((it) => it.key), [
      FieldName.code,
      FieldName.password,
      FieldName.confirmPassword,
    ]);
    expect(
      content.field(FieldName.confirmPassword).note,
      t(WordingKey.resetPasswordPolicyHint, shown.policy()),
    );
    expect(
      content.button(FormCommand.resendPasswordResetCode).label,
      t(WordingKey.formResetResend),
    );
  });

  test(
    'reset by code, empty or typed, focuses the code and refuses nothing',
    () {
      final empty = draw(resetCode());
      final typed = draw(
        resetCode(),
        fields: const FormFields(
          email: email,
          password: 'new-secret',
          code: '123456',
        ),
      );

      expect(typed, empty);
      expect(empty.focus, const FieldFocus(FieldName.code));
      expect(empty.fields.every((it) => it.error == null), isTrue);
      expect(empty.field(FieldName.password).role, FieldRole.newPassword);
      expect(empty.field(FieldName.code).role, FieldRole.oneTimeCode);
      expect(empty.field(FieldName.code).maxLength, codeLength);
    },
  );

  test('reset by code: a mismatch is said beside the second password and the '
      'first takes focus', () {
    final content = draw(resetCode(errorField: ResetCodeField.confirmPassword));

    expect(
      content.field(FieldName.confirmPassword).error,
      t(WordingKey.resetPasswordEnterSameTwice),
    );
    expect(content.field(FieldName.password).error, isNull);
    expect(content.focus, const FieldFocus(FieldName.password));
  });

  test('reset by code: breached is said beside the first password', () {
    final breached = Words(
      FormFixtures.textWith(refusals: {'auth.password_breached': 'Breached.'}),
    );
    final flow = SignInFlow(
      FormFixtures.config(FormFixtures.everyWay),
      breached,
      const FormPlatform(passkeys: true, webAuthn: true),
      hasReturnUrl: true,
    );
    final alert = flow.refusal(FormFixtures.refused('auth.password_breached'));
    final content = FormFixtures.screens(flow: flow).describe(
      SignInState(resetCode(errorField: ResetCodeField.password), alert: alert),
    );

    expect(
      content.field(FieldName.password).error,
      breached.get(WordingKey.resetPasswordChooseDifferent),
    );
    expect(content.alert, const FormMessage(MessageTone.error, 'Breached.'));
    expect(content.focus, const FieldFocus(FieldName.password));
  });

  test('reset by code: saving makes the button busy', () {
    final content = draw(
      resetCode(),
      activity: FormCommand.resetPasswordWithCode,
    );

    expect(content.button(FormCommand.resetPasswordWithCode).busy, isTrue);
    expect(content.fields.every((it) => it.disabled), isTrue);
  });

  test('reset by code: updated says so with the way to sign in', () {
    final content = draw(resetCode(updated: true));

    expect(content.heading, t(WordingKey.resetPasswordSuccessTitle));
    expect(
      content.alert,
      FormMessage(MessageTone.success, t(WordingKey.resetPasswordSuccess)),
    );
    expect(content.fields, isEmpty);
    expect(content.actions, [FormCommand.openSignIn]);
  });

  test('reset by code: not valid is said in the alert and the code takes '
      'focus', () {
    final alert = FormMessage(
      MessageTone.error,
      t(WordingKey.formResetCodeInvalid),
    );
    final content = draw(
      resetCode(errorField: ResetCodeField.code),
      alert: alert,
    );

    expect(content.alert, alert);
    expect(content.focus, const FieldFocus(FieldName.code));
  });

  test('reset by link asks the new password twice', () {
    final content = draw(const ResetPasswordPage('t'));

    expect(content.subtitle, t(WordingKey.resetPasswordSubtitle));
    expect(content.fields.map((it) => it.key), [
      FieldName.password,
      FieldName.confirmPassword,
    ]);
    expect(content.focus, const FieldFocus(FieldName.password));
    expect(
      content.button(FormCommand.resetPasswordWithLink).label,
      t(WordingKey.resetPasswordSubmit),
    );
  });

  test('reset by link: a mismatch marks and focuses the second password', () {
    final content = draw(
      const ResetPasswordPage('t', null, PasswordField.confirmPassword),
    );

    expect(
      content.field(FieldName.confirmPassword).error,
      t(WordingKey.resetPasswordEnterSameTwice),
    );
    expect(content.focus, const FieldFocus(FieldName.confirmPassword));
  });

  test('reset by link: updated says so with the way to sign in', () {
    final content = draw(const ResetPasswordPage('t', ResetUpdated()));

    expect(content.heading, t(WordingKey.resetPasswordSuccessTitle));
    expect(content.actions, [FormCommand.openSignIn]);
  });

  test('a refused reset link says why and offers a new one', () {
    for (final (refusal, title, icon) in [
      (
        LinkRefusal.expired,
        WordingKey.resetPasswordRefusedExpiredTitle,
        FormIcon.clock,
      ),
      (
        LinkRefusal.used,
        WordingKey.resetPasswordRefusedUsedTitle,
        FormIcon.lock,
      ),
      (
        LinkRefusal.replaced,
        WordingKey.resetPasswordRefusedReplacedTitle,
        FormIcon.mail,
      ),
      (
        LinkRefusal.invalid,
        WordingKey.resetPasswordRefusedInvalidTitle,
        FormIcon.lock,
      ),
    ]) {
      final content = draw(ResetPasswordPage('t', ResetRefused(refusal)));

      expect(content.heading, t(title));
      expect(content.mark, ScreenMark(icon, MarkTone.quiet));
      expect(content.actions, [FormCommand.showForgotPassword]);
      expect(content.fields, isEmpty);
    }
  });
}
