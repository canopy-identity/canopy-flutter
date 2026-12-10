/// Every wording key the account form reads of its own, by the key the hosted
/// security pages and the web account form read it under, so no key is
/// spelled anywhere else. The account form's text read
/// (`getText(form: CanopyEmbeddedForm.account)`) answers each one in the
/// language shown. The keys it shares with the sign-in form (the sign-up
/// fields' words, `common.*`, the footer's) are `WordingKey`'s.
enum AccountWordingKey {
  // The frame

  /// `authHosted.mfaManage.title`.
  title('authHosted.mfaManage.title'),

  /// `authHosted.mfaManage.subtitle`.
  subtitle('authHosted.mfaManage.subtitle'),

  /// `authHosted.mfaManage.tabs.label`.
  tabsLabel('authHosted.mfaManage.tabs.label'),

  /// `authHosted.mfaManage.tabs.security`.
  tabsSecurity('authHosted.mfaManage.tabs.security'),

  /// `authHosted.mfaManage.tabs.profile`.
  tabsProfile('authHosted.mfaManage.tabs.profile'),

  /// `authHosted.mfaManage.done.back_to_security`.
  backToSecurity('authHosted.mfaManage.done.back_to_security'),

  /// `authHosted.mfaManage.expired_title`.
  expiredTitle('authHosted.mfaManage.expired_title'),

  /// `authHosted.mfaManage.session_expired`.
  sessionExpired('authHosted.mfaManage.session_expired'),

  /// `authHosted.mfaManage.device_name`.
  deviceName('authHosted.mfaManage.device_name'),

  /// `authHosted.mfaManage.confirm.cancel`.
  cancel('authHosted.mfaManage.confirm.cancel'),

  // How you sign in

  /// `authHosted.mfaManage.signIn.section_title`.
  signInSectionTitle('authHosted.mfaManage.signIn.section_title'),

  /// `authHosted.mfaManage.signIn.section_detail`.
  signInSectionDetail('authHosted.mfaManage.signIn.section_detail'),

  /// `authHosted.mfaManage.signIn.email_label`.
  signInEmailLabel('authHosted.mfaManage.signIn.email_label'),

  /// `authHosted.mfaManage.signIn.email_managed`.
  signInEmailManaged('authHosted.mfaManage.signIn.email_managed'),

  /// `authHosted.mfaManage.signIn.change`.
  signInChange('authHosted.mfaManage.signIn.change'),

  /// `authHosted.mfaManage.signIn.password_label`.
  signInPasswordLabel('authHosted.mfaManage.signIn.password_label'),

  /// `authHosted.mfaManage.signIn.not_set_detail`.
  signInNotSetDetail('authHosted.mfaManage.signIn.not_set_detail'),

  /// `authHosted.mfaManage.signIn.passkey_label`.
  signInPasskeyLabel('authHosted.mfaManage.signIn.passkey_label'),

  /// `authHosted.mfaManage.signIn.passkey_add_detail`.
  signInPasskeyAddDetail('authHosted.mfaManage.signIn.passkey_add_detail'),

  /// `authHosted.mfaManage.signIn.passkey_add_link`.
  signInPasskeyAddLink('authHosted.mfaManage.signIn.passkey_add_link'),

  /// `authHosted.mfaManage.password.set`.
  passwordSet('authHosted.mfaManage.password.set'),

  /// `authHosted.mfaManage.password.not_set`.
  passwordNotSet('authHosted.mfaManage.password.not_set'),

  /// `authHosted.mfaManage.password.set_link`.
  passwordSetLink('authHosted.mfaManage.password.set_link'),

  // Two-step verification

  /// `authHosted.mfaManage.twoStep.section_title`.
  twoStepSectionTitle('authHosted.mfaManage.twoStep.section_title'),

  /// `authHosted.mfaManage.twoStep.section_detail`.
  twoStepSectionDetail('authHosted.mfaManage.twoStep.section_detail'),

  /// `authHosted.mfaManage.twoStep.off_detail`.
  twoStepOffDetail('authHosted.mfaManage.twoStep.off_detail'),

  /// `authHosted.mfaManage.twoStep.state_on`.
  twoStepStateOn('authHosted.mfaManage.twoStep.state_on'),

  /// `authHosted.mfaManage.twoStep.state_off`.
  twoStepStateOff('authHosted.mfaManage.twoStep.state_off'),

  /// `authHosted.mfaManage.twoStep.empty_title`.
  twoStepEmptyTitle('authHosted.mfaManage.twoStep.empty_title'),

  /// `authHosted.mfaManage.twoStep.empty_detail`.
  twoStepEmptyDetail('authHosted.mfaManage.twoStep.empty_detail'),

  /// `authHosted.mfaManage.twoStep.set_up_first`.
  twoStepSetUpFirst('authHosted.mfaManage.twoStep.set_up_first'),

  /// `authHosted.mfaManage.twoStep.add_method`.
  twoStepAddMethod('authHosted.mfaManage.twoStep.add_method'),

  /// `authHosted.mfaManage.twoStep.footer_methods`.
  twoStepFooterMethods('authHosted.mfaManage.twoStep.footer_methods'),

  /// `authHosted.mfaManage.twoStep.footer_not_allowed`.
  twoStepFooterNotAllowed('authHosted.mfaManage.twoStep.footer_not_allowed'),

  /// `authHosted.mfaManage.twoStep.codes_title`.
  twoStepCodesTitle('authHosted.mfaManage.twoStep.codes_title'),

  /// `authHosted.mfaManage.twoStep.codes_detail`.
  twoStepCodesDetail('authHosted.mfaManage.twoStep.codes_detail'),

  /// `authHosted.mfaManage.twoStep.new_codes`.
  twoStepNewCodes('authHosted.mfaManage.twoStep.new_codes'),

  /// `authHosted.mfaManage.twoStep.actions`.
  twoStepActions('authHosted.mfaManage.twoStep.actions'),

  /// `authHosted.mfaManage.factors.types.totp`.
  factorsTypeTotp('authHosted.mfaManage.factors.types.totp'),

  /// `authHosted.mfaManage.factors.types.webauthn`.
  factorsTypeWebauthn('authHosted.mfaManage.factors.types.webauthn'),

  /// `authHosted.mfaManage.factors.last_used`.
  factorsLastUsed('authHosted.mfaManage.factors.last_used'),

  /// `authHosted.mfaManage.factors.never_used`.
  factorsNeverUsed('authHosted.mfaManage.factors.never_used'),

  /// `authHosted.mfaManage.factors.not_allowed`.
  factorsNotAllowed('authHosted.mfaManage.factors.not_allowed'),

  /// `authHosted.mfaManage.factors.remove_link`.
  factorsRemoveLink('authHosted.mfaManage.factors.remove_link'),

  // Where you're signed in, and trusted devices

  /// `authHosted.mfaManage.signedIn.section_title`.
  signedInSectionTitle('authHosted.mfaManage.signedIn.section_title'),

  /// `authHosted.mfaManage.signedIn.section_detail`.
  signedInSectionDetail('authHosted.mfaManage.signedIn.section_detail'),

  /// `authHosted.mfaManage.signedIn.trusted_title`.
  signedInTrustedTitle('authHosted.mfaManage.signedIn.trusted_title'),

  /// `authHosted.mfaManage.signedIn.trusted_detail`.
  signedInTrustedDetail('authHosted.mfaManage.signedIn.trusted_detail'),

  /// `authHosted.mfaManage.signedIn.stop_trusting`.
  signedInStopTrusting('authHosted.mfaManage.signedIn.stop_trusting'),

  /// `authHosted.mfaManage.signedIn.stop_trusting_all`.
  signedInStopTrustingAll('authHosted.mfaManage.signedIn.stop_trusting_all'),

  /// `authHosted.mfaManage.signedIn.footer_trusted`.
  signedInFooterTrusted('authHosted.mfaManage.signedIn.footer_trusted'),

  /// `authHosted.mfaManage.signedIn.sign_out_everywhere_else`.
  signedInSignOutEverywhereElse(
    'authHosted.mfaManage.signedIn.sign_out_everywhere_else',
  ),

  /// `authHosted.mfaManage.sessions.this_device`.
  sessionsThisDevice('authHosted.mfaManage.sessions.this_device'),

  /// `authHosted.mfaManage.sessions.signed_in`.
  sessionsSignedIn('authHosted.mfaManage.sessions.signed_in'),

  /// `authHosted.mfaManage.sessions.unknown_device`.
  sessionsUnknownDevice('authHosted.mfaManage.sessions.unknown_device'),

  /// `authHosted.mfaManage.sessions.sign_out_link`.
  sessionsSignOutLink('authHosted.mfaManage.sessions.sign_out_link'),

  /// `authHosted.mfaManage.sessions.footer_more`.
  sessionsFooterMore('authHosted.mfaManage.sessions.footer_more'),

  /// `authHosted.mfaManage.sessions.footer_count`.
  sessionsFooterCount('authHosted.mfaManage.sessions.footer_count'),

  /// `authHosted.mfaManage.sessions.signed_out_title`.
  sessionsSignedOutTitle('authHosted.mfaManage.sessions.signed_out_title'),

  /// `authHosted.mfaManage.sessions.signed_out_body`.
  sessionsSignedOutBody('authHosted.mfaManage.sessions.signed_out_body'),

  /// `authHosted.mfaManage.trustedDevices.last_seen`.
  trustedDevicesLastSeen('authHosted.mfaManage.trustedDevices.last_seen'),

  /// `authHosted.mfaManage.trustedDevices.unnamed_device`.
  trustedDevicesUnnamedDevice(
    'authHosted.mfaManage.trustedDevices.unnamed_device',
  ),

  // Linked sign-in accounts

  /// `authHosted.mfaManage.linkedAccounts.linked_on`.
  linkedAccountsLinkedOn('authHosted.mfaManage.linkedAccounts.linked_on'),

  /// `authHosted.mfaManage.linkedAccounts.not_linked`.
  linkedAccountsNotLinked('authHosted.mfaManage.linkedAccounts.not_linked'),

  /// `authHosted.mfaManage.linkedAccounts.unlink_link`.
  linkedAccountsUnlinkLink('authHosted.mfaManage.linkedAccounts.unlink_link'),

  /// `authHosted.mfaManage.linkedAccounts.link_link`.
  linkedAccountsLinkLink('authHosted.mfaManage.linkedAccounts.link_link'),

  // What an action did

  /// `authHosted.mfaManage.notices.session_signed_out`.
  noticeSessionSignedOut('authHosted.mfaManage.notices.session_signed_out'),

  /// `authHosted.mfaManage.notices.device_revoked`.
  noticeDeviceRevoked('authHosted.mfaManage.notices.device_revoked'),

  /// `authHosted.mfaManage.notices.password_set`.
  noticePasswordSet('authHosted.mfaManage.notices.password_set'),

  /// `authHosted.mfaManage.notices.password_changed`.
  noticePasswordChanged('authHosted.mfaManage.notices.password_changed'),

  /// `authHosted.mfaManage.notices.email_changed`.
  noticeEmailChanged('authHosted.mfaManage.notices.email_changed'),

  /// `authHosted.mfaManage.notices.account_linked`.
  noticeAccountLinked('authHosted.mfaManage.notices.account_linked'),

  /// `authHosted.mfaManage.notices.account_unlinked`.
  noticeAccountUnlinked('authHosted.mfaManage.notices.account_unlinked'),

  /// `authHosted.mfaManage.notices.method_added`.
  noticeMethodAdded('authHosted.mfaManage.notices.method_added'),

  /// `authHosted.mfaManage.notices.method_removed`.
  noticeMethodRemoved('authHosted.mfaManage.notices.method_removed'),

  /// `authHosted.mfaManage.notices.passkey_added`.
  noticePasskeyAdded('authHosted.mfaManage.notices.passkey_added'),

  /// `authHosted.mfaManage.notices.codes_regenerated`.
  noticeCodesRegenerated('authHosted.mfaManage.notices.codes_regenerated'),

  /// `authHosted.mfaManage.notices.devices_revoked`.
  noticeDevicesRevoked('authHosted.mfaManage.notices.devices_revoked'),

  /// `authHosted.mfaManage.notices.other_sessions_signed_out`.
  noticeOtherSessionsSignedOut(
    'authHosted.mfaManage.notices.other_sessions_signed_out',
  ),

  // The profile

  /// `authHosted.mfaManage.profile.section_title`.
  profileSectionTitle('authHosted.mfaManage.profile.section_title'),

  /// `authHosted.mfaManage.profile.section_detail`.
  profileSectionDetail('authHosted.mfaManage.profile.section_detail'),

  /// `authHosted.mfaManage.profile.first_label`.
  profileFirstLabel('authHosted.mfaManage.profile.first_label'),

  /// `authHosted.mfaManage.profile.last_label`.
  profileLastLabel('authHosted.mfaManage.profile.last_label'),

  /// `authHosted.mfaManage.profile.managed`.
  profileManaged('authHosted.mfaManage.profile.managed'),

  /// `authHosted.mfaManage.profile.details_title`.
  profileDetailsTitle('authHosted.mfaManage.profile.details_title'),

  /// `authHosted.mfaManage.profile.details_detail`.
  profileDetailsDetail('authHosted.mfaManage.profile.details_detail'),

  /// `authHosted.mfaManage.profile.locked`.
  profileLocked('authHosted.mfaManage.profile.locked'),

  /// `authHosted.mfaManage.profile.save`.
  profileSave('authHosted.mfaManage.profile.save'),

  /// `authHosted.mfaManage.profile.discard`.
  profileDiscard('authHosted.mfaManage.profile.discard'),

  /// `authHosted.mfaManage.profile.saving`.
  profileSaving('authHosted.mfaManage.profile.saving'),

  /// `authHosted.mfaManage.profile.footer_plain`.
  profileFooterPlain('authHosted.mfaManage.profile.footer_plain'),

  /// `authHosted.mfaManage.profile.footer_clean`.
  profileFooterClean('authHosted.mfaManage.profile.footer_clean'),

  /// `authHosted.mfaManage.profile.footer_unsaved`.
  profileFooterUnsaved('authHosted.mfaManage.profile.footer_unsaved'),

  /// `authHosted.mfaManage.profile.footer_saved`.
  profileFooterSaved('authHosted.mfaManage.profile.footer_saved'),

  /// `authHosted.mfaManage.profile.footer_refused`.
  profileFooterRefused('authHosted.mfaManage.profile.footer_refused'),

  /// `authHosted.mfaManage.profile.conflict`.
  profileConflict('authHosted.mfaManage.profile.conflict'),

  /// `authHosted.mfaManage.profile.fields_changed`.
  profileFieldsChanged('authHosted.mfaManage.profile.fields_changed'),

  // The password

  /// `authHosted.mfaManage.password.page_title`.
  passwordPageTitle('authHosted.mfaManage.password.page_title'),

  /// `authHosted.mfaManage.password.subtitle`.
  passwordSubtitle('authHosted.mfaManage.password.subtitle'),

  /// `authHosted.mfaManage.password.set_page_title`.
  passwordSetPageTitle('authHosted.mfaManage.password.set_page_title'),

  /// `authHosted.mfaManage.password.set_subtitle`.
  passwordSetSubtitle('authHosted.mfaManage.password.set_subtitle'),

  /// `authHosted.mfaManage.password.current_label`.
  passwordCurrentLabel('authHosted.mfaManage.password.current_label'),

  /// `authHosted.mfaManage.password.new_label`.
  passwordNewLabel('authHosted.mfaManage.password.new_label'),

  /// `authHosted.mfaManage.password.confirm_label`.
  passwordConfirmLabel('authHosted.mfaManage.password.confirm_label'),

  /// `authHosted.mfaManage.password.mismatch`.
  passwordMismatch('authHosted.mfaManage.password.mismatch'),

  /// `authHosted.mfaManage.password.submit`.
  passwordSubmit('authHosted.mfaManage.password.submit'),

  /// `authHosted.mfaManage.password.set_submit`.
  passwordSetSubmit('authHosted.mfaManage.password.set_submit'),

  // What a change's refusal says

  /// `authHosted.mfaManage.account.current_incorrect`.
  accountCurrentIncorrect('authHosted.mfaManage.account.current_incorrect'),

  /// `authHosted.mfaManage.account.breached`.
  accountBreached('authHosted.mfaManage.account.breached'),

  /// `authHosted.mfaManage.account.length`.
  accountLength('authHosted.mfaManage.account.length'),

  /// `authHosted.mfaManage.account.same_email`.
  accountSameEmail('authHosted.mfaManage.account.same_email'),

  /// `authHosted.mfaManage.account.sso_managed`.
  accountSsoManaged('authHosted.mfaManage.account.sso_managed'),

  /// `authHosted.mfaManage.account.check_current`.
  accountCheckCurrent('authHosted.mfaManage.account.check_current'),

  /// `authHosted.mfaManage.account.choose_different`.
  accountChooseDifferent('authHosted.mfaManage.account.choose_different'),

  /// `authHosted.mfaManage.account.enter_same_twice`.
  accountEnterSameTwice('authHosted.mfaManage.account.enter_same_twice'),

  /// `authHosted.mfaManage.account.enter_different_address`.
  accountEnterDifferentAddress(
    'authHosted.mfaManage.account.enter_different_address',
  ),

  // Verify it's you

  /// `authHosted.mfaManage.stepUp.heading`.
  stepUpHeading('authHosted.mfaManage.stepUp.heading'),

  /// `authHosted.mfaManage.stepUp.intro`.
  stepUpIntro('authHosted.mfaManage.stepUp.intro'),

  /// `authHosted.mfaManage.stepUp.factor_tab.webauthn`.
  stepUpFactorTabWebauthn('authHosted.mfaManage.stepUp.factor_tab.webauthn'),

  /// `authHosted.mfaManage.stepUp.factor_tab.totp`.
  stepUpFactorTabTotp('authHosted.mfaManage.stepUp.factor_tab.totp'),

  /// `authHosted.mfaManage.stepUp.factor_tab.recovery_code`.
  stepUpFactorTabRecoveryCode(
    'authHosted.mfaManage.stepUp.factor_tab.recovery_code',
  ),

  /// `authHosted.mfaManage.stepUp.code_label`.
  stepUpCodeLabel('authHosted.mfaManage.stepUp.code_label'),

  /// `authHosted.mfaManage.stepUp.webauthn_hint`.
  stepUpWebauthnHint('authHosted.mfaManage.stepUp.webauthn_hint'),

  /// `authHosted.mfaManage.stepUp.webauthn_error`.
  stepUpWebauthnError('authHosted.mfaManage.stepUp.webauthn_error'),

  /// `authHosted.mfaManage.stepUp.webauthn_waiting`.
  stepUpWebauthnWaiting('authHosted.mfaManage.stepUp.webauthn_waiting'),

  /// `authHosted.mfaManage.stepUp.totp_label`.
  stepUpTotpLabel('authHosted.mfaManage.stepUp.totp_label'),

  /// `authHosted.mfaManage.stepUp.totp_hint`.
  stepUpTotpHint('authHosted.mfaManage.stepUp.totp_hint'),

  /// `authHosted.mfaManage.stepUp.recovery_label`.
  stepUpRecoveryLabel('authHosted.mfaManage.stepUp.recovery_label'),

  /// `authHosted.mfaManage.stepUp.recovery_hint`.
  stepUpRecoveryHint('authHosted.mfaManage.stepUp.recovery_hint'),

  /// `authHosted.mfaManage.stepUp.check_code`.
  stepUpCheckCode('authHosted.mfaManage.stepUp.check_code'),

  /// `authHosted.mfaManage.stepUp.invalid`.
  stepUpInvalid('authHosted.mfaManage.stepUp.invalid'),

  /// `authHosted.mfaManage.emailCode.label`.
  emailCodeLabel('authHosted.mfaManage.emailCode.label'),

  /// `authHosted.mfaManage.emailCode.send`.
  emailCodeSend('authHosted.mfaManage.emailCode.send'),

  /// `authHosted.mfaManage.emailCode.resend`.
  emailCodeResend('authHosted.mfaManage.emailCode.resend'),

  /// `authHosted.mfaManage.emailCode.intro`.
  emailCodeIntro('authHosted.mfaManage.emailCode.intro'),

  /// `authHosted.mfaManage.emailCode.sent`.
  emailCodeSent('authHosted.mfaManage.emailCode.sent'),

  // The address

  /// `authHosted.mfaManage.email.page_title`.
  emailPageTitle('authHosted.mfaManage.email.page_title'),

  /// `authHosted.mfaManage.email.new_label`.
  emailNewLabel('authHosted.mfaManage.email.new_label'),

  /// `authHosted.mfaManage.email.password_label`.
  emailPasswordLabel('authHosted.mfaManage.email.password_label'),

  // Linking and unlinking

  /// `authHosted.mfaManage.linkedAccounts.link_title`.
  linkedAccountsLinkTitle('authHosted.mfaManage.linkedAccounts.link_title'),

  /// `authHosted.mfaManage.linkedAccounts.link_subtitle`.
  linkedAccountsLinkSubtitle(
    'authHosted.mfaManage.linkedAccounts.link_subtitle',
  ),

  /// `authHosted.mfaManage.linkedAccounts.link_submit`.
  linkedAccountsLinkSubmit('authHosted.mfaManage.linkedAccounts.link_submit'),

  /// `authHosted.mfaManage.linkedAccounts.unlink_title`.
  linkedAccountsUnlinkTitle('authHosted.mfaManage.linkedAccounts.unlink_title'),

  /// `authHosted.mfaManage.linkedAccounts.unlink_subtitle`.
  linkedAccountsUnlinkSubtitle(
    'authHosted.mfaManage.linkedAccounts.unlink_subtitle',
  ),

  /// `authHosted.mfaManage.linkedAccounts.unlink_submit`.
  linkedAccountsUnlinkSubmit(
    'authHosted.mfaManage.linkedAccounts.unlink_submit',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.linkTaken`.
  linkedAccountsRefusalsLinkTaken(
    'authHosted.mfaManage.linkedAccounts.refusals.linkTaken',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.alreadyLinked`.
  linkedAccountsRefusalsAlreadyLinked(
    'authHosted.mfaManage.linkedAccounts.refusals.alreadyLinked',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.ssoManaged`.
  linkedAccountsRefusalsSsoManaged(
    'authHosted.mfaManage.linkedAccounts.refusals.ssoManaged',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.providerOff`.
  linkedAccountsRefusalsProviderOff(
    'authHosted.mfaManage.linkedAccounts.refusals.providerOff',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.providerUnreachable`.
  linkedAccountsRefusalsProviderUnreachable(
    'authHosted.mfaManage.linkedAccounts.refusals.providerUnreachable',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.lastSignInMethod`.
  linkedAccountsRefusalsLastSignInMethod(
    'authHosted.mfaManage.linkedAccounts.refusals.lastSignInMethod',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.notFound`.
  linkedAccountsRefusalsNotFound(
    'authHosted.mfaManage.linkedAccounts.refusals.notFound',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.codeNotOffered`.
  linkedAccountsRefusalsCodeNotOffered(
    'authHosted.mfaManage.linkedAccounts.refusals.codeNotOffered',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.codeTooSoon`.
  linkedAccountsRefusalsCodeTooSoon(
    'authHosted.mfaManage.linkedAccounts.refusals.codeTooSoon',
  ),

  /// `authHosted.mfaManage.linkedAccounts.refusals.failed`.
  linkedAccountsRefusalsFailed(
    'authHosted.mfaManage.linkedAccounts.refusals.failed',
  ),

  // Removing a method, and new recovery codes

  /// `authHosted.mfaManage.removeFactor.page_title`.
  removeFactorPageTitle('authHosted.mfaManage.removeFactor.page_title'),

  /// `authHosted.mfaManage.removeFactor.passkey_page_title`.
  removeFactorPasskeyPageTitle(
    'authHosted.mfaManage.removeFactor.passkey_page_title',
  ),

  /// `authHosted.mfaManage.removeFactor.subtitle`.
  removeFactorSubtitle('authHosted.mfaManage.removeFactor.subtitle'),

  /// `authHosted.mfaManage.removeFactor.passkey_subtitle`.
  removeFactorPasskeySubtitle(
    'authHosted.mfaManage.removeFactor.passkey_subtitle',
  ),

  /// `authHosted.mfaManage.removeFactor.callout`.
  removeFactorCallout('authHosted.mfaManage.removeFactor.callout'),

  /// `authHosted.mfaManage.removeFactor.submit`.
  removeFactorSubmit('authHosted.mfaManage.removeFactor.submit'),

  /// `authHosted.mfaManage.removeFactor.no_step_up_factor`.
  removeFactorNoStepUpFactor(
    'authHosted.mfaManage.removeFactor.no_step_up_factor',
  ),

  /// `authHosted.mfaManage.removeFactor.passkey_no_step_up_proof`.
  removeFactorPasskeyNoStepUpProof(
    'authHosted.mfaManage.removeFactor.passkey_no_step_up_proof',
  ),

  /// `authHosted.mfaManage.removeFactor.no_first_step_up_proof`.
  removeFactorNoFirstStepUpProof(
    'authHosted.mfaManage.removeFactor.no_first_step_up_proof',
  ),

  /// `authHosted.mfaManage.regenerateCodes.page_title`.
  regenerateCodesPageTitle('authHosted.mfaManage.regenerateCodes.page_title'),

  /// `authHosted.mfaManage.regenerateCodes.subtitle`.
  regenerateCodesSubtitle('authHosted.mfaManage.regenerateCodes.subtitle'),

  /// `authHosted.mfaManage.regenerateCodes.callout`.
  regenerateCodesCallout('authHosted.mfaManage.regenerateCodes.callout'),

  /// `authHosted.mfaManage.regenerateCodes.submit`.
  regenerateCodesSubmit('authHosted.mfaManage.regenerateCodes.submit'),

  /// `authHosted.mfaManage.regenerateCodes.no_step_up_factor`.
  regenerateCodesNoStepUpFactor(
    'authHosted.mfaManage.regenerateCodes.no_step_up_factor',
  ),

  // Adding a method

  /// `authHosted.mfaManage.addFactor.step_up_title`.
  addFactorStepUpTitle('authHosted.mfaManage.addFactor.step_up_title'),

  /// `authHosted.mfaManage.addFactor.step_up_subtitle`.
  addFactorStepUpSubtitle('authHosted.mfaManage.addFactor.step_up_subtitle'),

  /// `authHosted.mfaManage.addFactor.step_up_callout`.
  addFactorStepUpCallout('authHosted.mfaManage.addFactor.step_up_callout'),

  /// `authHosted.mfaManage.addFactor.step_up_submit`.
  addFactorStepUpSubmit('authHosted.mfaManage.addFactor.step_up_submit'),

  /// `authHosted.mfaManage.addFactor.no_step_up_factor`.
  addFactorNoStepUpFactor('authHosted.mfaManage.addFactor.no_step_up_factor'),

  /// `authHosted.mfaManage.addFactor.add_first_button`.
  addFactorAddFirstButton('authHosted.mfaManage.addFactor.add_first_button'),

  /// `authHosted.mfaManage.addFactor.first_step_up_subtitle`.
  addFactorFirstStepUpSubtitle(
    'authHosted.mfaManage.addFactor.first_step_up_subtitle',
  ),

  /// `authHosted.mfaManage.addFactor.passkey_step_up_subtitle`.
  addFactorPasskeyStepUpSubtitle(
    'authHosted.mfaManage.addFactor.passkey_step_up_subtitle',
  ),

  /// `authHosted.mfaManage.addFactor.no_first_step_up_proof`.
  addFactorNoFirstStepUpProof(
    'authHosted.mfaManage.addFactor.no_first_step_up_proof',
  ),

  /// `authHosted.mfaManage.addFactor.passkey_no_step_up_proof`.
  addFactorPasskeyNoStepUpProof(
    'authHosted.mfaManage.addFactor.passkey_no_step_up_proof',
  ),

  /// `authHosted.mfaManage.addFactor.page_title`.
  addFactorPageTitle('authHosted.mfaManage.addFactor.page_title'),

  /// `authHosted.mfaManage.addFactor.picker_subtitle`.
  addFactorPickerSubtitle('authHosted.mfaManage.addFactor.picker_subtitle'),

  /// `authHosted.mfaManage.addFactor.totp_card_title`.
  addFactorTotpCardTitle('authHosted.mfaManage.addFactor.totp_card_title'),

  /// `authHosted.mfaManage.addFactor.totp_card_body`.
  addFactorTotpCardBody('authHosted.mfaManage.addFactor.totp_card_body'),

  /// `authHosted.mfaManage.addFactor.webauthn_card_title`.
  addFactorWebauthnCardTitle(
    'authHosted.mfaManage.addFactor.webauthn_card_title',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn_card_body`.
  addFactorWebauthnCardBody(
    'authHosted.mfaManage.addFactor.webauthn_card_body',
  ),

  // The authenticator app

  /// `authHosted.mfaManage.addFactor.totp.page_title`.
  addFactorTotpPageTitle('authHosted.mfaManage.addFactor.totp.page_title'),

  /// `authHosted.mfaManage.addFactor.totp.open_subtitle`.
  addFactorTotpOpenSubtitle(
    'authHosted.mfaManage.addFactor.totp.open_subtitle',
  ),

  /// `authHosted.mfaManage.addFactor.totp.open_app`.
  addFactorTotpOpenApp('authHosted.mfaManage.addFactor.totp.open_app'),

  /// `authHosted.mfaManage.addFactor.totp.no_app`.
  addFactorTotpNoApp('authHosted.mfaManage.addFactor.totp.no_app'),

  /// `authHosted.mfaManage.addFactor.totp.manual_key`.
  addFactorTotpManualKey('authHosted.mfaManage.addFactor.totp.manual_key'),

  /// `authHosted.mfaManage.addFactor.totp.label_field`.
  addFactorTotpLabelField('authHosted.mfaManage.addFactor.totp.label_field'),

  /// `authHosted.mfaManage.addFactor.totp.label_hint`.
  addFactorTotpLabelHint('authHosted.mfaManage.addFactor.totp.label_hint'),

  /// `authHosted.mfaManage.addFactor.totp.code_field`.
  addFactorTotpCodeField('authHosted.mfaManage.addFactor.totp.code_field'),

  /// `authHosted.mfaManage.addFactor.totp.enter_current`.
  addFactorTotpEnterCurrent(
    'authHosted.mfaManage.addFactor.totp.enter_current',
  ),

  /// `authHosted.mfaManage.addFactor.totp.invalid_code`.
  addFactorTotpInvalidCode('authHosted.mfaManage.addFactor.totp.invalid_code'),

  /// `authHosted.mfaManage.addFactor.totp.submit`.
  addFactorTotpSubmit('authHosted.mfaManage.addFactor.totp.submit'),

  /// `authHosted.mfaManage.addFactor.totp.session_expired`.
  addFactorTotpSessionExpired(
    'authHosted.mfaManage.addFactor.totp.session_expired',
  ),

  // A security key or passkey

  /// `authHosted.mfaManage.addFactor.webauthn.page_title`.
  addFactorWebauthnPageTitle(
    'authHosted.mfaManage.addFactor.webauthn.page_title',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.passkey_page_title`.
  addFactorWebauthnPasskeyPageTitle(
    'authHosted.mfaManage.addFactor.webauthn.passkey_page_title',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.device_subtitle`.
  addFactorWebauthnDeviceSubtitle(
    'authHosted.mfaManage.addFactor.webauthn.device_subtitle',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.label_field`.
  addFactorWebauthnLabelField(
    'authHosted.mfaManage.addFactor.webauthn.label_field',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.passkey_label_field`.
  addFactorWebauthnPasskeyLabelField(
    'authHosted.mfaManage.addFactor.webauthn.passkey_label_field',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.label_hint`.
  addFactorWebauthnLabelHint(
    'authHosted.mfaManage.addFactor.webauthn.label_hint',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.cta`.
  addFactorWebauthnCta('authHosted.mfaManage.addFactor.webauthn.cta'),

  /// `authHosted.mfaManage.addFactor.webauthn.passkey_cta`.
  addFactorWebauthnPasskeyCta(
    'authHosted.mfaManage.addFactor.webauthn.passkey_cta',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.waiting`.
  addFactorWebauthnWaiting('authHosted.mfaManage.addFactor.webauthn.waiting'),

  /// `authHosted.mfaManage.addFactor.webauthn.passkey_waiting`.
  addFactorWebauthnPasskeyWaiting(
    'authHosted.mfaManage.addFactor.webauthn.passkey_waiting',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.ceremony_failed`.
  addFactorWebauthnCeremonyFailed(
    'authHosted.mfaManage.addFactor.webauthn.ceremony_failed',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.passkey_ceremony_failed`.
  addFactorWebauthnPasskeyCeremonyFailed(
    'authHosted.mfaManage.addFactor.webauthn.passkey_ceremony_failed',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.device_unsupported`.
  addFactorWebauthnDeviceUnsupported(
    'authHosted.mfaManage.addFactor.webauthn.device_unsupported',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.passkey_device_unsupported`.
  addFactorWebauthnPasskeyDeviceUnsupported(
    'authHosted.mfaManage.addFactor.webauthn.passkey_device_unsupported',
  ),

  /// `authHosted.mfaManage.addFactor.webauthn.use_authenticator`.
  addFactorWebauthnUseAuthenticator(
    'authHosted.mfaManage.addFactor.webauthn.use_authenticator',
  ),

  // Confirming

  /// `authHosted.mfaManage.confirm.sign_out_everywhere.title`.
  confirmSignOutEverywhereTitle(
    'authHosted.mfaManage.confirm.sign_out_everywhere.title',
  ),

  /// `authHosted.mfaManage.confirm.sign_out_everywhere.body`.
  confirmSignOutEverywhereBody(
    'authHosted.mfaManage.confirm.sign_out_everywhere.body',
  ),

  /// `authHosted.mfaManage.confirm.sign_out_everywhere.submit`.
  confirmSignOutEverywhereSubmit(
    'authHosted.mfaManage.confirm.sign_out_everywhere.submit',
  ),

  /// `authHosted.mfaManage.confirm.sign_out_everywhere.include_this_device`.
  confirmSignOutEverywhereIncludeThisDevice(
    'authHosted.mfaManage.confirm.sign_out_everywhere.include_this_device',
  ),

  /// `authHosted.mfaManage.confirm.revoke_all_devices.title`.
  confirmRevokeAllDevicesTitle(
    'authHosted.mfaManage.confirm.revoke_all_devices.title',
  ),

  /// `authHosted.mfaManage.confirm.revoke_all_devices.body`.
  confirmRevokeAllDevicesBody(
    'authHosted.mfaManage.confirm.revoke_all_devices.body',
  ),

  /// `authHosted.mfaManage.confirm.revoke_all_devices.submit`.
  confirmRevokeAllDevicesSubmit(
    'authHosted.mfaManage.confirm.revoke_all_devices.submit',
  ),

  // The new address's code

  /// `authHosted.formEmailChange.heading`.
  formEmailChangeHeading('authHosted.formEmailChange.heading'),

  /// `authHosted.formEmailChange.subtitle`.
  formEmailChangeSubtitle('authHosted.formEmailChange.subtitle'),

  /// `authHosted.formEmailChange.send`.
  formEmailChangeSend('authHosted.formEmailChange.send'),

  /// `authHosted.formEmailChange.codeBody`.
  formEmailChangeCodeBody('authHosted.formEmailChange.codeBody'),

  /// `authHosted.formEmailChange.codeLabel`.
  formEmailChangeCodeLabel('authHosted.formEmailChange.codeLabel'),

  /// `authHosted.formEmailChange.confirm`.
  formEmailChangeConfirm('authHosted.formEmailChange.confirm'),

  /// `authHosted.formEmailChange.codeInvalid`.
  formEmailChangeCodeInvalid('authHosted.formEmailChange.codeInvalid');

  const AccountWordingKey(this.key);

  /// The key, as the text read answers it.
  final String key;
}
