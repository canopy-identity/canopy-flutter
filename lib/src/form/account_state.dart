import '../direct_account_types.dart';
import '../direct_api_types.dart';
import 'canopy_account_types.dart';
import 'form_value.dart';
import 'input_checks.dart';
import 'words.dart';

/// A second factor a step-up can be given with, in the order the hosted page
/// offers them.
enum SecondProof {
  /// A passkey or security key.
  webauthn('webauthn'),

  /// An authenticator app's code.
  totp('totp'),

  /// A recovery code.
  recoveryCode('recovery_code');

  const SecondProof(this.rawValue);

  /// The proof's name, as `step_up_proofs` gives it.
  final String rawValue;
}

/// How the person proves it's them before a change, from `step_up_proofs`.
sealed class AccountProof extends FormValue {
  const AccountProof();
}

/// With one of their second factors.
final class FactorsProof extends AccountProof {
  /// With one of [factors].
  const FactorsProof(this.factors);

  /// The factors, in the order offered.
  final List<SecondProof> factors;

  @override
  List<Object?> get props => [factors];
}

/// With their password.
final class PasswordProof extends AccountProof {
  /// With their password.
  const PasswordProof();

  @override
  List<Object?> get props => const [];
}

/// With a code emailed to them.
final class EmailCodeProof extends AccountProof {
  /// With an emailed code.
  const EmailCodeProof();

  @override
  List<Object?> get props => const [];
}

/// With nothing the form can take.
final class NoProof extends AccountProof {
  /// With nothing.
  const NoProof();

  @override
  List<Object?> get props => const [];
}

/// What a "Verify it's you" is in front of.
sealed class AccountPurpose extends FormValue {
  const AccountPurpose();
}

/// Adding a second factor.
final class AddPurpose extends AccountPurpose {
  /// Adding a second factor.
  const AddPurpose();

  @override
  List<Object?> get props => const [];
}

/// Adding a passkey to sign in with.
final class AddPasskeyPurpose extends AccountPurpose {
  /// Adding a passkey.
  const AddPasskeyPurpose();

  @override
  List<Object?> get props => const [];
}

/// Removing a passkey or a second factor.
final class RemovePurpose extends AccountPurpose {
  /// Removing [id], called [label], a [passkey] or not.
  const RemovePurpose(this.id, this.label, {required this.passkey});

  /// The factor's id.
  final String id;

  /// What it is called.
  final String label;

  /// It is a passkey to sign in with.
  final bool passkey;

  @override
  List<Object?> get props => [id, label, passkey];
}

/// Making new recovery codes.
final class RegeneratePurpose extends AccountPurpose {
  /// Making new recovery codes.
  const RegeneratePurpose();

  @override
  List<Object?> get props => const [];
}

/// The field a refusal belongs to, so its message sits under it.
enum AccountField {
  /// The password held now.
  currentPassword('current_password'),

  /// The new password.
  newPassword('new_password'),

  /// The new password again.
  confirmPassword('confirm_password'),

  /// The new address.
  newEmail('new_email'),

  /// The code.
  code('code');

  const AccountField(this.rawValue);

  /// The field's name, as the web form gives it.
  final String rawValue;
}

/// What a change form remembers between drawings of itself.
class ChangeForm extends FormValue {
  /// A form remembering these.
  const ChangeForm({
    this.errorField,
    this.selected,
    this.codeSent = false,
    this.webauthnFailed = false,
  });

  /// The field the last refusal belongs to.
  final AccountField? errorField;

  /// The second factor chosen to prove it's them.
  final SecondProof? selected;

  /// The emailed code was sent.
  final bool codeSent;

  /// The last passkey or security key did not answer.
  final bool webauthnFailed;

  /// This form, with the parts given changed.
  ChangeForm copyWith({
    Object? errorField = unset,
    Object? selected = unset,
    bool? codeSent,
    bool? webauthnFailed,
  }) => ChangeForm(
    errorField: kept(errorField, this.errorField),
    selected: kept(selected, this.selected),
    codeSent: codeSent ?? this.codeSent,
    webauthnFailed: webauthnFailed ?? this.webauthnFailed,
  );

  @override
  List<Object?> get props => [errorField, selected, codeSent, webauthnFailed];
}

/// Everything the security settings show, as last read.
class AccountOverview extends FormValue {
  /// An overview of these.
  const AccountOverview({
    required this.security,
    required this.profile,
    required this.factors,
    required this.devices,
    required this.sessions,
    required this.sessionsTotal,
    required this.links,
  });

  /// What the person may do.
  final CanopyAccountSecurity security;

  /// Who they are.
  final CanopyAccountProfile profile;

  /// Their passkeys and second factors.
  final List<CanopyAccountFactor> factors;

  /// The devices they trust.
  final List<CanopyTrustedDevice> devices;

  /// The sessions on the first page.
  final List<CanopyAccountSession> sessions;

  /// How many sessions there are in all.
  final int sessionsTotal;

  /// Their linked social accounts.
  final List<CanopyLinkedAccount> links;

  @override
  List<Object?> get props => [
    security,
    profile,
    factors,
    devices,
    sessions,
    sessionsTotal,
    links,
  ];
}

/// The profile, as read, with what a refused save left in it.
class ProfilePage extends FormValue {
  /// A page of [profile].
  const ProfilePage(
    this.profile, {
    this.problems = const [],
    this.saved = false,
    this.edited = false,
  });

  /// The profile.
  final CanopyAccountProfile profile;

  /// The fields the refused save was refused for.
  final List<CanopySignupFieldProblem> problems;

  /// The changes were just saved.
  final bool saved;

  /// The person has edited a field since the page was drawn, so the save bar
  /// says where the changes stand now rather than what was last done.
  final bool edited;

  /// This page, with the parts given changed.
  ProfilePage copyWith({
    List<CanopySignupFieldProblem>? problems,
    bool? saved,
    bool? edited,
  }) => ProfilePage(
    profile,
    problems: problems ?? this.problems,
    saved: saved ?? this.saved,
    edited: edited ?? this.edited,
  );

  @override
  List<Object?> get props => [profile, problems, saved, edited];
}

/// Changing the address.
class EmailPage extends FormValue {
  /// A page with these parts.
  const EmailPage({
    this.form = const ChangeForm(),
    this.newEmail,
    this.ssoManaged = false,
  });

  /// What the form remembers.
  final ChangeForm form;

  /// The address asked for.
  final String? newEmail;

  /// The address is managed by single sign-on.
  final bool ssoManaged;

  @override
  List<Object?> get props => [form, newEmail, ssoManaged];
}

/// Whether a linked-accounts screen links or unlinks.
enum LinkedAction {
  /// Linking a social account.
  link,

  /// Unlinking one.
  unlink,
}

/// Linking or unlinking a social account.
class LinkedPage extends FormValue {
  /// A page with these parts.
  const LinkedPage({
    required this.action,
    required this.id,
    required this.name,
    this.form = const ChangeForm(),
  });

  /// Linking or unlinking.
  final LinkedAction action;

  /// The provider's slug to link, or the linked account's id to unlink.
  final String id;

  /// The provider's name.
  final String name;

  /// What the form remembers.
  final ChangeForm form;

  /// This page, remembering [form].
  LinkedPage withForm(ChangeForm form) =>
      LinkedPage(action: action, id: id, name: name, form: form);

  @override
  List<Object?> get props => [action, id, name, form];
}

/// "Verify it's you" with a second factor, in front of [purpose].
class StepUpPage extends FormValue {
  /// A page with these parts.
  const StepUpPage(
    this.purpose, {
    this.active,
    this.fieldError = false,
    this.webauthnFailed = false,
  });

  /// What it is in front of.
  final AccountPurpose purpose;

  /// The second factor chosen.
  final SecondProof? active;

  /// The code was refused.
  final bool fieldError;

  /// The passkey or security key did not answer.
  final bool webauthnFailed;

  /// This page, with the parts given changed.
  StepUpPage copyWith({
    Object? active = unset,
    bool? fieldError,
    bool? webauthnFailed,
  }) => StepUpPage(
    purpose,
    active: kept(active, this.active),
    fieldError: fieldError ?? this.fieldError,
    webauthnFailed: webauthnFailed ?? this.webauthnFailed,
  );

  @override
  List<Object?> get props => [purpose, active, fieldError, webauthnFailed];
}

/// The first proof of a person with no second factor, in front of [purpose].
class FirstProofPage extends FormValue {
  /// A page with these parts.
  const FirstProofPage(this.purpose, {this.codeSent = false, this.errorField});

  /// What it is in front of.
  final AccountPurpose purpose;

  /// The emailed code was sent.
  final bool codeSent;

  /// The field the last refusal belongs to.
  final AccountField? errorField;

  /// This page, with the parts given changed.
  FirstProofPage copyWith({bool? codeSent, Object? errorField = unset}) =>
      FirstProofPage(
        purpose,
        codeSent: codeSent ?? this.codeSent,
        errorField: kept(errorField, this.errorField),
      );

  @override
  List<Object?> get props => [purpose, codeSent, errorField];
}

/// Setting up an authenticator app.
class TotpSetupPage extends FormValue {
  /// A page with these parts.
  const TotpSetupPage(
    this.enrollment, {
    this.label,
    this.codeRejected = false,
    this.expired = false,
    this.appNotOpened = false,
  });

  /// The enrollment started.
  final CanopyTotpEnrollmentStart enrollment;

  /// The name typed for it.
  final String? label;

  /// The code was refused.
  final bool codeRejected;

  /// The enrollment expired.
  final bool expired;

  /// Open authenticator app was pressed and no app opened.
  final bool appNotOpened;

  /// This page, with the parts given changed.
  TotpSetupPage copyWith({
    Object? label = unset,
    bool? codeRejected,
    bool? expired,
    bool? appNotOpened,
  }) => TotpSetupPage(
    enrollment,
    label: kept(label, this.label),
    codeRejected: codeRejected ?? this.codeRejected,
    expired: expired ?? this.expired,
    appNotOpened: appNotOpened ?? this.appNotOpened,
  );

  @override
  List<Object?> get props => [
    enrollment,
    label,
    codeRejected,
    expired,
    appNotOpened,
  ];
}

/// The recovery codes, shown once.
class CodesPage extends FormValue {
  /// A page of [codes].
  const CodesPage(this.codes, {this.done, this.ackError = false});

  /// The codes.
  final List<String> codes;

  /// What the security settings say once the codes are put away.
  final FormMessage? done;

  /// Continue was pressed with the acknowledgement unticked.
  final bool ackError;

  /// This page, with [ackError] set.
  CodesPage withAckError(bool ackError) =>
      CodesPage(codes, done: done, ackError: ackError);

  @override
  List<Object?> get props => [codes, done, ackError];
}

/// A change that asks to be confirmed.
enum ConfirmKind {
  /// Signing out everywhere else.
  signOutEverywhere('sign_out_everywhere'),

  /// No longer trusting any device.
  revokeAllDevices('revoke_all_devices');

  const ConfirmKind(this.rawValue);

  /// The change's name, as the web form gives it.
  final String rawValue;
}

/// Each screen of the account form, as the web account form names them.
sealed class AccountPage extends FormValue {
  const AccountPage();
}

/// The security settings.
final class SecurityAccountPage extends AccountPage {
  /// The settings showing [overview].
  const SecurityAccountPage(this.overview);

  /// What they show.
  final AccountOverview overview;

  @override
  List<Object?> get props => [overview];
}

/// The profile.
final class ProfileAccountPage extends AccountPage {
  /// The profile [page].
  const ProfileAccountPage(this.page);

  /// What it shows.
  final ProfilePage page;

  @override
  List<Object?> get props => [page];
}

/// Changing the password, or setting a first one.
final class PasswordAccountPage extends AccountPage {
  /// The password [form].
  const PasswordAccountPage([this.form = const ChangeForm()]);

  /// What the form remembers.
  final ChangeForm form;

  @override
  List<Object?> get props => [form];
}

/// Changing the address.
final class EmailAccountPage extends AccountPage {
  /// The address [page].
  const EmailAccountPage([this.page = const EmailPage()]);

  /// What it shows.
  final EmailPage page;

  @override
  List<Object?> get props => [page];
}

/// The code emailed to the new address.
final class EmailCodeAccountPage extends AccountPage {
  /// The code sent to [email].
  const EmailCodeAccountPage(this.email);

  /// The new address.
  final String email;

  @override
  List<Object?> get props => [email];
}

/// Linking or unlinking a social account.
final class LinkedAccountPage extends AccountPage {
  /// The linked-accounts [page].
  const LinkedAccountPage(this.page);

  /// What it shows.
  final LinkedPage page;

  @override
  List<Object?> get props => [page];
}

/// "Verify it's you" with a second factor.
final class StepUpAccountPage extends AccountPage {
  /// The step-up [page].
  const StepUpAccountPage(this.page);

  /// What it shows.
  final StepUpPage page;

  @override
  List<Object?> get props => [page];
}

/// The first proof of a person with no second factor.
final class FirstProofAccountPage extends AccountPage {
  /// The first proof [page].
  const FirstProofAccountPage(this.page);

  /// What it shows.
  final FirstProofPage page;

  @override
  List<Object?> get props => [page];
}

/// Choosing a method to add.
final class AddMethodAccountPage extends AccountPage {
  /// Choosing a method.
  const AddMethodAccountPage();

  @override
  List<Object?> get props => const [];
}

/// Setting up an authenticator app.
final class AddTotpAccountPage extends AccountPage {
  /// The set-up [page].
  const AddTotpAccountPage(this.page);

  /// What it shows.
  final TotpSetupPage page;

  @override
  List<Object?> get props => [page];
}

/// Adding a security key, or a passkey to sign in with.
final class AddWebAuthnAccountPage extends AccountPage {
  /// Adding a [passkey] or a security key, [failed] or not.
  const AddWebAuthnAccountPage({required this.passkey, this.failed = false});

  /// A passkey to sign in with, not a security key.
  final bool passkey;

  /// The last try did not answer.
  final bool failed;

  @override
  List<Object?> get props => [passkey, failed];
}

/// The recovery codes, shown once.
final class CodesAccountPage extends AccountPage {
  /// The codes [page].
  const CodesAccountPage(this.page);

  /// What it shows.
  final CodesPage page;

  @override
  List<Object?> get props => [page];
}

/// A change that asks to be confirmed.
final class ConfirmAccountPage extends AccountPage {
  /// Confirming [kind].
  const ConfirmAccountPage(this.kind);

  /// The change.
  final ConfirmKind kind;

  @override
  List<Object?> get props => [kind];
}

/// The session ended.
final class EndedAccountPage extends AccountPage {
  /// The session ended.
  const EndedAccountPage();

  @override
  List<Object?> get props => const [];
}

/// The person signed out everywhere.
final class SignedOutAccountPage extends AccountPage {
  /// Signed out everywhere.
  const SignedOutAccountPage();

  @override
  List<Object?> get props => const [];
}

/// Where the account form stands: the screen, what it shows, and the message
/// in its alert slot.
class AccountState extends FormValue {
  /// The form on [page].
  const AccountState(this.page, {this.alert, this.invalid = const []});

  /// The screen.
  final AccountPage page;

  /// The message in the alert slot.
  final FormMessage? alert;

  /// The inputs the form's own checks stopped the last action for, marked
  /// until edited.
  final List<InvalidInput> invalid;

  /// This state, with the parts given changed.
  AccountState copyWith({
    AccountPage? page,
    Object? alert = unset,
    List<InvalidInput>? invalid,
  }) => AccountState(
    page ?? this.page,
    alert: kept(alert, this.alert),
    invalid: invalid ?? this.invalid,
  );

  /// The screen's name: a password screen sets one when the person has none.
  CanopyAccountScreen screen({required bool settingPassword}) => switch (page) {
    SecurityAccountPage() => CanopyAccountScreen.security,
    ProfileAccountPage() => CanopyAccountScreen.profile,
    PasswordAccountPage() =>
      settingPassword
          ? CanopyAccountScreen.setPassword
          : CanopyAccountScreen.changePassword,
    EmailAccountPage() => CanopyAccountScreen.changeEmail,
    EmailCodeAccountPage() => CanopyAccountScreen.confirmEmail,
    LinkedAccountPage(:final page) =>
      page.action == LinkedAction.link
          ? CanopyAccountScreen.linkAccount
          : CanopyAccountScreen.unlinkAccount,
    StepUpAccountPage(:final page) => _screen(page.purpose),
    FirstProofAccountPage(:final page) => _screen(page.purpose),
    AddMethodAccountPage() => CanopyAccountScreen.addMethod,
    AddTotpAccountPage() => CanopyAccountScreen.addAuthenticator,
    AddWebAuthnAccountPage(:final passkey) =>
      passkey
          ? CanopyAccountScreen.addPasskey
          : CanopyAccountScreen.addSecurityKey,
    CodesAccountPage() => CanopyAccountScreen.recoveryCodes,
    ConfirmAccountPage(:final kind) =>
      kind == ConfirmKind.signOutEverywhere
          ? CanopyAccountScreen.signOutEverywhere
          : CanopyAccountScreen.stopTrustingDevices,
    EndedAccountPage() => CanopyAccountScreen.sessionEnded,
    SignedOutAccountPage() => CanopyAccountScreen.signedOutEverywhere,
  };

  static CanopyAccountScreen _screen(AccountPurpose purpose) =>
      switch (purpose) {
        RemovePurpose() => CanopyAccountScreen.removeMethod,
        RegeneratePurpose() => CanopyAccountScreen.regenerateCodes,
        AddPurpose() || AddPasskeyPurpose() => CanopyAccountScreen.verify,
      };

  @override
  List<Object?> get props => [page, alert, invalid];
}
