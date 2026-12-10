import 'form_state.dart';
import 'form_value.dart';

/// A screen as it is saved for the app's process being ended.
sealed class SavedScreen extends FormValue {
  const SavedScreen();
}

/// The sign-in screen, as it was.
final class SavedLogin extends SavedScreen {
  /// The sign-in screen [page].
  const SavedLogin(this.page);

  /// The sign-in screen.
  final LoginPage page;

  @override
  List<Object?> get props => [page];
}

/// The screen signing up opens on.
final class SavedSignUp extends SavedScreen {
  /// The screen signing up opens on.
  const SavedSignUp();

  @override
  List<Object?> get props => const [];
}

/// The emailed code that verifies the address.
final class SavedVerifyFirst extends SavedScreen {
  /// The code that verifies the address for [reason].
  const SavedVerifyFirst(this.reason);

  /// Why the address is being verified.
  final VerifyReason reason;

  @override
  List<Object?> get props => [reason];
}

/// Asking for a password reset.
final class SavedForgotPassword extends SavedScreen {
  /// Asking for a password reset.
  const SavedForgotPassword();

  @override
  List<Object?> get props => const [];
}

/// The reset by an emailed code, before or after the password changed.
final class SavedResetPasswordCode extends SavedScreen {
  /// The reset, [updated] or not.
  const SavedResetPasswordCode({required this.updated});

  /// The password was changed.
  final bool updated;

  @override
  List<Object?> get props => [updated];
}

const String _screen = 'screen';
const String _view = 'login.view';
const String _otpSent = 'login.otpSent';
const String _signupView = 'login.signupView';
const String _ssoEmail = 'login.ssoEmail';
const String _ssoRecoveryOpen = 'login.ssoRecoveryOpen';
const String _reason = 'verifyFirst.reason';
const String _updated = 'resetPasswordCode.updated';
const String _email = 'email';
const String _firstName = 'firstName';
const String _lastName = 'lastName';
const String _profile = 'profile';

/// What survives the app's process being ended: the screen, and what was
/// typed that is not a secret (the address, the names and the answers). No
/// password, code or token is ever saved, so a screen that holds one is not
/// saved at all: an emailed link is read again from the start the app
/// passes, and a held sign-in is signed into again.
class SavedSignIn extends FormValue {
  /// [screen], with what was typed on it.
  const SavedSignIn(
    this.screen,
    this.email, {
    this.firstName = '',
    this.lastName = '',
    this.profile = const {},
  });

  /// The saved values [map] holds, as [toMap] wrote them; `null` when it
  /// names no screen the form knows.
  static SavedSignIn? fromMap(Map<Object?, Object?> map) {
    T? read<T>(String key) {
      final value = map[key];

      return value is T ? value : null;
    }

    final SavedScreen? screen;

    switch (read<String>(_screen)) {
      case 'login':
        final saved = read<String>(_view);
        final view = LoginView.values
            .where((it) => it.rawValue == saved)
            .firstOrNull;

        screen = view == null
            ? null
            : SavedLogin(
                LoginPage(
                  view,
                  otpSent: read<bool>(_otpSent) ?? false,
                  signupView: read<bool>(_signupView) ?? false,
                  ssoEmail: read<String>(_ssoEmail),
                  ssoRecoveryOpen: read<bool>(_ssoRecoveryOpen) ?? false,
                ),
              );
      case 'signUp':
        screen = const SavedSignUp();
      case 'verifyFirst':
        final saved = read<String>(_reason);
        final reason = VerifyReason.values
            .where((it) => it.rawValue == saved)
            .firstOrNull;

        screen = reason == null ? null : SavedVerifyFirst(reason);
      case 'forgotPassword':
        screen = const SavedForgotPassword();
      case 'resetPasswordCode':
        screen = SavedResetPasswordCode(updated: read<bool>(_updated) ?? false);
      default:
        screen = null;
    }

    if (screen == null) {
      return null;
    }

    final profile = read<Map<Object?, Object?>>(_profile) ?? const {};

    return SavedSignIn(
      screen,
      read<String>(_email) ?? '',
      firstName: read<String>(_firstName) ?? '',
      lastName: read<String>(_lastName) ?? '',
      profile: {
        for (final MapEntry(:key, :value) in profile.entries)
          if (key is String && value is String) key: value,
      },
    );
  }

  /// The screen.
  final SavedScreen screen;

  /// The address typed.
  final String email;

  /// The first name typed on the sign-up screen.
  final String firstName;

  /// The last name typed on the sign-up screen.
  final String lastName;

  /// The answers typed on the sign-up screen, by key.
  final Map<String, String> profile;

  /// These values as strings, flags and a map of strings, for a restoration
  /// bucket: a value that is not there is left out.
  Map<String, Object> toMap() {
    final page = switch (screen) {
      SavedLogin(:final page) => page,
      _ => null,
    };

    return {
      _screen: switch (screen) {
        SavedLogin() => 'login',
        SavedSignUp() => 'signUp',
        SavedVerifyFirst() => 'verifyFirst',
        SavedForgotPassword() => 'forgotPassword',
        SavedResetPasswordCode() => 'resetPasswordCode',
      },
      if (page != null) ...{
        _view: page.view.rawValue,
        _otpSent: page.otpSent,
        _signupView: page.signupView,
        _ssoEmail: ?page.ssoEmail,
        _ssoRecoveryOpen: page.ssoRecoveryOpen,
      },
      if (screen case SavedVerifyFirst(:final reason)) _reason: reason.rawValue,
      if (screen case SavedResetPasswordCode(:final updated)) _updated: updated,
      _email: email,
      if (firstName.isNotEmpty) _firstName: firstName,
      if (lastName.isNotEmpty) _lastName: lastName,
      if (profile.isNotEmpty) _profile: Map<String, String>.of(profile),
    };
  }

  @override
  List<Object?> get props => [screen, email, firstName, lastName, profile];
}
