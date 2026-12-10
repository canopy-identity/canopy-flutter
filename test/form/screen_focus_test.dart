import 'package:canopy_flutter/src/form/block_context.dart';
import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/input_checks.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';

// What takes focus as each screen is drawn, and what the checks made before
// sending find and mark: the first thing to type into, or the field a refusal
// is about.

const String email = 'ada@example.test';
final Words words = FormFixtures.words;

Map<String, Object?> own(
  String key,
  String type, {
  bool required = false,
  Map<String, Object?> more = const {},
}) => {
  'key': key,
  'type': type,
  'required': required,
  'label': '${key[0].toUpperCase()}${key.substring(1)}',
  'person_can_see': true,
  ...more,
};

final List<Map<String, Object?>> everyKind = [
  {'key': 'first_name', 'type': 'built_in', 'required': true},
  {'key': 'last_name', 'type': 'built_in', 'required': false},
  {'key': 'email', 'type': 'built_in', 'required': true},
  own('company', 'short_text', required: true),
  {'key': 'password', 'type': 'built_in', 'required': true},
  own('about', 'long_text'),
  own(
    'team',
    'dropdown',
    required: true,
    more: {
      'choices': [
        {'value': 'eng', 'label': 'Engineering'},
        {'value': 'ops', 'label': 'Operations'},
      ],
    },
  ),
  own('seats', 'number', more: {'min': 1, 'max': 50}),
  own('terms', 'checkbox', required: true),
];

final Screens screens = FormFixtures.screens(
  flow: FormFixtures.flow(
    config: FormFixtures.config({
      ...FormFixtures.everyWay,
      'social_providers': const <Object?>[],
      'signup_fields': everyKind,
    }),
  ),
);

ScreenContent content(
  SignInPage page, [
  List<InvalidInput> invalid = const [],
]) => screens.describe(SignInState(page, invalid: invalid));

FocusTarget? focus(SignInPage page) => content(page).focus;

const SignInPage register = RegisterPage();

const SignInPage resetCode = ResetPasswordCodePage(email);

SignInPage invite([Map<String, Object?> fields = const {}]) =>
    AcceptInvitePage('invite', invite: FormFixtures.invitation(fields));

/// Each field Return is pressed on, with the field it moves to, or `null`
/// where it submits.
List<(FieldKey, FieldKey?)> next(SignInPage page) => [
  for (final MapEntry(:key, :value) in nextFields([
    for (final section in content(page).drawnSections) ...section,
  ]).entries)
    (key.key, value),
];

List<InputRule> rules(
  SignInPage page,
  FormAction action, [
  FormFields fields = const FormFields(),
]) => inputRules(content(page), action, fields);

void main() {
  group('what each screen opens on', () {
    test('verifying the address focuses the code, and asking for a reset the '
        'email', () {
      expect(
        focus(const VerifyFirstPage(email, VerifyReason.signUp)),
        const FieldFocus(FieldName.code),
      );
      expect(
        focus(const ForgotPasswordPage()),
        const FieldFocus(FieldName.email),
      );
    });

    test('a reset by code focuses the code, then the new password after a '
        'mismatch or a breach', () {
      expect(focus(resetCode), const FieldFocus(FieldName.code));

      for (final error in [
        ResetCodeField.confirmPassword,
        ResetCodeField.password,
      ]) {
        expect(
          focus(ResetPasswordCodePage(email, errorField: error)),
          const FieldFocus(FieldName.password),
        );
      }
    });

    test('a reset by link focuses the new password, then the second after a '
        'mismatch', () {
      expect(
        focus(const ResetPasswordPage('t')),
        const FieldFocus(FieldName.password),
      );
      expect(
        focus(
          const ResetPasswordPage('t', null, PasswordField.confirmPassword),
        ),
        const FieldFocus(FieldName.confirmPassword),
      );
    });

    test('a verification link focuses its button', () {
      expect(
        focus(const VerifyEmailPage('t')),
        const ButtonFocus(FormCommand.verifyEmailLink),
      );
    });

    test('sign up focuses the first field that takes typing', () {
      expect(focus(register), const FieldFocus(FieldName.firstName));
    });

    test('an invitation focuses the first name for a new person and the '
        'password for an account', () {
      expect(focus(invite()), const FieldFocus(FieldName.firstName));
      expect(
        focus(
          invite({
            'intent': 'grant',
            'proof_methods': ['password'],
          }),
        ),
        const FieldFocus(FieldName.password),
      );
      expect(
        focus(invite({'intent': 'password_reset'})),
        const FieldFocus(FieldName.password),
      );
    });
  });

  group('the checks before sending', () {
    test('sign up checks every field it draws, in the order drawn', () {
      final checked = rules(register, FormCommand.submitSignUp);

      expect(checked.map((it) => it.key), [
        FieldName.firstName,
        FieldName.lastName,
        FieldName.email,
        const ProfileField('company'),
        FieldName.password,
        const ProfileField('about'),
        const ProfileField('team'),
        const ProfileField('seats'),
        const ProfileField('terms'),
      ]);
      expect(checked.map((it) => it.required), [
        true,
        false,
        true,
        true,
        true,
        false,
        true,
        false,
        true,
      ]);
      expect(checked.where((it) => it.email).map((it) => it.key), [
        FieldName.email,
      ]);
      expect(rules(register, FormCommand.signInWithPassword), isEmpty);
    });

    test(
      'sign up empty is stopped at every required field and an unticked box',
      () {
        final invalid = InputRule.check(
          rules(register, FormCommand.submitSignUp),
          FormCommand.submitSignUp,
        );

        expect(invalid.map((it) => it.key), [
          FieldName.firstName,
          FieldName.email,
          const ProfileField('company'),
          FieldName.password,
          const ProfileField('team'),
          const ProfileField('terms'),
        ]);
        expect(
          invalid.every((it) => it.problem == InputProblem.required),
          isTrue,
        );
      },
    );

    test('sign up filled is stopped only by an address that is not one', () {
      const filled = FormFields(
        email: 'not an address',
        password: 'secret',
        firstName: 'Ada',
        profile: {
          'company': 'Analytical',
          'team': 'eng',
          'terms': FormFields.ticked,
        },
      );
      final invalid = InputRule.check(
        rules(register, FormCommand.submitSignUp, filled),
        FormCommand.submitSignUp,
      );

      expect(invalid, const [
        InvalidInput(
          FieldName.email,
          InputProblem.format,
          FormCommand.submitSignUp,
        ),
      ]);
    });

    test('the fields stopped are marked, each in its own words, and the first '
        'takes focus', () {
      const action = FormCommand.submitSignUp;
      final drawnContent = content(register, const [
        InvalidInput(FieldName.firstName, InputProblem.required, action),
        InvalidInput(FieldName.email, InputProblem.format, action),
        InvalidInput(ProfileField('team'), InputProblem.required, action),
        InvalidInput(ProfileField('seats'), InputProblem.required, action),
        InvalidInput(ProfileField('terms'), InputProblem.required, action),
      ]);
      final signup = drawnContent.blocks.whereType<SignupFieldBlock>();
      String? error(FieldKey key) =>
          signup.firstWhere((it) => it.key == key).error;
      final drawn = drawnContent.blocks.whereType<FieldBlock>();

      expect(drawnContent.focus, const FieldFocus(FieldName.firstName));
      expect(error(FieldName.firstName), words.get(WordingKey.fieldsRequired));
      expect(
        drawn.firstWhere((it) => it.key == FieldName.email).error,
        words.get(WordingKey.fieldsFormat),
      );
      expect(
        drawn.firstWhere((it) => it.key == FieldName.password).error,
        isNull,
      );
      expect(
        error(const ProfileField('team')),
        words.get(WordingKey.fieldsRequiredChoice),
      );
      expect(
        error(const ProfileField('terms')),
        words.get(WordingKey.fieldsRequiredCheck),
      );
      // The range is what an error stands beside, so it is not said under
      // the field too.
      expect(
        signup.firstWhere((it) => it.key == const ProfileField('seats')).note,
        isNull,
      );
      expect(error(FieldName.lastName), isNull);
    });

    test('the address an invitation shows is neither checked nor marked', () {
      final page = invite();
      final checked = rules(page, FormCommand.acceptInvitation);
      final marked = content(page, const [
        InvalidInput(
          FieldName.email,
          InputProblem.required,
          FormCommand.acceptInvitation,
        ),
      ]);

      expect(checked.where((it) => it.key == FieldName.email), isEmpty);
      expect(checked.map((it) => it.key), [
        FieldName.firstName,
        FieldName.lastName,
        FieldName.password,
        FieldName.confirmPassword,
      ]);
      expect(
        marked.blocks
            .whereType<FieldBlock>()
            .firstWhere((it) => it.key == FieldName.email)
            .error,
        isNull,
      );
    });

    test('a mark for another action leaves a field alone', () {
      final drawn = content(const ForgotPasswordPage(), const [
        InvalidInput(
          FieldName.email,
          InputProblem.required,
          FormCommand.signInWithPassword,
        ),
      ]);

      expect(drawn.blocks.whereType<FieldBlock>().single.error, isNull);
    });
  });

  group('where Return moves on', () {
    test('sign up moves on through every one-line field, both names '
        'included', () {
      expect(next(register), [
        (FieldName.firstName, FieldName.lastName),
        (FieldName.lastName, FieldName.email),
        (FieldName.email, const ProfileField('company')),
        (const ProfileField('company'), FieldName.password),
        (FieldName.password, const ProfileField('seats')),
        (const ProfileField('seats'), null),
      ]);
    });

    test('a reset by code moves from the code through both passwords', () {
      expect(next(resetCode), [
        (FieldName.code, FieldName.password),
        (FieldName.password, FieldName.confirmPassword),
        (FieldName.confirmPassword, null),
      ]);
    });

    test('a lone field submits', () {
      expect(next(const VerifyFirstPage(email, VerifyReason.signUp)), [
        (FieldName.code, null),
      ]);
      expect(next(const ForgotPasswordPage()), [(FieldName.email, null)]);
    });

    test('an invitation skips the address it shows', () {
      expect(next(invite()), [
        (FieldName.firstName, FieldName.lastName),
        (FieldName.lastName, FieldName.password),
        (FieldName.password, FieldName.confirmPassword),
        (FieldName.confirmPassword, null),
      ]);
      expect(
        next(
          invite({
            'intent': 'grant',
            'proof_methods': ['password'],
          }),
        ),
        [(FieldName.password, null)],
      );
    });
  });
}
