import 'dart:async';

import 'package:flutter/foundation.dart';

import '../direct_account_types.dart';
import '../direct_api_types.dart';
import '../direct_client.dart';
import '../direct_types.dart';
import '../errors.dart';
import '../types.dart';
import 'account_screens.dart';
import 'account_state.dart';
import 'account_wording_key.dart';
import 'canopy_account_types.dart';
import 'fields.dart';
import 'footer.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'form_phase.dart';
import 'form_system.dart';
import 'formats.dart';
import 'input_checks.dart';
import 'saved_account.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'sign_in_flow.dart';
import 'sign_in_model.dart';
import 'wording_key.dart';
import 'words.dart';

part 'account_model_changes.dart';
part 'account_model_methods.dart';

/// The account form's state and every action the person can take, over a
/// [CanopyDirectClient], as the web account form holds them: one state at a
/// time, one request at a time, and the session followed so the form says
/// when it ended. The views read its state and call [perform]; nothing here
/// draws. It tells its listeners each time anything it holds changes.
class AccountModel extends ChangeNotifier {
  /// A form over [client].
  ///
  /// [platform] is what the device can do; without it the form asks
  /// [client] as it loads. [deviceLanguages] are the device's languages, in
  /// its order of preference. [zone] moves a UTC time to the zone dates are
  /// written in where the device writes none itself; the device's own when
  /// `null`. [restored] is what was saved before the app's process was
  /// ended, to open on.
  AccountModel({
    required this.client,
    this.options = const CanopyAccountOptions(),
    FormPlatform? platform,
    List<String> deviceLanguages = const [],
    this.system,
    this.localeFormats,
    this.zone,
    this.onOutcome,
    this.onSave,
    SavedAccount? restored,
  }) : _languages = deviceLanguages,
       _givenPlatform = platform,
       _platformValue =
           platform ?? const FormPlatform(passkeys: false, webAuthn: false),
       _saved = restored;

  /// The code a save refused for its fields carries.
  static const String fieldsInvalid = 'auth.signup_fields_invalid';

  /// The code a save of a profile changed since it was read carries.
  static const String versionMismatch = 'version_mismatch';

  /// The code a save of a name now managed elsewhere carries.
  static const String nameManaged = 'auth.name_managed';

  /// The client every request goes through.
  final CanopyDirectClient client;

  /// How the form opens and what it tells the app.
  CanopyAccountOptions options;

  /// The device's hand-offs: opening the authenticator app, copying and
  /// sharing.
  FormSystem? system;

  /// The device's own formats for lists, numbers and dates, if given.
  FormLocaleFormats? localeFormats;

  /// Moves a UTC time to the zone dates are written in, or `null` for the
  /// device's.
  final DateTime Function(DateTime utc)? zone;

  /// Told what the form ends with; nothing is told once the model is
  /// disposed.
  void Function(CanopyAccountOutcome outcome)? onOutcome;

  /// Called with what to save each time the screen or a profile edit
  /// changes, `null` once the form has ended.
  void Function(SavedAccount? saved)? onSave;

  final List<String> _languages;
  final FormPlatform? _givenPlatform;
  SavedAccount? _saved;

  FormPhase _phaseValue = const FormLoading();
  AccountState? _stateValue;
  Activity? _activityValue;
  FormFields _fieldsValue = const FormFields();
  int _focusRequestValue = 0;
  CanopyDirectAuthConfig? _configValue;
  Words? _wordsValue;
  CanopyDirectAuthTheme? _themeValue;
  FormPlatform _platformValue;
  AccountOverview? _dataValue;

  bool _disposed = false;
  bool _signingOut = false;
  bool _ending = false;
  CanopyAccountScreen? _shown;
  bool _arrived = false;
  StreamSubscription<CanopyDirectSessionSnapshot>? _following;
  CanopySessionStatus? _was;

  /// Where the form stands before and once it has a screen.
  FormPhase get phase => _phaseValue;

  set _phase(FormPhase value) {
    _phaseValue = value;
    _notify();
  }

  /// The screen and what it shows, once loaded.
  AccountState? get state => _stateValue;

  set _state(AccountState? value) {
    if (_ending) {
      return;
    }

    _stateValue = value;
    _notify();
  }

  /// The request out, if any: every action is refused until it is answered.
  Activity? get activity => _activityValue;

  set _activity(Activity? value) {
    _activityValue = value;
    _notify();
  }

  /// What the person has typed.
  FormFields get fields => _fieldsValue;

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
    if (_ending) {
      return;
    }

    _platformValue = value;
    _notify();
  }

  /// The security settings as last read, which the screens they open act
  /// on.
  AccountOverview? get data => _dataValue;

  set _data(AccountOverview? value) {
    if (_ending) {
      return;
    }

    _dataValue = value;
    _notify();
  }

  /// The form is showing that the session ended, and has told the app.
  bool get ending => _ending;

  /// A request is out.
  bool get busy => activity != null;

  /// The language the form is shown in, which the emails it sends are
  /// written in.
  String? get language => words?.text.language;

  /// The describers over what was loaded and typed, or `null` before the
  /// form has loaded. The request out shows busy only on the screen it was
  /// made from: a screen it led to is drawn ready, though nothing on it runs
  /// until the request ends.
  AccountScreens? get screens {
    final config = this.config;
    final words = this.words;

    if (config == null || words == null) {
      return null;
    }

    return AccountScreens(
      config,
      words,
      fields,
      activity: _arrived ? null : activity,
      platform: platform,
      hasReturnUrl: options.returnUrl != null,
      data: data,
      localeFormats: localeFormats,
      zone: zone,
    );
  }

  /// What the form draws now: nothing while it loads, the failure and Try
  /// again when the first load failed, else the screen.
  ScreenContent? get content => switch (phase) {
    FormLoading() => null,
    FormFailed(:final failure) => failure.content(showsCancel: false),
    FormReady() => switch (state) {
      final state? => screens?.describe(state),
      null => null,
    },
  };

  /// What the system's back runs on the screen drawn now: its way back,
  /// "Back to Security settings", or `null` when it has none and back is the
  /// app's.
  FormAction? get backAction => content?.backAction;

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

  // Loading

  /// Reads the configuration, then the account form's words and the look
  /// together, then the screen the form opens on. A session that is over
  /// shows so; any other failure shows the failure and Try again.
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
        client.getText(language: language, form: CanopyEmbeddedForm.account),
        client.getTheme(),
      ).wait;
      final given = _givenPlatform;
      final device = given ?? FormPlatform.of(supported: await _passkeys());

      _configValue = config;
      _wordsValue = Words(text);
      _themeValue = theme;
      _platformValue = device.allowing(config);

      final restored = _saved;
      final opening = await _arrival();

      _phase = const FormReady();
      go(opening);

      if (restored != null &&
          restored.edited &&
          opening.page is ProfileAccountPage) {
        _keepEdits(restored);
      }
    } on ParallelWaitError<
      (CanopyDirectAuthText?, CanopyDirectAuthTheme?),
      (AsyncError?, AsyncError?)
    > catch (error) {
      final failed = error.errors.$1 ?? error.errors.$2;

      _loadFailed(failed?.error ?? error);
    } on Exception catch (error) {
      _loadFailed(error);
    }
  }

  Future<bool> _passkeys() async {
    try {
      return await client.deviceSupportsPasskeys();
    } on Exception {
      // A device that cannot say is taken as one that cannot.
      return false;
    }
  }

  void _loadFailed(Object error) {
    if (SessionOver.ends(error)) {
      _phase = const FormReady();
      end(CanopyAccountOutcome.sessionEnded);

      return;
    }

    _fail(error);
  }

  /// Loads the form again after its first load failed.
  Future<void> retry() async {
    if (phase is! FormFailed) {
      return;
    }

    await load();
  }

  /// Shows the words in [requested] when the Environment offers it, else in
  /// the device's first language it offers, else in its default, keeping
  /// the screen where it is.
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

    if (chosen == words.text.language) {
      return;
    }

    final CanopyDirectAuthText text;

    try {
      text = await client.getText(
        language: chosen,
        form: CanopyEmbeddedForm.account,
      );
    } on Exception {
      // The words shown stay: a language that could not be read is not worth
      // an alert.
      return;
    }

    _wordsValue = Words(text);
    _notify();
  }

  /// One plain message and Try again, in the words held when there are any,
  /// else in English.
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
            words?.get(WordingKey.commonGenericError) ??
            FallbackWords.accountMessage,
        retry: FallbackWords.retry,
        cancel: FallbackWords.cancel,
        footer: FormFooter.of(config?.branding, words),
      ),
    );
  }

  /// The screen the form opens on, once the session is known: the session is
  /// restored first when the client is still restoring it. A section saved
  /// before the process was ended wins over the one the options name.
  Future<AccountState> _arrival() async {
    if ((await client.getSnapshot()).status == CanopySessionStatus.loading) {
      await client.start();
    }

    final tab = _saved?.tab ?? options.initialScreen;

    _saved = null;

    return tab == CanopyAccountStart.profile ? profilePage() : overview();
  }

  /// The profile's edits saved before the process was ended, put back over
  /// what is saved.
  void _keepEdits(SavedAccount restored) {
    final current = state;
    final page = current?.page;

    if (current == null || page is! ProfileAccountPage) {
      return;
    }

    _fieldsValue = fields.copyWith(
      firstName: restored.firstName,
      lastName: restored.lastName,
      profile: {...fields.profile, ...restored.profile},
    );
    _state = current.copyWith(
      page: ProfileAccountPage(page.page.copyWith(edited: true)),
    );
    _save();
  }

  /// The security settings, read afresh, with the message [alert] writes
  /// from them.
  Future<AccountState> overview([
    FormMessage? Function(AccountOverview data)? alert,
  ]) async {
    final (
      CanopyAccountSecurity,
      CanopyAccountProfile,
      List<CanopyAccountFactor>,
      List<CanopyTrustedDevice>,
      CanopyAccountSessionPage,
      List<CanopyLinkedAccount>,
    )
    reads;

    try {
      reads = await (
        client.getSecurity(),
        client.getProfile(),
        client.listMfaFactors(),
        client.listTrustedDevices(),
        client.listSessions(),
        client.listLinkedAccounts(),
      ).wait;
    } on ParallelWaitError<Object?, Object?> catch (error) {
      throw _firstError(error);
    }

    final (security, profile, factors, devices, sessions, links) = reads;
    final read = AccountOverview(
      security: security,
      profile: profile,
      factors: factors,
      devices: devices,
      sessions: sessions.sessions,
      sessionsTotal: sessions.pagination.itemCount,
      links: links,
    );

    _data = read;

    return AccountState(SecurityAccountPage(read), alert: alert?.call(read));
  }

  /// The first of the errors several reads failed with, so a session that
  /// ended on the way is seen as one.
  static Object _firstError(ParallelWaitError<Object?, Object?> error) {
    final errors = error.errors;

    if (errors is Record) {
      final failed = _asyncErrors(errors);

      return failed
          .firstWhere(
            (it) => SessionOver.ends(it.error),
            orElse: () => failed.first,
          )
          .error;
    }

    return error;
  }

  static List<AsyncError> _asyncErrors(Record errors) => [
    if (errors case (
      final AsyncError? a,
      final AsyncError? b,
      final AsyncError? c,
      final AsyncError? d,
      final AsyncError? e,
      final AsyncError? f,
    ))
      for (final failed in [a, b, c, d, e, f]) ?failed,
  ];

  /// The profile, read afresh.
  Future<AccountState> profilePage([FormMessage? alert]) async => AccountState(
    ProfileAccountPage(ProfilePage(await client.getProfile())),
    alert: alert,
  );

  // The session ending

  /// Follows the client's session while the form is shown: one that was
  /// signed in and now is not has ended, unless the person signed out
  /// everywhere here. It ends when the model is disposed, or with
  /// [stopFollowingSession].
  void followSession() {
    if (_following != null) {
      return;
    }

    _following = client.changes.listen(_sessionChanged);
    unawaited(_firstStatus());
  }

  Future<void> _firstStatus() async {
    final status = (await client.getSnapshot()).status;

    _was ??= status;
  }

  void _sessionChanged(CanopyDirectSessionSnapshot snapshot) {
    final now = snapshot.status;

    if (_was == CanopySessionStatus.signedIn &&
        now == CanopySessionStatus.signedOut &&
        !_signingOut &&
        words != null) {
      end(CanopyAccountOutcome.sessionEnded);
    }

    _was = now;
  }

  /// Stops following the client's session.
  void stopFollowingSession() {
    unawaited(_following?.cancel());
    _following = null;
    _was = null;
  }

  /// Shows that the session has ended, and tells the app, once. From then on
  /// nothing changes the screen, the data or what is saved: a request still
  /// out when the session ended may answer, but `go`, the setters, `_save`
  /// and the end of `act` drop what it brings.
  void end(CanopyAccountOutcome outcome) {
    if (_ending) {
      return;
    }

    _dataValue = null;
    go(
      AccountState(
        outcome == CanopyAccountOutcome.sessionEnded
            ? const EndedAccountPage()
            : const SignedOutAccountPage(),
      ),
    );
    _ending = true;

    if (!_disposed) {
      onOutcome?.call(outcome);
    }
  }

  // Moving between screens

  /// The name a method set up on [page] starts with, as sign-in's setup
  /// names it: an authenticator app's and a security key's; a passkey's
  /// starts empty, for the person to say which device holds it.
  String _defaultFactorLabel(AccountPage page, Words? words) => switch (page) {
    AddTotpAccountPage() =>
      words?.get(WordingKey.mfaEnrollTotpDefaultName) ?? '',
    AddWebAuthnAccountPage(passkey: false) =>
      words?.get(WordingKey.mfaEnrollWebauthnDefaultName) ?? '',
    _ => '',
  };

  /// Shows [next]. A new screen starts with nothing typed but a new method's
  /// name; the profile opens on what is saved, unless [keepTyped] keeps what
  /// the person had after a refused save.
  void go(AccountState next, {bool keepTyped = false}) {
    if (_ending) {
      return;
    }

    final previous = state;
    final page = next.page;
    final config = this.config;
    final words = this.words;

    if (page is ProfileAccountPage &&
        !keepTyped &&
        config != null &&
        words != null) {
      _fieldsValue = ProfileForm(config, words, page.page.profile).fields;
    } else if ((previous == null || screen(previous) != screen(next)) &&
        !keepTyped) {
      _fieldsValue = FormFields(factorLabel: _defaultFactorLabel(page, words));
    }

    _arrived = busy;
    _stateValue = next;
    _focusRequest = focusRequest + 1;
    _save();

    final name = screen(next);

    if (_shown != name) {
      _shown = name;
      options.onScreenChange?.call(name);
    }
  }

  /// What to reopen on after the process is ended: the profile with its
  /// edits, or the security settings for every other screen, as a change
  /// screen's proof does not survive; nothing once it ended.
  void _save() {
    final save = onSave;

    if (save == null || _disposed || _ending) {
      return;
    }

    final page = state?.page;

    save(switch (page) {
      ProfileAccountPage(:final page) => SavedAccount(
        CanopyAccountStart.profile,
        edited: page.edited,
        firstName: fields.firstName,
        lastName: fields.lastName,
        profile: fields.profile,
      ),
      EndedAccountPage() || SignedOutAccountPage() || null => null,
      _ => const SavedAccount(CanopyAccountStart.security),
    });
  }

  /// The screen [state] is, by its web name.
  CanopyAccountScreen screen(AccountState state) => state.screen(
    settingPassword: switch (data) {
      final data? => !data.security.canChangePassword,
      null => false,
    },
  );

  /// Shows [next] as it changed in place, keeping what is typed and where
  /// focus is, as the web form's controls that change only what is shown.
  void redraw(AccountState next) {
    _state = next;
  }

  /// Moves focus to the screen's focus target again, as a press that sends
  /// nothing does.
  void requestFocus() {
    _focusRequest = focusRequest + 1;
  }

  /// Shows [next] with no request: nothing happens while a request is out.
  void show(AccountState next) {
    if (busy || _ending) {
      return;
    }

    go(next);
  }

  /// The security settings or the profile, read afresh, leaving whatever
  /// was open; the step-up the client holds is dropped on the way.
  Future<void> goTo(CanopyAccountStart tab, FormAction action) =>
      act(action, () async {
        await client.clearStepUp();
        go(
          tab == CanopyAccountStart.profile
              ? await profilePage()
              : await overview(),
        );
      });

  /// The screen a change opens, as the security settings route each row and
  /// button: adding proves who it is first, with a second factor when the
  /// person holds one, else the first proof; removing asks for the proof
  /// every time.
  Future<void> open(AccountChange change) async {
    final data = this.data;

    if (data == null || busy || _ending) {
      return;
    }

    switch (change) {
      case ChangeEmailChange():
        show(const AccountState(EmailAccountPage()));
      case PasswordChange():
        show(const AccountState(PasswordAccountPage()));
      case AddSignInPasskeyChange() || AddSecondFactorChange():
        await client.clearStepUp();
        show(
          _proving(
            change is AddSignInPasskeyChange
                ? const AddPasskeyPurpose()
                : const AddPurpose(),
            data,
          ),
        );
      case RemoveFactorChange(:final id):
        final factor = data.factors.where((it) => it.id == id).firstOrNull;

        if (factor == null) {
          return;
        }

        show(
          _proving(
            RemovePurpose(
              factor.id,
              factor.label,
              passkey: !factor.countsAsSecondFactor,
            ),
            data,
          ),
        );
      case RegenerateCodesChange():
        show(
          const AccountState(
            StepUpAccountPage(StepUpPage(RegeneratePurpose())),
          ),
        );
      case LinkChange(:final slug):
        final name =
            data.security.linkableSocialProviders
                .where((it) => it.slug == slug)
                .firstOrNull
                ?.label ??
            slug;

        show(
          AccountState(
            LinkedAccountPage(
              LinkedPage(action: LinkedAction.link, id: slug, name: name),
            ),
          ),
        );
      case UnlinkChange(:final id):
        final name =
            data.links.where((it) => it.id == id).firstOrNull?.label ?? '';

        show(
          AccountState(
            LinkedAccountPage(
              LinkedPage(action: LinkedAction.unlink, id: id, name: name),
            ),
          ),
        );
      case SignOutEverywhereChange():
        show(
          const AccountState(ConfirmAccountPage(ConfirmKind.signOutEverywhere)),
        );
      case StopTrustingDevicesChange():
        show(
          const AccountState(ConfirmAccountPage(ConfirmKind.revokeAllDevices)),
        );
    }
  }

  /// "Verify it's you" in front of [purpose]: with a second factor when the
  /// person holds one, else the first proof.
  AccountState _proving(AccountPurpose purpose, AccountOverview data) =>
      AccountScreens.proofOf(data.security) is FactorsProof
      ? AccountState(StepUpAccountPage(StepUpPage(purpose)))
      : AccountState(FirstProofAccountPage(FirstProofPage(purpose)));

  // Running an action

  /// Runs [task] as the one request out, with [action]'s button busy: a
  /// second press while a request is out does nothing, a session that ended
  /// on the way shows so, and any other error keeps the screen and shows the
  /// refusal in its alert. Afterwards the passwords and the code typed are
  /// forgotten, as the web form draws its fields again empty.
  Future<void> act(FormAction action, Future<void> Function() task) async {
    final words = this.words;

    if (words == null || busy || phase is! FormReady || _ending) {
      return;
    }

    _arrived = false;
    _activity = Activity(action);

    Exception? failed;

    try {
      await task();
    } on Exception catch (error) {
      failed = error;
    }

    if (_ending || (failed != null && SessionOver.ends(failed))) {
      _activityValue = null;
      _arrived = false;
      end(CanopyAccountOutcome.sessionEnded);

      return;
    }

    if (failed != null) {
      withdrawPasskeysIfUnavailable(failed);

      final state = this.state;

      if (state != null) {
        _stateValue = state.copyWith(alert: words.refusal(failed));
      }
    }

    _fieldsValue = fields.forgetSecrets();
    _activityValue = null;
    _arrived = false;
    _focusRequest = focusRequest + 1;
  }

  /// Whether [error] says the Environment cannot run passkeys for this app;
  /// if so, every passkey and security key control is withdrawn.
  bool withdrawPasskeysIfUnavailable(Object error) {
    if (error is! CanopyException ||
        error.code != SignInModel.passkeysUnavailable) {
      return false;
    }

    _platform = const FormPlatform(passkeys: false, webAuthn: false);

    return true;
  }

  /// Whether the inputs of [action]'s form pass the form's own checks. When
  /// one does not, nothing is sent, the screen marks each failing input and
  /// focuses the first.
  bool inputsPass(FormAction action, List<InputRule> rules) {
    final current = state;

    if (current == null || busy || phase is! FormReady) {
      return false;
    }

    final invalid = InputRule.check(rules, action);

    if (!listEquals(current.invalid, invalid)) {
      _state = current.copyWith(invalid: invalid);
    }

    if (invalid.isNotEmpty) {
      _focusRequest = focusRequest + 1;
    }

    return invalid.isEmpty;
  }

  /// Whether the inputs the screen draws in [action]'s form pass the form's
  /// own checks.
  bool drawnInputsPass(FormAction action) {
    final content = this.content;

    return inputsPass(
      action,
      content == null ? const [] : inputRules(content, action, fields),
    );
  }

  /// The person typed [value] into the field [key]: a mark the input checks
  /// left on that field goes, and the profile's save bar from then on says
  /// where the changes stand.
  void edit(FieldKey key, String value) {
    if (fields[key] == value) {
      return;
    }

    _fieldsValue = fields.withValue(key, value);

    var current = state;

    if (current == null) {
      _notify();

      return;
    }

    current = current.copyWith(
      invalid: [
        for (final input in current.invalid)
          if (input.key != key) input,
      ],
    );

    final page = current.page;

    if (page is ProfileAccountPage && !page.page.edited) {
      current = current.copyWith(
        page: ProfileAccountPage(page.page.copyWith(edited: true)),
      );
    }

    _stateValue = current;
    _notify();

    if (page is ProfileAccountPage) {
      _save();
    }
  }

  // Sessions and devices

  /// Signs out one other session, then back to the security settings saying
  /// so.
  Future<void> signOutSession(String id) => act(SignOutSession(id), () async {
    await client.revokeSession(id);
    await done(AccountWordingKey.noticeSessionSignedOut);
  });

  /// Stops trusting one device, then back to the security settings saying
  /// so.
  Future<void> stopTrustingDevice(String id) =>
      act(StopTrustingDevice(id), () async {
        await client.revokeTrustedDevice(id);
        await done(AccountWordingKey.noticeDeviceRevoked);
      });

  // The profile

  /// Saves the profile with the version read: refused fields show beside
  /// them with what was typed kept; a profile changed elsewhere is read
  /// again, showing its current values, and says so; a name now managed
  /// elsewhere is read again, read-only.
  Future<void> saveProfile() async {
    final page = switch (state?.page) {
      ProfileAccountPage(:final page) => page,
      _ => null,
    };
    final config = this.config;
    final words = this.words;

    if (page == null || config == null || words == null) {
      return;
    }

    final form = ProfileForm(config, words, page.profile);

    if (!inputsPass(FormCommand.saveProfile, form.rules(fields))) {
      return;
    }

    final typed = fields;

    await act(FormCommand.saveProfile, () async {
      try {
        final next = await client.updateProfile(
          firstName: form.managed ? null : typed.firstName.trim(),
          lastName: form.managed ? null : typed.lastName.trim(),
          profile: form.change(typed),
          version: page.profile.version,
        );

        go(AccountState(ProfileAccountPage(ProfilePage(next, saved: true))));
      } on CanopyException catch (refused) {
        switch (refused.code) {
          case fieldsInvalid:
            go(
              AccountState(
                ProfileAccountPage(
                  ProfilePage(
                    page.profile,
                    problems: refused.signupFieldProblems,
                  ),
                ),
              ),
              keepTyped: true,
            );
          case versionMismatch:
            go(
              await profilePage(
                FormMessage(
                  MessageTone.error,
                  words.named(AccountWordingKey.profileConflict.key),
                ),
              ),
            );
          case nameManaged:
            go(await profilePage());
          default:
            rethrow;
        }
      }
    });
  }

  /// Puts back what is saved, with no request.
  void discardProfile() {
    final page = state?.page;

    if (page is! ProfileAccountPage) {
      return;
    }

    show(AccountState(ProfileAccountPage(ProfilePage(page.page.profile))));
  }

  // Dispatching

  /// Runs what a control does.
  void perform(FormAction action) {
    switch (action) {
      case FormCommand.discardProfile:
        discardProfile();
      case ChooseStepUpProof(:final proof):
        chooseStepUpProof(proof);
      case FormCommand.openSecurityKeySetup:
        openSecurityKeySetup();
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

  /// Runs an action that may send a request.
  Future<void> run(FormAction action) async {
    switch (action) {
      case FormCommand.retryLoad:
        await retry();
      case ShowAccountTab(:final tab):
        await goTo(tab, action);
      case FormCommand.backToSecurity:
        await goTo(CanopyAccountStart.security, action);
      case OpenChange(:final change):
        await open(change);
      case SignOutSession(:final id):
        await signOutSession(id);
      case StopTrustingDevice(:final id):
        await stopTrustingDevice(id);
      case FormCommand.saveProfile:
        await saveProfile();
      case FormCommand.sendStepUpCode || FormCommand.resendStepUpCode:
        await sendStepUpCode(action);
      case FormCommand.savePassword:
        await savePassword();
      case FormCommand.requestEmailChange:
        await requestEmailChange();
      case FormCommand.confirmEmailChange:
        await confirmEmailChange();
      case FormCommand.submitLinked:
        await submitLinked();
      case FormCommand.proveStepUp:
        await proveStepUp();
      case FormCommand.proveWithPasskey:
        await proveWithPasskey();
      case FormCommand.submitFirstProof:
        await submitFirstProof();
      case FormCommand.startAuthenticatorSetup:
        await startAuthenticatorSetup();
      case OpenAuthenticator(:final url):
        await openAuthenticator(url);
      case FormCommand.verifyAuthenticator:
        await verifyAuthenticator();
      case AddKey(:final passkey):
        await addKey(passkey: passkey);
      case FormCommand.continueFromCodes:
        await continueFromCodes();
      case FormCommand.confirmChange:
        await confirmChange();
      case FormCommand.discardProfile ||
          ChooseStepUpProof() ||
          FormCommand.openSecurityKeySetup ||
          FocusField() ||
          CopyText() ||
          ShareText():
        perform(action);
      default:
        break;
    }
  }
}
