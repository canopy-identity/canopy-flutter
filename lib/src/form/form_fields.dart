import 'fields.dart';
import 'form_action.dart';
import 'form_value.dart';

/// What the person has typed. The address is kept while the form moves
/// between screens; every other value is kept only while its screen stays
/// up, and passwords and codes only until the action that sends them ends.
class FormFields extends FormValue {
  /// Fields holding these values.
  const FormFields({
    this.email = '',
    this.password = '',
    this.confirmPassword = '',
    this.code = '',
    this.firstName = '',
    this.lastName = '',
    this.profile = const {},
    this.factorLabel = '',
    this.rememberDevice = false,
    this.acknowledged = false,
    this.currentPassword = '',
    this.includeThisDevice = false,
  });

  /// What a ticked sign-up checkbox holds.
  static const String ticked = 'true';

  /// The address.
  final String email;

  /// The password, or a new one.
  final String password;

  /// The new password again.
  final String confirmPassword;

  /// The code typed.
  final String code;

  /// The first name.
  final String firstName;

  /// The last name.
  final String lastName;

  /// The answers to the Environment's own sign-up fields, by key, as typed:
  /// text, a choice's value, a number as typed, a ticked box as [ticked].
  final Map<String, String> profile;

  /// The name a second factor being set up is given.
  final String factorLabel;

  /// "Remember this device" is ticked.
  final bool rememberDevice;

  /// The recovery codes' acknowledgement is ticked.
  final bool acknowledged;

  /// The password the person holds now, which a change form asks for beside
  /// a new one.
  final String currentPassword;

  /// "Sign out this device too" is ticked.
  final bool includeThisDevice;

  /// The value typed into the field [key].
  String operator [](FieldKey key) => switch (key) {
    FieldName.email => email,
    FieldName.password => password,
    FieldName.confirmPassword => confirmPassword,
    FieldName.code => code,
    FieldName.firstName => firstName,
    FieldName.lastName => lastName,
    FieldName.factorLabel => factorLabel,
    FieldName.acknowledgement => acknowledged ? ticked : '',
    FieldName.rememberDevice => rememberDevice ? ticked : '',
    FieldName.currentPassword => currentPassword,
    FieldName.includeThisDevice => includeThisDevice ? ticked : '',
    ProfileField(:final key) => profile[key] ?? '',
  };

  /// Whether the box [key] names is ticked.
  bool checked(FieldKey key) => this[key] == ticked;

  /// These values with [value] typed into the field [key].
  FormFields withValue(FieldKey key, String value) => switch (key) {
    FieldName.email => copyWith(email: value),
    FieldName.password => copyWith(password: value),
    FieldName.confirmPassword => copyWith(confirmPassword: value),
    FieldName.code => copyWith(code: value),
    FieldName.firstName => copyWith(firstName: value),
    FieldName.lastName => copyWith(lastName: value),
    FieldName.factorLabel => copyWith(factorLabel: value),
    FieldName.acknowledgement => copyWith(acknowledged: value == ticked),
    FieldName.rememberDevice => copyWith(rememberDevice: value == ticked),
    FieldName.currentPassword => copyWith(currentPassword: value),
    FieldName.includeThisDevice => copyWith(includeThisDevice: value == ticked),
    ProfileField(:final key) => copyWith(profile: {...profile, key: value}),
  };

  /// These values, with the parts given changed.
  FormFields copyWith({
    String? email,
    String? password,
    String? confirmPassword,
    String? code,
    String? firstName,
    String? lastName,
    Map<String, String>? profile,
    String? factorLabel,
    bool? rememberDevice,
    bool? acknowledged,
    String? currentPassword,
    bool? includeThisDevice,
  }) => FormFields(
    email: email ?? this.email,
    password: password ?? this.password,
    confirmPassword: confirmPassword ?? this.confirmPassword,
    code: code ?? this.code,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    profile: profile ?? this.profile,
    factorLabel: factorLabel ?? this.factorLabel,
    rememberDevice: rememberDevice ?? this.rememberDevice,
    acknowledged: acknowledged ?? this.acknowledged,
    currentPassword: currentPassword ?? this.currentPassword,
    includeThisDevice: includeThisDevice ?? this.includeThisDevice,
  );

  /// The values that survive the screen being drawn again after an answer:
  /// what the web form keeps (the address, the names and answers), not the
  /// passwords or codes it reads from the fields once.
  FormFields forgetSecrets() => forgetPasswords().copyWith(code: '');

  /// The passwords alone: a refusal that is not about the code leaves the
  /// code typed.
  FormFields forgetPasswords() =>
      copyWith(currentPassword: '', password: '', confirmPassword: '');

  /// Everything but the address, for a new screen.
  FormFields keepOnlyEmail() => FormFields(email: email);

  @override
  List<Object?> get props => [
    email,
    password,
    confirmPassword,
    code,
    firstName,
    lastName,
    profile,
    factorLabel,
    rememberDevice,
    acknowledged,
    currentPassword,
    includeThisDevice,
  ];

  @override
  String toString() =>
      'FormFields(email: $email, firstName: $firstName, lastName: $lastName, '
      'profile: $profile, factorLabel: $factorLabel, '
      'rememberDevice: $rememberDevice, acknowledged: $acknowledged, '
      'includeThisDevice: $includeThisDevice)';
}

/// What the form is doing while a request is out: the action pressed, and
/// whether it is still solving the CAPTCHA before sending it.
class Activity extends FormValue {
  /// [action] is out.
  const Activity(this.action, {this.solvingCaptcha = false});

  /// The action pressed.
  final FormAction action;

  /// The CAPTCHA is being solved before the request is sent.
  final bool solvingCaptcha;

  /// This activity, solving the CAPTCHA or not.
  Activity solving({required bool captcha}) =>
      Activity(action, solvingCaptcha: captcha);

  @override
  List<Object?> get props => [action, solvingCaptcha];
}
