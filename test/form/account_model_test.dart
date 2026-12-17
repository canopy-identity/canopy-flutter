import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/account_model.dart';
import 'package:canopy_flutter/src/form/account_state.dart';
import 'package:canopy_flutter/src/form/account_wording_key.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_phase.dart';
import 'package:canopy_flutter/src/form/form_system.dart';
import 'package:canopy_flutter/src/form/saved_account.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/account_catalog.dart';
import '../support/fake_account_calls.dart';
import '../support/form_models.dart';

/// The device's hand-offs, noted.
class _System implements FormSystem {
  final List<String> handed = [];

  @override
  Future<bool> openUrl(String url) async {
    handed.add('open $url');

    return true;
  }

  @override
  Future<void> copy(String text) async => handed.add('copy $text');

  @override
  Future<void> share(String text) async => handed.add('share $text');
}

/// The account form's model over calls the test answers: loading, each
/// action, the refusals, a save of a profile changed elsewhere, and a
/// change that asks for proof and then carries on.
void main() {
  late FakeAccountCalls calls;
  late List<CanopyAccountOutcome> outcomes;
  late List<CanopyAccountScreen> screens;
  late List<SavedAccount?> saves;
  late _System system;

  setUp(() {
    calls = FakeAccountCalls();
    outcomes = [];
    screens = [];
    saves = [];
    system = _System();
  });

  AccountModel model({
    CanopyAccountStart start = CanopyAccountStart.security,
    FormPlatform? platform = const FormPlatform(passkeys: true, webAuthn: true),
    SavedAccount? restored,
  }) => AccountModel(
    client: calls,
    options: CanopyAccountOptions(
      initialScreen: start,
      returnUrl: 'com.example.app://linked',
      onScreenChange: screens.add,
    ),
    platform: platform,
    deviceLanguages: const ['en'],
    system: system,
    zone: (utc) => utc,
    onOutcome: outcomes.add,
    onSave: saves.add,
    restored: restored,
  );

  Future<AccountModel> loaded([AccountModel? given]) async {
    final form = given ?? model();

    await form.load();
    await settle();

    return form;
  }

  Words words(AccountModel form) => form.words!;

  String said(AccountModel form, AccountWordingKey key) =>
      words(form).named(key.key);

  group('loading', () {
    test('reads the configuration, then the words and the look, then the '
        'security settings', () async {
      final form = await loaded();

      expect(form.phase, const FormReady());
      expect(calls.made.first, 'getConfig');
      expect(calls.made, contains('getText(en, account)'));
      expect(calls.made, contains('getTheme'));
      expect(
        calls.made,
        containsAll([
          'getSecurity',
          'getProfile',
          'listMfaFactors',
          'listTrustedDevices',
          'listSessions',
          'listLinkedAccounts',
        ]),
      );
      expect(form.state?.page, isA<SecurityAccountPage>());
      expect(screens, [CanopyAccountScreen.security]);
      expect(form.content, isNotNull);
    });

    test('opens on the profile when the options say so', () async {
      final form = await loaded(model(start: CanopyAccountStart.profile));

      expect(form.state?.page, isA<ProfileAccountPage>());
      expect(screens, [CanopyAccountScreen.profile]);
      expect(calls.made, isNot(contains('listSessions')));
    });

    test('a failed load shows Try again, which loads again', () async {
      calls.refusals['getSecurity'] = const CanopyRefusedException(
        code: 'server_error',
      );

      final form = await loaded();

      expect(form.phase, isA<FormFailed>());
      expect(form.content, isNotNull);

      form.perform(FormCommand.retryLoad);
      await settle();

      expect(form.phase, const FormReady());
      expect(form.state?.page, isA<SecurityAccountPage>());
    });

    test('no session ends the form, once', () async {
      calls.refusals['getSecurity'] = const CanopyRefusedException(
        code: 'login_required',
      );

      final form = await loaded();

      expect(form.state?.page, isA<EndedAccountPage>());
      expect(outcomes, [CanopyAccountOutcome.sessionEnded]);
      expect(saves.last, isNull);
    });

    test('asks the device about passkeys when not told', () async {
      calls.devicePasskeys = false;

      final form = await loaded(model(platform: null));

      expect(calls.made, contains('deviceSupportsPasskeys'));
      expect(form.platform.passkeys, isFalse);
      expect(form.platform.webAuthn, isFalse);
    });

    test('the configuration turning passkeys off withdraws them', () async {
      calls.config = AccountSamples.config({
        'native_passkeys_available': false,
      });

      final form = await loaded();

      expect(form.platform.passkeys, isFalse);
      expect(form.platform.webAuthn, isFalse);
    });
  });

  group('moving between tabs', () {
    test('a tab drops the proof held and reads the section afresh', () async {
      final form = await loaded();

      calls.made.clear();
      form.perform(const ShowAccountTab(CanopyAccountStart.profile));
      await settle();

      expect(calls.made, ['clearStepUp', 'getProfile']);
      expect(form.state?.page, isA<ProfileAccountPage>());
      expect(screens.last, CanopyAccountScreen.profile);
      expect(saves.last?.tab, CanopyAccountStart.profile);
    });

    test('a change screen opens with nothing sent', () async {
      final form = await loaded();

      calls.made.clear();
      form.perform(const OpenChange(PasswordChange()));
      await settle();

      expect(calls.made, isEmpty);
      expect(form.state?.page, isA<PasswordAccountPage>());
      expect(screens.last, CanopyAccountScreen.changePassword);
      // A change screen reopens on the security settings.
      expect(saves.last?.tab, CanopyAccountStart.security);
    });
  });

  group('the profile', () {
    Future<AccountModel> profile() async {
      final form = await loaded(model(start: CanopyAccountStart.profile));

      calls.made.clear();

      return form;
    }

    test('an edit marks it changed and is saved for restoration', () async {
      final form = await profile();

      form.edit(FieldName.firstName, 'Augusta');

      final page = (form.state!.page as ProfileAccountPage).page;

      expect(page.edited, isTrue);
      expect(saves.last?.edited, isTrue);
      expect(saves.last?.firstName, 'Augusta');
    });

    test('a save sends the version read', () async {
      final form = await profile();

      form
        ..edit(FieldName.firstName, 'Augusta')
        ..perform(FormCommand.saveProfile);
      await settle();

      expect(calls.made, ['updateProfile(Augusta, Lovelace, 3)']);

      final page = (form.state!.page as ProfileAccountPage).page;

      expect(page.saved, isTrue);
      expect(page.profile.version, 4);
      expect(form.fields.firstName, 'Augusta');
    });

    test('a profile changed elsewhere shows its current values with the '
        'notice', () async {
      final form = await profile();

      calls
        ..refusals['updateProfile'] = const CanopyVersionMismatchException()
        ..overview = AccountSamples.plain().copyWithProfile(
          AccountSamples.profile(firstName: 'Ada Augusta', version: 5),
        );
      form
        ..edit(FieldName.firstName, 'Augusta')
        ..perform(FormCommand.saveProfile);
      await settle();

      expect(calls.made, ['updateProfile(Augusta, Lovelace, 3)', 'getProfile']);

      final page = (form.state!.page as ProfileAccountPage).page;

      expect(page.profile.version, 5);
      expect(page.edited, isFalse);
      expect(form.fields.firstName, 'Ada Augusta');
      expect(form.state?.alert?.tone, MessageTone.error);
      expect(
        form.state?.alert?.text,
        said(form, AccountWordingKey.profileConflict),
      );
    });

    test('a refused field keeps what was typed and names the field', () async {
      final form = await profile();

      calls.refusals['updateProfile'] = const CanopyRefusedException(
        code: AccountModel.fieldsInvalid,
        signupFieldProblems: [
          CanopySignupFieldProblem(
            key: 'company',
            code: CanopySignupFieldProblemCode('too_long'),
            message: 'Too long',
          ),
        ],
      );
      form
        ..edit(FieldName.firstName, 'Augusta')
        ..perform(FormCommand.saveProfile);
      await settle();

      final page = (form.state!.page as ProfileAccountPage).page;

      expect(page.problems, isNotEmpty);
      expect(form.fields.firstName, 'Augusta');
    });

    test('Discard puts back what is saved', () async {
      final form = await profile();

      form
        ..edit(FieldName.firstName, 'Augusta')
        ..perform(FormCommand.discardProfile);

      expect(form.fields.firstName, 'Ada');
      expect((form.state!.page as ProfileAccountPage).page.edited, isFalse);
    });
  });

  group('changes', () {
    test('a password left empty is stopped before anything is sent', () async {
      final form = await loaded();

      form.perform(const OpenChange(PasswordChange()));
      await settle();
      calls.made.clear();
      form.perform(FormCommand.savePassword);
      await settle();

      expect(calls.made, isEmpty);
      expect(form.state?.invalid, isNotEmpty);
    });

    test(
      'a new password confirmed differently is refused with no request',
      () async {
        final form = await loaded();

        form.perform(const OpenChange(PasswordChange()));
        await settle();
        calls.made.clear();
        form
          ..edit(FieldName.currentPassword, 'old horse')
          ..edit(FieldName.password, 'correct horse battery')
          ..edit(FieldName.confirmPassword, 'correct horse staple')
          ..perform(FormCommand.savePassword);
        await settle();

        expect(calls.made, isEmpty);
        expect(form.state?.alert?.tone, MessageTone.error);
        expect(form.fields.password, isEmpty);
      },
    );

    test(
      'a password change goes back to the security settings saying so',
      () async {
        final form = await loaded();

        form.perform(const OpenChange(PasswordChange()));
        await settle();
        calls.made.clear();
        form
          ..edit(FieldName.currentPassword, 'old horse')
          ..edit(FieldName.password, 'correct horse battery')
          ..edit(FieldName.confirmPassword, 'correct horse battery')
          ..perform(FormCommand.savePassword);
        await settle();

        expect(calls.made.first, 'changePassword');
        expect(form.state?.page, isA<SecurityAccountPage>());
        expect(form.state?.alert?.tone, MessageTone.success);
      },
    );

    test('an email change is confirmed by an emailed code', () async {
      final form = await loaded();

      form.perform(const OpenChange(ChangeEmailChange()));
      await settle();
      calls.made.clear();
      form
        ..edit(FieldName.email, 'augusta@example.test')
        ..edit(FieldName.currentPassword, 'old horse')
        ..perform(FormCommand.requestEmailChange);
      await settle();

      expect(calls.made.first, 'requestEmailChange(augusta@example.test)');
      expect(form.state?.page, isA<EmailCodeAccountPage>());

      form
        ..edit(FieldName.code, '654321')
        ..perform(FormCommand.confirmEmailChange);
      await settle();

      expect(calls.made, contains('confirmEmailChange(654321)'));
      expect(form.state?.page, isA<SecurityAccountPage>());
    });
  });

  group('sessions and devices', () {
    test('signing out one session goes back saying so', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();

      calls.made.clear();
      form.perform(const SignOutSession('s2'));
      await settle();

      expect(calls.made.first, 'revokeSession(s2)');
      expect(calls.made, contains('clearStepUp'));
      expect(form.state?.page, isA<SecurityAccountPage>());
      expect(form.state?.alert?.tone, MessageTone.success);
    });

    test('signing out everywhere ends the form as signed out, not as a '
        'session that ran out', () async {
      final form = await loaded();

      form
        ..followSession()
        ..perform(const OpenChange(SignOutEverywhereChange()));
      await settle();
      expect(form.state?.page, isA<ConfirmAccountPage>());

      form
        ..edit(FieldName.includeThisDevice, 'true')
        ..perform(FormCommand.confirmChange);
      await settle();

      expect(calls.made, contains('revokeAllSessions'));
      expect(outcomes, [CanopyAccountOutcome.signedOutEverywhere]);
      expect(form.state?.page, isA<SignedOutAccountPage>());
      form.stopFollowingSession();
    });

    test('a session ended elsewhere ends the form once', () async {
      final form = await loaded();

      form.followSession();
      await settle();
      calls.endSession();
      await settle();
      calls.endSession();
      await settle();

      expect(outcomes, [CanopyAccountOutcome.sessionEnded]);
      expect(form.state?.page, isA<EndedAccountPage>());
      form.stopFollowingSession();
    });

    test('new recovery codes answered after the session ended change '
        'nothing', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();
      final held = Completer<void>();

      form.followSession();
      await settle();
      form.perform(const OpenChange(RegenerateCodesChange()));
      await settle();
      calls.gates['regenerateRecoveryCodes'] = held;
      form
        ..perform(const ChooseStepUpProof(SecondProof.totp))
        ..edit(FieldName.code, '123456')
        ..perform(FormCommand.proveStepUp);
      await settle();
      calls.endSession();
      await settle();

      expect(form.state?.page, isA<EndedAccountPage>());

      final focus = form.focusRequest;
      final saved = saves.length;
      var redrawn = 0;

      form.addListener(() => redrawn += 1);
      held.complete();
      await settle();

      expect(calls.made, contains('regenerateRecoveryCodes'));
      expect(form.state?.page, isA<EndedAccountPage>());
      expect(form.state?.alert, isNull);
      expect(form.data, isNull);
      expect(form.focusRequest, focus);
      expect(redrawn, 0);
      expect(saves.length, saved);
      expect(saves.last, isNull);
      expect(screens.last, CanopyAccountScreen.sessionEnded);
      expect(outcomes, [CanopyAccountOutcome.sessionEnded]);
      expect(form.busy, isFalse);
      form.stopFollowingSession();
    });

    test(
      'a refusal arriving after the session ended changes nothing',
      () async {
        calls.overview = AccountSamples.full();

        final form = await loaded();
        final held = Completer<void>();

        form.followSession();
        await settle();
        calls
          ..gates['revokeTrustedDevice'] = held
          ..refusals['revokeTrustedDevice'] = const CanopyRefusedException(
            code: 'server_error',
          );
        form.perform(const StopTrustingDevice('d1'));
        await settle();
        calls.endSession();
        await settle();

        final focus = form.focusRequest;
        final saved = saves.length;
        var redrawn = 0;

        form.addListener(() => redrawn += 1);
        held.complete();
        await settle();

        expect(form.state?.page, isA<EndedAccountPage>());
        expect(form.state?.alert, isNull);
        expect(form.focusRequest, focus);
        expect(redrawn, 0);
        expect(saves.length, saved);
        expect(outcomes, [CanopyAccountOutcome.sessionEnded]);
        form.stopFollowingSession();
      },
    );

    test('a refusal keeps the screen and says why', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();

      calls.refusals['revokeTrustedDevice'] = const CanopyRefusedException(
        code: 'server_error',
      );
      form.perform(const StopTrustingDevice('d1'));
      await settle();

      expect(form.state?.page, isA<SecurityAccountPage>());
      expect(form.state?.alert?.tone, MessageTone.error);
      expect(form.busy, isFalse);
    });
  });

  group('proving it is them', () {
    test('removing a method asks for the proof, then removes it', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();

      form.perform(const OpenChange(RemoveFactorChange('f2')));
      await settle();

      final page = form.state?.page;

      expect(page, isA<StepUpAccountPage>());
      expect((page! as StepUpAccountPage).page.purpose, isA<RemovePurpose>());

      calls.made.clear();
      form
        ..perform(const ChooseStepUpProof(SecondProof.totp))
        ..edit(FieldName.code, '123456')
        ..perform(FormCommand.proveStepUp);
      await settle();

      expect(calls.made.take(3), [
        'stepUpWithTotp(123456)',
        'removeMfaFactor(f2)',
        'clearStepUp',
      ]);
      expect(form.state?.page, isA<SecurityAccountPage>());
      expect(form.state?.alert?.tone, MessageTone.success);
      // The code typed is forgotten.
      expect(form.fields.code, isEmpty);
    });

    test('a refused proof stays on the screen with the field marked', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();

      form.perform(const OpenChange(RemoveFactorChange('f2')));
      await settle();
      calls.refusals['stepUpWithTotp'] = const CanopyRefusedException(
        code: 'mfa.step_up_invalid',
      );
      form
        ..perform(const ChooseStepUpProof(SecondProof.totp))
        ..edit(FieldName.code, '000000')
        ..perform(FormCommand.proveStepUp);
      await settle();

      final page = (form.state!.page as StepUpAccountPage).page;

      expect(page.fieldError, isTrue);
      expect(form.state?.alert?.tone, MessageTone.error);
      expect(calls.made, isNot(contains('removeMfaFactor(f2)')));
    });

    test(
      'a person with only a password proves it, then adds a method',
      () async {
        final form = await loaded();

        form.perform(const OpenChange(AddSecondFactorChange()));
        await settle();
        expect(form.state?.page, isA<FirstProofAccountPage>());

        calls.made.clear();
        form
          ..edit(FieldName.currentPassword, 'correct horse')
          ..perform(FormCommand.submitFirstProof);
        await settle();

        expect(calls.made, ['stepUpWithPassword']);
        expect(form.state?.page, isA<AddMethodAccountPage>());
        expect(form.fields.currentPassword, isEmpty);
      },
    );

    test('new recovery codes are shown once, then Copy and Save or share '
        'hand them to the device', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();

      form.perform(const OpenChange(RegenerateCodesChange()));
      await settle();
      form
        ..perform(const ChooseStepUpProof(SecondProof.totp))
        ..edit(FieldName.code, '123456')
        ..perform(FormCommand.proveStepUp);
      await settle();

      expect(form.state?.page, isA<CodesAccountPage>());

      form
        ..perform(const CopyText('aaaa-bbbb-cccc-dddd'))
        ..perform(const ShareText('aaaa-bbbb-cccc-dddd'));
      await settle();

      expect(system.handed, [
        'copy aaaa-bbbb-cccc-dddd',
        'share aaaa-bbbb-cccc-dddd',
      ]);
    });

    test('a new method is named as sign-in\'s setup names it; a passkey\'s '
        'name starts empty', () async {
      calls.texts = {
        WordingKey.mfaEnrollTotpDefaultName.key: 'Authenticator app',
        WordingKey.mfaEnrollWebauthnDefaultName.key: 'Security key',
      };

      final form = await loaded();

      form.perform(const OpenChange(AddSecondFactorChange()));
      await settle();
      form
        ..edit(FieldName.currentPassword, 'correct horse')
        ..perform(FormCommand.submitFirstProof);
      await settle();
      form.perform(FormCommand.startAuthenticatorSetup);
      await settle();

      expect(form.fields.factorLabel, 'Authenticator app');

      form
        ..show(const AccountState(AddMethodAccountPage()))
        ..perform(FormCommand.openSecurityKeySetup);

      expect(form.fields.factorLabel, 'Security key');

      form
        ..show(const AccountState(AddMethodAccountPage()))
        ..go(const AccountState(AddWebAuthnAccountPage(passkey: true)));

      expect(form.fields.factorLabel, isEmpty);
    });

    test('the authenticator setup opens the app by its link', () async {
      final form = await loaded();

      form.perform(const OpenChange(AddSecondFactorChange()));
      await settle();
      form
        ..edit(FieldName.currentPassword, 'correct horse')
        ..perform(FormCommand.submitFirstProof);
      await settle();
      form.perform(FormCommand.startAuthenticatorSetup);
      await settle();

      expect(form.state?.page, isA<AddTotpAccountPage>());

      form.perform(
        const OpenAuthenticator(
          'otpauth://totp/Canopy:ada?secret=JBSWY3DPEHPK3PXP',
        ),
      );
      await settle();

      expect(system.handed, [
        'open otpauth://totp/Canopy:ada?secret=JBSWY3DPEHPK3PXP',
      ]);
    });

    test(
      'passkeys the Environment cannot run for this app are withdrawn',
      () async {
        calls.overview = AccountSamples.full();

        final form = await loaded();

        form.perform(const OpenChange(RemoveFactorChange('f2')));
        await settle();
        calls.refusals['stepUpWithPasskey'] = const CanopyRefusedException(
          code: SignInModel.passkeysUnavailable,
        );
        form.perform(FormCommand.proveWithPasskey);
        await settle();

        expect(form.platform.passkeys, isFalse);
        expect(form.platform.webAuthn, isFalse);
      },
    );

    test('a second press while a request is out does nothing', () async {
      calls.overview = AccountSamples.full();

      final form = await loaded();

      calls.made.clear();
      form
        ..perform(const SignOutSession('s2'))
        ..perform(const SignOutSession('s3'));
      await settle();

      expect(calls.made.where((call) => call.startsWith('revokeSession')), [
        'revokeSession(s2)',
      ]);
    });
  });

  group('restoration', () {
    test('opens on the tab saved, with the profile edits', () async {
      final form = await loaded(
        model(
          restored: const SavedAccount(
            CanopyAccountStart.profile,
            edited: true,
            firstName: 'Augusta',
            lastName: 'Lovelace',
          ),
        ),
      );

      expect(form.state?.page, isA<ProfileAccountPage>());
      expect(form.fields.firstName, 'Augusta');
      expect((form.state!.page as ProfileAccountPage).page.edited, isTrue);
    });

    test('never keeps a password or a code', () async {
      final form = await loaded();

      form.perform(const OpenChange(PasswordChange()));
      await settle();
      form
        ..edit(FieldName.currentPassword, 'secret one')
        ..edit(FieldName.password, 'secret two')
        ..edit(FieldName.code, '123456');

      for (final saved in saves) {
        final kept = saved?.toMap().toString() ?? '';

        expect(kept, isNot(contains('secret')));
        expect(kept, isNot(contains('123456')));
      }

      expect(saves.last?.tab, CanopyAccountStart.security);
    });
  });
}

extension on AccountOverview {
  AccountOverview copyWithProfile(CanopyAccountProfile profile) =>
      AccountOverview(
        security: security,
        profile: profile,
        factors: factors,
        devices: devices,
        sessions: sessions,
        sessionsTotal: sessionsTotal,
        links: links,
      );
}
