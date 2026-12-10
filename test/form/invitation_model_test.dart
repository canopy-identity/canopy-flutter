import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_phase.dart';
import 'package:canopy_flutter/src/form/form_state.dart';
import 'package:canopy_flutter/src/form/link_parts.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';
import '../support/form_models.dart';

// What the model does with an invitation link: reading it, accepting it every
// way, and following the client's session while the form is shown, and no
// longer.
void main() {
  final link = FormModels.link(LinkParts.acceptInvite, 'invite');
  const password = 'Analytical-Engine-1843';

  CanopyDirectSessionSnapshot signedIn(String email) =>
      FormFixtures.snapshot(CanopySessionStatus.signedIn, email: email);

  CanopyInvitationInfo grant([Map<String, Object?> change = const {}]) =>
      FormFixtures.invitation({
        'intent': 'grant',
        'organization_name': 'Initrode',
        'role_name': 'Member',
        'proof_methods': ['password', 'session'],
        'signup_fields': null,
        ...change,
      });

  // A form opened on the invitation link, with [invitation] to read.
  Future<SignInModel> opened(
    FakeCalls calls, {
    CanopyInvitationInfo? invitation,
    bool keepReader = false,
    CanopySignInStart? start,
  }) async {
    final invite =
        invitation ?? (keepReader ? null : FormFixtures.invitation());

    if (invite != null) {
      calls.invitation = (_) async => invite;
    }

    final model = FormModels.model(calls, start: start ?? link);

    await model.load();
    await model.followingSettled();
    await settle();

    return model;
  }

  AcceptInvitePage? page(SignInModel model) => switch (model.state?.page) {
    final AcceptInvitePage page => page,
    _ => null,
  };

  int reads(FakeCalls calls) =>
      calls.made.where((it) => it.startsWith('getInvitation(')).length;

  List<String> acceptances(FakeCalls calls) =>
      calls.made.where((it) => it.startsWith('acceptInvitation(')).toList();

  void typePasswords(SignInModel model, {String second = password}) {
    model
      ..edit(FieldName.password, password)
      ..edit(FieldName.confirmPassword, second);
  }

  group('reading', () {
    test(
      'read on opening, with who was signed in and the names filled in',
      () async {
        final calls = FakeCalls();
        final invite = FormFixtures.invitation();
        final model = await opened(calls, invitation: invite);

        expect(
          model.state,
          SignInState(AcceptInvitePage('invite', invite: invite)),
        );
        expect(reads(calls), 1);
        expect(model.fields.firstName, 'Grace');
        expect(model.fields.lastName, 'Hopper');
      },
    );

    test(
      'the read-only email holds the invited address for every intent',
      () async {
        expect((await opened(FakeCalls())).fields.email, 'grace@example.test');

        final forGrant = grant({'email': 'ada@example.test'});
        final forApp = grant({
          'intent': 'add_to_app',
          'email': 'alan@example.test',
        });

        for (final invite in [forGrant, forApp]) {
          expect(
            (await opened(FakeCalls(), invitation: invite)).fields.email,
            invite.email,
          );
        }
      },
    );

    test(
      "a re-read for another invitation shows that invitation's address",
      () async {
        final calls = FakeCalls()
          ..snapshotNow = signedIn('someone@example.test');
        final model = await opened(
          calls,
          invitation: grant({'signed_in_as_invitee': false}),
        );

        expect(model.fields.email, 'grace@example.test');

        calls.invitation = (_) async => grant({'email': 'ada@example.test'});
        await model.run(FormCommand.signOutForInvitation);

        expect(reads(calls), 2);
        expect(model.fields.email, 'ada@example.test');
      },
    );

    test('while the session is still restored, the read waits for it and is '
        'made as its person', () async {
      final calls = FakeCalls()
        ..invitation = ((_) async => grant())
        ..snapshotNow = FormFixtures.snapshot(CanopySessionStatus.loading);
      final model = FormModels.model(calls, start: link);
      final loading = model.load();

      await settle();

      expect(calls.sessionChanges.hasListener, isTrue);
      expect(reads(calls), 0);

      calls.changeSession(signedIn('ada@example.test'));
      await loading;
      await model.followingSettled();
      await settle();

      expect(page(model)?.readAs, 'ada@example.test');
      expect(reads(calls), 1);
      expect(calls.sessionChanges.hasListener, isFalse);
    });

    test('a restore that never settles is waited for only so long', () {
      fakeAsync((async) {
        final calls = FakeCalls()
          ..snapshotNow = FormFixtures.snapshot(CanopySessionStatus.loading);
        final model = FormModels.model(calls, start: link);

        model.load().ignore();
        async.elapse(
          SignInModel.sessionSettle - const Duration(milliseconds: 1),
        );

        expect(reads(calls), 0);

        async
          ..elapse(const Duration(milliseconds: 2))
          ..flushMicrotasks();

        expect(reads(calls), 1);
        expect(page(model)?.readAs, isNull);
        expect(calls.sessionChanges.hasListener, isFalse);
      });
    });

    test(
      'with the session settled, it is read at once, no restore waited for',
      () {
        fakeAsync((async) {
          final calls = FakeCalls()
            ..invitation = ((_) async => FormFixtures.invitation());
          final model = FormModels.model(calls, start: link);

          model.load().ignore();
          async.flushMicrotasks();

          expect(reads(calls), 1);
          expect(async.elapsed, Duration.zero);
          expect(async.pendingTimers, isEmpty);
        });
      },
    );

    test(
      'an invitation link with no token is not valid, nothing asked',
      () async {
        final calls = FakeCalls();
        final model = await opened(
          calls,
          keepReader: true,
          start: FormModels.link(LinkParts.acceptInvite),
        );

        expect(page(model)?.refusal, InviteRefusal.invalid);
        expect(reads(calls), 0);
      },
    );

    test(
      'an invitation refused on reading says why, any other refusal not valid',
      () async {
        for (final (code, refusal) in [
          ('invite.expired', InviteRefusal.expired),
          ('invite.superseded', InviteRefusal.superseded),
          ('invite.identity_inactive', InviteRefusal.inactive),
          ('request.rate_limited', InviteRefusal.invalid),
        ]) {
          final calls = FakeCalls()
            ..invitation = ((_) async => throw FormFixtures.refused(code));
          final model = await opened(calls, keepReader: true);

          expect(
            page(model),
            AcceptInvitePage('invite', refusal: refusal),
            reason: code,
          );
        }
      },
    );

    test(
      'an invitation whose window ended says the day, from the refusal',
      () async {
        final calls = FakeCalls()
          ..invitation = ((_) async => throw FormFixtures.refused(
            'invite.window_ended',
            effectiveTo: '2020-01-01T00:00:00.000Z',
          ));
        final model = await opened(calls, keepReader: true);

        expect(page(model)?.refusal, InviteRefusal.windowEnded);
        expect(page(model)?.endedAt, '2020-01-01T00:00:00.000Z');
      },
    );

    test(
      "an invitation that could not be read at all is the form's failure",
      () async {
        final calls = FakeCalls()
          ..invitation = ((_) async => throw const CanopyUnreachableException(
            url: 'https://example.test',
            reason: 'offline',
          ));
        final model = await opened(calls, keepReader: true);

        expect(model.phase, isA<FormFailed>());
      },
    );
  });

  group('a new person', () {
    test('activate sends the names and the password, then accepted', () async {
      final calls = FakeCalls();
      final model = await opened(calls);

      typePasswords(model);
      await model.run(FormCommand.acceptInvitation);

      expect(acceptances(calls), [
        'acceptInvitation(invite, Grace, Hopper, true, en)',
      ]);
      expect(calls.answers, isNull);
      expect(page(model)?.accepted, FormFixtures.accepted());
    });

    test(
      'activate with the password empty marks both, the first focused',
      () async {
        final calls = FakeCalls();
        final model = await opened(calls);

        await model.run(FormCommand.acceptInvitation);

        expect(acceptances(calls), isEmpty);
        expect(model.state?.invalid.map((it) => it.key), [
          FieldName.password,
          FieldName.confirmPassword,
        ]);
        expect(model.content?.focus, const FieldFocus(FieldName.password));
      },
    );

    test(
      'activate with the first name emptied marks it, nothing sent',
      () async {
        final calls = FakeCalls();
        final model = await opened(calls);

        model.edit(FieldName.firstName, '');
        typePasswords(model);
        await model.run(FormCommand.acceptInvitation);

        expect(acceptances(calls), isEmpty);
        expect(model.state?.invalid.map((it) => it.key), [FieldName.firstName]);
      },
    );

    test(
      'activate with passwords not the same marks the second, nothing sent',
      () async {
        final calls = FakeCalls();
        final model = await opened(calls);

        typePasswords(model, second: 'Analytical-Engine-1844');
        await model.run(FormCommand.acceptInvitation);

        expect(acceptances(calls), isEmpty);
        expect(page(model)?.errorField, PasswordField.confirmPassword);
        expect(
          model.state?.alert?.text,
          model.word(WordingKey.acceptInviteMismatch),
        );
        expect(model.fields.password, '');
      },
    );

    test("activate with the customer's fields sends answers, with the names "
        'they ask for', () async {
      final calls = FakeCalls();
      final invite = FormFixtures.invitation({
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
      });
      final model = await opened(calls, invitation: invite);

      model.edit(const ProfileField('company'), 'Analytical Engines');
      typePasswords(model);
      await model.run(FormCommand.acceptInvitation);

      expect(acceptances(calls), [
        'acceptInvitation(invite, Grace, null, true, en)',
      ]);
      expect(calls.answers?.keys.toSet(), {'company'});
    });

    test('activate with fields refused marks each, no alert, the password form '
        'kept', () async {
      final calls = FakeCalls();
      final model = await opened(calls);
      final problems = FormFixtures.problems([('first_name', 'required')]);

      calls.acceptance = () async => throw FormFixtures.refused(
        'auth.signup_fields_invalid',
        problems: problems,
      );
      typePasswords(model);
      await model.run(FormCommand.acceptInvitation);

      expect(page(model)?.problems.map((it) => it.key), ['first_name']);
      expect(model.state?.alert, isNull);
      expect(page(model)?.preferPassword, isTrue);
    });

    test(
      'activate with the password refused says so beside it and above',
      () async {
        final calls = FakeCalls();
        final model = await opened(calls);
        final refusal = FormFixtures.refused('auth.password_breached');

        calls.acceptance = () async => throw refusal;
        model
          ..edit(FieldName.password, 'password123')
          ..edit(FieldName.confirmPassword, 'password123');
        await model.run(FormCommand.acceptInvitation);

        expect(page(model)?.errorField, PasswordField.password);
        expect(model.state?.alert, model.flow?.refusal(refusal));
      },
    );

    test('accepting refused as expired shows the refusal, with the invitation '
        'kept', () async {
      final calls = FakeCalls();
      final invite = FormFixtures.invitation();
      final model = await opened(calls, invitation: invite);

      calls.acceptance = () async =>
          throw FormFixtures.refused('invite.expired');
      typePasswords(model);
      await model.run(FormCommand.acceptInvitation);

      expect(
        page(model),
        AcceptInvitePage(
          'invite',
          invite: invite,
          refusal: InviteRefusal.expired,
        ),
      );
    });
  });

  group('a password reset', () {
    test('a password reset sends the new password only', () async {
      final calls = FakeCalls();
      final model = await opened(
        calls,
        invitation: FormFixtures.invitation({'intent': 'password_reset'}),
      );

      typePasswords(model);
      await model.run(FormCommand.acceptInvitation);

      expect(acceptances(calls), [
        'acceptInvitation(invite, null, null, true, en)',
      ]);
    });
  });

  group('someone who holds an account', () {
    test('a grant signed in as the invitee is accepted with the session, no '
        'password', () async {
      final calls = FakeCalls()..snapshotNow = signedIn('grace@example.test');
      final model = await opened(
        calls,
        invitation: grant({'signed_in_as_invitee': true}),
      );

      expect(page(model)?.readAs, 'grace@example.test');

      await model.run(FormCommand.acceptInvitation);

      expect(acceptances(calls), [
        'acceptInvitation(invite, null, null, false, en)',
      ]);
    });

    test("a grant's own password empty is marked; typed, it is sent", () async {
      final calls = FakeCalls();
      final model = await opened(calls, invitation: grant());

      await model.run(FormCommand.acceptInvitation);

      expect(model.state?.invalid.map((it) => it.key), [FieldName.password]);
      expect(acceptances(calls), isEmpty);

      model.edit(FieldName.password, 'Lovelace-1815');
      await model.run(FormCommand.acceptInvitation);

      expect(acceptances(calls), [
        'acceptInvitation(invite, null, null, true, en)',
      ]);
    });

    test("a grant's password refused is marked beside it, the password form "
        'kept', () async {
      final calls = FakeCalls();
      final model = await opened(calls, invitation: grant());

      calls.acceptance = () async => throw FormFixtures.refused(
        'invite.grant_password_mismatch',
        status: 409,
      );
      model.edit(FieldName.password, 'Not-Lovelace');
      await model.run(FormCommand.acceptInvitation);

      expect(page(model)?.errorField, PasswordField.password);
      expect(page(model)?.preferPassword, isTrue);
    });

    test('a grant signed in as someone else has nothing to accept; signing out '
        'reads it again', () async {
      final calls = FakeCalls()..snapshotNow = signedIn('ada@example.test');
      final model = await opened(
        calls,
        invitation: grant({'signed_in_as_invitee': false}),
      );

      await model.run(FormCommand.acceptInvitation);

      expect(acceptances(calls), isEmpty);

      calls.invitation = (_) async => grant();
      await model.run(FormCommand.signOutForInvitation);

      expect(calls.made.where((it) => it == 'signOut').length, 1);
      expect(reads(calls), 2);
      expect(page(model)?.readAs, isNull);
      expect(page(model)?.invite?.signedInAsInvitee, isNull);
    });

    test(
      'a grant signed in as someone else can use the password form instead',
      () async {
        final model = await opened(
          FakeCalls(),
          invitation: grant({'signed_in_as_invitee': false}),
        );

        model.perform(FormCommand.useInvitePassword);

        expect(page(model)?.preferPassword, isTrue);
      },
    );

    test('signing in from an invitation fills in the address', () async {
      final model = await opened(
        FakeCalls(),
        invitation: grant({
          'proof_methods': ['session'],
        }),
      );

      model.perform(FormCommand.signInFromInvitation);

      expect(model.state?.screen, CanopySignInScreen.login);
      expect(model.fields.email, 'grace@example.test');
    });
  });

  group('following the session', () {
    test(
      'a session for someone else is read again, the same session not',
      () async {
        final calls = FakeCalls();
        final model = await opened(calls, invitation: grant());

        model.followSession();
        calls.changeSession(calls.snapshotNow);
        await settle();

        expect(reads(calls), 1);

        calls.invitation = (_) async => grant({'signed_in_as_invitee': true});
        calls.changeSession(signedIn('grace@example.test'));
        await settle();

        expect(reads(calls), 2);
        expect(page(model)?.readAs, 'grace@example.test');
        expect(page(model)?.invite?.signedInAsInvitee, isTrue);
        expect(model.signedInEmail, 'grace@example.test');

        model.stopFollowingSession();
      },
    );

    test("a new person's invitation is never read again", () async {
      final calls = FakeCalls();
      final model = await opened(calls);

      model.followSession();
      calls.changeSession(signedIn('grace@example.test'));
      await settle();

      expect(reads(calls), 1);

      model.stopFollowingSession();
    });

    test(
      'a session that changed before the screen was drawn is caught after it',
      () async {
        final calls = FakeCalls()..invitation = ((_) async => grant());
        final model = FormModels.model(calls, start: link);

        await model.load();
        calls.snapshotNow = signedIn('grace@example.test');
        model.perform(FormCommand.useInvitePassword);
        await model.followingSettled();
        await settle();

        expect(reads(calls), 2);
      },
    );

    test('following stops when the view goes', () async {
      final calls = FakeCalls();
      final model = await opened(calls, invitation: grant());

      model.followSession();

      expect(calls.sessionChanges.hasListener, isTrue);

      model.stopFollowingSession();
      await settle();

      expect(calls.sessionChanges.hasListener, isFalse);
    });

    test('following stops when the model is disposed', () async {
      final calls = FakeCalls();
      final model = await opened(calls, invitation: grant());

      model.followSession();

      expect(calls.sessionChanges.hasListener, isTrue);

      model.dispose();
      await settle();

      expect(calls.sessionChanges.hasListener, isFalse);
    });
  });
}
