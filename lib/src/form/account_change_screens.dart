part of 'account_screens.dart';

/// The "Verify it's you" fieldset a change form carries, and what takes
/// focus.
class StepUpFields {
  /// The fieldset [block], focusing [focus].
  const StepUpFields(this.block, this.focus);

  /// The fieldset.
  final Block block;

  /// What takes focus.
  final FocusTarget? focus;
}

/// The proof part of a change form, and what takes focus for a refused code.
class _ProofBlocks {
  const _ProofBlocks(this.blocks, this.codeFocus);

  final List<Block> blocks;
  final FocusTarget? codeFocus;
}

/// The change screens: the password, the address and the linked accounts,
/// and the pieces every change screen shares.
extension AccountChangeScreens on AccountScreens {
  /// A refused field's line.
  static AccountWordingKey hint(AccountField field) => switch (field) {
    AccountField.currentPassword => AccountWordingKey.accountCheckCurrent,
    AccountField.newPassword => AccountWordingKey.accountChooseDifferent,
    AccountField.confirmPassword => AccountWordingKey.accountEnterSameTwice,
    AccountField.newEmail => AccountWordingKey.accountEnterDifferentAddress,
    AccountField.code => AccountWordingKey.stepUpCheckCode,
  };

  /// The line under [field] when the last refusal was about it.
  String? fieldError(ChangeForm form, AccountField field) =>
      form.errorField == field ? m(hint(field)) : null;

  /// Cancel and the form's main button side by side, each half the row:
  /// Cancel saves nothing and goes back to the security settings.
  Block submitWithCancel(ButtonBlock submit) => ActionsBlock([
    button(
      m(AccountWordingKey.cancel),
      FormCommand.backToSecurity,
      style: FormButtonStyle.secondary,
      isMain: false,
    ),
    submit,
  ]);

  /// The code emailed to confirm it's them.
  Block emailCodeField(AccountField? errorField, FormAction submit) => field(
    FieldName.code,
    FieldRole.oneTimeCode,
    m(AccountWordingKey.emailCodeLabel),
    error: errorField == AccountField.code
        ? m(AccountWordingKey.stepUpCheckCode)
        : null,
    maxLength: accountEmailCodeLength,
    submit: submit,
    code: true,
  );

  /// "Send another code", as its own part under a form that takes an
  /// emailed code.
  List<Block> resendPart() => [
    button(
      m(AccountWordingKey.emailCodeResend),
      FormCommand.resendStepUpCode,
      style: FormButtonStyle.secondary,
      isMain: false,
    ),
  ];

  /// The first step of a change for a person who proves it's them with an
  /// emailed code: what will happen, and "Email me a code", which takes
  /// focus.
  ScreenContent emailCodeIntro(
    String heading,
    String? subtitle,
    FormMessage? alert,
  ) => changeScreen(
    heading: heading,
    subtitle: subtitle,
    alert: alert,
    focus: const ButtonFocus(FormCommand.sendStepUpCode),
    sections: [
      [
        ParagraphBlock(
          m(AccountWordingKey.emailCodeIntro, {
            'email': WordValue.of(data?.profile.email ?? ''),
          }),
        ),
      ],
      [button(m(AccountWordingKey.emailCodeSend), FormCommand.sendStepUpCode)],
    ],
  );

  /// "We sent a 6-digit code to …", while a change form takes an emailed
  /// code.
  FormMessage codeSentAlert() => FormMessage(
    MessageTone.success,
    m(AccountWordingKey.emailCodeSent, {
      'email': WordValue.of(data?.profile.email ?? ''),
    }),
  );

  /// A change screen: the wide column and the way back above the heading.
  ScreenContent changeScreen({
    required String heading,
    String? subtitle,
    required FormMessage? alert,
    FocusTarget? focus,
    List<List<Block>> sections = const [],
  }) => ScreenContent(
    heading: heading,
    subtitle: subtitle,
    alert: alert,
    focus: focus,
    sections: sections,
    back: link(
      m(AccountWordingKey.backToSecurity),
      FormCommand.backToSecurity,
      back: true,
    ),
    wide: true,
  );

  /// The "Verify it's you" fieldset a change form carries for a person with
  /// a second factor: the choice when there are several, the code, and a
  /// passkey answered through the system's prompt, chosen first where this
  /// device can use one. What takes focus is the code, unless the passkey is
  /// chosen.
  StepUpFields stepUpFields(
    List<SecondProof> factors,
    ChangeForm form,
    FormAction submit,
  ) {
    final usable = platform.webAuthn;
    final offered = [
      for (final factor in factors)
        if (factor != SecondProof.webauthn || usable) factor,
    ];
    final codeFactors = [
      for (final factor in factors)
        if (factor != SecondProof.webauthn) factor,
    ];
    final hasPasskey = factors.contains(SecondProof.webauthn);
    final active = AccountScreens.activeProof(
      factors,
      form.selected,
      passkeyUsable: usable,
    );
    final passkey = active == SecondProof.webauthn;
    var intro = m(AccountWordingKey.stepUpIntro);

    if (factors.length == 1) {
      intro += ' ${m(AccountScreens.proofHint(factors.first))}';
    }

    final blocks = <Block>[
      HintBlock(intro),
      if (factors.length > 1)
        RadioChoicesBlock(
          [
            for (final factor in offered)
              RadioItem(
                m(AccountScreens.proofTab(factor)),
                selected: factor == active,
                action: ChooseStepUpProof(factor),
              ),
          ],
          m(AccountWordingKey.stepUpHeading),
          disabled: activity != null,
        ),
      if (codeFactors.isNotEmpty && !passkey)
        field(
          FieldName.code,
          FieldRole.recoveryCode,
          m(AccountWordingKey.stepUpCodeLabel),
          error: fieldError(form, AccountField.code),
          maxLength: accountRecoveryCodeLength,
          submit: submit,
          code: true,
        ),
      if (hasPasskey && passkey)
        HintBlock(m(AccountWordingKey.stepUpWebauthnHint)),
      if (hasPasskey &&
          ((passkey && form.webauthnFailed) ||
              (!usable && codeFactors.isEmpty)))
        NoticeBlock(
          FormMessage(
            MessageTone.error,
            m(AccountWordingKey.stepUpWebauthnError),
          ),
        ),
    ];

    return StepUpFields(
      FieldsetBlock(m(AccountWordingKey.stepUpHeading), blocks),
      passkey ? null : const FieldFocus(FieldName.code),
    );
  }

  /// The fieldset for a second factor or the emailed code.
  _ProofBlocks _proofBlocks(ChangeForm form, FormAction submit) =>
      switch (proof) {
        FactorsProof(:final factors) => switch (stepUpFields(
          factors,
          form,
          submit,
        )) {
          final fieldset => _ProofBlocks([fieldset.block], fieldset.focus),
        },
        EmailCodeProof() => _ProofBlocks([
          emailCodeField(form.errorField, submit),
        ], const FieldFocus(FieldName.code)),
        PasswordProof() || NoProof() => const _ProofBlocks([], null),
      };

  // The password

  /// Changing the password, or setting a first one.
  ScreenContent password(ChangeForm form, FormMessage? alert) {
    final setting = held == null ? false : !held!.canChangePassword;
    final heading = m(
      setting
          ? AccountWordingKey.passwordSetPageTitle
          : AccountWordingKey.passwordPageTitle,
    );
    final subtitle = m(
      setting
          ? AccountWordingKey.passwordSetSubtitle
          : AccountWordingKey.passwordSubtitle,
    );
    final emailCode = proof is EmailCodeProof;

    if (emailCode && !form.codeSent) {
      return emailCodeIntro(heading, subtitle, alert);
    }

    final policy = config.passwordPolicy;
    final proven = _proofBlocks(form, FormCommand.savePassword);
    final blocks = <Block>[
      if (!setting)
        field(
          FieldName.currentPassword,
          FieldRole.currentPassword,
          m(AccountWordingKey.passwordCurrentLabel),
          error: fieldError(form, AccountField.currentPassword),
          submit: FormCommand.savePassword,
        ),
      field(
        FieldName.password,
        FieldRole.newPassword,
        m(AccountWordingKey.passwordNewLabel),
        error: fieldError(form, AccountField.newPassword),
        submit: FormCommand.savePassword,
      ),
      field(
        FieldName.confirmPassword,
        FieldRole.newPassword,
        m(AccountWordingKey.passwordConfirmLabel),
        note: t(WordingKey.resetPasswordPolicyHint, {
          'min': WordValue.ofInt(policy.minLength),
          'max': WordValue.ofInt(policy.maxLength),
        }),
        error: fieldError(form, AccountField.confirmPassword),
        submit: FormCommand.savePassword,
      ),
      ...proven.blocks,
      submitWithCancel(
        button(
          m(
            setting
                ? AccountWordingKey.passwordSetSubmit
                : AccountWordingKey.passwordSubmit,
          ),
          FormCommand.savePassword,
        ),
      ),
    ];
    final focus = switch (form.errorField) {
      AccountField.currentPassword => const FieldFocus(
        FieldName.currentPassword,
      ),
      AccountField.newPassword => const FieldFocus(FieldName.password),
      AccountField.confirmPassword => const FieldFocus(
        FieldName.confirmPassword,
      ),
      AccountField.code => proven.codeFocus,
      AccountField.newEmail || null => FieldFocus(
        setting ? FieldName.password : FieldName.currentPassword,
      ),
    };

    return changeScreen(
      heading: heading,
      subtitle: subtitle,
      alert: alert ?? (emailCode ? codeSentAlert() : null),
      focus: focus,
      sections: [blocks, if (emailCode) resendPart()],
    );
  }

  // The address

  /// Changing the address: an address the identity provider manages says so
  /// and offers nothing more.
  ScreenContent email(EmailPage page, FormMessage? alert) {
    final heading = m(AccountWordingKey.emailPageTitle);
    final subtitle = m(AccountWordingKey.formEmailChangeSubtitle);

    if (page.ssoManaged) {
      return changeScreen(
        heading: heading,
        subtitle: subtitle,
        alert: FormMessage(
          MessageTone.error,
          m(AccountWordingKey.accountSsoManaged),
        ),
      );
    }

    final emailCode = proof is EmailCodeProof;

    if (emailCode && !page.form.codeSent) {
      return emailCodeIntro(heading, subtitle, alert);
    }

    final proven = _proofBlocks(page.form, FormCommand.requestEmailChange);
    final blocks = <Block>[
      field(
        FieldName.email,
        FieldRole.email,
        m(AccountWordingKey.emailNewLabel),
        error: fieldError(page.form, AccountField.newEmail),
        submit: FormCommand.requestEmailChange,
      ),
      if (held?.canChangePassword ?? false)
        field(
          FieldName.currentPassword,
          FieldRole.currentPassword,
          m(AccountWordingKey.emailPasswordLabel),
          error: fieldError(page.form, AccountField.currentPassword),
          submit: FormCommand.requestEmailChange,
        ),
      ...proven.blocks,
      submitWithCancel(
        button(
          m(AccountWordingKey.formEmailChangeSend),
          FormCommand.requestEmailChange,
        ),
      ),
    ];
    final focus = switch (page.form.errorField) {
      AccountField.currentPassword => const FieldFocus(
        FieldName.currentPassword,
      ),
      AccountField.code => proven.codeFocus,
      AccountField.newEmail ||
      AccountField.newPassword ||
      AccountField.confirmPassword ||
      null => const FieldFocus(FieldName.email),
    };

    return changeScreen(
      heading: heading,
      subtitle: subtitle,
      alert: alert ?? (emailCode ? codeSentAlert() : null),
      focus: focus,
      sections: [blocks, if (emailCode) resendPart()],
    );
  }

  /// The code emailed to the new address, which makes it the sign-in
  /// address.
  ScreenContent emailCode(String address, FormMessage? alert) => changeScreen(
    heading: m(AccountWordingKey.formEmailChangeHeading),
    subtitle: m(AccountWordingKey.formEmailChangeCodeBody, {
      'email': WordValue.of(address),
    }),
    alert: alert,
    focus: const FieldFocus(FieldName.code),
    sections: [
      [
        field(
          FieldName.code,
          FieldRole.oneTimeCode,
          m(AccountWordingKey.formEmailChangeCodeLabel),
          maxLength: accountTotpLength,
          submit: FormCommand.confirmEmailChange,
          code: true,
        ),
        button(
          m(AccountWordingKey.formEmailChangeConfirm),
          FormCommand.confirmEmailChange,
        ),
      ],
    ],
  );

  // Linked accounts

  /// Linking or unlinking a social account.
  ScreenContent linked(LinkedPage page, FormMessage? alert) {
    final link = page.action == LinkedAction.link;
    final name = {'name': WordValue.of(page.name)};
    final heading = m(
      link
          ? AccountWordingKey.linkedAccountsLinkTitle
          : AccountWordingKey.linkedAccountsUnlinkTitle,
      name,
    );
    final subtitle = m(
      link
          ? AccountWordingKey.linkedAccountsLinkSubtitle
          : AccountWordingKey.linkedAccountsUnlinkSubtitle,
      name,
    );
    final emailCode = proof is EmailCodeProof;

    if (emailCode && !page.form.codeSent) {
      return emailCodeIntro(heading, subtitle, alert);
    }

    final proven = _proofBlocks(page.form, FormCommand.submitLinked);
    final password = held?.canChangePassword ?? false;
    final blocks = <Block>[
      if (password)
        field(
          FieldName.currentPassword,
          FieldRole.currentPassword,
          m(AccountWordingKey.emailPasswordLabel),
          error: fieldError(page.form, AccountField.currentPassword),
          submit: FormCommand.submitLinked,
        ),
      ...proven.blocks,
      submitWithCancel(
        button(
          m(
            link
                ? AccountWordingKey.linkedAccountsLinkSubmit
                : AccountWordingKey.linkedAccountsUnlinkSubmit,
            name,
          ),
          FormCommand.submitLinked,
        ),
      ),
    ];
    final FocusTarget? focus;

    if (page.form.errorField == AccountField.code) {
      focus = proven.codeFocus;
    } else if (password) {
      focus = const FieldFocus(FieldName.currentPassword);
    } else {
      focus = proven.codeFocus ?? const ButtonFocus(FormCommand.submitLinked);
    }

    return changeScreen(
      heading: heading,
      subtitle: subtitle,
      alert: alert ?? (emailCode ? codeSentAlert() : null),
      focus: focus,
      sections: [blocks, if (emailCode) resendPart()],
    );
  }
}
