import 'dart:async';

import 'package:flutter/foundation.dart';

import '../direct_api_types.dart';
import '../direct_client.dart';
import '../direct_types.dart';
import '../errors.dart';
import '../types.dart';
import 'allowed_ways.dart';
import 'fields.dart';
import 'footer.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'form_state.dart';
import 'form_system.dart';
import 'form_value.dart';
import 'formats.dart';
import 'input_checks.dart';
import 'link_parts.dart';
import 'saved_sign_in.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'sign_in_flow.dart';
import 'sign_in_types.dart';
import 'signup_fields.dart';
import 'wording_key.dart';
import 'words.dart';

part 'sign_in_model_actions.dart';
part 'sign_in_model_factors.dart';
part 'sign_in_model_session.dart';
part 'sign_in_model_sign_in.dart';

/// What the form draws before it has a screen, and once it has one.
sealed class FormPhase extends FormValue {
  const FormPhase();
}

/// The configuration, words and look are being read.
final class FormLoading extends FormPhase {
  /// Being read.
  const FormLoading();

  @override
  List<Object?> get props => const [];
}

/// The first load failed.
final class FormFailed extends FormPhase {
  /// Failed with [failure].
  const FormFailed(this.failure);

  /// What the failed-load screen shows.
  final LoadFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// The form has a screen.
final class FormReady extends FormPhase {
  /// Ready.
  const FormReady();

  @override
  List<Object?> get props => const [];
}

/// The form's state and every action it takes, over a [CanopyDirectClient]:
/// it loads the configuration, the words and the look, moves between screens
/// as the web form does, and reports the outcome. The views read its state
/// and call [perform]; nothing here draws. It tells its listeners each time
/// anything it holds changes.
class SignInModel extends ChangeNotifier {
  /// A form over [client], opening at [start].
  ///
  /// [platform] is what the device can do; without it the form asks
  /// [client] as it loads. [deviceLanguages] are the device's languages, in
  /// its order of preference. [onMissingReturnUrl] is told, once, when social
  /// and single sign-on are left out for want of a return address.
  /// [restored] is the screen and address saved before the app's process
  /// was ended, to open on.
  SignInModel({
    required this.client,
    CanopySignInStart start = CanopySignInStart.signIn,
    this.options = const CanopySignInOptions(),
    FormPlatform? platform,
    List<String> deviceLanguages = const [],
    void Function(String message)? onMissingReturnUrl,
    this.system,
    this.localeFormats,
    this.onOutcome,
    this.onSave,
    SavedSignIn? restored,
    DateTime Function()? clock,
  }) : _opening = start,
       _languages = deviceLanguages,
       _missingReturnUrl = onMissingReturnUrl,
       _givenPlatform = platform,
       _platformValue =
           platform ?? const FormPlatform(passkeys: false, webAuthn: false),
       _saved = restored,
       _clock = clock ?? DateTime.now;

  /// How long reading an invitation waits for a session still being
  /// restored.
  static const Duration sessionSettle = Duration(seconds: 10);

  /// The refusal that says the Environment runs no passkeys for this app.
  static const String passkeysUnavailable = 'auth.native_passkeys_unavailable';

  /// What the app's log is told when social or single sign-on has nowhere to
  /// come back to.
  static const String missingReturnUrl =
      'The Environment offers single sign-on or social sign-in, but '
      'CanopySignInOptions.returnUrl is null, so those buttons are left out. '
      'Set returnUrl to one of the Environment\'s SSO return URLs.';

  /// The client every request goes through.
  final CanopyDirectClient client;

  /// How the form signs people in, beyond what the Environment sets.
  CanopySignInOptions options;

  /// The device's hand-offs: opening the authenticator app, copying and
  /// sharing.
  FormSystem? system;

  /// The device's own formats for lists, numbers and dates, if given.
  FormLocaleFormats? localeFormats;

  /// Told what the form ends with; nothing is told once the model is
  /// disposed.
  void Function(CanopySignInOutcome outcome)? onOutcome;

  /// Called with what to save each time the screen or the address changes,
  /// `null` when nothing on the screen is to be saved.
  void Function(SavedSignIn? saved)? onSave;

  CanopySignInStart _opening;
  final List<String> _languages;
  final void Function(String message)? _missingReturnUrl;
  final FormPlatform? _givenPlatform;
  SavedSignIn? _saved;
  final DateTime Function() _clock;

  FormPhase _phaseValue = const FormLoading();
  SignInState? _stateValue;
  Activity? _activityValue;
  FormFields _fieldsValue = const FormFields();
  int _focusRequestValue = 0;
  CanopyDirectAuthConfig? _configValue;
  Words? _wordsValue;
  CanopyDirectAuthTheme? _themeValue;
  FormPlatform _platformValue;
  String? _signedInEmailValue;

  bool _disposed = false;
  bool _reportedFailure = false;
  bool _loaded = false;
  int _lookups = 0;
  bool _lookUpDue = false;
  String? _lookedUp;
  SignInPage? _actedOn;
  bool _rereading = false;
  Future<void>? _check;
  Future<void>? _lookup;
  StreamSubscription<CanopyDirectSessionSnapshot>? _following;

  /// Where the form stands before and once it has a screen.
  FormPhase get phase => _phaseValue;

  set _phase(FormPhase value) {
    _phaseValue = value;
    _notify();
  }

  /// The screen and what it shows, once the form has loaded.
  SignInState? get state => _stateValue;

  set _state(SignInState? value) {
    _stateValue = value;
    _notify();
  }

  /// The request out, if any.
  Activity? get activity => _activityValue;

  set _activity(Activity? value) {
    _activityValue = value;
    _notify();
  }

  /// What the person has typed.
  FormFields get fields => _fieldsValue;

  set _fields(FormFields value) {
    _fieldsValue = value;
    _notify();
  }

  /// Raised each time a screen is drawn anew or an action ends, which moves
  /// focus.
  int get focusRequest => _focusRequestValue;

  set _focusRequest(int value) {
    _focusRequestValue = value;
    _notify();
  }

  /// The Environment's configuration, once read.
  CanopyDirectAuthConfig? get config => _configValue;

  /// The words shown, once read.
  Words? get words => _wordsValue;

  /// The form's look, once read.
  CanopyDirectAuthTheme? get theme => _themeValue;

  /// What the device and the app let the form offer; passkeys are withdrawn
  /// when refused.
  FormPlatform get platform => _platformValue;

  set _platform(FormPlatform value) {
    _platformValue = value;
    _notify();
  }

  /// Who the client holds a session for, as the invitation screen names
  /// them.
  String? get signedInEmail => _signedInEmailValue;

  set _signedInEmail(String? value) {
    _signedInEmailValue = value;
    _notify();
  }

  /// A request is out.
  bool get busy => activity != null;

  /// The lookup of the typed address that is out, if one is.
  Future<void>? get lookup => _lookup;

  /// The form's rules over what was loaded.
  SignInFlow? get flow {
    final config = this.config;
    final words = this.words;

    if (config == null || words == null) {
      return null;
    }

    return SignInFlow(
      config,
      words,
      platform,
      hasReturnUrl: options.returnUrl != null,
    );
  }

  /// The describers over what was loaded and typed. The request out shows
  /// busy only on the screen it was made from: a screen it led to is drawn
  /// ready, though nothing on it runs until the request ends.
  Screens? get screens {
    final flow = this.flow;

    if (flow == null) {
      return null;
    }

    return Screens(
      flow,
      fields,
      activity: state?.page == _actedOn ? activity : null,
      showsCancel: options.showsCancel,
      signedInEmail: signedInEmail,
      now: _clock(),
      localeFormats: localeFormats,
    );
  }

  /// The screen drawn now, or `null` while loading.
  ScreenContent? get content => switch (phase) {
    FormLoading() => null,
    FormFailed(:final failure) => failure.content(
      showsCancel: options.showsCancel,
    ),
    FormReady() => switch (state) {
      final state? => screens?.describe(state),
      null => null,
    },
  };

  /// The language shown, once the words are read.
  String? get language => words?.text.language;

  @override
  void dispose() {
    _disposed = true;
    onOutcome = null;
    onSave = null;
    unawaited(_following?.cancel());
    _following = null;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _report(CanopySignInOutcome outcome) {
    if (!_disposed) {
      onOutcome?.call(outcome);
    }
  }

  // Loading

  /// Opens the form at [start]: loads it the first time, else starts over
  /// there.
  Future<void> begin(CanopySignInStart start) async {
    _opening = start;

    final flow = this.flow;

    if (!_loaded || flow == null) {
      await load();

      return;
    }

    _fields = const FormFields();

    try {
      _signedInEmail = await _heldEmail();
      go(await _arrival(flow));
    } on Exception catch (error) {
      _fail(error);
    }
  }

  /// Reads the configuration, then the words and the look together, and
  /// opens the first screen.
  Future<void> load() async {
    _phase = const FormLoading();

    try {
      final config = await client.getConfig();
      final language = chooseLanguage(
        options.language,
        config.languages,
        config.defaultLanguage,
        _languages,
      );
      final (text, theme) = await (
        client.getText(language: language),
        client.getTheme(),
      ).wait;

      if (_givenPlatform == null) {
        _platformValue = FormPlatform.of(supported: await _devicePasskeys());
      }

      _configValue = config;
      _wordsValue = Words(text);
      _themeValue = theme;
      _loaded = true;
      _checkReturnUrl(config);

      final flow = this.flow;

      if (flow == null) {
        return;
      }

      _signedInEmail = await _heldEmail();

      final opening = await _arrival(flow);

      _phase = const FormReady();
      go(opening);
    } on ParallelWaitError<
      (CanopyDirectAuthText?, CanopyDirectAuthTheme?),
      (AsyncError?, AsyncError?)
    > catch (error) {
      final failed = error.errors.$1 ?? error.errors.$2;

      _fail(failed?.error ?? error);
    } on Exception catch (error) {
      _fail(error);
    }
  }

  Future<bool> _devicePasskeys() async {
    try {
      return await client.deviceSupportsPasskeys();
    } on Exception {
      // A device that cannot say is taken as one that cannot.
      return false;
    }
  }

  /// Loads the form again after its first load failed.
  Future<void> retry() async {
    if (phase is! FormFailed) {
      return;
    }

    await load();
  }

  /// Shows the form's words in [requested], on the screen it is on, when it
  /// changed.
  Future<void> changeLanguage(String? requested) async {
    final config = this.config;
    final words = this.words;

    if (config == null || words == null) {
      return;
    }

    final chosen = chooseLanguage(
      requested,
      config.languages,
      config.defaultLanguage,
      _languages,
    );

    if (!_loaded || chosen == words.text.language) {
      return;
    }

    final CanopyDirectAuthText text;

    try {
      text = await client.getText(language: chosen);
    } on Exception {
      // The words shown stay: a language that could not be read is not worth
      // an alert.
      return;
    }

    _wordsValue = Words(text);
    _notify();
  }

  void _fail(Object error) {
    final failure = error is CanopyException
        ? error
        : CanopyRefusedException(
            code: 'server_error',
            description: error.toString(),
          );
    final words = this.words;

    _phase = FormFailed(
      LoadFailure(
        error: failure,
        message:
            words?.get(WordingKey.commonGenericError) ?? FallbackWords.message,
        retry: words?.get(WordingKey.captchaReload) ?? FallbackWords.retry,
        cancel: words?.get(WordingKey.commonCancel) ?? FallbackWords.cancel,
        footer: FormFooter.of(config?.branding, words),
      ),
    );

    if (!_reportedFailure) {
      _reportedFailure = true;
      _report(CanopySignInOutcomeFailed(failure));
    }
  }

  /// Who the client holds a session for, from its snapshot: no request is
  /// made.
  Future<String?> _heldEmail() async {
    final snapshot = await client.getSnapshot();

    return snapshot.status == CanopySessionStatus.signedIn
        ? snapshot.identity?.email
        : null;
  }

  /// The first screen: the one saved before the process ended; else an
  /// emailed link the app was opened with, asked about first so a spent or
  /// refused one says so before anyone presses anything; else the one the
  /// start opens on. A link's page with no token is a link nobody issued,
  /// answered as an invalid one. An invitation link is read, with the
  /// session held now.
  Future<SignInState> _arrival(SignInFlow flow) async {
    final saved = _saved;

    _saved = null;

    if (saved != null) {
      _fields = FormFields(
        email: saved.email,
        firstName: saved.firstName,
        lastName: saved.lastName,
        profile: saved.profile,
      );

      return switch (saved.screen) {
        SavedLogin(:final page) => SignInState(page),
        SavedSignUp() => flow.opening(CanopySignInStart.signUp),
        SavedVerifyFirst(:final reason) => SignInState(
          VerifyFirstPage(saved.email, reason),
        ),
        SavedForgotPassword() => const SignInState(ForgotPasswordPage()),
        SavedResetPasswordCode(:final updated) => SignInState(
          ResetPasswordCodePage(saved.email, updated: updated),
        ),
      };
    }

    final start = _opening;

    if (start is! CanopySignInStartLink) {
      return flow.opening(start);
    }

    return _linkArrival(flow, LinkParts.of(start.url));
  }

  /// An emailed link's screen: asked about without spending it.
  Future<SignInState> _linkArrival(SignInFlow flow, LinkParts link) async {
    final token = link.token;

    switch (link.page) {
      case LinkParts.verifyEmail:
        return token.isEmpty
            ? const SignInState(VerifyEmailPage('', VerifyOutcome.invalid))
            : _verifyLinkArrival(flow, token);
      case LinkParts.resetPassword:
        return token.isEmpty
            ? const SignInState(
                ResetPasswordPage('', ResetRefused(LinkRefusal.invalid)),
              )
            : _resetLinkArrival(flow, token);
      case LinkParts.acceptInvite:
        return token.isEmpty
            ? const SignInState(
                AcceptInvitePage('', refusal: InviteRefusal.invalid),
              )
            : readInvitation(token);
      default:
        return flow.opening(CanopySignInStart.signIn);
    }
  }

  Future<SignInState> _verifyLinkArrival(SignInFlow flow, String token) async {
    try {
      final outcome = switch ((await client.checkEmailVerificationLink(token))
          .state) {
        CanopyEmailVerificationLinkState.valid => null,
        CanopyEmailVerificationLinkState.verified => VerifyOutcome.already,
        CanopyEmailVerificationLinkState.expired => VerifyOutcome.expired,
        CanopyEmailVerificationLinkState.replaced => VerifyOutcome.replaced,
        _ => VerifyOutcome.invalid,
      };

      return SignInState(VerifyEmailPage(token, outcome));
    } on CanopyRefusedException catch (refused) {
      return SignInState(VerifyEmailPage(token), alert: flow.refusal(refused));
    }
  }

  Future<SignInState> _resetLinkArrival(SignInFlow flow, String token) async {
    try {
      final outcome = switch ((await client.checkPasswordResetLink(token))
          .state) {
        CanopyPasswordResetLinkState.valid => null,
        CanopyPasswordResetLinkState.expired => const ResetRefused(
          LinkRefusal.expired,
        ),
        CanopyPasswordResetLinkState.used => const ResetRefused(
          LinkRefusal.used,
        ),
        CanopyPasswordResetLinkState.replaced => const ResetRefused(
          LinkRefusal.replaced,
        ),
        _ => const ResetRefused(LinkRefusal.invalid),
      };

      return SignInState(ResetPasswordPage(token, outcome));
    } on CanopyRefusedException catch (refused) {
      return SignInState(
        ResetPasswordPage(token),
        alert: flow.refusal(refused),
      );
    }
  }

  // Moving between screens

  /// Opens signing in or signing up.
  void open(CanopySignInStart start) {
    final flow = this.flow;

    if (flow == null || busy) {
      return;
    }

    go(flow.opening(start));
  }

  /// Shows the sign-in screen on [view].
  void showLogin(LoginView view) {
    if (busy) {
      return;
    }

    go(SignInState(LoginPage(view)));
  }

  /// Starts over with another address.
  void useDifferentEmail() {
    final flow = this.flow;

    if (flow == null || busy) {
      return;
    }

    _fields = fields.copyWith(email: '');
    go(flow.opening(CanopySignInStart.signIn));
  }

  /// Back to the address on the emailed-code view.
  void changeEmailForCode() {
    final page = state?.page;

    if (page is! LoginPage || busy) {
      return;
    }

    go(SignInState(LoginPage(LoginView.code, signupView: page.signupView)));
  }

  /// Asks for a password reset.
  void showForgotPassword() {
    if (busy) {
      return;
    }

    go(const SignInState(ForgotPasswordPage()));
  }

  /// Opens or closes the single sign-on recovery code.
  void toggleSsoRecovery() {
    final state = this.state;
    final page = state?.page;

    if (state == null ||
        page is! LoginPage ||
        busy ||
        page.view != LoginView.sso) {
      return;
    }

    go(
      SignInState(
        page.copyWith(ssoRecoveryOpen: !page.ssoRecoveryOpen),
        alert: state.alert,
      ),
      redrawn: false,
    );
  }

  /// The app's Cancel control.
  void cancel() {
    _report(const CanopySignInOutcomeCancelled());
  }

  /// Moves to [next]. A new screen keeps only the address typed and tells
  /// the app; a screen drawn anew takes focus again and looks the typed
  /// address up.
  void go(SignInState next, {bool redrawn = true}) {
    final previous = state;
    var typed = fields;

    if (previous != null && previous.screen != next.screen) {
      typed = typed.keepOnlyEmail();
    }

    final invitation = next.page;
    final invite = invitation is AcceptInvitePage ? invitation.invite : null;

    // The address an invitation screen shows, read-only, is the invitation's
    // own, on every draw: a screen kept only the address typed before it, and
    // a re-read may be another invitation.
    if (invite != null) {
      typed = typed.copyWith(email: invite.email);
    }

    // The name a factor is set up under starts as the method's own, as the
    // web form fills it.
    final enroll = next.page;

    if (enroll is MfaEnrollPage && previous?.screen != next.screen) {
      typed = typed.copyWith(factorLabel: defaultFactorLabel(enroll.active));
    }

    // A new person's names start as the invitation names them, on opening its
    // screen.
    if (invitation is AcceptInvitePage &&
        invite != null &&
        invite.intent == CanopyInvitationIntent.activate &&
        inviteToken(previous) != invitation.token) {
      typed = typed.copyWith(
        firstName: invite.firstName,
        lastName: invite.lastName,
      );
    }

    _fieldsValue = typed;
    _state = next;
    _save();

    if (previous?.screen != next.screen) {
      options.onScreenChange?.call(next.screen);
    }

    if (redrawn) {
      _lookUpDue = _takesEmail(next);
      _focusRequest = focusRequest + 1;
      _startDueLookup();
    }

    if (invitation is AcceptInvitePage) {
      _checkSessionAfterDraw();
    }
  }

  /// The person typed [value] into the field [key]; a mark on that field
  /// clears.
  void edit(FieldKey key, String value) {
    if (fields[key] == value) {
      return;
    }

    _fieldsValue = fields.withValue(key, value);

    if (key != FieldName.password &&
        key != FieldName.confirmPassword &&
        key != FieldName.code) {
      _save();
    }

    final current = state;

    if (current != null && current.invalid.isNotEmpty) {
      final kept = [
        for (final input in current.invalid)
          if (input.key != key) input,
      ];

      if (kept.length != current.invalid.length) {
        _stateValue = current.copyWith(invalid: kept);
      }
    }

    _notify();
  }

  void _save() {
    final save = onSave;

    if (save == null || _disposed) {
      return;
    }

    final page = state?.page;
    final opening = LoginPage(flow?.openingView() ?? LoginView.password);
    final SavedScreen? screen = switch (page) {
      LoginPage() => SavedLogin(page.copyWith(narrowing: null)),
      RegisterPage() => const SavedSignUp(),
      VerifyFirstPage(:final reason) => SavedVerifyFirst(reason),
      ForgotPasswordPage() => const SavedForgotPassword(),
      ResetPasswordCodePage(:final updated) => SavedResetPasswordCode(
        updated: updated,
      ),
      // The hold's token is a secret: signing in again is the way back to
      // it.
      FinishProfilePage() => SavedLogin(opening),
      // A challenge or a setup holds its token, which is never saved: signing
      // in again, with the address filled in, is the way back to it.
      MfaChallengePage() || MfaEnrollPage() => SavedLogin(opening),
      // The recovery codes are shown once and never saved; the session they
      // came with is the client's to restore.
      _ => null,
    };
    final email = switch (page) {
      VerifyFirstPage(:final email) => email,
      ResetPasswordCodePage(:final email) => email,
      FinishProfilePage(:final hold) => hold.identity.email,
      _ => fields.email,
    };
    final typed = page is RegisterPage;

    save(
      screen == null
          ? null
          : SavedSignIn(
              screen,
              email,
              firstName: typed ? fields.firstName : '',
              lastName: typed ? fields.lastName : '',
              profile: typed ? fields.profile : const {},
            ),
    );
  }

  // The ways an address's organization allows

  /// Looks the typed address up, and narrows the screen to the ways its
  /// organization allows.
  Future<void> lookUp() async {
    final asked = state;

    if (asked == null || phase is! FormReady || !_takesEmail(asked)) {
      return;
    }

    final email = fields.email.trim();

    if (email.isEmpty) {
      return;
    }

    _lookups += 1;
    _lookedUp = email;

    final mine = _lookups;
    final CanopySsoRoute route;

    try {
      route = await client.resolveSso(email);
    } on Exception {
      // A lookup that fails narrows nothing: every way stays offered, as on
      // the web.
      return;
    }

    if (mine != _lookups || state != asked || busy) {
      return;
    }

    final outcome = screens?.applyAllowedMethods(route, email, asked);

    if (outcome == null) {
      return;
    }

    final kept = outcome.email;

    if (kept != null) {
      _fields = fields.copyWith(email: kept);
    }

    go(outcome.state, redrawn: outcome.redrawn);
  }

  /// The email field lost focus: look its address up, unless it was looked
  /// up already.
  void emailLeft() {
    final shown = state;

    if (shown == null || !_takesEmail(shown)) {
      return;
    }

    final email = fields.email.trim();

    if (email.isEmpty || email == _lookedUp) {
      return;
    }

    _lookUpDue = true;
    _startDueLookup();
  }

  void _startDueLookup() {
    if (!_lookUpDue || busy || phase is! FormReady) {
      return;
    }

    _lookUpDue = false;
    _lookup = lookUp();
  }

  bool _takesEmail(SignInState state) {
    final page = state.page;

    if (page is! LoginPage) {
      return false;
    }

    return page.view == LoginView.password ||
        (page.view == LoginView.code && !page.otpSent);
  }

  // Running an action

  /// Runs [task] as the one request out, with [action]'s button busy: a
  /// refusal it does not handle shows in the alert slot, the secrets typed
  /// are forgotten (the code too, unless [keepsCode] says otherwise), and
  /// focus moves again. Nothing runs while another request is out.
  Future<void> act(
    FormAction action,
    Future<void> Function() task, {
    bool Function()? keepsCode,
  }) async {
    final flow = this.flow;

    if (flow == null || busy || phase is! FormReady) {
      return;
    }

    _actedOn = state?.page;
    _activity = Activity(action);

    try {
      await task();
    } on Exception catch (error) {
      final state = this.state;

      if (state != null) {
        _state = state.copyWith(alert: flow.refusal(error));
      }
    }

    final keep = keepsCode?.call() ?? false;

    _fieldsValue = keep ? fields.forgetPasswords() : fields.forgetSecrets();
    _activityValue = null;
    _actedOn = null;
    _focusRequest = focusRequest + 1;
    _startDueLookup();
  }

  /// Whether the fields drawn for [action] hold what it needs. When they do
  /// not, each one that does not is marked and focus moves to the first, as
  /// the browser's checks stop a form.
  bool inputsPass(FormAction action) {
    final current = state;

    if (current == null || busy || phase is! FormReady) {
      return false;
    }

    final content = this.content;
    final rules = content == null
        ? const <InputRule>[]
        : inputRules(content, action, fields);
    final invalid = InputRule.check(rules, action);

    if (!listEquals(current.invalid, invalid)) {
      _state = current.copyWith(invalid: invalid);
    }

    if (invalid.isNotEmpty) {
      _focusRequest = focusRequest + 1;
    }

    return invalid.isEmpty;
  }

  /// Moves to the step's screen, after doing what the step asks on the way.
  Future<void> apply(FlowStep step) async {
    switch (step.effect) {
      case NoEffect():
        go(step.state);
      case ResendVerification(:final email):
        await client.resendVerificationEmail(email: email, language: language);
        go(step.state);
      case ReportSignedIn(step: final signedIn):
        _fieldsValue = const FormFields();
        go(step.state);
        _report(
          CanopySignInOutcomeSignedIn(
            signedIn.identity,
            signedIn.mfaEnrollmentPending,
          ),
        );
    }
  }

  /// Where [step] leads, for an answer about [email].
  FlowStep? afterStep(
    CanopySignInStep step,
    String? email, {
    bool fromSignUp = false,
  }) => flow?.afterStep(
    step,
    email,
    fromSignUp: fromSignUp,
    verifyShown: SignInFlow.verifyShown(state),
  );

  /// A CAPTCHA solution, when the Environment asks for one on signing up or
  /// signing in.
  Future<String?> captcha({bool signUp = false}) async {
    final config = this.config;

    if (config == null ||
        !(signUp ? config.requireCaptchaSignup : config.requireCaptchaLogin)) {
      return null;
    }

    _activity = activity?.solving(captcha: true);

    try {
      return await client.solveCaptcha();
    } finally {
      _activity = activity?.solving(captcha: false);
    }
  }

  // Dispatching

  /// Runs what a control does.
  void perform(FormAction action) {
    switch (action) {
      case FormCommand.openSignIn:
        open(CanopySignInStart.signIn);
      case FormCommand.openSignUp:
        open(CanopySignInStart.signUp);
      case ShowLogin(:final view):
        showLogin(view);
      case FormCommand.showForgotPassword:
        showForgotPassword();
      case FormCommand.useDifferentEmail:
        useDifferentEmail();
      case FormCommand.changeEmailForCode:
        changeEmailForCode();
      case FormCommand.toggleSsoRecovery:
        toggleSsoRecovery();
      case FormCommand.cancel:
        cancel();
      case FormCommand.leftEmail:
        emailLeft();
      case FormCommand.signOutOfProfile:
        signOutOfProfile();
      case FormCommand.useInvitePassword:
        useInvitePassword();
      case FormCommand.signInFromInvitation:
        signInFromInvitation();
      case ChooseFactor(:final factor):
        chooseFactor(factor);
      case ChooseEnrollFactor(:final factor):
        chooseEnrollFactor(factor);
      // The views move focus themselves.
      case FocusField():
        break;
      case CopyText(:final text):
        unawaited(system?.copy(text));
      case ShareText(:final text):
        unawaited(system?.share(text));
      default:
        unawaited(run(action));
    }
  }

  /// Runs an action that sends a request.
  Future<void> run(FormAction action) async {
    switch (action) {
      case FormCommand.retryLoad:
        await retry();
      case FormCommand.signInWithPassword:
        await signInWithPassword();
      case FormCommand.requestCode || FormCommand.resendCode:
        await requestCode();
      case FormCommand.submitCode:
        await submitCode();
      case FormCommand.continueWithSso:
        await continueWithSso();
      case FormCommand.signInWithSsoRecoveryCode:
        await signInWithSsoRecoveryCode();
      case FormCommand.signInWithPasskey:
        await signInWithPasskey();
      case SignInWithProvider(:final slug):
        await signInWithProvider(slug);
      case FormCommand.submitSignUp:
        await submitSignUp();
      case FormCommand.verifyEmailCode:
        await verifyEmailCode();
      case FormCommand.resendVerificationCode:
        await resendVerificationCode();
      case FormCommand.verifyEmailLink:
        await verifyEmailLink();
      case FormCommand.resendVerificationLink:
        await resendVerificationLink();
      case FormCommand.requestPasswordReset:
        await requestPasswordReset();
      case FormCommand.resendPasswordResetCode:
        await resendPasswordResetCode();
      case FormCommand.resetPasswordWithCode:
        await resetPasswordWithCode();
      case FormCommand.resetPasswordWithLink:
        await resetPasswordWithLink();
      case FormCommand.completeProfile:
        await completeProfile();
      case FormCommand.acceptInvitation:
        await acceptInvitation();
      case FormCommand.signOutForInvitation:
        await signOutForInvitation();
      case FormCommand.verifyMfaCode:
        await verifyMfaCode();
      case FormCommand.sendMfaEmailCode || FormCommand.resendMfaEmailCode:
        await sendMfaEmailCode();
      case FormCommand.verifyMfaWebAuthn:
        await verifyMfaWebAuthn();
      case OpenAuthenticator(:final url):
        await openAuthenticator(url);
      case FormCommand.enrollTotp:
        await enrollTotp();
      case FormCommand.enrollWebAuthn:
        await enrollWebAuthn();
      case FormCommand.acknowledgeRecoveryCodes:
        await acknowledgeRecoveryCodes();
      default:
        perform(action);
    }
  }

  /// Says, once, that social and single sign-on are left out for want of a
  /// return address.
  void _checkReturnUrl(CanopyDirectAuthConfig config) {
    if (options.returnUrl == null &&
        (config.ssoLoginEnabled || config.socialProviders.isNotEmpty)) {
      _missingReturnUrl?.call(missingReturnUrl);
    }
  }

  /// The token of the invitation [state] shows, if it shows one.
  static String? inviteToken(SignInState? state) => switch (state?.page) {
    AcceptInvitePage(:final token) => token,
    _ => null,
  };

  /// An invitation refused, with the day its access ended when that is the
  /// reason, from the date the refusal carries.
  static SignInState invitationRefused(
    String token,
    CanopyInvitationInfo? invite,
    InviteRefusal refusal,
    CanopyException error,
  ) => SignInState(
    AcceptInvitePage(
      token,
      invite: invite,
      refusal: refusal,
      endedAt: refusal == InviteRefusal.windowEnded ? error.effectiveTo : null,
    ),
  );
}
