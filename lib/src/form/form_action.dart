import 'account_state.dart';
import 'canopy_account_types.dart';
import 'fields.dart';
import 'form_state.dart';
import 'form_value.dart';

/// What a control does when pressed: a [FormCommand], or one of the actions
/// that carry a value ([ShowLogin], [FocusField], [SignInWithProvider],
/// [ChooseFactor], [ChooseEnrollFactor], [OpenAuthenticator], [CopyText],
/// [ShareText], and the account form's [ShowAccountTab], [OpenChange],
/// [SignOutSession], [StopTrustingDevice], [ChooseStepUpProof] and
/// [AddKey]).
sealed class FormAction {}

/// The actions that carry nothing.
enum FormCommand implements FormAction {
  // Moving between screens

  /// Open signing in.
  openSignIn,

  /// Open signing up.
  openSignUp,

  /// Ask for a password reset.
  showForgotPassword,

  /// Start over with another address.
  useDifferentEmail,

  /// Back to the address on the emailed-code view.
  changeEmailForCode,

  /// Open or close the single sign-on recovery code.
  toggleSsoRecovery,

  /// The email field lost focus: look up the ways its organization allows.
  leftEmail,

  /// The app's Cancel control.
  cancel,

  /// Load the form again after its first load failed.
  retryLoad,

  // Signing in

  /// Sign in with the address and password typed.
  signInWithPassword,

  /// Email a sign-in code.
  requestCode,

  /// Email the sign-in code again.
  resendCode,

  /// Sign in with the emailed code typed.
  submitCode,

  /// Look the work email up and continue with single sign-on.
  continueWithSso,

  /// Sign in with a single sign-on recovery code.
  signInWithSsoRecoveryCode,

  /// Sign in with a passkey.
  signInWithPasskey,

  // Signing up and verifying an address

  /// Sign up with what the sign-up screen holds.
  submitSignUp,

  /// Verify the address with the emailed code typed.
  verifyEmailCode,

  /// Email a new verification code.
  resendVerificationCode,

  /// Verify the address with the link the app was opened with.
  verifyEmailLink,

  /// Email a new verification link.
  resendVerificationLink,

  // Resetting a password

  /// Email a password reset code.
  requestPasswordReset,

  /// Email the password reset code again.
  resendPasswordResetCode,

  /// Set the new password with the emailed code.
  resetPasswordWithCode,

  /// Set the new password with the reset link the app was opened with.
  resetPasswordWithLink,

  // The second factor

  /// Answer the challenge with the code typed.
  verifyMfaCode,

  /// Email a code for the challenge.
  sendMfaEmailCode,

  /// Email the challenge's code again.
  resendMfaEmailCode,

  /// Answer the challenge with a security key or passkey, through the
  /// system's prompt.
  verifyMfaWebAuthn,

  /// Set up the authenticator app with the code it shows.
  enrollTotp,

  /// Set up a security key or passkey, through the system's prompt.
  enrollWebAuthn,

  /// Continue past the recovery codes, once the box says they were saved.
  acknowledgeRecoveryCodes,

  // After signing in

  /// Answer the sign-up fields the held sign-in still owes.
  completeProfile,

  /// Leave the held sign-in for signing in again.
  signOutOfProfile,

  // Invitations

  /// Accept the invitation with what its screen holds.
  acceptInvitation,

  /// "Use my password instead": the password form despite the session held.
  useInvitePassword,

  /// End the session of someone other than the invited person, and read the
  /// invitation again.
  signOutForInvitation,

  /// Signing in, with the invited address filled in.
  signInFromInvitation,

  // The account form

  /// "Back to Security settings", from a change screen.
  backToSecurity,

  /// Save the profile's changes.
  saveProfile,

  /// Discard the profile's changes.
  discardProfile,

  /// "Email me a code", the proof of a person with no password and no
  /// second factor.
  sendStepUpCode,

  /// Email the step-up's code again.
  resendStepUpCode,

  /// Change the password, or set a first one.
  savePassword,

  /// Ask for the address to change.
  requestEmailChange,

  /// Confirm the new address with the code emailed to it.
  confirmEmailChange,

  /// Link or unlink the social account the screen names.
  submitLinked,

  /// Prove it's you with the code typed for the factor shown.
  proveStepUp,

  /// Prove it's you with a passkey or security key, through the system's
  /// prompt.
  proveWithPasskey,

  /// Prove it's you with the password or the emailed code, for a person with
  /// no second factor.
  submitFirstProof,

  /// Start setting up an authenticator app.
  startAuthenticatorSetup,

  /// Choose a security key or passkey as the method to add.
  openSecurityKeySetup,

  /// Save the authenticator app with the code it shows.
  verifyAuthenticator,

  /// Back to the security settings once the recovery codes are saved.
  continueFromCodes,

  /// Do what a confirmation screen asks to confirm.
  confirmChange,
}

/// Show the sign-in screen on [view].
final class ShowLogin extends FormValue implements FormAction {
  /// Show [view].
  const ShowLogin(this.view);

  /// The way in to show.
  final LoginView view;

  @override
  List<Object?> get props => [view];

  @override
  String toString() => 'ShowLogin(${view.name})';
}

/// Move to a field, from the list of refused fields.
final class FocusField extends FormValue implements FormAction {
  /// Move to the field [key].
  const FocusField(this.key);

  /// The field to move to.
  final FieldKey key;

  @override
  List<Object?> get props => [key];

  @override
  String toString() => 'FocusField($key)';
}

/// Sign in with the social provider whose slug is [slug], in the system
/// browser.
final class SignInWithProvider extends FormValue implements FormAction {
  /// Sign in with [slug].
  const SignInWithProvider(this.slug);

  /// The provider's slug.
  final String slug;

  @override
  List<Object?> get props => [slug];

  @override
  String toString() => 'SignInWithProvider($slug)';
}

/// Show another factor's panel on the challenge.
final class ChooseFactor extends FormValue implements FormAction {
  /// Show [factor].
  const ChooseFactor(this.factor);

  /// The factor to show.
  final MfaFactor factor;

  @override
  List<Object?> get props => [factor];

  @override
  String toString() => 'ChooseFactor(${factor.name})';
}

/// Show the other way to set up a factor.
final class ChooseEnrollFactor extends FormValue implements FormAction {
  /// Show [factor].
  const ChooseEnrollFactor(this.factor);

  /// The factor to show.
  final MfaEnrollmentFactor factor;

  @override
  List<Object?> get props => [factor];

  @override
  String toString() => 'ChooseEnrollFactor(${factor.name})';
}

/// Open the authenticator app with the factor's `otpauth://` link.
final class OpenAuthenticator extends FormValue implements FormAction {
  /// Open [url].
  const OpenAuthenticator(this.url);

  /// The `otpauth://` link.
  final String url;

  @override
  List<Object?> get props => [url];

  @override
  String toString() => 'OpenAuthenticator($url)';
}

/// Put [text] on the clipboard.
final class CopyText extends FormValue implements FormAction {
  /// Copy [text].
  const CopyText(this.text);

  /// What to copy: a secret key or recovery codes.
  final String text;

  @override
  List<Object?> get props => [text];

  @override
  String toString() => 'CopyText(…)';
}

/// Offer [text] to the system's share sheet.
final class ShareText extends FormValue implements FormAction {
  /// Share [text].
  const ShareText(this.text);

  /// What to share: recovery codes.
  final String text;

  @override
  List<Object?> get props => [text];

  @override
  String toString() => 'ShareText(…)';
}

/// One of the tabs between the security settings and the profile, read
/// afresh.
final class ShowAccountTab extends FormValue implements FormAction {
  /// Show [tab].
  const ShowAccountTab(this.tab);

  /// The tab.
  final CanopyAccountStart tab;

  @override
  List<Object?> get props => [tab];
}

/// A change screen, from a row or a section's button.
final class OpenChange extends FormValue implements FormAction {
  /// Open [change].
  const OpenChange(this.change);

  /// The change.
  final AccountChange change;

  @override
  List<Object?> get props => [change];
}

/// Sign out one of the other sessions, by its id.
final class SignOutSession extends FormValue implements FormAction {
  /// Sign out session [id].
  const SignOutSession(this.id);

  /// The session's id.
  final String id;

  @override
  List<Object?> get props => [id];
}

/// Stop trusting one device, by its id.
final class StopTrustingDevice extends FormValue implements FormAction {
  /// Stop trusting device [id].
  const StopTrustingDevice(this.id);

  /// The device's id.
  final String id;

  @override
  List<Object?> get props => [id];
}

/// Prove it's you with another second factor, on a change screen.
final class ChooseStepUpProof extends FormValue implements FormAction {
  /// Prove it with [proof].
  const ChooseStepUpProof(this.proof);

  /// The factor.
  final SecondProof proof;

  @override
  List<Object?> get props => [proof];
}

/// Add a security key, or a passkey to sign in with, through the system's
/// prompt.
final class AddKey extends FormValue implements FormAction {
  /// Add a [passkey] or a security key.
  const AddKey({required this.passkey});

  /// A passkey to sign in with, not a security key.
  final bool passkey;

  @override
  List<Object?> get props => [passkey];
}

/// A change the security settings open a screen for.
sealed class AccountChange extends FormValue {
  const AccountChange();
}

/// Change the address.
final class ChangeEmailChange extends AccountChange {
  /// Change the address.
  const ChangeEmailChange();

  @override
  List<Object?> get props => const [];
}

/// Change the password, or set a first one.
final class PasswordChange extends AccountChange {
  /// Change the password.
  const PasswordChange();

  @override
  List<Object?> get props => const [];
}

/// Add a passkey to sign in with.
final class AddSignInPasskeyChange extends AccountChange {
  /// Add a passkey.
  const AddSignInPasskeyChange();

  @override
  List<Object?> get props => const [];
}

/// Add a second factor.
final class AddSecondFactorChange extends AccountChange {
  /// Add a second factor.
  const AddSecondFactorChange();

  @override
  List<Object?> get props => const [];
}

/// Remove a passkey or a second factor, by its id.
final class RemoveFactorChange extends AccountChange {
  /// Remove factor [id].
  const RemoveFactorChange(this.id);

  /// The factor's id.
  final String id;

  @override
  List<Object?> get props => [id];
}

/// Make new recovery codes.
final class RegenerateCodesChange extends AccountChange {
  /// Make new recovery codes.
  const RegenerateCodesChange();

  @override
  List<Object?> get props => const [];
}

/// Link a social account, by the provider's slug.
final class LinkChange extends AccountChange {
  /// Link provider [slug].
  const LinkChange(this.slug);

  /// The provider's slug.
  final String slug;

  @override
  List<Object?> get props => [slug];
}

/// Unlink a linked account, by its id.
final class UnlinkChange extends AccountChange {
  /// Unlink account [id].
  const UnlinkChange(this.id);

  /// The linked account's id.
  final String id;

  @override
  List<Object?> get props => [id];
}

/// Sign out everywhere else.
final class SignOutEverywhereChange extends AccountChange {
  /// Sign out everywhere else.
  const SignOutEverywhereChange();

  @override
  List<Object?> get props => const [];
}

/// Stop trusting every device.
final class StopTrustingDevicesChange extends AccountChange {
  /// Stop trusting every device.
  const StopTrustingDevicesChange();

  @override
  List<Object?> get props => const [];
}
