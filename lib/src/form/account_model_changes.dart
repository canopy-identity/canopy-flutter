part of 'account_model.dart';

/// What a refused change says, and where: the message, the field it belongs
/// under, a passkey that did not prove it, an address the identity provider
/// manages.
class ChangeRefusal {
  /// A refusal saying [message], under [field].
  const ChangeRefusal({
    this.message,
    this.field,
    this.webauthnFailed = false,
    this.ssoManaged = false,
  });

  /// What the alert says.
  final FormMessage? message;

  /// The field it belongs under.
  final AccountField? field;

  /// A passkey or security key did not prove it.
  final bool webauthnFailed;

  /// The identity provider manages the address.
  final bool ssoManaged;
}

/// A passkey or security key that did not prove it's them.
class PasskeyFailed implements Exception {
  /// It did not prove it.
  const PasskeyFailed();

  @override
  String toString() => 'The passkey or security key did not prove it.';
}

/// The codes a link or unlink is refused with, and the refusal each names.
const Map<String, AccountWordingKey> linkRefusals = {
  'social.link_taken': AccountWordingKey.linkedAccountsRefusalsLinkTaken,
  'social.provider_already_linked':
      AccountWordingKey.linkedAccountsRefusalsAlreadyLinked,
  'social.identity_sso_managed':
      AccountWordingKey.linkedAccountsRefusalsSsoManaged,
  'social.provider_not_enabled':
      AccountWordingKey.linkedAccountsRefusalsProviderOff,
  'social.provider_unavailable':
      AccountWordingKey.linkedAccountsRefusalsProviderUnreachable,
  'social.last_sign_in_method':
      AccountWordingKey.linkedAccountsRefusalsLastSignInMethod,
  'social.link_not_found': AccountWordingKey.linkedAccountsRefusalsNotFound,
  'mfa.step_up_email_code_not_offered':
      AccountWordingKey.linkedAccountsRefusalsCodeNotOffered,
  'mfa.email_otp_rate_limited':
      AccountWordingKey.linkedAccountsRefusalsCodeTooSoon,
};

/// The link refusals that name the provider: with no name to give, the form
/// says only that something went wrong.
const Set<AccountWordingKey> namedLinkRefusals = {
  AccountWordingKey.linkedAccountsRefusalsLinkTaken,
  AccountWordingKey.linkedAccountsRefusalsAlreadyLinked,
  AccountWordingKey.linkedAccountsRefusalsProviderOff,
  AccountWordingKey.linkedAccountsRefusalsProviderUnreachable,
  AccountWordingKey.linkedAccountsRefusalsFailed,
};

/// The most characters of a name a notice gives.
const int noticeNameLength = 80;

/// Whether [error] ends the form: it is thrown on, never shown.
bool _passesThrough(Object error) => SessionOver.ends(error);

String? _code(Object error) => error is CanopyException ? error.code : null;

/// Refusals, notices and the proof a change form gives.
extension AccountModelChanges on AccountModel {
  // What a refusal says

  /// What a change form says about a refusal, and the field it belongs to.
  ChangeRefusal accountRefusal(Object error) {
    final words = this.words;

    if (words == null) {
      return const ChangeRefusal();
    }

    ChangeRefusal own(AccountWordingKey key, AccountField? field) =>
        ChangeRefusal(
          message: FormMessage(MessageTone.error, words.named(key.key)),
          field: field,
        );

    switch (_code(error)) {
      case 'auth.current_password_incorrect':
        return own(
          AccountWordingKey.accountCurrentIncorrect,
          AccountField.currentPassword,
        );
      case 'auth.password_breached':
        return own(AccountWordingKey.accountBreached, AccountField.newPassword);
      case 'auth.password_length':
        final policy = config?.passwordPolicy;

        return ChangeRefusal(
          message: FormMessage(
            MessageTone.error,
            words.named(AccountWordingKey.accountLength.key, {
              'min': WordValue.ofInt(policy?.minLength ?? 0),
              'max': WordValue.ofInt(policy?.maxLength ?? 0),
            }),
          ),
          field: AccountField.newPassword,
        );
      case 'mfa.step_up_required' || 'mfa.step_up_invalid':
        return own(AccountWordingKey.stepUpInvalid, AccountField.code);
      case 'auth.email_change_same_email':
        return own(AccountWordingKey.accountSameEmail, AccountField.newEmail);
      case 'auth.email_change_sso_managed':
        return ChangeRefusal(
          message: FormMessage(
            MessageTone.error,
            words.named(AccountWordingKey.accountSsoManaged.key),
          ),
          ssoManaged: true,
        );
      default:
        return ChangeRefusal(message: words.refusal(error));
    }
  }

  /// What the security settings say about a refused link or unlink.
  FormMessage? linkRefusal(Object error, String name) {
    final words = this.words;

    if (words == null) {
      return null;
    }

    final key =
        linkRefusals[_code(error)] ??
        AccountWordingKey.linkedAccountsRefusalsFailed;

    if (namedLinkRefusals.contains(key) && name.trim().isEmpty) {
      return FormMessage(
        MessageTone.error,
        words.get(WordingKey.commonGenericError),
      );
    }

    return FormMessage(
      MessageTone.error,
      words.named(key.key, {'name': WordValue.of(name)}),
    );
  }

  /// A change form's refusal: the proof is dropped, a session that ended
  /// ends the form, and a passkey that did not prove it shows in the
  /// fieldset.
  Future<ChangeRefusal> changeRefused(Object error) async {
    await client.clearStepUp();

    if (_passesThrough(error)) {
      throw error;
    }

    if (error is PasskeyFailed) {
      return const ChangeRefusal(webauthnFailed: true);
    }

    return accountRefusal(error);
  }

  /// The success alert for what an action did: one that names something is
  /// said only with a name, trimmed and kept short.
  FormMessage? notice(AccountWordingKey key, [String? name]) {
    final words = this.words;

    if (words == null) {
      return null;
    }

    if (name == null) {
      return FormMessage(MessageTone.success, words.named(key.key));
    }

    final trimmed = name.trim();
    final named = trimmed.length > noticeNameLength
        ? trimmed.substring(0, noticeNameLength)
        : trimmed;

    if (named.isEmpty) {
      return null;
    }

    return FormMessage(
      MessageTone.success,
      words.named(key.key, {'name': WordValue.of(named)}),
    );
  }

  /// Back to the security settings, read afresh, saying what the action did;
  /// the proof is dropped on the way.
  Future<void> done(AccountWordingKey key, [String? name]) async {
    await client.clearStepUp();

    final said = notice(key, name);

    go(await overview((_) => said));
  }

  // Proving it's them

  /// Proves it's them with a second factor; a passkey that did not prove it
  /// throws [PasskeyFailed], unless the session ended.
  Future<void> stepUp(SecondProof factor, String code) async {
    switch (factor) {
      case SecondProof.webauthn:
        try {
          await client.stepUpWithPasskey();
        } on Exception catch (error) {
          if (_passesThrough(error)) {
            rethrow;
          }

          withdrawPasskeysIfUnavailable(error);

          throw const PasskeyFailed();
        }
      case SecondProof.totp:
        await client.stepUpWithTotp(code);
      case SecondProof.recoveryCode:
        await client.stepUpWithRecoveryCode(code);
    }
  }

  /// Gives the proof a change form carried: the second factor chosen, or the
  /// emailed code. A password rides along with the change itself.
  Future<void> proveForm(ChangeForm form, String code) async {
    final security = data?.security;

    if (security == null) {
      return;
    }

    switch (AccountScreens.proofOf(security)) {
      case FactorsProof(:final factors):
        await stepUp(chosen(factors, form), code);
      case EmailCodeProof():
        await client.stepUpWithEmailCode(code);
      case PasswordProof() || NoProof():
        break;
    }
  }

  /// The factor a change form proves with: the only one, or the one its
  /// choice shows.
  SecondProof chosen(List<SecondProof> factors, ChangeForm form) {
    if (factors.length == 1) {
      return factors.first;
    }

    return AccountScreens.activeProof(
      factors,
      form.selected,
      passkeyUsable: screens?.platform.webAuthn ?? false,
    );
  }

  /// "Email me a code" and "Send another code": the code that confirms it's
  /// them, then the screen with the code sent, or with why it was not.
  Future<void> sendStepUpCode(FormAction action) async {
    final current = state;

    if (current == null) {
      return;
    }

    await act(action, () async {
      FormMessage? alert;

      try {
        await client.sendStepUpEmailCode(language: language);
      } on Exception catch (error) {
        if (_passesThrough(error)) {
          rethrow;
        }

        alert = accountRefusal(error).message;
      }

      go(current.copyWith(page: codeSent(current.page), alert: alert));
    });
  }

  /// Another factor chosen to prove it's them: a change form keeps what was
  /// typed; "Verify it's you" draws the factor's panel afresh.
  void chooseStepUpProof(SecondProof factor) {
    final current = state;

    if (current == null || busy || ending) {
      return;
    }

    final AccountState next;

    switch (current.page) {
      case PasswordAccountPage(:final form):
        next = current.copyWith(
          page: PasswordAccountPage(form.copyWith(selected: factor)),
        );
      case EmailAccountPage(:final page):
        next = current.copyWith(
          page: EmailAccountPage(
            EmailPage(
              form: page.form.copyWith(selected: factor),
              newEmail: page.newEmail,
              ssoManaged: page.ssoManaged,
            ),
          ),
        );
      case LinkedAccountPage(:final page):
        next = current.copyWith(
          page: LinkedAccountPage(
            page.withForm(page.form.copyWith(selected: factor)),
          ),
        );
      case StepUpAccountPage(:final page):
        _fieldsValue = fields.copyWith(code: '');
        next = current.copyWith(
          page: StepUpAccountPage(
            page.copyWith(
              active: factor,
              fieldError: false,
              webauthnFailed: false,
            ),
          ),
          alert: null,
        );
      default:
        return;
    }

    redraw(next);
  }

  // The password and the address

  /// Changes the password, or sets a first one: two new passwords that
  /// differ say so unsent.
  Future<void> savePassword() async {
    final page = state?.page;
    final security = data?.security;

    if (page is! PasswordAccountPage || security == null) {
      return;
    }

    if (!drawnInputsPass(FormCommand.savePassword)) {
      return;
    }

    final form = page.form;
    final typed = fields;
    final setting = !security.canChangePassword;

    AccountState redrawn(ChangeRefusal refusal) => AccountState(
      PasswordAccountPage(
        ChangeForm(
          errorField: refusal.field,
          selected: form.selected,
          codeSent: true,
          webauthnFailed: refusal.webauthnFailed,
        ),
      ),
      alert: refusal.message,
    );

    if (typed.password != typed.confirmPassword) {
      final words = this.words;

      if (words == null || busy || ending) {
        return;
      }

      _fieldsValue = fields.forgetSecrets();
      go(
        redrawn(
          ChangeRefusal(
            message: FormMessage(
              MessageTone.error,
              words.named(AccountWordingKey.passwordMismatch.key),
            ),
            field: AccountField.confirmPassword,
          ),
        ),
      );

      return;
    }

    await act(FormCommand.savePassword, () async {
      try {
        await proveForm(form, typed.code);

        if (setting) {
          await client.setPassword(typed.password);
        } else {
          await client.changePassword(
            currentPassword: typed.currentPassword,
            newPassword: typed.password,
          );
        }
      } on Exception catch (error) {
        go(redrawn(await changeRefused(error)));

        return;
      }

      await done(
        setting
            ? AccountWordingKey.noticePasswordSet
            : AccountWordingKey.noticePasswordChanged,
      );
    });
  }

  /// Asks for the new address: the code goes to it, and the screen to type
  /// it follows.
  Future<void> requestEmailChange() async {
    final current = state?.page;
    final security = data?.security;

    if (current is! EmailAccountPage || security == null) {
      return;
    }

    if (!drawnInputsPass(FormCommand.requestEmailChange)) {
      return;
    }

    final page = current.page;
    final typed = fields;

    await act(FormCommand.requestEmailChange, () async {
      try {
        await proveForm(page.form, typed.code);
        await client.requestEmailChange(
          newEmail: typed.email,
          currentPassword: security.canChangePassword
              ? typed.currentPassword
              : null,
          language: language,
        );
      } on Exception catch (error) {
        final refusal = await changeRefused(error);

        go(
          AccountState(
            EmailAccountPage(
              EmailPage(
                form: ChangeForm(
                  errorField: refusal.field,
                  selected: page.form.selected,
                  codeSent: true,
                  webauthnFailed: refusal.webauthnFailed,
                ),
                newEmail: typed.email,
                ssoManaged: refusal.ssoManaged,
              ),
            ),
            alert: refusal.ssoManaged ? null : refusal.message,
          ),
        );

        return;
      }

      await client.clearStepUp();
      go(AccountState(EmailCodeAccountPage(typed.email.toLowerCase().trim())));
    });
  }

  /// Confirms the new address with the code sent to it.
  Future<void> confirmEmailChange() async {
    final page = state?.page;
    final words = this.words;

    if (page is! EmailCodeAccountPage || words == null) {
      return;
    }

    if (!drawnInputsPass(FormCommand.confirmEmailChange)) {
      return;
    }

    final code = fields.code;

    await act(FormCommand.confirmEmailChange, () async {
      try {
        await client.confirmEmailChange(code);
      } on CanopyException catch (refused) {
        if (refused.code != 'auth.email_change_code_invalid') {
          rethrow;
        }

        go(
          AccountState(
            EmailCodeAccountPage(page.email),
            alert: FormMessage(
              MessageTone.error,
              words.named(AccountWordingKey.formEmailChangeCodeInvalid.key),
            ),
          ),
        );

        return;
      }

      await done(AccountWordingKey.noticeEmailChanged);
    });
  }

  // Linked accounts

  /// Links or unlinks the social account the screen names. Linking opens the
  /// provider's sign-in in the system's browser and comes back to the app's
  /// return address; the screen then says it is linked, or why not. Closing
  /// the browser leaves the person on the screen, to prove it's them again.
  Future<void> submitLinked() async {
    final current = state?.page;
    final security = data?.security;

    if (current is! LinkedAccountPage || security == null) {
      return;
    }

    if (!drawnInputsPass(FormCommand.submitLinked)) {
      return;
    }

    final page = current.page;
    final typed = fields;
    final password = security.canChangePassword ? typed.currentPassword : null;
    final returnUrl = options.returnUrl;

    await act(FormCommand.submitLinked, () async {
      CanopyDirectSignInResult? result;

      try {
        await proveForm(page.form, typed.code);

        if (page.action == LinkedAction.link) {
          if (returnUrl == null) {
            return;
          }

          result = await client.linkSocialAccount(
            provider: page.id,
            returnUrl: returnUrl,
            currentPassword: password,
          );
        } else {
          await client.unlinkSocialAccount(
            id: page.id,
            currentPassword: password,
          );
        }
      } on Exception catch (error) {
        await client.clearStepUp();

        if (_passesThrough(error)) {
          rethrow;
        }

        final code = _code(error);
        final refusal = switch (error) {
          PasskeyFailed() => const ChangeRefusal(webauthnFailed: true),
          CanopyCancelledException() => const ChangeRefusal(),
          _
              when code == 'auth.current_password_incorrect' ||
                  code == 'mfa.step_up_invalid' ||
                  code == 'mfa.step_up_required' =>
            accountRefusal(error),
          _ => ChangeRefusal(message: linkRefusal(error, page.name)),
        };

        go(
          AccountState(
            LinkedAccountPage(
              page.withForm(
                ChangeForm(
                  errorField: refusal.field,
                  selected: page.form.selected,
                  codeSent: true,
                  webauthnFailed: refusal.webauthnFailed,
                ),
              ),
            ),
            alert: refusal.message,
          ),
        );

        return;
      }

      await _linkAnswered(result, page);
    });
  }

  /// What the link's return said: linked, back to the security settings
  /// saying so; refused, back to them saying why.
  Future<void> _linkAnswered(
    CanopyDirectSignInResult? result,
    LinkedPage page,
  ) async {
    await client.clearStepUp();

    switch (result) {
      case null:
        await done(AccountWordingKey.noticeAccountUnlinked, page.name);
      case CanopyDirectLinked(:final account):
        go(
          await overview((data) {
            final slug = account.slug;
            final listed = slug == null
                ? null
                : data.links.where((it) => it.slug == slug).firstOrNull;

            return notice(
              AccountWordingKey.noticeAccountLinked,
              listed?.label ?? account.label,
            );
          }),
        );
      case CanopyDirectSignInFailed(:final error):
        if (SessionOver.ends(error)) {
          throw error;
        }

        final said = linkRefusal(error, page.name);

        go(await overview((_) => said));
      case CanopyDirectSignInStep() || CanopyDirectSignedOut():
        go(await overview());
    }
  }
}

/// [page] once its code is sent, with nothing refused: the screen to type it
/// in.
AccountPage codeSent(AccountPage page) => switch (page) {
  PasswordAccountPage() => const PasswordAccountPage(
    ChangeForm(codeSent: true),
  ),
  EmailAccountPage() => const EmailAccountPage(
    EmailPage(form: ChangeForm(codeSent: true)),
  ),
  LinkedAccountPage(:final page) => LinkedAccountPage(
    page.withForm(const ChangeForm(codeSent: true)),
  ),
  FirstProofAccountPage(:final page) => FirstProofAccountPage(
    FirstProofPage(page.purpose, codeSent: true),
  ),
  _ => page,
};
