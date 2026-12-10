import 'package:canopy_flutter/src/form/accept_invite_screen.dart';
import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/formats.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/sign_up_screens.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';

// The invitation screen, state by state: every refusal, every way an
// invitation is accepted, and what accepting did.

/// The moment the screens are drawn at, so a start date is to come or past.
final DateTime now = DateTime.fromMillisecondsSinceEpoch(
  1800000000000,
  isUtc: true,
);
const String later = '2030-01-01T00:00:00.000Z';
const String earlier = '2020-01-01T00:00:00.000Z';
const String invitee = 'grace@example.test';
final Words words = FormFixtures.words;

String t(WordingKey key, [Map<String, String> vars = const {}]) => words.get(
  key,
  {for (final MapEntry(:key, :value) in vars.entries) key: WordValue.of(value)},
);

final SignInFlow flow = FormFixtures.flow(
  config: FormFixtures.config(),
  platform: const FormPlatform(passkeys: false, webAuthn: true),
);

ScreenContent draw(
  AcceptInvitePage page, {
  FormMessage? alert,
  String? signedIn,
  FormAction? activity,
}) => Screens(
  flow,
  const FormFields(),
  activity: activity == null ? null : Activity(activity),
  signedInEmail: signedIn,
  now: now,
).describe(SignInState(page, alert: alert));

AcceptInvitePage page([
  Map<String, Object?> fields = const {},
  AcceptInvitePage Function(AcceptInvitePage page)? edit,
]) {
  final page = AcceptInvitePage(
    'invite',
    invite: FormFixtures.invitation(fields),
  );

  return edit == null ? page : edit(page);
}

/// An invitation for someone who holds an account, into an organization.
Map<String, Object?> joining(
  String intent, [
  Map<String, Object?> more = const {},
]) => {
  'intent': intent,
  'organization_name': 'Initrode',
  'role_name': 'Member',
  'proof_methods': ['password', 'session'],
  'signup_fields': null,
  ...more,
};

String date(String value) =>
    ValueFormats(words.text.language).inviteDate(value);

extension on ScreenContent {
  List<FieldBlock> get fields => blocks.whereType<FieldBlock>().toList();

  List<ButtonBlock> get buttons => blocks.whereType<ButtonBlock>().toList();

  List<LinkBlock> get links => [
    for (final block in blocks.whereType<LinksBlock>()) ...block.links,
  ];

  List<WhoLineBlock> get whoLines => blocks.whereType<WhoLineBlock>().toList();

  SummaryBlock? get summary => blocks.whereType<SummaryBlock>().firstOrNull;

  List<FieldKey> get keys => [
    for (final block in blocks)
      if (block case SignupFieldBlock(:final key) || FieldBlock(:final key))
        key,
  ];
}

ScreenContent accepted([Map<String, Object?> fields = const {}]) => draw(
  page(const {}, (it) => it.copyWith(accepted: FormFixtures.accepted(fields))),
);

void main() {
  group('refused', () {
    test('each refusal is said in its own words, with its mark', () {
      for (final (refusal, title, body) in [
        (
          InviteRefusal.invalid,
          WordingKey.acceptInviteInvalidTitle,
          WordingKey.acceptInviteInvalidBody,
        ),
        (
          InviteRefusal.expired,
          WordingKey.acceptInviteExpiredTitle,
          WordingKey.acceptInviteExpiredBody,
        ),
        (
          InviteRefusal.revoked,
          WordingKey.acceptInviteRevokedTitle,
          WordingKey.acceptInviteRevokedBody,
        ),
        (
          InviteRefusal.superseded,
          WordingKey.acceptInviteSupersededTitle,
          WordingKey.acceptInviteSupersededBody,
        ),
        (
          InviteRefusal.unavailable,
          WordingKey.acceptInviteUnavailableTitle,
          WordingKey.acceptInviteUnavailableBody,
        ),
        (
          InviteRefusal.inactive,
          WordingKey.acceptInviteUnavailableTitle,
          WordingKey.acceptInviteInactiveBody,
        ),
      ]) {
        final content = draw(AcceptInvitePage('invite', refusal: refusal));

        expect(content.heading, t(title));
        expect(content.subtitle, t(body));
        expect(content.mark, inviteRefusalMark(refusal));
        expect(content.blocks, isEmpty);
      }
    });

    test('the marks are a clock for time, a letter for a newer one and a lock '
        'for the rest', () {
      const quiet = MarkTone.quiet;

      expect(
        inviteRefusalMark(InviteRefusal.expired),
        const ScreenMark(FormIcon.clock, quiet),
      );
      expect(
        inviteRefusalMark(InviteRefusal.windowEnded),
        const ScreenMark(FormIcon.clock, quiet),
      );
      expect(
        inviteRefusalMark(InviteRefusal.superseded),
        const ScreenMark(FormIcon.mail, quiet),
      );
      expect(
        inviteRefusalMark(InviteRefusal.accepted),
        const ScreenMark(FormIcon.success, MarkTone.success),
      );

      for (final refusal in [
        InviteRefusal.invalid,
        InviteRefusal.revoked,
        InviteRefusal.unavailable,
        InviteRefusal.inactive,
      ]) {
        expect(
          inviteRefusalMark(refusal),
          const ScreenMark(FormIcon.lock, quiet),
        );
      }
    });

    test('already accepted says so, with Sign in', () {
      final content = draw(
        const AcceptInvitePage('invite', refusal: InviteRefusal.accepted),
      );

      expect(content.heading, t(WordingKey.acceptInviteAcceptedTitle));
      expect(content.links.map((it) => it.action), [
        FormCommand.signInFromInvitation,
      ]);
      expect(content.links.first.label, t(WordingKey.commonSignIn));
    });

    test('a window ended names the day it ended', () {
      final content = draw(
        const AcceptInvitePage(
          'invite',
          refusal: InviteRefusal.windowEnded,
          endedAt: earlier,
        ),
      );

      expect(date(earlier), '1 January 2020');
      expect(content.heading, t(WordingKey.acceptInviteWindowEndedTitle));
      expect(
        content.subtitle,
        t(WordingKey.acceptInviteWindowEndedBody, {'date': '1 January 2020'}),
      );
    });

    test('a window ended with no day named says the access is unavailable', () {
      final content = draw(
        const AcceptInvitePage('invite', refusal: InviteRefusal.windowEnded),
      );

      expect(content.subtitle, t(WordingKey.acceptInviteUnavailableBody));
    });

    test('no invitation and no reason is not valid', () {
      expect(
        draw(const AcceptInvitePage('')).heading,
        t(WordingKey.acceptInviteInvalidTitle),
      );
    });
  });

  group('a new person', () {
    test('activating asks the names, shows the address and takes the password '
        'twice', () {
      final content = draw(page());
      final email = content.fields.firstWhere(
        (it) => it.key == FieldName.email,
      );
      final confirm = content.fields.firstWhere(
        (it) => it.key == FieldName.confirmPassword,
      );
      final screens = FormFixtures.screens(flow: flow);

      expect(content.heading, t(WordingKey.acceptInviteTitle));
      expect(content.subtitle, t(WordingKey.acceptInviteSubtitleActivate));
      expect(
        content.context,
        t(WordingKey.acceptInviteInvitedTo, {'app': 'Analytical Engine'}),
      );
      expect(content.keys, [
        FieldName.firstName,
        FieldName.lastName,
        FieldName.email,
        FieldName.password,
        FieldName.confirmPassword,
      ]);
      expect(email.readOnly, isTrue);
      expect(
        confirm.note,
        words.get(WordingKey.acceptInvitePolicyHint, screens.policy()),
      );
      expect(content.focus, const FieldFocus(FieldName.firstName));
      expect(content.buttons.map((it) => it.action), [
        FormCommand.acceptInvitation,
      ]);
      expect(content.buttons.first.label, t(WordingKey.acceptInviteSubmit));
      expect(content.summary, isNull);
    });

    test("activating asks the customer's fields where the list places them, "
        'with the passwords last', () {
      final content = draw(
        page({
          'signup_fields': [
            {'key': 'first_name', 'type': 'built_in', 'required': true},
            {'key': 'email', 'type': 'built_in', 'required': true},
            {
              'key': 'company',
              'type': 'short_text',
              'required': true,
              'label': 'Company',
              'person_can_see': true,
              'person_can_edit': true,
            },
          ],
        }),
      );

      expect(content.keys, [
        FieldName.firstName,
        FieldName.email,
        const ProfileField('company'),
        FieldName.password,
        FieldName.confirmPassword,
      ]);
    });

    test(
      'activating with fields refused puts the list first and focuses it',
      () {
        final content = draw(
          page(
            {
              'signup_fields': [
                {'key': 'first_name', 'type': 'built_in', 'required': true},
                {'key': 'email', 'type': 'built_in', 'required': true},
                {
                  'key': 'company',
                  'type': 'short_text',
                  'required': true,
                  'label': 'Company',
                  'person_can_see': true,
                  'person_can_edit': true,
                },
                {'key': 'password', 'type': 'built_in', 'required': true},
              ],
            },
            (it) => it.copyWith(
              problems: FormFixtures.problems([
                ('first_name', 'required'),
                ('company', 'required'),
              ]),
            ),
          ),
        );

        expect(content.focus, const ErrorSummaryFocus());
        expect(content.blocks.first, isA<ErrorSummaryBlock>());
      },
    );

    test('activating with a refusal naming no field drawn says the general '
        'sentence', () {
      final content = draw(
        page(
          const {},
          (it) => it.copyWith(
            problems: FormFixtures.problems([('nickname', 'required')]),
          ),
        ),
      );

      expect(
        content.alert,
        FormMessage(MessageTone.error, t(WordingKey.commonGenericError)),
      );
    });

    test(
      'activating with passwords not the same marks and focuses the second',
      () {
        final alert = FormMessage(
          MessageTone.error,
          t(WordingKey.acceptInviteMismatch),
        );
        final content = draw(
          page(
            const {},
            (it) => it.copyWith(errorField: PasswordField.confirmPassword),
          ),
          alert: alert,
        );

        expect(
          content.fields
              .firstWhere((it) => it.key == FieldName.confirmPassword)
              .error,
          t(WordingKey.acceptInviteEnterSameTwice),
        );
        expect(content.focus, const FieldFocus(FieldName.confirmPassword));
        expect(content.alert, alert);
      },
    );

    test('activating with the password refused asks for a different one', () {
      final content = draw(
        page(const {}, (it) => it.copyWith(errorField: PasswordField.password)),
      );

      expect(
        content.fields.firstWhere((it) => it.key == FieldName.password).error,
        t(WordingKey.acceptInviteChooseDifferent),
      );
      expect(content.focus, const FieldFocus(FieldName.password));
    });

    test(
      'activating into an organization puts the summary above the fields',
      () {
        final content = draw(
          page({'organization_name': 'Initrode', 'role_name': 'Member'}),
        );

        expect(content.summary?.items.map((it) => it.term), [
          t(WordingKey.acceptInviteSummaryOrganization),
          t(WordingKey.acceptInviteSummaryAccess),
          t(WordingKey.acceptInviteSummaryFrom),
        ]);
        expect(
          content.blocks.indexWhere((it) => it is SummaryBlock),
          lessThan(content.blocks.indexWhere((it) => it is FieldBlock)),
        );
      },
    );

    test('Accept pressed is busy, with nothing else pressable', () {
      final content = draw(page(), activity: FormCommand.acceptInvitation);

      expect(content.buttons.first.busy, isTrue);
      expect(content.fields.every((it) => it.disabled), isTrue);
      expect(
        content.blocks.whereType<SignupFieldBlock>().every((it) => it.disabled),
        isTrue,
      );
    });
  });

  group('a password reset', () {
    test('asks the password twice, with its own heading and button', () {
      final content = draw(page({'intent': 'password_reset'}));

      expect(content.heading, t(WordingKey.acceptInviteResetTitle));
      expect(content.subtitle, t(WordingKey.acceptInviteSubtitlePasswordReset));
      expect(content.context, isNull);
      expect(content.keys, [FieldName.password, FieldName.confirmPassword]);
      expect(content.focus, const FieldFocus(FieldName.password));
      expect(
        content.buttons.first.label,
        t(WordingKey.acceptInviteResetSubmit),
      );
    });
  });

  group('someone who holds an account', () {
    test('granting while signed in as the invitee asks nothing and shows who '
        'and consent', () {
      final content = draw(
        page(joining('grant', {'signed_in_as_invitee': true})),
      );

      expect(
        content.subtitle,
        t(WordingKey.acceptInviteSubtitleGrantSession, {'email': invitee}),
      );
      expect(content.fields.map((it) => it.key), [FieldName.email]);
      expect(content.whoLines, [
        WhoLineBlock(
          t(WordingKey.acceptInviteSignedInAs, {'email': invitee}),
          FormIcon.user,
          ok: true,
        ),
      ]);
      expect(
        content.blocks,
        contains(
          ConsentBlock(t(WordingKey.acceptInviteConsent, {'org': 'Initrode'})),
        ),
      );
      expect(content.buttons.map((it) => it.action), [
        FormCommand.acceptInvitation,
      ]);
    });

    test('granting while signed in as someone else shows who, Sign out and the '
        'password instead', () {
      final content = draw(
        page(joining('grant', {'signed_in_as_invitee': false})),
        signedIn: 'ada@example.test',
      );
      final signOut = content.buttons.single;

      expect(content.subtitle, t(WordingKey.acceptInviteSubtitleGrant));
      expect(
        content.whoLines.first.text,
        t(WordingKey.acceptInviteSignedInAsOther, {
          'signedIn': 'ada@example.test',
          'email': invitee,
        }),
      );
      expect(signOut.action, FormCommand.signOutForInvitation);
      expect(signOut.icon, FormIcon.signOut);
      expect(signOut.style, FormButtonStyle.secondary);
      expect(content.links.map((it) => it.action), [
        FormCommand.useInvitePassword,
      ]);
      expect(content.fields, isEmpty);
    });

    test('granting while signed in as someone the client cannot name draws no '
        'line saying who', () {
      final content = draw(
        page(joining('grant', {'signed_in_as_invitee': false})),
      );

      expect(content.whoLines, isEmpty);
    });

    test('granting while signed in as someone else, with no password taken, '
        'says sign out then reopen', () {
      final content = draw(
        page(
          joining('grant', {
            'signed_in_as_invitee': false,
            'proof_methods': ['session'],
          }),
        ),
        signedIn: 'ada@example.test',
      );

      expect(
        content.blocks.last,
        ParagraphBlock(
          t(WordingKey.acceptInviteSignOutThenReopen, {'email': invitee}),
        ),
      );
      expect(content.links, isEmpty);
    });

    test('granting while signed out, with no password taken, asks to sign in '
        'first, naming single sign-on', () {
      final content = draw(
        page(
          joining('grant', {
            'proof_methods': ['session'],
            'requires_sso': true,
          }),
        ),
      );

      expect(content.whoLines, [
        WhoLineBlock(
          t(WordingKey.acceptInviteSignInRequiredSso, {'org': 'Initrode'}),
          FormIcon.sso,
          ok: false,
        ),
      ]);
      expect(content.buttons.map((it) => it.action), [
        FormCommand.signInFromInvitation,
      ]);
      expect(
        content.buttons.first.label,
        t(WordingKey.acceptInviteSignInToAccept),
      );
      expect(
        content.blocks.last,
        ParagraphBlock(t(WordingKey.acceptInviteSignInThenReopen)),
      );
      expect(content.fields, isEmpty);
    });

    test('adding to the app while signed out, with no password taken, asks to '
        'sign in first', () {
      final content = draw(
        page(
          joining('add_to_app', {
            'proof_methods': ['session'],
          }),
        ),
      );

      expect(
        content.whoLines.first.text,
        t(WordingKey.acceptInviteSignInRequired),
      );
      expect(content.blocks.whereType<ConsentBlock>(), isEmpty);
    });

    test("granting while signed out asks the person's own password, with its "
        'hint and consent', () {
      final content = draw(page(joining('grant')));
      final password = content.fields.firstWhere(
        (it) => it.key == FieldName.password,
      );

      expect(password.role, FieldRole.currentPassword);
      expect(password.note, t(WordingKey.acceptInviteExistingPasswordHint));
      expect(content.focus, const FieldFocus(FieldName.password));
      expect(
        content.blocks,
        contains(
          ConsentBlock(t(WordingKey.acceptInviteConsent, {'org': 'Initrode'})),
        ),
      );
    });

    test(
      'adding to the app while signed out asks the password with no hint and '
      'its own subtitle',
      () {
        final content = draw(
          page(joining('add_to_app', {'organization_name': null})),
        );
        final password = content.fields.firstWhere(
          (it) => it.key == FieldName.password,
        );

        expect(content.subtitle, t(WordingKey.acceptInviteSubtitleAddToApp));
        expect(password.note, isNull);
        expect(content.summary, isNull);
      },
    );

    test('a password refused asks to check it', () {
      final content = draw(
        page(
          joining('grant'),
          (it) => it.copyWith(errorField: PasswordField.password),
        ),
      );

      expect(
        content.fields.firstWhere((it) => it.key == FieldName.password).error,
        t(WordingKey.acceptInviteCheckPassword),
      );
    });

    test('using the password instead draws the password form despite the '
        'session', () {
      final content = draw(
        page(
          joining('grant', {'signed_in_as_invitee': false}),
          (it) => it.copyWith(preferPassword: true),
        ),
        signedIn: 'ada@example.test',
      );

      expect(content.fields.map((it) => it.key), [
        FieldName.email,
        FieldName.password,
      ]);
    });

    test('the summary names the organization, access, window and sender', () {
      final content = draw(
        page(
          joining('grant', {
            'node_name': 'EU Office',
            'effective_from': later,
            'effective_to': later,
            'inviter_name': 'Ada Lovelace',
          }),
        ),
      );

      expect(content.summary?.items.map((it) => it.value), [
        'Initrode',
        t(WordingKey.acceptInviteAccessAt, {
          'role': 'Member',
          'place': 'EU Office',
        }),
        '${t(WordingKey.acceptInviteStarts, {'date': date(later)})} · '
            '${t(WordingKey.acceptInviteEnds, {'date': date(later)})}',
        'Ada Lovelace',
      ]);
    });

    test('the summary says no start already past, and the plain access with no '
        'role', () {
      final content = draw(
        page(
          joining('grant', {
            'role_name': null,
            'effective_from': earlier,
            'inviter_name': null,
          }),
        ),
      );

      expect(content.summary?.items.map((it) => it.value), [
        'Initrode',
        t(WordingKey.acceptInviteAccessNoRole),
      ]);
    });
  });

  group('accepted', () {
    test('is done, with Sign in', () {
      final content = accepted();

      expect(content.heading, t(WordingKey.acceptInviteTitle));
      expect(
        content.alert,
        FormMessage(MessageTone.success, t(WordingKey.acceptInviteSuccess)),
      );
      expect(content.links.map((it) => it.action), [
        FormCommand.signInFromInvitation,
      ]);
    });

    test('a password reset has its own heading', () {
      expect(
        accepted({'intent': 'password_reset'}).heading,
        t(WordingKey.acceptInviteResetTitle),
      );
    });

    test('into no application leaves nowhere to sign in yet', () {
      final content = accepted({'app_name': null});

      expect(
        content.alert,
        FormMessage(
          MessageTone.success,
          t(WordingKey.acceptInviteSuccessDirectoryOnly),
        ),
      );
      expect(content.blocks, isEmpty);
    });

    test('already a member says the access added, with Continue', () {
      final content = accepted({
        'intent': 'grant',
        'organization_name': 'Initrode',
        'role_name': 'Member',
        'already_member': true,
      });
      final access = t(WordingKey.acceptInviteAccessAt, {
        'role': 'Member',
        'place': 'Initrode',
      });

      expect(
        content.heading,
        t(WordingKey.acceptInviteAlreadyMemberTitle, {'org': 'Initrode'}),
      );
      expect(
        content.subtitle,
        t(WordingKey.acceptInviteAlreadyMemberAccess, {'access': access}),
      );
      expect(
        content.mark,
        const ScreenMark(FormIcon.success, MarkTone.success),
      );
      expect(content.buttons.map((it) => it.action), [
        FormCommand.signInFromInvitation,
      ]);
      expect(content.buttons.first.label, t(WordingKey.acceptInviteContinue));
    });

    test('already a member with no role has no access line', () {
      final content = accepted({
        'organization_name': 'Initrode',
        'already_member': true,
      });

      expect(content.subtitle, isNull);
    });

    test('by a grant says the access and other organizations unchanged', () {
      final content = accepted({
        'intent': 'grant',
        'organization_name': 'Initrode',
        'role_name': 'Member',
      });
      final access = t(WordingKey.acceptInviteAccessAt, {
        'role': 'Member',
        'place': 'Initrode',
      });

      expect(
        content.heading,
        t(WordingKey.acceptInviteJoinedTitle, {'org': 'Initrode'}),
      );
      expect(
        content.subtitle,
        '${t(WordingKey.acceptInviteJoinedAccess, {'access': access})} '
        '${t(WordingKey.acceptInviteJoinedOthersUnchanged)}',
      );
    });

    test('with access to come names the day it starts', () {
      final content = accepted({
        'intent': 'add_to_app',
        'organization_name': 'Initrode',
        'role_name': 'Member',
        'effective_from': later,
      });
      final access = t(WordingKey.acceptInviteAccessAt, {
        'role': 'Member',
        'place': 'Initrode',
      });

      expect(
        content.subtitle,
        t(WordingKey.acceptInviteJoinedStarts, {
          'access': access,
          'date': date(later),
        }),
      );
    });
  });
}
