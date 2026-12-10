import 'form_value.dart';

/// A field, by what it holds: a [FieldName], or a [ProfileField] of the
/// Environment's own.
sealed class FieldKey {}

/// The fields the form itself names.
enum FieldName implements FieldKey {
  /// The address.
  email,

  /// The password, or a new one.
  password,

  /// The new password again.
  confirmPassword,

  /// An emailed, authenticator or recovery code.
  code,

  /// The first name.
  firstName,

  /// The last name.
  lastName,

  /// The name a second factor being set up is given.
  factorLabel,

  /// The box that says the recovery codes were saved.
  acknowledgement,

  /// "Remember this device".
  rememberDevice,

  /// The password the person has now, which proves a change.
  currentPassword,

  /// "Include this device", on signing out everywhere.
  includeThisDevice,
}

/// One of the Environment's own sign-up fields, by key.
final class ProfileField extends FormValue implements FieldKey {
  /// The field [key].
  const ProfileField(this.key);

  /// The field's key in the Environment's sign-up fields.
  final String key;

  @override
  List<Object?> get props => [key];

  @override
  String toString() => 'ProfileField($key)';
}

/// What a field takes: its keyboard, the autofill it asks for, and whether it
/// is hidden.
enum FieldRole {
  /// The address that names the account: autofill's username.
  username,

  /// An address.
  email,

  /// The password the person has now.
  currentPassword,

  /// A new password.
  newPassword,

  /// A code sent or shown once.
  oneTimeCode,

  /// A recovery code.
  recoveryCode,

  /// A first name.
  givenName,

  /// A last name.
  familyName,

  /// One line of text.
  text,

  /// Several lines of text.
  longText,

  /// A number.
  number,

  /// One of a list of choices.
  choice,

  /// A box to tick.
  check;

  /// Hidden as typed, with a control that shows it.
  bool get secure => this == currentPassword || this == newPassword;

  /// Checked as an address before anything is sent.
  bool get isAddress => this == username || this == email;
}

/// The most characters a field takes: the line stating it, which the field
/// turns into a count.
class CharacterCount extends FormValue {
  /// At most [max] characters, stated as [limit].
  const CharacterCount(this.max, this.limit);

  /// The most characters.
  final int max;

  /// The line that states it.
  final String limit;

  @override
  List<Object?> get props => [max, limit];
}

/// The Show and Hide control of a hidden field.
class RevealControl extends FormValue {
  /// A control saying [show] and [hide].
  const RevealControl(this.show, this.hide);

  /// What the control says while the field is hidden.
  final String show;

  /// What the control says while the field is shown.
  final String hide;

  @override
  List<Object?> get props => [show, hide];
}
