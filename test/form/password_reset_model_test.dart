import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/link_parts.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/sign_in_types.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';
import '../support/form_models.dart';

// The model resetting a password: asking for the code, the reset by code,
// the reset by an emailed link, and the marks the input checks leave on each.
void main() {
  late FakeCalls calls;

  setUp(() {
    calls = FakeCalls();
  });

  Future<SignInModel> opened([
    CanopySignInStart start = CanopySignInStart.signIn,
  ]) async {
    final model = FormModels.model(calls, start: start);

    await model.load();
    await settle();

    return model;
  }

  Future<SignInModel> codeScreen() async {
    final model = await opened();

    model
      ..perform(FormCommand.showForgotPassword)
      ..edit(FieldName.email, 'ada@example.test');
    await model.run(FormCommand.requestPasswordReset);

    return model;
  }

  // The reset-by-code screen for Ada, with the code and two passwords typed.
  Future<SignInModel> resetCodeTyped({String confirm = 'new-secret'}) async {
    final model = await codeScreen();

    model
      ..edit(FieldName.code, '123456')
      ..edit(FieldName.password, 'new-secret')
      ..edit(FieldName.confirmPassword, confirm);

    return model;
  }

  int resets() =>
      calls.made.where((it) => it.startsWith('resetPasswordWithCode')).length;

  group('asking for the code', () {
    test('forgot password with the email empty marks it', () async {
      final model = await opened();

      model.perform(FormCommand.showForgotPassword);
      await model.run(FormCommand.requestPasswordReset);

      expect(model.state?.page, const ForgotPasswordPage());
      expect(
        model.field(FieldName.email).error,
        model.word(WordingKey.fieldsRequired),
      );
      expect(
        calls.made.any((it) => it.startsWith('requestPasswordResetCode')),
        isFalse,
      );
    });

    test('a code asked for leads to the screen that takes it', () async {
      final model = await codeScreen();

      expect(
        calls.made,
        contains('requestPasswordResetCode(ada@example.test, en)'),
      );
      expect(
        model.state,
        const SignInState(ResetPasswordCodePage('ada@example.test')),
      );
    });

    test('a code refused keeps the address and says why', () async {
      final refusal = FormFixtures.refused('request.rate_limited', status: 429);

      calls.resetRequest = () async => throw refusal;

      final model = await codeScreen();

      expect(model.state?.page, const ForgotPasswordPage());
      expect(model.state?.alert, model.flow?.refusal(refusal));
      expect(model.fields.email, 'ada@example.test');
    });
  });

  group('the reset by code', () {
    test(
      'the code and both passwords empty are marked, the code focused',
      () async {
        final model = await codeScreen();

        await model.run(FormCommand.resetPasswordWithCode);

        final required = model.word(WordingKey.fieldsRequired);

        expect(model.field(FieldName.code).error, required);
        expect(model.field(FieldName.password).error, required);
        expect(model.field(FieldName.confirmPassword).error, required);
        expect(model.content?.focus, const FieldFocus(FieldName.code));
        expect(model.state?.alert, isNull);
        expect(resets(), 0);
      },
    );

    test('two passwords that differ send nothing, keep the code and ask the '
        'passwords again', () async {
      final model = await resetCodeTyped(confirm: 'other-secret');

      await model.run(FormCommand.resetPasswordWithCode);

      expect(resets(), 0);
      expect(
        model.state?.alert?.text,
        model.word(WordingKey.resetPasswordMismatch),
      );
      expect(model.field(FieldName.confirmPassword).error, isNotNull);
      expect(model.fields.code, '123456');
      expect(model.fields.password, '');
      expect(model.fields.confirmPassword, '');
      expect(model.content?.focus, const FieldFocus(FieldName.password));
    });

    test('a refusal not about the code keeps the code and asks the passwords '
        'again', () async {
      for (final code in [
        'auth.password_breached',
        'request.rate_limited',
        'request.validation_failed',
      ]) {
        calls.made.clear();

        final model = await resetCodeTyped();

        calls.resetWithCode = () async => throw FormFixtures.refused(code);
        await model.run(FormCommand.resetPasswordWithCode);

        expect(resets(), 1, reason: code);
        expect(model.fields.code, '123456', reason: code);
        expect(model.fields.password, '', reason: code);
        expect(model.fields.confirmPassword, '', reason: code);
        calls.resetWithCode = () async {};
      }
    });

    test(
      'the code refused is forgotten with the passwords, and focused',
      () async {
        final model = await resetCodeTyped();

        calls.resetWithCode = () async =>
            throw FormFixtures.refused('auth.reset_code_invalid');
        await model.run(FormCommand.resetPasswordWithCode);

        expect(model.fields.code, '');
        expect(model.fields.password, '');
        expect(
          model.state?.alert?.text,
          model.word(WordingKey.formResetCodeInvalid),
        );
        expect(model.content?.focus, const FieldFocus(FieldName.code));
      },
    );

    test('a code that resets says the password changed', () async {
      final model = await resetCodeTyped();

      await model.run(FormCommand.resetPasswordWithCode);

      expect(
        calls.made,
        contains('resetPasswordWithCode(ada@example.test, 123456)'),
      );
      expect(
        model.state?.page,
        const ResetPasswordCodePage('ada@example.test', updated: true),
      );
      expect(model.fields, const FormFields(email: 'ada@example.test'));
    });

    test(
      'a new code goes to the same address, and the code typed goes with the '
      'passwords',
      () async {
        final model = await resetCodeTyped();

        calls.made.clear();
        await model.run(FormCommand.resendPasswordResetCode);

        expect(calls.made, ['requestPasswordResetCode(ada@example.test, en)']);
        expect(model.state?.alert?.tone, MessageTone.success);
        expect(
          model.state?.alert?.text,
          startsWith(
            model.words!.get(WordingKey.formResetCodeResent, {
              'email': WordValue.of('ada@example.test'),
            }),
          ),
        );
        expect(model.fields.code, '');
        expect(model.fields.password, '');
        expect(model.fields.confirmPassword, '');
      },
    );

    test('a new code refused says why and forgets the code typed', () async {
      final model = await resetCodeTyped();
      final refusal = FormFixtures.refused('request.rate_limited', status: 429);

      calls.resetRequest = () async => throw refusal;
      await model.run(FormCommand.resendPasswordResetCode);

      expect(model.state?.alert, model.flow?.refusal(refusal));
      expect(model.fields.code, '');
    });
  });

  group('the marks the input checks leave', () {
    test('a mark goes when its field is edited, and only that one', () async {
      final model = await codeScreen();

      await model.run(FormCommand.resetPasswordWithCode);

      expect(model.field(FieldName.code).error, isNotNull);

      model.edit(FieldName.code, '1');

      expect(model.field(FieldName.code).error, isNull);
      expect(
        model.field(FieldName.password).error,
        model.word(WordingKey.fieldsRequired),
      );
      expect(
        model.field(FieldName.confirmPassword).error,
        model.word(WordingKey.fieldsRequired),
      );
    });

    test(
      'an address the checks refused is unmarked as it is corrected',
      () async {
        final model = await opened();

        model
          ..perform(FormCommand.showForgotPassword)
          ..edit(FieldName.email, 'ada');
        await model.run(FormCommand.requestPasswordReset);

        expect(model.field(FieldName.email).error, isNotNull);

        model.edit(FieldName.email, 'ada@');

        expect(model.field(FieldName.email).error, isNull);
      },
    );

    test('an error the API gave stays while the field is edited', () async {
      final model = await resetCodeTyped();

      calls.resetWithCode = () async =>
          throw FormFixtures.refused('auth.password_breached');
      await model.run(FormCommand.resetPasswordWithCode);
      model.edit(FieldName.password, 'another');

      expect(model.field(FieldName.password).error, isNotNull);
    });
  });

  group('the reset by link', () {
    test(
      'a reset link with no token opens as not valid, asking nothing',
      () async {
        final model = await opened(FormModels.link(LinkParts.resetPassword));

        expect(
          model.state,
          const SignInState(
            ResetPasswordPage('', ResetRefused(LinkRefusal.invalid)),
          ),
        );
        expect(
          calls.made.any((it) => it.startsWith('checkPasswordResetLink')),
          isFalse,
        );
      },
    );

    test('an expired reset link opens on why', () async {
      calls.resetLink = () async => FormFixtures.resetLink('expired');

      final model = await opened(
        FormModels.link(LinkParts.resetPassword, 'abc'),
      );

      expect(
        model.state,
        const SignInState(
          ResetPasswordPage('abc', ResetRefused(LinkRefusal.expired)),
        ),
      );
    });

    test('the second password empty is marked and focused', () async {
      final model = await opened(
        FormModels.link(LinkParts.resetPassword, 'abc'),
      );

      model.edit(FieldName.password, 'new-secret');
      await model.run(FormCommand.resetPasswordWithLink);

      expect(
        model.field(FieldName.confirmPassword).error,
        model.word(WordingKey.fieldsRequired),
      );
      expect(model.field(FieldName.password).error, isNull);
      expect(model.content?.focus, const FieldFocus(FieldName.confirmPassword));
      expect(calls.made.any((it) => it.startsWith('resetPassword(')), isFalse);
    });

    test('a reset link sets the password typed twice', () async {
      final model = await opened(
        FormModels.link(LinkParts.resetPassword, 'abc'),
      );

      model
        ..edit(FieldName.password, 'new-secret')
        ..edit(FieldName.confirmPassword, 'new-secret');
      await model.run(FormCommand.resetPasswordWithLink);

      expect(calls.made, contains('resetPassword(abc)'));
      expect(model.state?.page, const ResetPasswordPage('abc', ResetUpdated()));
    });

    test('a reset link with passwords that differ sends nothing', () async {
      final model = await opened(
        FormModels.link(LinkParts.resetPassword, 'abc'),
      );

      model
        ..edit(FieldName.password, 'new-secret')
        ..edit(FieldName.confirmPassword, 'other-secret');
      await model.run(FormCommand.resetPasswordWithLink);

      expect(calls.made.any((it) => it.startsWith('resetPassword(')), isFalse);
      expect(
        model.state?.page,
        const ResetPasswordPage('abc', null, PasswordField.confirmPassword),
      );
      expect(model.fields.password, '');
    });

    test('a reset link spent meanwhile says so', () async {
      calls.linkReset = () async =>
          throw FormFixtures.refused('auth.reset_token_used');

      final model = await opened(
        FormModels.link(LinkParts.resetPassword, 'abc'),
      );

      model
        ..edit(FieldName.password, 'new-secret')
        ..edit(FieldName.confirmPassword, 'new-secret');
      await model.run(FormCommand.resetPasswordWithLink);

      expect(
        model.state?.page,
        const ResetPasswordPage('abc', ResetRefused(LinkRefusal.used)),
      );
    });

    test('a breached password on a link is marked beside it', () async {
      final refusal = FormFixtures.refused('auth.password_breached');

      calls.linkReset = () async => throw refusal;

      final model = await opened(
        FormModels.link(LinkParts.resetPassword, 'abc'),
      );

      model
        ..edit(FieldName.password, 'password123')
        ..edit(FieldName.confirmPassword, 'password123');
      await model.run(FormCommand.resetPasswordWithLink);

      expect(
        model.state?.page,
        const ResetPasswordPage('abc', null, PasswordField.password),
      );
      expect(model.state?.alert, model.flow?.refusal(refusal));
    });
  });
}
