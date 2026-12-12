import '../direct_api_types.dart';
import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_state.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'sign_up_screens.dart';
import 'wording_key.dart';
import 'words.dart';

/// The longest code each field takes, as the web form's `maxlength`.
const int _totpLength = 6;
const int _recoveryCodeLength = 19;
const int _emailCodeLength = 8;
const int _factorLabelLength = 80;

/// A box to tick, as the sign-up fields draw one: changed by tapping,
/// disabled while a request is out, and never checked by the form's own
/// checks (it submits nothing).
extension CheckboxBlocks on Describing {
  /// The box [key], saying [label].
  SignupFieldBlock checkbox(
    FieldKey key,
    String label, {
    required bool required,
    String? error,
  }) => SignupFieldBlock(
    key: key,
    role: FieldRole.check,
    control: PlainControl.checkbox,
    label: label,
    error: error,
    required: required,
    disabled: activity != null,
    accessibilityLabel: label,
    accessibilityHint: Screens.described([error]),
  );
}

/// The icon each factor's row wears.
FormIcon factorIcon(MfaFactor factor) => switch (factor) {
  MfaFactor.webauthn => FormIcon.key,
  MfaFactor.totp => FormIcon.phone,
  MfaFactor.emailOtp => FormIcon.mail,
  MfaFactor.recoveryCode => FormIcon.lock,
};

WordingKey _factorTitle(MfaFactor factor) => switch (factor) {
  MfaFactor.webauthn => WordingKey.mfaChallengeMethodsWebauthnTitle,
  MfaFactor.totp => WordingKey.mfaChallengeMethodsTotpTitle,
  MfaFactor.emailOtp => WordingKey.mfaChallengeMethodsEmailOtpTitle,
  MfaFactor.recoveryCode => WordingKey.mfaChallengeMethodsRecoveryCodeTitle,
};

WordingKey _factorDetail(MfaFactor factor) => switch (factor) {
  MfaFactor.webauthn => WordingKey.mfaChallengeMethodsWebauthnDetail,
  MfaFactor.totp => WordingKey.mfaChallengeMethodsTotpDetail,
  MfaFactor.emailOtp => WordingKey.mfaChallengeMethodsEmailOtpDetail,
  MfaFactor.recoveryCode => WordingKey.mfaChallengeMethodsRecoveryCodeDetail,
};

/// The codes the step that follows carries.
List<String> recoveryCodesOf(AfterCodes next) => switch (next) {
  AfterCodesSignedIn(:final step) => step.recoveryCodes ?? const [],
  AfterCodesProfile(:final hold) => hold.recoveryCodes ?? const [],
};

/// The describers of the second factor.
extension MfaScreens on Screens {
  /// The second factor, as `#mfaChallenge`: the panel of the factor chosen,
  /// and a row for each factor offered to choose another. A locked or
  /// expired challenge leaves only the way back.
  ScreenContent mfaChallenge(MfaChallengePage page, FormMessage? alert) {
    final back = backToSignIn();

    // A challenge that offers only a security key, on a device that cannot
    // use one, leaves nothing to answer with: the way back, and why.
    if (page.ended || page.factors.isEmpty) {
      return ScreenContent(
        heading: t(WordingKey.mfaChallengeTitle),
        subtitle: t(WordingKey.mfaChallengeSubtitle),
        alert: page.ended
            ? alert
            : FormMessage(
                MessageTone.error,
                t(WordingKey.mfaEnrollWebauthnUnsupportedDevice),
              ),
        sections: [
          [back],
        ],
      );
    }

    final (panel, focus) = _challengePanel(page);
    final rows = [
      for (final factor in page.factors)
        MethodRow(
          title: t(_factorTitle(factor)),
          detail: t(_factorDetail(factor)),
          icon: factorIcon(factor),
          selected: factor == page.active,
          action: ChooseFactor(factor),
        ),
    ];

    return ScreenContent(
      heading: t(WordingKey.mfaChallengeTitle),
      subtitle: t(WordingKey.mfaChallengeSubtitle),
      alert: alert,
      focus: focus,
      sections: [
        [
          ...panel,
          if (rows.length >= 2)
            MethodRowsBlock(rows, t(WordingKey.mfaChallengeTabsLabel)),
        ],
      ],
    );
  }

  /// The chosen factor's panel, and what takes focus in it.
  (List<Block>, FocusTarget) _challengePanel(MfaChallengePage page) {
    final checkCode = page.fieldError
        ? t(WordingKey.mfaChallengeCheckCode)
        : null;
    final verify = button(
      t(WordingKey.mfaChallengeVerify),
      FormCommand.verifyMfaCode,
    );

    switch (page.active) {
      case MfaFactor.totp || MfaFactor.recoveryCode:
        final totp = page.active == MfaFactor.totp;
        final code = field(
          FieldName.code,
          totp ? FieldRole.oneTimeCode : FieldRole.recoveryCode,
          t(
            totp
                ? WordingKey.mfaChallengeTotpLabel
                : WordingKey.mfaChallengeRecoveryLabel,
          ),
          hint: t(
            totp
                ? WordingKey.mfaChallengeTotpHint
                : WordingKey.mfaChallengeRecoveryHint,
          ),
          error: checkCode,
          maxLength: totp ? _totpLength : _recoveryCodeLength,
          submit: FormCommand.verifyMfaCode,
          code: true,
        );

        return (
          [code, ..._remember(), verify],
          const FieldFocus(FieldName.code),
        );
      case MfaFactor.emailOtp:
        if (!page.emailOtpSent) {
          return (
            [
              ParagraphBlock(t(WordingKey.mfaChallengeEmailOtpSendHint)),
              button(
                t(WordingKey.mfaChallengeEmailOtpSend),
                FormCommand.sendMfaEmailCode,
              ),
            ],
            const ButtonFocus(FormCommand.sendMfaEmailCode),
          );
        }

        final code = field(
          FieldName.code,
          FieldRole.oneTimeCode,
          t(WordingKey.mfaChallengeEmailOtpLabel),
          hint: t(WordingKey.mfaChallengeEmailOtpSentHint),
          error: checkCode,
          maxLength: _emailCodeLength,
          submit: FormCommand.verifyMfaCode,
          code: true,
        );
        final resend = button(
          t(WordingKey.mfaChallengeEmailOtpResend),
          FormCommand.resendMfaEmailCode,
          style: FormButtonStyle.secondary,
          isMain: false,
        );

        return (
          [code, ..._remember(), verify, resend],
          const FieldFocus(FieldName.code),
        );
      case MfaFactor.webauthn:
        return (
          [
            ParagraphBlock(t(WordingKey.mfaChallengeWebauthnHint)),
            if (page.webauthnFailed)
              NoticeBlock(
                FormMessage(
                  MessageTone.error,
                  t(WordingKey.mfaChallengeWebauthnError),
                ),
              ),
            ..._remember(),
            button(
              t(WordingKey.mfaChallengeWebauthnCta),
              FormCommand.verifyMfaWebAuthn,
            ),
          ],
          const ButtonFocus(FormCommand.verifyMfaWebAuthn),
        );
    }
  }

  /// "Remember this device", where the Environment trusts a device for some
  /// days.
  List<Block> _remember() {
    final days = config.mfaTrustedDeviceDays;

    if (days <= 0) {
      return const [];
    }

    final label = t(WordingKey.mfaChallengeRememberDeviceLabel, {
      'days': WordValue.ofInt(days),
    });

    return [checkbox(FieldName.rememberDevice, label, required: false)];
  }

  /// Setting up the second factor the Environment requires, as `#mfaEnroll`,
  /// in the phone's words: the authenticator app on this device is opened
  /// with its link, or given the key to copy, rather than shown a QR code to
  /// scan; or a security key or passkey is added. An expired setup leaves
  /// only the way back.
  ScreenContent mfaEnroll(MfaEnrollPage page, FormMessage? alert) {
    if (page.expired) {
      return ScreenContent(
        heading: t(WordingKey.mfaEnrollTitle),
        subtitle: t(WordingKey.mfaEnrollSubtitle),
        alert: FormMessage(MessageTone.error, t(WordingKey.mfaEnrollExpired)),
        sections: [
          [backToSignIn()],
        ],
      );
    }

    final totp = page.factors.contains(MfaEnrollmentFactor.totp)
        ? page.totp
        : null;
    final keyOffered = page.factors.contains(MfaEnrollmentFactor.webauthn);
    final keyUsable = keyOffered && flow.platform.webAuthn;
    final blocks = <Block>[];
    FocusTarget? focus;

    if (totp != null &&
        (page.active == MfaEnrollmentFactor.totp || !keyUsable)) {
      blocks.addAll(_authenticatorSteps(totp, page));
      focus = const FieldFocus(FieldName.code);
    }

    if (keyOffered && !keyUsable && totp == null) {
      blocks.add(
        NoticeBlock(
          FormMessage(
            MessageTone.error,
            t(WordingKey.mfaEnrollWebauthnUnsupportedDevice),
          ),
        ),
      );
    }

    if (keyUsable &&
        (totp == null || page.active == MfaEnrollmentFactor.webauthn)) {
      blocks.addAll(_securityKeyPanel(page));
      focus = const ButtonFocus(FormCommand.enrollWebAuthn);
    }

    if (totp != null && keyUsable) {
      blocks.add(
        MethodRowsBlock([
          MethodRow(
            title: t(WordingKey.mfaEnrollMethodsTotpTitle),
            detail: t(WordingKey.mfaEnrollMethodsTotpOpenDetail),
            icon: FormIcon.phone,
            selected: page.active == MfaEnrollmentFactor.totp,
            action: const ChooseEnrollFactor(MfaEnrollmentFactor.totp),
          ),
          MethodRow(
            title: t(WordingKey.mfaEnrollMethodsWebauthnTitle),
            detail: t(WordingKey.mfaEnrollMethodsWebauthnDetail),
            icon: FormIcon.key,
            selected: page.active == MfaEnrollmentFactor.webauthn,
            action: const ChooseEnrollFactor(MfaEnrollmentFactor.webauthn),
          ),
        ], t(WordingKey.mfaEnrollTabsLabel)),
      );
    }

    return ScreenContent(
      heading: t(WordingKey.mfaEnrollTitle),
      subtitle: t(WordingKey.mfaEnrollSubtitle),
      alert: alert,
      focus: focus,
      sections: [blocks],
    );
  }

  /// The authenticator app's steps: add the account to the app on this
  /// device by its link or by the key, then name the factor and type the
  /// first code it shows.
  List<Block> _authenticatorSteps(
    CanopyMfaEnrollmentTotp totp,
    MfaEnrollPage page,
  ) {
    final adding = <Block>[
      StepBlock(1, t(WordingKey.mfaEnrollOpenStep)),
      ParagraphBlock(t(WordingKey.mfaEnrollOpenBody)),
      if (totp.otpauthUri.isNotEmpty)
        button(
          t(WordingKey.mfaEnrollOpenApp),
          OpenAuthenticator(totp.otpauthUri),
          style: FormButtonStyle.secondary,
          isMain: false,
        ),
      if (page.appNotOpened)
        NoticeBlock(
          FormMessage(MessageTone.warning, t(WordingKey.mfaEnrollNoApp)),
        ),
      // The key with the line that names it, as one block: the line is a
      // label, the box under it.
      if (totp.manualEntryKey.isNotEmpty)
        CopyBoxBlock(
          totp.manualEntryKey,
          t(WordingKey.shellCopy),
          t(WordingKey.shellCopied),
          t(WordingKey.mfaEnrollManualKey),
        ),
    ];
    final verifying = <Block>[
      StepBlock(2, t(WordingKey.mfaEnrollVerifyStep)),
      field(
        FieldName.factorLabel,
        FieldRole.text,
        t(WordingKey.mfaEnrollNameLabel),
        maxLength: _factorLabelLength,
        submit: FormCommand.enrollTotp,
      ),
      field(
        FieldName.code,
        FieldRole.oneTimeCode,
        t(WordingKey.mfaEnrollCodeLabel),
        maxLength: _totpLength,
        submit: FormCommand.enrollTotp,
        code: true,
      ),
      button(t(WordingKey.mfaEnrollVerifyAndContinue), FormCommand.enrollTotp),
    ];

    return [
      GroupBlock(adding, ruled: false),
      GroupBlock(verifying, ruled: true),
    ];
  }

  /// Adding a security key or passkey: the system asks the person to
  /// confirm.
  List<Block> _securityKeyPanel(MfaEnrollPage page) => [
    ParagraphBlock(t(WordingKey.mfaEnrollWebauthnBodyDevice)),
    if (config.passkeyLoginEnabled)
      ParagraphBlock(t(WordingKey.mfaEnrollWebauthnSignsIn)),
    field(
      FieldName.factorLabel,
      FieldRole.text,
      t(WordingKey.mfaEnrollNameLabel),
      maxLength: _factorLabelLength,
    ),
    if (page.webauthnFailed)
      NoticeBlock(
        FormMessage(MessageTone.error, t(WordingKey.mfaEnrollWebauthnError)),
      ),
    button(t(WordingKey.mfaEnrollWebauthnCta), FormCommand.enrollWebAuthn),
  ];

  /// The recovery codes of a factor just set up, shown once, as
  /// `#recoveryCodes`: the warning, the codes, Copy and "Save or share" side
  /// by side, and the box that says they were saved, which is checked when
  /// Continue is pressed rather than by the form's own checks.
  ScreenContent recoveryCodes(MfaEnrollmentCodesPage page, FormMessage? alert) {
    final codes = recoveryCodesOf(page.next);
    final text = codes.join('\n');
    // Said once Continue was pressed unticked, and gone as soon as the box is
    // ticked.
    final error = page.ackError && !fields.acknowledged
        ? t(WordingKey.recoveryCodesAcknowledgeRequired)
        : null;
    final copy = button(
      t(WordingKey.shellCopy),
      CopyText(text),
      style: FormButtonStyle.secondary,
      isMain: false,
      icon: FormIcon.copy,
    ).withDoneLabel(t(WordingKey.shellCopied));
    final share = button(
      t(WordingKey.recoveryCodesShare),
      ShareText(text),
      style: FormButtonStyle.secondary,
      isMain: false,
      icon: FormIcon.share,
    );

    return ScreenContent(
      heading: t(WordingKey.recoveryCodesTitle),
      subtitle: t(WordingKey.recoveryCodesSubtitle),
      alert: alert,
      focus: page.ackError ? const FieldFocus(FieldName.acknowledgement) : null,
      sections: [
        [
          NoticeBlock(
            FormMessage(
              MessageTone.warning,
              t(WordingKey.recoveryCodesWarning),
            ),
          ),
          CodeGridBlock(codes, t(WordingKey.recoveryCodesListLabel)),
          ActionsBlock([copy, share]),
          checkbox(
            FieldName.acknowledgement,
            t(WordingKey.recoveryCodesAcknowledge),
            required: true,
            error: error,
          ),
          button(
            t(WordingKey.recoveryCodesContinue),
            FormCommand.acknowledgeRecoveryCodes,
          ),
        ],
      ],
    );
  }
}
