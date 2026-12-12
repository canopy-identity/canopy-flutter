part of 'account_screens.dart';

/// The words of the "Verify it's you" in front of a purpose.
class PurposeCopy {
  /// Words with these parts.
  const PurposeCopy({
    required this.heading,
    required this.subtitle,
    required this.callout,
    required this.submit,
    required this.noFactor,
  });

  /// The heading.
  final String heading;

  /// The line under it.
  final String subtitle;

  /// The warning above the fieldset.
  final String callout;

  /// What the submit button says.
  final String submit;

  /// Why there is nothing to prove it with.
  final String noFactor;
}

/// "Verify it's you", adding a method, the recovery codes and the
/// confirmations.
extension AccountProofScreens on AccountScreens {
  /// The words of the "Verify it's you" in front of [purpose].
  PurposeCopy purposeCopy(AccountPurpose purpose) => switch (purpose) {
    RemovePurpose(:final label, :final passkey) => PurposeCopy(
      heading: m(
        passkey
            ? AccountWordingKey.removeFactorPasskeyPageTitle
            : AccountWordingKey.removeFactorPageTitle,
      ),
      subtitle: m(
        passkey
            ? AccountWordingKey.removeFactorPasskeySubtitle
            : AccountWordingKey.removeFactorSubtitle,
        {'label': WordValue.of(label)},
      ),
      callout: m(AccountWordingKey.removeFactorCallout, {
        'label': WordValue.of(label),
      }),
      submit: m(AccountWordingKey.removeFactorSubmit),
      noFactor: m(
        passkey
            ? AccountWordingKey.removeFactorPasskeyNoStepUpProof
            : AccountWordingKey.removeFactorNoStepUpFactor,
      ),
    ),
    RegeneratePurpose() => PurposeCopy(
      heading: m(AccountWordingKey.regenerateCodesPageTitle),
      subtitle: m(AccountWordingKey.regenerateCodesSubtitle),
      callout: m(AccountWordingKey.regenerateCodesCallout),
      submit: m(AccountWordingKey.regenerateCodesSubmit),
      noFactor: m(AccountWordingKey.regenerateCodesNoStepUpFactor),
    ),
    AddPurpose() || AddPasskeyPurpose() => PurposeCopy(
      heading: m(AccountWordingKey.addFactorStepUpTitle),
      subtitle: m(AccountWordingKey.addFactorStepUpSubtitle),
      callout: m(AccountWordingKey.addFactorStepUpCallout),
      submit: m(AccountWordingKey.addFactorStepUpSubmit),
      noFactor: m(AccountWordingKey.addFactorNoStepUpFactor),
    ),
  };

  /// The second factors a "Verify it's you" offers: those the person may
  /// prove with, and for new recovery codes an unused recovery code even when
  /// no other is accepted.
  List<SecondProof> stepUpFactors(AccountPurpose purpose) {
    final proof = this.proof;

    if (proof is FactorsProof) {
      return proof.factors;
    }

    if (purpose is RegeneratePurpose &&
        (held?.recoveryCodesRemaining ?? 0) > 0) {
      return const [SecondProof.recoveryCode];
    }

    return const [];
  }

  // Verify it's you

  /// "Verify it's you" with a second factor: the callout, then under the
  /// legend the chosen factor's panel and a row for each factor to choose
  /// another. With no factor this device can prove with, why, and the first
  /// method to set up where one can be.
  ScreenContent stepUp(StepUpPage page, FormMessage? alert) {
    final copy = purposeCopy(page.purpose);
    final factors = [
      for (final factor in stepUpFactors(page.purpose))
        if (factor != SecondProof.webauthn || platform.webAuthn) factor,
    ];
    final first = factors.firstOrNull;

    if (first == null) {
      return changeScreen(
        heading: copy.heading,
        subtitle: copy.subtitle,
        alert: FormMessage(MessageTone.error, copy.noFactor),
        sections: [
          if (held?.canAddSecondFactor ?? false)
            [
              LinksBlock([
                link(
                  m(AccountWordingKey.addFactorAddFirstButton),
                  const OpenChange(AddSecondFactorChange()),
                ),
              ]),
            ],
        ],
      );
    }

    final chosen = page.active;
    final active =
        (chosen != null && factors.contains(chosen) ? chosen : null) ??
        factors.where((it) => it != SecondProof.webauthn).firstOrNull ??
        first;
    final rows = [
      for (final factor in factors)
        MethodRow(
          title: t(AccountScreens.methodTitle(factor)),
          detail: t(AccountScreens.methodDetail(factor)),
          icon: AccountScreens.proofIcon(factor),
          selected: factor == active,
          action: ChooseStepUpProof(factor),
        ),
    ];
    final fieldset = <Block>[
      HintBlock(m(AccountWordingKey.stepUpIntro)),
      BodyBlock(_panel(active, page, copy)),
      if (rows.length > 1)
        MethodRowsBlock(rows, m(AccountWordingKey.stepUpHeading)),
    ];

    return changeScreen(
      heading: copy.heading,
      subtitle: copy.subtitle,
      alert: alert,
      focus: active == SecondProof.webauthn
          ? const ButtonFocus(FormCommand.proveWithPasskey)
          : const FieldFocus(FieldName.code),
      sections: [
        [
          NoticeBlock(FormMessage(MessageTone.warning, copy.callout)),
          FieldsetBlock(m(AccountWordingKey.stepUpHeading), fieldset),
        ],
      ],
    );
  }

  /// The chosen factor's panel: the passkey's prompt, or the code and Cancel
  /// beside the submit.
  List<Block> _panel(SecondProof factor, StepUpPage page, PurposeCopy copy) {
    if (factor == SecondProof.webauthn) {
      return [
        ParagraphBlock(m(AccountWordingKey.stepUpWebauthnHint)),
        if (page.webauthnFailed)
          NoticeBlock(
            FormMessage(
              MessageTone.error,
              m(AccountWordingKey.stepUpWebauthnError),
            ),
          ),
        button(copy.submit, FormCommand.proveWithPasskey, icon: FormIcon.key),
      ];
    }

    final totp = factor == SecondProof.totp;

    return [
      field(
        FieldName.code,
        totp ? FieldRole.oneTimeCode : FieldRole.recoveryCode,
        m(
          totp
              ? AccountWordingKey.stepUpTotpLabel
              : AccountWordingKey.stepUpRecoveryLabel,
        ),
        hint: m(
          totp
              ? AccountWordingKey.stepUpTotpHint
              : AccountWordingKey.stepUpRecoveryHint,
        ),
        error: page.fieldError ? m(AccountWordingKey.stepUpCheckCode) : null,
        maxLength: totp ? accountTotpLength : accountRecoveryCodeLength,
        submit: FormCommand.proveStepUp,
        code: true,
      ),
      submitWithCancel(button(copy.submit, FormCommand.proveStepUp)),
    ];
  }

  /// "Verify it's you" for a person with no second factor: the current
  /// password, or with none a code emailed to their address; with neither,
  /// why.
  ScreenContent firstProof(FirstProofPage page, FormMessage? alert) {
    final purpose = page.purpose;
    final passkeyAdd = purpose is AddPasskeyPurpose;
    var heading = m(AccountWordingKey.addFactorStepUpTitle);
    var subtitle = m(
      passkeyAdd
          ? AccountWordingKey.addFactorPasskeyStepUpSubtitle
          : AccountWordingKey.addFactorFirstStepUpSubtitle,
    );
    var noProof = m(
      passkeyAdd
          ? AccountWordingKey.addFactorPasskeyNoStepUpProof
          : AccountWordingKey.addFactorNoFirstStepUpProof,
    );
    var submit = m(AccountWordingKey.addFactorStepUpSubmit);

    if (purpose is RemovePurpose) {
      final copy = purposeCopy(purpose);

      heading = copy.heading;
      subtitle = copy.subtitle;
      noProof = m(
        purpose.passkey
            ? AccountWordingKey.removeFactorPasskeyNoStepUpProof
            : AccountWordingKey.removeFactorNoFirstStepUpProof,
      );
      submit = m(AccountWordingKey.removeFactorSubmit);
    }

    return switch (proof) {
      PasswordProof() => changeScreen(
        heading: heading,
        subtitle: subtitle,
        alert: alert,
        focus: const FieldFocus(FieldName.currentPassword),
        sections: [
          [
            field(
              FieldName.currentPassword,
              FieldRole.currentPassword,
              m(AccountWordingKey.passwordCurrentLabel),
              error: page.errorField == AccountField.currentPassword
                  ? m(AccountWordingKey.accountCheckCurrent)
                  : null,
              submit: FormCommand.submitFirstProof,
            ),
            submitWithCancel(button(submit, FormCommand.submitFirstProof)),
          ],
        ],
      ),
      EmailCodeProof() when !page.codeSent => emailCodeIntro(
        heading,
        subtitle,
        alert,
      ),
      EmailCodeProof() => changeScreen(
        heading: heading,
        subtitle: subtitle,
        alert: alert ?? codeSentAlert(),
        focus: const FieldFocus(FieldName.code),
        sections: [
          [
            emailCodeField(page.errorField, FormCommand.submitFirstProof),
            submitWithCancel(button(submit, FormCommand.submitFirstProof)),
          ],
          resendPart(),
        ],
      ),
      FactorsProof() || NoProof() => changeScreen(
        heading: heading,
        alert: FormMessage(MessageTone.error, noProof),
      ),
    };
  }

  // Adding a method

  /// Choosing the method to add: a card for each kind the Environment
  /// allows.
  ScreenContent addMethod(FormMessage? alert) {
    final kinds = held?.secondFactorKinds ?? const [];

    return changeScreen(
      heading: m(AccountWordingKey.addFactorPageTitle),
      subtitle: m(AccountWordingKey.addFactorPickerSubtitle),
      alert: alert,
      sections: [
        [
          if (kinds.contains(CanopySecondFactorKind.totp))
            ChoiceBlock(
              icon: FormIcon.phone,
              title: m(AccountWordingKey.addFactorTotpCardTitle),
              detail: m(AccountWordingKey.addFactorTotpCardBody),
              action: FormCommand.startAuthenticatorSetup,
            ),
          if (kinds.contains(CanopySecondFactorKind.webauthn) &&
              platform.webAuthn)
            ChoiceBlock(
              icon: FormIcon.key,
              title: m(AccountWordingKey.addFactorWebauthnCardTitle),
              detail: m(AccountWordingKey.addFactorWebauthnCardBody),
              action: FormCommand.openSecurityKeySetup,
            ),
        ],
      ],
    );
  }

  /// Setting up an authenticator app, in the phone's words: the app on this
  /// device opened with its link, or given the key to copy, rather than a QR
  /// code to scan; then the name and the first code it shows. An expired
  /// setup says so and offers nothing more.
  ScreenContent addTotp(TotpSetupPage page, FormMessage? alert) {
    final heading = m(AccountWordingKey.addFactorTotpPageTitle);

    if (page.expired) {
      return changeScreen(
        heading: heading,
        alert: FormMessage(
          MessageTone.error,
          m(AccountWordingKey.addFactorTotpSessionExpired),
        ),
      );
    }

    final enrollment = page.enrollment;
    final adding = <Block>[
      if (enrollment.otpauthUri.isNotEmpty)
        button(
          m(AccountWordingKey.addFactorTotpOpenApp),
          OpenAuthenticator(enrollment.otpauthUri),
          style: FormButtonStyle.secondary,
          isMain: false,
        ),
      if (page.appNotOpened)
        NoticeBlock(
          FormMessage(
            MessageTone.warning,
            m(AccountWordingKey.addFactorTotpNoApp),
          ),
        ),
      if (enrollment.manualEntryKey.isNotEmpty)
        CopyBoxBlock(
          enrollment.manualEntryKey,
          t(WordingKey.shellCopy),
          t(WordingKey.shellCopied),
          m(AccountWordingKey.addFactorTotpManualKey),
        ),
    ];
    final verifying = <Block>[
      field(
        FieldName.factorLabel,
        FieldRole.text,
        m(AccountWordingKey.addFactorTotpLabelField),
        hint: m(AccountWordingKey.addFactorTotpLabelHint),
        maxLength: accountFactorLabelLength,
        submit: FormCommand.verifyAuthenticator,
      ),
      field(
        FieldName.code,
        FieldRole.oneTimeCode,
        m(AccountWordingKey.addFactorTotpCodeField),
        error: page.codeRejected
            ? m(AccountWordingKey.addFactorTotpEnterCurrent)
            : null,
        maxLength: accountTotpLength,
        submit: FormCommand.verifyAuthenticator,
        code: true,
      ),
      submitWithCancel(
        button(
          m(AccountWordingKey.addFactorTotpSubmit),
          FormCommand.verifyAuthenticator,
        ),
      ),
    ];

    return changeScreen(
      heading: heading,
      subtitle: m(AccountWordingKey.addFactorTotpOpenSubtitle),
      alert: page.codeRejected
          ? FormMessage(
              MessageTone.error,
              m(AccountWordingKey.addFactorTotpInvalidCode),
            )
          : alert,
      focus: const FieldFocus(FieldName.code),
      sections: [
        adding.isEmpty
            ? [GroupBlock(verifying, ruled: false)]
            : [
                GroupBlock(adding, ruled: false),
                GroupBlock(verifying, ruled: true),
              ],
      ],
    );
  }

  /// Adding a security key, or a passkey to sign in with: the system's
  /// prompt does the work; a device that cannot run it says so, with the
  /// authenticator app in its place where that is allowed.
  ScreenContent addWebAuthn(bool passkey, bool failed, FormMessage? alert) {
    final heading = m(
      passkey
          ? AccountWordingKey.addFactorWebauthnPasskeyPageTitle
          : AccountWordingKey.addFactorWebauthnPageTitle,
    );
    final usable = passkey ? platform.passkeys : platform.webAuthn;

    if (!usable) {
      final offersApp =
          !passkey &&
          (held?.secondFactorKinds.contains(CanopySecondFactorKind.totp) ??
              false);
      final unsupported = m(
        passkey
            ? AccountWordingKey.addFactorWebauthnPasskeyDeviceUnsupported
            : AccountWordingKey.addFactorWebauthnDeviceUnsupported,
      );

      return changeScreen(
        heading: heading,
        alert: alert,
        sections: [
          [
            NoticeBlock(FormMessage(MessageTone.warning, unsupported)),
            if (offersApp)
              LinksBlock([
                link(
                  m(AccountWordingKey.addFactorWebauthnUseAuthenticator),
                  FormCommand.startAuthenticatorSetup,
                ),
              ]),
          ],
        ],
      );
    }

    return changeScreen(
      heading: heading,
      alert: alert,
      focus: const FieldFocus(FieldName.factorLabel),
      sections: [
        [
          ParagraphBlock(m(AccountWordingKey.addFactorWebauthnDeviceSubtitle)),
          field(
            FieldName.factorLabel,
            FieldRole.text,
            m(
              passkey
                  ? AccountWordingKey.addFactorWebauthnPasskeyLabelField
                  : AccountWordingKey.addFactorWebauthnLabelField,
            ),
            hint: m(AccountWordingKey.addFactorWebauthnLabelHint),
            maxLength: accountFactorLabelLength,
            submit: AddKey(passkey: passkey),
          ),
          if (failed)
            NoticeBlock(
              FormMessage(
                MessageTone.error,
                m(
                  passkey
                      ? AccountWordingKey.addFactorWebauthnPasskeyCeremonyFailed
                      : AccountWordingKey.addFactorWebauthnCeremonyFailed,
                ),
              ),
            ),
          button(
            m(
              passkey
                  ? AccountWordingKey.addFactorWebauthnPasskeyCta
                  : AccountWordingKey.addFactorWebauthnCta,
            ),
            AddKey(passkey: passkey),
          ),
        ],
      ],
    );
  }

  // The recovery codes

  /// The recovery codes, shown once: the warning, the codes, Copy and "Save
  /// or share" side by side, and the box that says they were saved, checked
  /// when Continue is pressed. The screen has no way back but Continue.
  ScreenContent codes(CodesPage page, FormMessage? alert) {
    final text = page.codes.join('\n');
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
          CodeGridBlock(page.codes, t(WordingKey.recoveryCodesListLabel)),
          ActionsBlock([copy, share]),
          checkbox(
            FieldName.acknowledgement,
            t(WordingKey.recoveryCodesAcknowledge),
            required: true,
            error: error,
          ),
          button(
            t(WordingKey.recoveryCodesContinue),
            FormCommand.continueFromCodes,
          ),
        ],
      ],
      wide: true,
    );
  }

  // Confirming

  /// Signing out everywhere else, or no longer trusting any device: signing
  /// out may take this device too.
  ScreenContent confirm(ConfirmKind kind, FormMessage? alert) {
    final signOut = kind == ConfirmKind.signOutEverywhere;

    return changeScreen(
      heading: m(
        signOut
            ? AccountWordingKey.confirmSignOutEverywhereTitle
            : AccountWordingKey.confirmRevokeAllDevicesTitle,
      ),
      subtitle: m(
        signOut
            ? AccountWordingKey.confirmSignOutEverywhereBody
            : AccountWordingKey.confirmRevokeAllDevicesBody,
      ),
      alert: alert,
      sections: [
        [
          if (signOut)
            checkbox(
              FieldName.includeThisDevice,
              m(AccountWordingKey.confirmSignOutEverywhereIncludeThisDevice),
              required: false,
            ),
          submitWithCancel(
            button(
              m(
                signOut
                    ? AccountWordingKey.confirmSignOutEverywhereSubmit
                    : AccountWordingKey.confirmRevokeAllDevicesSubmit,
              ),
              FormCommand.confirmChange,
              style: FormButtonStyle.danger,
            ),
          ),
        ],
      ],
    );
  }
}
