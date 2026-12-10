part of 'account_model.dart';

/// "Verify it's you", adding a method, the recovery codes and the
/// confirmations.
extension AccountModelMethods on AccountModel {
  // Verify it's you

  /// Proves it's them on "Verify it's you" with the code typed for the
  /// factor shown.
  Future<void> proveStepUp() async {
    final current = state?.page;
    final screens = this.screens;

    if (current is! StepUpAccountPage || screens == null) {
      return;
    }

    final page = current.page;
    final factors = [
      for (final factor in screens.stepUpFactors(page.purpose))
        if (factor != SecondProof.webauthn || screens.platform.webAuthn) factor,
    ];
    final active = page.active;
    final factor =
        (active != null && factors.contains(active) ? active : null) ??
        factors.where((it) => it != SecondProof.webauthn).firstOrNull ??
        factors.firstOrNull;

    if (factor == null ||
        factor == SecondProof.webauthn ||
        !drawnInputsPass(FormCommand.proveStepUp)) {
      return;
    }

    await _prove(page, factor, fields.code, FormCommand.proveStepUp);
  }

  /// Proves it's them on "Verify it's you" with a passkey or security key,
  /// through the system.
  Future<void> proveWithPasskey() async {
    final current = state?.page;

    if (current is! StepUpAccountPage) {
      return;
    }

    await _prove(
      current.page,
      SecondProof.webauthn,
      '',
      FormCommand.proveWithPasskey,
    );
  }

  /// Proves it's them with [factor], then makes the change it was in front
  /// of; a refusal stays on the screen with the factor chosen.
  Future<void> _prove(
    StepUpPage page,
    SecondProof factor,
    String code,
    FormAction action,
  ) => act(action, () async {
    try {
      await stepUp(factor, code);
    } on Exception catch (error) {
      if (SessionOver.ends(error)) {
        rethrow;
      }

      if (error is PasskeyFailed) {
        go(
          AccountState(
            StepUpAccountPage(
              page.copyWith(active: factor, webauthnFailed: true),
            ),
          ),
        );
      } else {
        go(
          AccountState(
            StepUpAccountPage(
              page.copyWith(
                active: factor,
                fieldError: true,
                webauthnFailed: false,
              ),
            ),
            alert: accountRefusal(error).message,
          ),
        );
      }

      return;
    }

    await afterProof(page.purpose);
  });

  /// Proves it's them with the password or the emailed code, for a person
  /// with no second factor.
  Future<void> submitFirstProof() async {
    final current = state?.page;
    final security = data?.security;
    final words = this.words;

    if (current is! FirstProofAccountPage ||
        security == null ||
        words == null) {
      return;
    }

    if (!drawnInputsPass(FormCommand.submitFirstProof)) {
      return;
    }

    final page = current.page;
    final byPassword = AccountScreens.proofOf(security) is PasswordProof;
    final typed = fields;

    await act(FormCommand.submitFirstProof, () async {
      try {
        if (byPassword) {
          await client.stepUpWithPassword(typed.currentPassword);
        } else {
          await client.stepUpWithEmailCode(typed.code);
        }
      } on Exception catch (error) {
        if (SessionOver.ends(error)) {
          rethrow;
        }

        final refusal = byPassword
            ? ChangeRefusal(
                message: FormMessage(
                  MessageTone.error,
                  words.named(AccountWordingKey.accountCurrentIncorrect.key),
                ),
                field: AccountField.currentPassword,
              )
            : accountRefusal(error);

        go(
          AccountState(
            FirstProofAccountPage(
              FirstProofPage(
                page.purpose,
                codeSent: true,
                errorField: refusal.field,
              ),
            ),
            alert: refusal.message,
          ),
        );

        return;
      }

      await afterProof(page.purpose);
    });
  }

  /// What follows a proof: the change it was in front of. A removal or new
  /// recovery codes use the proof once, done or refused.
  Future<void> afterProof(AccountPurpose purpose) async {
    switch (purpose) {
      case AddPurpose():
        go(const AccountState(AddMethodAccountPage()));
      case AddPasskeyPurpose():
        go(const AccountState(AddWebAuthnAccountPage(passkey: true)));
      case RemovePurpose(:final id, :final label):
        try {
          await client.removeMfaFactor(id: id, language: language);
        } on Exception {
          await client.clearStepUp();

          rethrow;
        }

        await done(AccountWordingKey.noticeMethodRemoved, label);
      case RegeneratePurpose():
        final CanopyRecoveryCodes batch;

        try {
          batch = await client.regenerateRecoveryCodes(language: language);
        } on Exception {
          await client.clearStepUp();

          rethrow;
        }

        await client.clearStepUp();
        go(
          AccountState(
            CodesAccountPage(
              CodesPage(
                batch.recoveryCodes,
                done: notice(AccountWordingKey.noticeCodesRegenerated),
              ),
            ),
          ),
        );
    }
  }

  // Adding a method

  /// Starts setting up an authenticator app: the setup the screen shows.
  Future<void> startAuthenticatorSetup() => act(
    FormCommand.startAuthenticatorSetup,
    () async {
      go(
        AccountState(
          AddTotpAccountPage(TotpSetupPage(await client.startTotpEnrollment())),
        ),
      );
    },
  );

  /// A security key or passkey chosen as the method to add.
  void openSecurityKeySetup() {
    if (busy || ending) {
      return;
    }

    go(const AccountState(AddWebAuthnAccountPage(passkey: false)));
  }

  /// Opens the authenticator app with the setup's `otpauth://` link; when
  /// nothing opens it, the screen says so beside the key to copy.
  Future<void> openAuthenticator(String url) async {
    final opened = await system?.openUrl(url) ?? false;
    final current = state;
    final page = current?.page;

    if (current == null || page is! AddTotpAccountPage || opened) {
      return;
    }

    redraw(
      current.copyWith(
        page: AddTotpAccountPage(page.page.copyWith(appNotOpened: true)),
      ),
    );
  }

  /// Saves the authenticator app with the code it shows: a setup that
  /// expired says so, a wrong code says so under the field, and anything
  /// else keeps the screen with the refusal.
  Future<void> verifyAuthenticator() async {
    final current = state?.page;
    final words = this.words;

    if (current is! AddTotpAccountPage || words == null) {
      return;
    }

    if (!drawnInputsPass(FormCommand.verifyAuthenticator)) {
      return;
    }

    final page = current.page;
    final typed = fields;

    await act(FormCommand.verifyAuthenticator, () async {
      final CanopyFactorEnrolled result;

      try {
        result = await client.verifyTotpEnrollment(
          enrollmentToken: page.enrollment.enrollmentToken,
          code: typed.code,
          label: typed.factorLabel,
          language: language,
        );
      } on CanopyException catch (refused) {
        switch (refused.code) {
          case 'mfa.enrollment_token_invalid' ||
              'mfa.enrollment_token_mismatch':
            go(AccountState(AddTotpAccountPage(page.copyWith(expired: true))));

            return;
          case 'mfa.totp_code_invalid':
            go(
              AccountState(
                AddTotpAccountPage(page.copyWith(codeRejected: true)),
              ),
            );

            return;
          default:
            go(
              AccountState(
                AddTotpAccountPage(page.copyWith(codeRejected: false)),
              ),
            );

            rethrow;
        }
      }

      final name = typed.factorLabel.trim();

      await _added(
        result.recoveryCodes,
        AccountWordingKey.noticeMethodAdded,
        name.isEmpty
            ? words.named(AccountWordingKey.factorsTypeTotp.key)
            : name,
      );
    });
  }

  /// Adds a security key, or a passkey to sign in with, through the
  /// system's prompt: with no name typed the name field takes focus and
  /// nothing is sent; a prompt that did not add it says so.
  Future<void> addKey({required bool passkey}) async {
    final page = state?.page;

    if (page is! AddWebAuthnAccountPage || page.passkey != passkey) {
      return;
    }

    final name = fields.factorLabel.trim();

    if (name.isEmpty) {
      if (!busy) {
        requestFocus();
      }

      return;
    }

    await act(AddKey(passkey: passkey), () async {
      final CanopyKeyEnrolled result;

      try {
        result = passkey
            ? await client.addSignInPasskey(label: name, language: language)
            : await client.addSecurityKey(label: name, language: language);
      } on Exception catch (error) {
        if (SessionOver.ends(error)) {
          rethrow;
        }

        withdrawPasskeysIfUnavailable(error);
        go(
          AccountState(AddWebAuthnAccountPage(passkey: passkey, failed: true)),
        );

        return;
      }

      await _added(
        result.recoveryCodes ?? const [],
        result.factor.secondFactor
            ? AccountWordingKey.noticeMethodAdded
            : AccountWordingKey.noticePasskeyAdded,
        result.factor.label,
      );
    });
  }

  /// A method added: its recovery codes first when it was the first, else
  /// back to the security settings saying so.
  Future<void> _added(
    List<String> codes,
    AccountWordingKey key,
    String name,
  ) async {
    await client.clearStepUp();

    if (codes.isNotEmpty) {
      go(
        AccountState(
          CodesAccountPage(
            CodesPage(
              codes,
              done: notice(AccountWordingKey.noticeMethodAdded, name),
            ),
          ),
        ),
      );

      return;
    }

    await done(key, name);
  }

  // The recovery codes

  /// Back to the security settings once the codes are saved: an unticked box
  /// says so unsent.
  Future<void> continueFromCodes() async {
    final current = state?.page;

    if (current is! CodesAccountPage) {
      return;
    }

    final page = current.page;

    if (!fields.acknowledged) {
      if (busy || ending) {
        return;
      }

      go(AccountState(CodesAccountPage(page.withAckError(true))));

      return;
    }

    await act(FormCommand.continueFromCodes, () async {
      go(await overview((_) => page.done));
    });
  }

  // Confirming

  /// Does what the confirmation asks: stop trusting every device, sign out
  /// every other session, or with this device too, every session, which
  /// ends the form.
  Future<void> confirmChange() async {
    final page = state?.page;

    if (page is! ConfirmAccountPage) {
      return;
    }

    final everywhere = fields.includeThisDevice;

    await act(FormCommand.confirmChange, () async {
      if (page.kind == ConfirmKind.revokeAllDevices) {
        await client.revokeAllTrustedDevices();
        await done(AccountWordingKey.noticeDevicesRevoked);

        return;
      }

      if (!everywhere) {
        await client.revokeOtherSessions();
        await done(AccountWordingKey.noticeOtherSessionsSignedOut);

        return;
      }

      // The client ends this session as it ends them all; the form says so
      // itself rather than as a session that ran out.
      _signingOut = true;

      try {
        await client.revokeAllSessions();
        end(CanopyAccountOutcome.signedOutEverywhere);
      } finally {
        _signingOut = false;
      }
    });
  }
}
