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
  List<FieldBlock> get fields => blocks.whereType<FieldBlock>().toList();

  FieldBlock field(FieldKey key) => fields.firstWhere((it) => it.key == key);

  List<ButtonBlock> get buttons => [
    for (final block in blocks)
      ...switch (block) {
        ButtonBlock() => [block],
        ActionsBlock() => block.buttons,
        _ => <ButtonBlock>[],
      },
  ];

  ButtonBlock button(FormAction action) =>
      buttons.firstWhere((it) => it.action == action);

  List<FormMessage> get notices => [
    for (final block in blocks.whereType<NoticeBlock>()) block.message,
  ];

  List<MethodRow> get rows => [
    for (final block in blocks.whereType<MethodRowsBlock>()) ...block.rows,
  ];

  List<SignupFieldBlock> get checkboxes => [
    for (final block in blocks.whereType<SignupFieldBlock>())
      if (block.control == PlainControl.checkbox) block,
  ];

  List<FormAction> get links => [
    for (final block in blocks)
      ...switch (block) {
        LinksBlock() => [for (final link in block.links) link.action],
        FootnoteBlock() => [block.link.action],
        _ => <FormAction>[],
      },
  ];
}

// The screens after the first sign-in step, state by state: the second
// factor, setting one up and the recovery codes of a factor just set up, as
// the describers make them from the recorded configuration and words.
void main() {
  final words = FormFixtures.words;
  const otpauth =
      'otpauth://totp/Example:ada%40example.test?secret=JBSWY3DPEHPK3PXP&issuer=Example';

  CanopyDirectAuthConfig config({int days = 0, bool passkeyLogin = false}) =>
      FormFixtures.config({
        ...FormFixtures.everyWay,
        'mfa_trusted_device_days': days,
        'passkey_login_enabled': passkeyLogin,
        'native_passkeys_available': true,
      });

  SignInFlow flow({
    int days = 0,
    bool passkeyLogin = false,
    bool webAuthn = true,
  }) => SignInFlow(
    config(days: days, passkeyLogin: passkeyLogin),
    words,
    FormPlatform(passkeys: false, webAuthn: webAuthn),
    hasReturnUrl: true,
  );

  ScreenContent draw(
    SignInState state, {
    SignInFlow? flow,
    FormAction? activity,
    FormFields fields = const FormFields(),
  }) => FormFixtures.screens(
    fields: fields,
    flow:
        flow ??
        SignInFlow(
          config(),
          words,
          const FormPlatform(passkeys: false, webAuthn: true),
          hasReturnUrl: true,
        ),
    activity: activity == null ? null : Activity(activity),
  ).describe(state);

  String t(WordingKey key, [Map<String, int> vars = const {}]) =>
      words.get(key, {
        for (final MapEntry(:key, :value) in vars.entries)
          key: WordValue.ofInt(value),
      });

  group('the second factor', () {
    SignInState challenge({
      List<MfaFactor> factors = const [
        MfaFactor.totp,
        MfaFactor.emailOtp,
        MfaFactor.recoveryCode,
      ],
      MfaFactor active = MfaFactor.totp,
      MfaChallengePage Function(MfaChallengePage page)? change,
    }) {
      final page = MfaChallengePage('challenge', factors, active);

      return SignInState(change?.call(page) ?? page);
    }

    test('an authenticator code has its field focused and Verify', () {
      final content = draw(challenge());
      final code = content.field(FieldName.code);

      expect(content.heading, t(WordingKey.mfaChallengeTitle));
      expect(code.label, t(WordingKey.mfaChallengeTotpLabel));
      expect(code.hint, t(WordingKey.mfaChallengeTotpHint));
      expect(code.role, FieldRole.oneTimeCode);
      expect(code.maxLength, 6);
      expect(code.submit, FormCommand.verifyMfaCode);
      expect(content.focus, const FieldFocus(FieldName.code));
      expect(
        content.button(FormCommand.verifyMfaCode).label,
        t(WordingKey.mfaChallengeVerify),
      );
    });

    test('an emailed code to send says why and focuses the button', () {
      final content = draw(challenge(active: MfaFactor.emailOtp));

      expect(
        content.blocks.first,
        ParagraphBlock(t(WordingKey.mfaChallengeEmailOtpSendHint)),
      );
      expect(
        content.button(FormCommand.sendMfaEmailCode).label,
        t(WordingKey.mfaChallengeEmailOtpSend),
      );
      expect(content.fields, isEmpty);
      expect(content.focus, const ButtonFocus(FormCommand.sendMfaEmailCode));
    });

    test('an emailed code sent takes the code and offers to send it again', () {
      final content = draw(
        challenge(
          active: MfaFactor.emailOtp,
          change: (it) => it.copyWith(emailOtpSent: true),
        ),
      );
      final code = content.field(FieldName.code);

      expect(code.label, t(WordingKey.mfaChallengeEmailOtpLabel));
      expect(code.hint, t(WordingKey.mfaChallengeEmailOtpSentHint));
      expect(code.maxLength, 8);
      expect(
        content.button(FormCommand.resendMfaEmailCode).style,
        FormButtonStyle.secondary,
      );
      expect(content.focus, const FieldFocus(FieldName.code));
    });

    test('sending the emailed code again busies Send again', () {
      final content = draw(
        challenge(
          active: MfaFactor.emailOtp,
          change: (it) => it.copyWith(emailOtpSent: true),
        ),
        activity: FormCommand.resendMfaEmailCode,
      );

      expect(content.button(FormCommand.resendMfaEmailCode).busy, isTrue);
      expect(content.button(FormCommand.verifyMfaCode).disabled, isTrue);
    });

    test('an emailed code asked too soon is refused in the alert', () {
      final shown = flow();
      final alert = shown.refusal(
        FormFixtures.refused('mfa.email_otp_rate_limited'),
      );
      final state = challenge(
        active: MfaFactor.emailOtp,
        change: (it) => it.copyWith(emailOtpSent: true),
      ).copyWith(alert: alert);

      expect(draw(state, flow: shown).alert, alert);
      expect(alert.tone, MessageTone.error);
    });

    test('a security key waiting says so on its button', () {
      final content = draw(
        challenge(
          factors: const [MfaFactor.webauthn, MfaFactor.totp],
          active: MfaFactor.webauthn,
        ),
        activity: FormCommand.verifyMfaWebAuthn,
      );
      final button = content.button(FormCommand.verifyMfaWebAuthn);

      expect(
        content.blocks.first,
        ParagraphBlock(t(WordingKey.mfaChallengeWebauthnHint)),
      );
      expect(button.label, t(WordingKey.mfaChallengeWebauthnCta));
      expect(button.busy, isTrue);
      expect(button.busyLabel, t(WordingKey.mfaChallengeWebauthnWaiting));
    });

    test('a security key that failed says so in its panel, not the alert', () {
      final content = draw(
        challenge(
          factors: const [MfaFactor.webauthn, MfaFactor.totp],
          active: MfaFactor.webauthn,
          change: (it) => it.copyWith(webauthnFailed: true),
        ),
      );

      expect(content.notices, [
        FormMessage(MessageTone.error, t(WordingKey.mfaChallengeWebauthnError)),
      ]);
      expect(content.alert, isNull);
      expect(content.focus, const ButtonFocus(FormCommand.verifyMfaWebAuthn));
    });

    test('a recovery code takes letters and digits nineteen long', () {
      final code = draw(challenge(active: MfaFactor.recoveryCode))
          .field(FieldName.code);

      expect(code.label, t(WordingKey.mfaChallengeRecoveryLabel));
      expect(code.hint, t(WordingKey.mfaChallengeRecoveryHint));
      expect(code.role, FieldRole.recoveryCode);
      expect(code.maxLength, 19);
    });

    test(
      'a choice of factors draws a row each with the one shown selected',
      () {
        const every = [
          MfaFactor.webauthn,
          MfaFactor.totp,
          MfaFactor.emailOtp,
          MfaFactor.recoveryCode,
        ];
        final rows = draw(challenge(factors: every, active: MfaFactor.emailOtp))
            .rows;

        expect(rows.map((it) => it.action), [
          for (final factor in every) ChooseFactor(factor),
        ]);
        expect(rows.map((it) => it.icon), [
          FormIcon.key,
          FormIcon.phone,
          FormIcon.mail,
          FormIcon.lock,
        ]);
        expect(rows.map((it) => it.selected), [false, false, true, false]);
        expect(
          rows.first.title,
          t(WordingKey.mfaChallengeMethodsWebauthnTitle),
        );
        expect(
          rows.first.detail,
          t(WordingKey.mfaChallengeMethodsWebauthnDetail),
        );
      },
    );

    test('one factor only draws no rows to choose from', () {
      expect(draw(challenge(factors: const [MfaFactor.totp])).rows, isEmpty);
    });

    test('a wrong code for each factor is marked beside the field and refused '
        'above', () {
      final shown = flow();

      for (final (factor, code) in [
        (MfaFactor.totp, 'mfa.totp_code_invalid'),
        (MfaFactor.recoveryCode, 'mfa.recovery_code_invalid'),
        (MfaFactor.emailOtp, 'mfa.email_otp_code_invalid'),
      ]) {
        final alert = shown.refusal(FormFixtures.refused(code, status: 401));
        final state = challenge(
          active: factor,
          change: (it) => it.copyWith(fieldError: true, emailOtpSent: true),
        ).copyWith(alert: alert);
        final content = draw(state, flow: shown);

        expect(
          content.field(FieldName.code).error,
          t(WordingKey.mfaChallengeCheckCode),
        );
        expect(content.alert, alert);
      }
    });

    test('a locked challenge says why and leaves only the way back', () {
      final shown = flow();
      const page = MfaChallengePage('challenge', [
        MfaFactor.totp,
      ], MfaFactor.totp);
      final state = shown.challengeEnded(
        FormFixtures.refused('mfa.challenge_locked', status: 401),
        page,
      )!;
      final content = draw(state, flow: shown);

      expect(
        content.alert,
        FormMessage(MessageTone.error, t(WordingKey.mfaChallengeLocked)),
      );
      expect(content.fields, isEmpty);
      expect(content.buttons, isEmpty);
      expect(content.links, [FormCommand.openSignIn]);
    });

    test('an expired challenge says why and leaves only the way back', () {
      final shown = flow();
      const page = MfaChallengePage('challenge', [
        MfaFactor.totp,
      ], MfaFactor.totp);
      final state = shown.challengeEnded(
        FormFixtures.refused('mfa.challenge_invalid', status: 401),
        page,
      )!;
      final content = draw(state, flow: shown);

      expect(
        content.alert,
        FormMessage(MessageTone.error, t(WordingKey.mfaChallengeExpired)),
      );
      expect(content.links, [FormCommand.openSignIn]);
    });

    test('only a security key on a device that cannot use one says why with '
        'the way back', () {
      final shown = flow(webAuthn: false);
      final step = shown.afterStep(
        const CanopyMfaRequiredStep(
          challengeToken: 'c',
          factors: ['webauthn'],
          expiresAt: '',
          identity: FormFixtures.identity,
        ),
        null,
        fromSignUp: false,
        verifyShown: false,
      );
      final content = draw(step.state, flow: shown);

      expect(
        content.alert,
        FormMessage(
          MessageTone.error,
          t(WordingKey.mfaEnrollWebauthnUnsupportedDevice),
        ),
      );
      expect(content.links, [FormCommand.openSignIn]);
    });

    test(
      'remember this device shows where the Environment trusts a device',
      () {
        final box = draw(challenge(), flow: flow(days: 30)).checkboxes.single;

        expect(box.key, FieldName.rememberDevice);
        expect(
          box.label,
          t(WordingKey.mfaChallengeRememberDeviceLabel, {'days': 30}),
        );
        expect(box.required, isFalse);
      },
    );

    test(
      'remember this device hides where the Environment trusts no device',
      () {
        for (final active in [
          MfaFactor.totp,
          MfaFactor.recoveryCode,
          MfaFactor.webauthn,
        ]) {
          final content = draw(
            challenge(
              factors: const [
                MfaFactor.webauthn,
                MfaFactor.totp,
                MfaFactor.recoveryCode,
              ],
              active: active,
            ),
            flow: flow(),
          );

          expect(content.checkboxes, isEmpty);
        }
      },
    );

    test('the challenge keeps its own authenticator line', () {
      final row = draw(challenge()).rows
          .firstWhere((it) => it.action == const ChooseFactor(MfaFactor.totp));

      expect(row.detail, t(WordingKey.mfaChallengeMethodsTotpDetail));
    });
  });

  group('setting up a second factor', () {
    const totp = CanopyMfaEnrollmentTotp(
      otpauthUri: otpauth,
      manualEntryKey: 'JBSWY3DPEHPK3PXP',
    );
    const bothWays = [MfaEnrollmentFactor.totp, MfaEnrollmentFactor.webauthn];

    SignInState enroll({
      List<MfaEnrollmentFactor> factors = bothWays,
      MfaEnrollmentFactor active = MfaEnrollmentFactor.totp,
      MfaEnrollPage Function(MfaEnrollPage page)? change,
    }) {
      final page = MfaEnrollPage(
        'enrol',
        factors,
        factors.contains(MfaEnrollmentFactor.totp) ? totp : null,
        active,
      );

      return SignInState(change?.call(page) ?? page);
    }

    final keyBox = CopyBoxBlock(
      'JBSWY3DPEHPK3PXP',
      words.get(WordingKey.shellCopy),
      words.get(WordingKey.shellCopied),
      words.get(WordingKey.mfaEnrollManualKey),
    );

    test('setting up offers the authenticator app or a security key', () {
      final content = draw(enroll());
      final rows = content.rows;

      expect(content.heading, t(WordingKey.mfaEnrollTitle));
      expect(rows.map((it) => it.action), [
        for (final factor in bothWays) ChooseEnrollFactor(factor),
      ]);
      expect(rows.map((it) => it.title), [
        t(WordingKey.mfaEnrollMethodsTotpTitle),
        t(WordingKey.mfaEnrollMethodsWebauthnTitle),
      ]);
      expect(rows.map((it) => it.selected), [true, false]);
    });

    test('the authenticator card on set-up says to open the app or copy the '
        'key', () {
      final rows = draw(enroll()).rows;

      // A phone shows no QR code: the card reads the line written for a
      // phone.
      expect(rows.first.detail, 'Open your app, or copy the key into it');
      expect(rows.first.detail, t(WordingKey.mfaEnrollMethodsTotpOpenDetail));
      expect(rows.last.detail, t(WordingKey.mfaEnrollMethodsWebauthnDetail));
    });

    test('the authenticator app steps open it or copy the key, then take the '
        'first code', () {
      final content = draw(enroll(factors: const [MfaEnrollmentFactor.totp]));

      expect(content.blocks.take(5).toList(), [
        StepBlock(1, t(WordingKey.mfaEnrollOpenStep)),
        ParagraphBlock(t(WordingKey.mfaEnrollOpenBody)),
        ButtonBlock(
          label: t(WordingKey.mfaEnrollOpenApp),
          action: const OpenAuthenticator(otpauth),
          style: FormButtonStyle.secondary,
          isMain: false,
          accessibilityLabel: t(WordingKey.mfaEnrollOpenApp),
        ),
        keyBox,
        StepBlock(2, t(WordingKey.mfaEnrollVerifyStep)),
      ]);
      expect(
        [
          for (final block in content.sections.first.whereType<GroupBlock>())
            block.ruled,
        ],
        [false, true],
      );
      expect(
        content.field(FieldName.factorLabel).label,
        t(WordingKey.mfaEnrollNameLabel),
      );
      expect(content.field(FieldName.factorLabel).maxLength, 80);
      expect(content.field(FieldName.code).role, FieldRole.oneTimeCode);
      expect(
        content.button(FormCommand.enrollTotp).label,
        t(WordingKey.mfaEnrollVerifyAndContinue),
      );
      expect(content.focus, const FieldFocus(FieldName.code));
      expect(content.rows, isEmpty);
      expect(content.blocks.whereType<CodeGridBlock>(), isEmpty);
    });

    test('the factor name moves on to the code, which sets it up', () {
      final content = draw(enroll(factors: const [MfaEnrollmentFactor.totp]));

      expect(
        [
          for (final MapEntry(:key, :value) in nextFields(
            content.blocks,
          ).entries)
            (key.key, value),
        ],
        [(FieldName.factorLabel, FieldName.code), (FieldName.code, null)],
      );
    });

    test('no authenticator app opened is said under the button', () {
      final content = draw(
        enroll(
          factors: const [MfaEnrollmentFactor.totp],
          change: (it) => it.copyWith(appNotOpened: true),
        ),
      );

      expect(content.notices, [
        FormMessage(MessageTone.warning, t(WordingKey.mfaEnrollNoApp)),
      ]);
    });

    test('a rejected code is refused with the same key shown', () {
      final shown = flow();
      final alert = shown.refusal(
        FormFixtures.refused('mfa.totp_code_invalid'),
      );
      final content = draw(
        enroll(factors: const [MfaEnrollmentFactor.totp])
            .copyWith(alert: alert),
        flow: shown,
      );

      expect(content.alert, alert);
      expect(content.blocks, contains(keyBox));
    });

    test('a security key says what it does and takes its name and the '
        'button', () {
      final content = draw(
        enroll(active: MfaEnrollmentFactor.webauthn),
        flow: flow(passkeyLogin: true),
      );

      expect(
        content.blocks.first,
        ParagraphBlock(t(WordingKey.mfaEnrollWebauthnBodyDevice)),
      );
      expect(
        content.blocks,
        contains(ParagraphBlock(t(WordingKey.mfaEnrollWebauthnSignsIn))),
      );
      expect(content.field(FieldName.factorLabel).submit, isNull);
      expect(
        content.button(FormCommand.enrollWebAuthn).label,
        t(WordingKey.mfaEnrollWebauthnCta),
      );
      expect(content.focus, const ButtonFocus(FormCommand.enrollWebAuthn));
      expect(content.rows.map((it) => it.selected), [false, true]);
    });

    test('a security key waits and fails', () {
      const onlyKey = [MfaEnrollmentFactor.webauthn];
      final busy = draw(
        enroll(factors: onlyKey, active: MfaEnrollmentFactor.webauthn),
        activity: FormCommand.enrollWebAuthn,
      ).button(FormCommand.enrollWebAuthn);
      final failed = draw(
        enroll(
          factors: onlyKey,
          active: MfaEnrollmentFactor.webauthn,
          change: (it) => it.copyWith(webauthnFailed: true),
        ),
      );

      expect(busy.busyLabel, t(WordingKey.mfaEnrollWebauthnWaiting));
      expect(failed.notices, [
        FormMessage(MessageTone.error, t(WordingKey.mfaEnrollWebauthnError)),
      ]);
    });

    test('only a key offered on a device that cannot use one says why with no '
        'button', () {
      final shown = flow(webAuthn: false);
      final step = shown.afterStep(
        const CanopyMfaEnrollmentRequiredStep(
          enrollmentToken: 'e',
          factors: ['webauthn'],
          identity: FormFixtures.identity,
        ),
        null,
        fromSignUp: false,
        verifyShown: false,
      );
      final content = draw(step.state, flow: shown);

      expect(content.notices, [
        FormMessage(
          MessageTone.error,
          t(WordingKey.mfaEnrollWebauthnUnsupportedDevice),
        ),
      ]);
      expect(content.buttons, isEmpty);
    });

    test('an expired setup says why and leaves only the way back', () {
      final content = draw(enroll(change: (it) => it.copyWith(expired: true)));

      expect(
        content.alert,
        FormMessage(MessageTone.error, t(WordingKey.mfaEnrollExpired)),
      );
      expect(content.links, [FormCommand.openSignIn]);
      expect(content.fields, isEmpty);
    });
  });

  group('recovery codes', () {
    const codes = ['AAAA-BBBB', 'CCCC-DDDD'];

    SignInState recovery({bool ackError = false}) => SignInState(
      MfaEnrollmentCodesPage(
        const AfterCodesSignedIn(
          SignedInStep(FormFixtures.identity, null, codes, null),
        ),
        verify: true,
        ackError: ackError,
      ),
    );

    test('recovery codes show the warning, the codes, Copy, Share and the '
        'box', () {
      final content = draw(recovery());
      final text = codes.join('\n');
      final box = content.checkboxes.single;

      expect(content.heading, t(WordingKey.recoveryCodesTitle));
      expect(content.notices, [
        FormMessage(MessageTone.warning, t(WordingKey.recoveryCodesWarning)),
      ]);
      expect(
        content.blocks,
        contains(CodeGridBlock(codes, t(WordingKey.recoveryCodesListLabel))),
      );
      expect(content.button(CopyText(text)).label, t(WordingKey.shellCopy));
      expect(
        content.button(CopyText(text)).doneLabel,
        t(WordingKey.shellCopied),
      );
      expect(
        content.button(ShareText(text)).label,
        t(WordingKey.recoveryCodesShare),
      );
      expect(box.label, t(WordingKey.recoveryCodesAcknowledge));
      expect(box.error, isNull);
      expect(
        content.button(FormCommand.acknowledgeRecoveryCodes).label,
        t(WordingKey.recoveryCodesContinue),
      );
    });

    test('Copy and Share stand side by side as equal secondary buttons', () {
      final actions = draw(recovery()).blocks.whereType<ActionsBlock>().single;

      expect(actions.buttons, hasLength(2));
      expect(
        actions.buttons.every(
          (it) => it.style == FormButtonStyle.secondary && !it.isMain,
        ),
        isTrue,
      );
      expect(actions.buttons.map((it) => it.icon), [
        FormIcon.copy,
        FormIcon.share,
      ]);
    });

    test('an unticked box shows its error and takes focus', () {
      final content = draw(recovery(ackError: true));

      expect(
        content.checkboxes.single.error,
        t(WordingKey.recoveryCodesAcknowledgeRequired),
      );
      expect(content.focus, const FieldFocus(FieldName.acknowledgement));
    });

    test('ticking the box takes its error away', () {
      final content = draw(
        recovery(ackError: true),
        fields: const FormFields(acknowledged: true),
      );

      expect(content.checkboxes.single.error, isNull);
    });
  });
}
