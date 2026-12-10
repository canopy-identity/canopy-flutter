import 'package:canopy_flutter/canopy_flutter.dart';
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

// The sign-up screen, the screens that confirm an address, finishing a
// profile and the signed-in screen, state by state, as the describers make
// them from the recorded configuration and words.

const String email = 'ada@example.test';

const List<Map<String, Object?>> builtIns = [
  {'key': 'email', 'type': 'built_in', 'required': true},
  {'key': 'password', 'type': 'built_in', 'required': true},
];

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
  own(
    'company',
    'short_text',
    required: true,
    more: {'max_length': 80, 'help_text': 'Where you work'},
  ),
  {'key': 'password', 'type': 'built_in', 'required': true},
  own('about', 'long_text', more: {'max_length': 500}),
  own(
    'team',
    'dropdown',
    more: {
      'choices': [
        {'value': 'eng', 'label': 'Engineering'},
        {'value': 'ops', 'label': 'Operations'},
      ],
    },
  ),
  own('seats', 'number', more: {'min': 1, 'max': 50}),
  own(
    'terms',
    'checkbox',
    required: true,
    more: {'label': 'I accept the [terms](https://example.test/terms)'},
  ),
];

CanopyDirectAuthConfig config({
  List<Map<String, Object?>> fields = builtIns,
  bool signup = true,
  List<Map<String, Object?>> providers = const [],
}) => FormFixtures.config({
  ...FormFixtures.everyWay,
  'allow_self_signup': signup,
  'social_providers': providers,
  'signup_fields': fields,
});

SignInFlow flow({CanopyDirectAuthConfig? config, Words? words}) => SignInFlow(
  config ?? _defaultConfig,
  words ?? FormFixtures.words,
  const FormPlatform(passkeys: true, webAuthn: true),
  hasReturnUrl: true,
);

final CanopyDirectAuthConfig _defaultConfig = config();

Screens screens({
  SignInFlow? flow,
  FormFields fields = const FormFields(),
  FormAction? activity,
}) => FormFixtures.screens(
  flow: flow ?? _flow(),
  fields: fields,
  activity: activity == null ? null : Activity(activity),
);

SignInFlow _flow() => flow();

ScreenContent draw(
  SignInPage page, {
  SignInFlow? flow,
  FormFields fields = const FormFields(),
  FormAction? activity,
  FormMessage? alert,
}) => screens(
  flow: flow,
  fields: fields,
  activity: activity,
).describe(SignInState(page, alert: alert));

ScreenContent register({
  List<Map<String, Object?>> fields = builtIns,
  List<CanopySignupFieldProblem> problems = const [],
  FormAction? activity,
  FormFields typed = const FormFields(),
}) => draw(
  RegisterPage(problems: problems),
  flow: flow(config: config(fields: fields)),
  fields: typed,
  activity: activity,
);

final Words words = FormFixtures.words;

String t(WordingKey key, [Map<String, Object> vars = const {}]) =>
    words.get(key, {
      for (final MapEntry(:key, :value) in vars.entries)
        key: value is int ? WordValue.ofInt(value) : WordValue.of('$value'),
    });

extension on ScreenContent {
  List<FieldBlock> get fields => blocks.whereType<FieldBlock>().toList();

  FieldBlock field(FieldKey key) => fields.firstWhere((it) => it.key == key);

  List<SignupFieldBlock> get signupFields =>
      blocks.whereType<SignupFieldBlock>().toList();

  SignupFieldBlock signupField(String key) =>
      signupFields.firstWhere((it) => it.key == ProfileField(key));

  List<ButtonBlock> get buttons => [
    for (final block in blocks)
      ...switch (block) {
        ButtonBlock() => [block],
        ProvidersBlock() => block.buttons,
        _ => const <ButtonBlock>[],
      },
  ];

  ButtonBlock button(FormAction action) =>
      buttons.firstWhere((it) => it.action == action);

  List<FormAction> get actions => [
    for (final block in blocks)
      ...switch (block) {
        LinksBlock() => [for (final link in block.links) link.action],
        FootnoteBlock() => [block.link.action],
        _ => const <FormAction>[],
      },
  ];
}

const CanopyDirectIdentity identity = CanopyDirectIdentity(
  id: 'id-1',
  email: email,
  firstName: 'Ada',
  lastName: 'Lovelace',
);

ScreenContent finishProfile(
  List<Map<String, Object?>> fields, {
  bool verify = false,
  List<CanopySignupFieldProblem> problems = const [],
}) => draw(
  FinishProfilePage(
    ProfileHold(
      'completion',
      FormFixtures.signupFields(fields),
      '2030-01-01T00:00:00.000Z',
      identity,
      null,
    ),
    verify: verify,
    problems: problems,
  ),
);

void main() {
  group('sign up', () {
    test('with no fields of its own asks the email and password', () {
      final content = register();

      expect(content.heading, t(WordingKey.registerHeading));
      expect(content.fields.map((it) => it.key), [
        FieldName.email,
        FieldName.password,
      ]);
      expect(content.signupFields, isEmpty);
      expect(content.field(FieldName.password).role, FieldRole.newPassword);
      expect(
        content.field(FieldName.password).note,
        words.get(WordingKey.registerPolicyHint, screens().policy()),
      );
      expect(content.focus, const FieldFocus(FieldName.email));
      expect(
        content.button(FormCommand.submitSignUp).label,
        t(WordingKey.registerCreateAccountButton),
      );
      expect(content.actions, [FormCommand.openSignIn]);
    });

    test('draws the names side by side', () {
      final content = register(
        fields: [
          {'key': 'first_name', 'type': 'built_in', 'required': true},
          {'key': 'last_name', 'type': 'built_in', 'required': true},
          ...builtIns,
        ],
      );
      final pair = content.sections.expand((it) => it).first as PairBlock;

      expect(pair.start.key, FieldName.firstName);
      expect(pair.start.role, FieldRole.givenName);
      expect(pair.start.label, t(WordingKey.registerFirstNameLabel));
      expect(pair.end.key, FieldName.lastName);
      expect(pair.end.role, FieldRole.familyName);
      expect(content.focus, const FieldFocus(FieldName.firstName));
    });

    test("draws every kind of control in the customer's order", () {
      final order = [
        for (final block in register(fields: everyKind).blocks)
          if (block case FieldBlock(:final key) || SignupFieldBlock(:final key))
            key,
      ];

      expect(order, [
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
    });

    test('draws no field the person cannot see', () {
      final content = register(
        fields: [
          ...builtIns,
          own('ref', 'short_text', more: {'person_can_see': false}),
        ],
      );

      expect(content.signupFields, isEmpty);
    });

    test('short text has its label, help text and count', () {
      final company = register(fields: everyKind).signupField('company');

      expect(company.control, PlainControl.text);
      expect(company.role, FieldRole.text);
      expect(company.label, 'Company');
      expect(company.hint, 'Where you work');
      expect(
        company.count,
        CharacterCount(80, t(WordingKey.fieldsLimit, {'max': 80})),
      );
      expect(company.accessibilityHint, 'Where you work');
    });

    test('long text has several lines and the count', () {
      final about = register(fields: everyKind).signupField('about');

      expect(about.control, PlainControl.longText);
      expect(about.role, FieldRole.longText);
      expect(about.count?.max, 500);
    });

    test('a dropdown has its choices and the placeholder', () {
      final team = register(fields: everyKind).signupField('team');

      expect(
        team.control,
        DropdownControl(const [
          ChoiceOption('eng', 'Engineering'),
          ChoiceOption('ops', 'Operations'),
        ], t(WordingKey.fieldsChoose)),
      );
      expect(team.role, FieldRole.choice);
    });

    test("a dropdown reads the choices in the form's language where the text "
        'words them', () {
      final french = Words(
        FormFixtures.textWith(
          changes: {
            'signupFields.team.label': 'Équipe',
            'signupFields.team.choices.eng': 'Ingénierie',
          },
        ),
      );
      final team = draw(
        const RegisterPage(),
        flow: flow(
          config: config(fields: everyKind),
          words: french,
        ),
      ).signupField('team');

      expect(team.label, 'Équipe');
      expect(
        team.control,
        DropdownControl(const [
          ChoiceOption('eng', 'Ingénierie'),
          ChoiceOption('ops', 'Operations'),
        ], french.get(WordingKey.fieldsChoose)),
      );
    });

    test('a checkbox is named by its words without the link address', () {
      final terms = register(fields: everyKind).signupField('terms');

      expect(terms.control, PlainControl.checkbox);
      expect(terms.role, FieldRole.check);
      expect(terms.label, 'I accept the [terms](https://example.test/terms)');
      expect(terms.accessibilityLabel, 'I accept the terms');
    });

    test('a number states its range under it', () {
      final seats = register(fields: everyKind).signupField('seats');

      expect(seats.control, PlainControl.number);
      expect(seats.role, FieldRole.number);
      expect(
        seats.note,
        t(WordingKey.fieldsRangeBetween, {'min': '1', 'max': '50'}),
      );
    });

    test('the screen is the same empty or filled', () {
      const filled = FormFields(
        email: email,
        password: 'secret',
        firstName: 'Ada',
        lastName: 'Lovelace',
        profile: {
          'company': 'Analytical',
          'about': 'Notes',
          'team': 'eng',
          'seats': '3',
          'terms': FormFields.ticked,
        },
      );

      expect(
        register(fields: everyKind, typed: filled).sections,
        register(fields: everyKind).sections,
      );
    });

    test('submitting disables every control and Create account is busy', () {
      final content = register(
        fields: everyKind,
        activity: FormCommand.submitSignUp,
      );

      expect(content.signupFields.every((it) => it.disabled), isTrue);
      expect(content.fields.every((it) => it.disabled), isTrue);
      expect(content.button(FormCommand.submitSignUp).busy, isTrue);
    });

    test('only an optional field says so', () {
      final content = register(fields: everyKind);
      final company = content.signupField('company');
      final about = content.signupField('about');
      final last = content.signupFields.firstWhere(
        (it) => it.key == FieldName.lastName,
      );
      final optional = t(WordingKey.commonOptional);

      expect(company.required, isTrue);
      expect(company.optional, isNull);
      expect(company.accessibilityLabel, 'Company');
      expect(about.required, isFalse);
      expect(about.optional, optional);
      expect(about.accessibilityLabel, 'About, $optional');
      expect(last.optional, optional);
    });

    test('one error stands beside its field, which takes focus', () {
      final content = register(
        fields: everyKind,
        problems: FormFixtures.problems([('company', 'required')]),
      );
      final company = content.signupField('company');
      final required = t(WordingKey.fieldsRequired);

      expect(company.error, required);
      expect(company.accessibilityHint, '$required Where you work');
      expect(content.focus, const FieldFocus(ProfileField('company')));
      expect(content.blocks.whereType<ErrorSummaryBlock>(), isEmpty);
      expect(content.alert, isNull);
    });

    test('several errors stand beside their fields with the list first', () {
      final content = register(
        fields: everyKind,
        problems: FormFixtures.problems([
          ('first_name', 'required'),
          ('seats', 'too_high'),
          ('terms', 'required'),
          ('team', 'not_a_choice'),
        ]),
      );
      String? error(FieldKey key) =>
          content.signupFields.firstWhere((it) => it.key == key).error;

      expect(content.focus, const ErrorSummaryFocus());
      expect(
        content.blocks.first,
        ErrorSummaryBlock(t(WordingKey.fieldsSummary), [
          ErrorSummaryItem(
            t(WordingKey.registerFirstNameLabel),
            FieldName.firstName,
          ),
          const ErrorSummaryItem('Team', ProfileField('team')),
          const ErrorSummaryItem('Seats', ProfileField('seats')),
          const ErrorSummaryItem('I accept the terms', ProfileField('terms')),
        ]),
      );
      expect(error(FieldName.firstName), t(WordingKey.fieldsFirstNameRequired));
      expect(
        error(const ProfileField('seats')),
        t(WordingKey.fieldsNumberBetween, {'min': '1', 'max': '50'}),
      );
      expect(
        error(const ProfileField('terms')),
        t(WordingKey.fieldsRequiredCheck),
      );
      expect(error(const ProfileField('team')), t(WordingKey.fieldsNotAChoice));
      // The range is what the error says, so the line under the number is
      // not said twice.
      expect(content.signupField('seats').note, isNull);
    });

    test('an error for a field not drawn says the generic sentence', () {
      final content = register(
        problems: FormFixtures.problems([('nickname', 'required')]),
      );

      expect(
        content.alert,
        FormMessage(MessageTone.error, t(WordingKey.commonGenericError)),
      );
    });

    test('a password too short or breached is said in the alert', () {
      final words = Words(
        FormFixtures.textWith(
          refusals: {
            'auth.password_length': 'Too short.',
            'auth.password_breached': 'Found in a breach.',
          },
        ),
      );
      final shown = flow(words: words);

      for (final (code, said) in [
        ('auth.password_length', 'Too short.'),
        ('auth.password_breached', 'Found in a breach.'),
      ]) {
        final alert = shown.refusal(FormFixtures.refused(code));

        expect(alert, FormMessage(MessageTone.error, said));
        expect(
          draw(const RegisterPage(), flow: shown, alert: alert).alert,
          alert,
        );
      }
    });

    test('sign up unavailable says so with the way back', () {
      final shown = flow(config: config(signup: false));
      final state = shown.opening(CanopySignInStart.signUp);
      final content = screens(flow: shown).describe(state);

      expect(state, const SignInState(RegisterPage(unavailable: true)));
      expect(
        content.alert,
        FormMessage(MessageTone.error, t(WordingKey.registerUnavailable)),
      );
      expect(content.fields, isEmpty);
      expect(content.actions, [FormCommand.openSignIn]);
    });

    test('social providers stand above the fields', () {
      final shown = flow(
        config: config(
          providers: [
            {'slug': 'google', 'kind': 'google', 'display_name': 'Google'},
          ],
        ),
      );
      final content = draw(const RegisterPage(), flow: shown);
      final providers = content.sections.first.single as ProvidersBlock;

      expect(providers.buttons.map((it) => it.action), [
        const SignInWithProvider('google'),
      ]);
      expect(content.sections[1], [DividerBlock(t(WordingKey.loginOr))]);
    });
  });

  group('confirm the email', () {
    const verifyFirst = VerifyFirstPage(email, VerifyReason.signUp);

    test('names the address and takes the code', () {
      final shown = flow();
      final content = draw(verifyFirst, flow: shown);
      final body = shown.config.authLinksBaseUrl != null
          ? WordingKey.formVerifyCodeAndLinkBody
          : WordingKey.formVerifyCodeBody;

      expect(content.heading, t(WordingKey.formVerifySignUpHeading));
      expect(content.subtitle, t(body, {'email': email}));
      expect(content.subtitle, contains(email));
      expect(content.field(FieldName.code).role, FieldRole.oneTimeCode);
      expect(content.focus, const FieldFocus(FieldName.code));
      expect(
        content.button(FormCommand.verifyEmailCode).label,
        t(WordingKey.formVerifyVerify),
      );
      expect(
        content.button(FormCommand.resendVerificationCode).style,
        FormButtonStyle.secondary,
      );
    });

    test("with a link to the customer's site says the email holds both", () {
      final linked = FormFixtures.config({
        ...FormFixtures.everyWay,
        'auth_links_base_url': 'https://example.test/auth',
      });
      final content = draw(verifyFirst, flow: flow(config: linked));

      expect(
        content.subtitle,
        t(WordingKey.formVerifyCodeAndLinkBody, {'email': email}),
      );
    });

    test('after signing in has its own heading', () {
      final content = draw(const VerifyFirstPage(email, VerifyReason.signIn));

      expect(content.heading, t(WordingKey.formVerifySignInHeading));
    });

    test('shows a wrong code or a code sent again in the alert', () {
      final wrong = FormMessage(
        MessageTone.error,
        t(WordingKey.formVerifyCodeInvalid),
      );
      final sent = FormMessage(
        MessageTone.success,
        '${t(WordingKey.formVerifyCodeResent, {'email': email})} '
        '${t(WordingKey.deliveryTip)}',
      );

      expect(draw(verifyFirst, alert: wrong).alert, wrong);
      expect(draw(verifyFirst, alert: sent).alert, sent);
    });

    test('a confirmed email signs in with the success message', () {
      final shown = flow();
      final success = FormMessage(
        MessageTone.success,
        t(WordingKey.verifyEmailSuccess),
      );
      final content = draw(
        LoginPage(shown.openingView()),
        flow: shown,
        alert: success,
      );

      expect(content.alert, success);
    });

    test('a verification link waits for a press then says it is verified', () {
      final waiting = draw(const VerifyEmailPage('t'));
      final verified = draw(const VerifyEmailPage('t', VerifyOutcome.verified));
      final already = draw(const VerifyEmailPage('t', VerifyOutcome.already));

      expect(waiting.focus, const ButtonFocus(FormCommand.verifyEmailLink));
      expect(
        waiting.button(FormCommand.verifyEmailLink).label,
        t(WordingKey.verifyEmailVerify),
      );
      expect(verified.heading, t(WordingKey.verifyEmailSuccessTitle));
      expect(verified.actions, [FormCommand.openSignIn]);
      expect(already.heading, t(WordingKey.verifyEmailAlreadyVerifiedTitle));
      expect(already.actions, [FormCommand.openSignIn]);
    });

    test('an expired or replaced link offers a fresh one in one press', () {
      for (final (outcome, title, icon) in [
        (
          VerifyOutcome.expired,
          WordingKey.verifyEmailRefusedExpiredTitle,
          FormIcon.clock,
        ),
        (
          VerifyOutcome.replaced,
          WordingKey.verifyEmailRefusedReplacedTitle,
          FormIcon.mail,
        ),
      ]) {
        final content = draw(VerifyEmailPage('t', outcome));

        expect(content.heading, t(title));
        expect(content.mark, ScreenMark(icon, MarkTone.quiet));
        expect(
          content.button(FormCommand.resendVerificationLink).label,
          t(WordingKey.verifyEmailResendButton),
        );
      }
    });

    test('a link not valid offers only signing in', () {
      final content = draw(const VerifyEmailPage('', VerifyOutcome.invalid));

      expect(content.heading, t(WordingKey.verifyEmailRefusedInvalidTitle));
      expect(content.buttons, isEmpty);
      expect(content.actions, [FormCommand.openSignIn]);
    });

    test('a fresh link sent says so with nothing to press', () {
      final content = draw(const VerifyEmailPage('t', VerifyOutcome.resent));

      expect(content.heading, t(WordingKey.verifyEmailResentTitle));
      expect(content.mark, const ScreenMark(FormIcon.mail));
      expect(content.blocks, isEmpty);
    });
  });

  group('finish the profile', () {
    test('asks only the fields owed, with Continue and Sign out', () {
      final content = finishProfile([
        own('company', 'short_text', required: true),
      ]);
      final who = content.blocks.whereType<WhoLineBlock>().single;
      final app = flow().config.productDisplayName;

      expect(content.heading, t(WordingKey.profileTitle));
      expect(content.subtitle, t(WordingKey.profileSubtitleOne, {'app': app}));
      expect(content.signupFields.map((it) => it.key), [
        const ProfileField('company'),
      ]);
      expect(content.fields, isEmpty);
      expect(content.focus, const FieldFocus(ProfileField('company')));
      expect(
        content.button(FormCommand.completeProfile).label,
        t(WordingKey.acceptInviteContinue),
      );
      expect(who.text, t(WordingKey.profileSignedInAs, {'email': email}));
      expect(who.link?.action, FormCommand.signOutOfProfile);
      expect(content.sections.last, [who]);
    });

    test('with several fields says so', () {
      final content = finishProfile([
        {'key': 'first_name', 'type': 'built_in', 'required': true},
        own('company', 'short_text', required: true),
      ]);

      expect(
        content.subtitle,
        t(WordingKey.profileSubtitleMany, {
          'app': flow().config.productDisplayName,
        }),
      );
      expect(content.focus, const FieldFocus(FieldName.firstName));
    });

    test('shows the steps this sign-in took', () {
      final direct = finishProfile([
        own('company', 'short_text', required: true),
      ]).progress!;
      final verified = finishProfile([
        own('company', 'short_text', required: true),
      ], verify: true).progress!;

      expect(direct.steps.map((it) => it.title), [
        t(WordingKey.commonSignIn),
        t(WordingKey.profileStepLabel),
      ]);
      expect(direct.steps.map((it) => it.status), [
        ProgressStatus.done,
        ProgressStatus.current,
      ]);
      expect(verified.steps.map((it) => it.title), [
        t(WordingKey.commonSignIn),
        t(WordingKey.mfaEnrollVerifyStep),
        t(WordingKey.profileStepLabel),
      ]);
    });

    test('shows a refusal beside its field', () {
      final content = finishProfile([
        own('company', 'short_text', required: true),
      ], problems: FormFixtures.problems([('company', 'required')]));

      expect(
        content.signupField('company').error,
        t(WordingKey.fieldsRequired),
      );
      expect(content.alert, isNull);
    });
  });

  group('signed in and offline', () {
    test('signed in says who, with the success mark', () {
      final content = draw(const SignedInPage(identity));

      expect(
        content.heading,
        t(WordingKey.profileSignedInAs, {'email': email}),
      );
      expect(
        content.mark,
        const ScreenMark(FormIcon.success, MarkTone.success),
      );
      expect(content.blocks, isEmpty);
    });

    test('no connection is said in the alert on every screen', () {
      final shown = flow();
      final alert = shown.refusal(
        const CanopyUnreachableException(
          url: '/v1/identity/auth/login',
          reason: 'offline',
        ),
      );

      expect(
        alert,
        FormMessage(MessageTone.error, t(WordingKey.commonOffline)),
      );

      for (final page in const [
        RegisterPage(),
        ForgotPasswordPage(),
        VerifyFirstPage(email, VerifyReason.signIn),
        ResetPasswordCodePage(email),
        ResetPasswordPage('t'),
        VerifyEmailPage('t'),
      ]) {
        expect(draw(page, flow: shown, alert: alert).alert, alert);
      }
    });

    test('Cancel is drawn on these screens when the app asked for it', () {
      final shown = flow();
      const state = SignInState(RegisterPage());

      expect(
        FormFixtures.screens(
          flow: shown,
          showsCancel: true,
        ).describe(state).cancel?.label,
        t(WordingKey.commonCancel),
      );
      expect(FormFixtures.screens(flow: shown).describe(state).cancel, isNull);
    });
  });
}
