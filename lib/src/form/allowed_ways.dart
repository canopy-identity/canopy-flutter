import '../direct_api_types.dart';
import 'form_state.dart';
import 'form_value.dart';
import 'login_screen.dart';
import 'screens.dart';
import 'sign_in_types.dart';
import 'wording_key.dart';
import 'words.dart';

/// The ways in an address's organization allows, as the email lookup found
/// them.
class Narrowing extends FormValue {
  /// The ways [allowed], for an address with a single sign-on connection or
  /// not.
  const Narrowing(
    this.allowed, {
    required this.ssoAvailable,
    this.ruledOutShown = false,
  });

  /// The sign-in methods the organization allows, by the names its policy
  /// uses.
  final List<String> allowed;

  /// Whether the address has a single sign-on connection.
  final bool ssoAvailable;

  /// The way on screen was ruled out: the screen says so and offers "Use a
  /// different email".
  final bool ruledOutShown;

  /// Whether [way] stays offered. Single sign-on stays offered to an address
  /// with no connection: its step answers for the address typed there.
  bool allows(String way) =>
      allowed.contains(way) || (way == 'sso' && !ssoAvailable);

  @override
  List<Object?> get props => [allowed, ssoAvailable, ruledOutShown];
}

/// What an organization's allowed ways do to the sign-in screen: the state
/// it moves to, the address it keeps, and whether that is a screen drawn anew
/// (which looks the address up again) rather than the same one with ways
/// hidden.
class AllowedWaysOutcome extends FormValue {
  /// To [state], keeping [email].
  const AllowedWaysOutcome(this.state, this.email, {required this.redrawn});

  /// The state it moves to.
  final SignInState state;

  /// The address it keeps, if it keeps one.
  final String? email;

  /// The screen is drawn anew.
  final bool redrawn;

  @override
  List<Object?> get props => [state, email, redrawn];
}

/// How an organization's allowed ways narrow the sign-in screen.
extension AllowedWays on Screens {
  /// What the lookup's answer does to the sign-in screen at [state], as
  /// `#applyAllowedMethods`: single sign-on alone, with a connection, opens
  /// its step with the address; otherwise every way the organization rules
  /// out is hidden, and when that is the way on screen, the screen says so
  /// (`#narrow`). `null` when the answer names no allowed ways, which changes
  /// nothing.
  AllowedWaysOutcome? applyAllowedMethods(
    CanopySsoRoute route,
    String email,
    SignInState state,
  ) {
    final allowed = route.allowedMethods;
    final login = state.page;

    if (allowed == null || login is! LoginPage) {
      return null;
    }

    final ssoOnly = allowed.isNotEmpty && allowed.every((it) => it == 'sso');

    if (ssoOnly && route.ssoAvailable) {
      final next = ways.sso
          ? SignInState(LoginPage(LoginView.sso, ssoEmail: email))
          : flow.opening(CanopySignInStart.signIn);

      return AllowedWaysOutcome(next, email, redrawn: true);
    }

    final narrowing = Narrowing(allowed, ssoAvailable: route.ssoAvailable);
    final page = login.copyWith(narrowing: narrowing);
    final shown = _shownWay(page);

    if (shown != null && !narrowing.allows(shown)) {
      return _narrow(page, state.alert, email);
    }

    return AllowedWaysOutcome(
      SignInState(page, alert: state.alert),
      null,
      redrawn: false,
    );
  }

  /// The way of the form on screen: the password form, or the form that asks
  /// for a code.
  String? _shownWay(LoginPage page) {
    if (ways.none) {
      return null;
    }

    if (page.view == LoginView.password) {
      return 'password';
    }

    if (page.view == LoginView.code && !page.otpSent) {
      return 'email_otp';
    }

    return null;
  }

  /// The form on screen is ruled out, as `#narrow`: say so, naming the ways
  /// left on the screen, and show the way back for another address. With
  /// none left here but one on the opening view, open that with the address.
  AllowedWaysOutcome _narrow(LoginPage page, FormMessage? alert, String email) {
    final narrowing = page.narrowing;

    if (narrowing == null) {
      return AllowedWaysOutcome(
        SignInState(page, alert: alert),
        null,
        redrawn: false,
      );
    }

    final passwordlessSignup = !config.passwordLoginEnabled && page.signupView;
    final offered = wayNames(passwordlessSignup);
    final drawn = {
      for (final piece in loginPieces(page.copyWith(narrowing: null)).$1)
        if (piece is LoginBlocks) ...piece.ways,
    };
    final showing = {
      for (final way in drawn)
        if (narrowing.allows(way)) way,
    };
    final names = [
      for (final (way, name) in offered)
        if (narrowing.allowed.contains(way) && showing.contains(way)) name,
    ];
    final elsewhere = offered.any(
      (it) => narrowing.allowed.contains(it.$1) && !drawn.contains(it.$1),
    );
    final offersProviders =
        ways.social || (ways.passkey && !passwordlessSignup);

    if (names.isEmpty &&
        elsewhere &&
        offersProviders &&
        !opensOnProviders(page)) {
      return AllowedWaysOutcome(
        flow.opening(CanopySignInStart.signIn),
        email,
        redrawn: true,
      );
    }

    final said = page.copyWith(
      narrowing: Narrowing(
        narrowing.allowed,
        ssoAvailable: narrowing.ssoAvailable,
        ruledOutShown: true,
      ),
    );
    final text = names.isEmpty
        ? t(WordingKey.refusalsNoMethodAllowed)
        : t(WordingKey.refusalsMethodNotAllowedUse, {
            'methods': WordValue.of(orListOf(names)),
          });

    return AllowedWaysOutcome(
      SignInState(said, alert: FormMessage(MessageTone.error, text)),
      email,
      redrawn: false,
    );
  }

  /// Each way in the screen offers, as its sign-in method and the name a
  /// sentence calls it by, in the order the sentence lists them.
  List<(String, String)> wayNames(bool passwordlessSignup) => [
    if (ways.password) ('password', t(WordingKey.loginWaysPassword)),
    if (ways.emailCode) ('email_otp', t(WordingKey.loginWaysEmailOtp)),
    if (ways.passkey && !passwordlessSignup)
      ('passkey', t(WordingKey.loginWaysPasskey)),
    if (ways.social)
      for (final provider in config.socialProviders)
        (wayOf(provider), provider.displayName),
    if (ways.sso) ('sso', t(WordingKey.loginWaysSso)),
  ];

  /// [names] as one "or" list in the form's language.
  String orListOf(List<String> names) =>
      formats.orList(names, t(WordingKey.loginOr));
}
