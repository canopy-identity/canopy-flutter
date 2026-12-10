import 'dart:async';

import 'package:flutter/widgets.dart';

import '../direct_api_types.dart';
import '../direct_client.dart';
import '../platform.dart';
import 'account_model.dart';
import 'appearance.dart';
import 'canopy_account_types.dart';
import 'form_action.dart';
import 'form_host.dart';
import 'form_phase.dart';
import 'platform_hand_offs.dart';
import 'resolved_theme.dart';
import 'saved_account.dart';
import 'screen_content.dart';
import 'screen_view.dart';

/// Canopy's account form, drawn in the app's own screen in the
/// Environment's look and wording, for the person signed in on a
/// [CanopyDirectClient]: their sign-in methods, password and email address,
/// linked social accounts, second factors, passkeys and security keys,
/// recovery codes, signed-in devices and trusted devices, and their profile.
///
/// It fills the space it is given, draws its own background, scrolls, and
/// keeps its content clear of the system's bars and above the keyboard, as
/// `CanopySignIn` does. A change that needs the person to prove who they
/// are asks for the proof on the form, then carries on. It never closes
/// itself: when it tells [onOutcome] the session ended, the app moves on.
///
/// ```dart
/// CanopyAccount(
///   client: client,
///   onOutcome: (outcome) => Navigator.of(context).pop(),
/// )
/// ```
///
/// The form keeps its screen as the app rebuilds it, as the device turns,
/// and while the app is in the background. Give it a [restorationId], under
/// an app that restores its state, and it also opens where the person was
/// after the system ended the app's process: on the same tab, with the
/// profile's unsaved edits. A change screen reopens on the security
/// settings, as the proof it was opened behind is not kept, and a password
/// or a code is never kept. Taken away for good, the form drops the proof
/// of who the person is that the client holds.
///
/// It works in a `MaterialApp`, a `CupertinoApp` or a bare `WidgetsApp`,
/// supplying what its text fields need where the app does not.
class CanopyAccount extends StatefulWidget {
  /// A form for the person signed in on [client].
  const CanopyAccount({
    super.key,
    required this.client,
    this.options = const CanopyAccountOptions(),
    this.appearance,
    required this.onOutcome,
    this.layout = CanopyFormLayout.automatic,
    this.avoidsInsets = true,
    this.restorationId,
  });

  /// The client the person is signed in with, the one the rest of the app
  /// reads the session from.
  final CanopyDirectClient client;

  /// The language, the tab it opens on, and the return address linking a
  /// social account comes back to. A new language shows the form's words in
  /// it, on the screen it is on.
  final CanopyAccountOptions options;

  /// What the app lays over the Environment's look: each value it sets
  /// first, then each value the nearest [CanopyFormAppearanceScope] sets,
  /// then the Environment's own.
  final CanopyFormAppearance? appearance;

  /// Told, once, when there is no session to show, the session ends while
  /// the form is open, or the person signs out everywhere.
  final void Function(CanopyAccountOutcome outcome) onOutcome;

  /// A card on the background, no card, or as the width decides, as the
  /// hosted pages do.
  final CanopyFormLayout layout;

  /// The form keeps its content clear of the system's bars, the display
  /// cutout and the keyboard. Set it to `false` where the app already keeps
  /// the form clear of them.
  final bool avoidsInsets;

  /// Under which the form saves its tab and the profile's edits for state
  /// restoration; `null` to keep them only while the app's process lives.
  final String? restorationId;

  @override
  State<CanopyAccount> createState() => _CanopyAccountState();
}

class _CanopyAccountState extends State<CanopyAccount>
    with RestorationMixin, FormHostState {
  final RestorableFormMap _saved = RestorableFormMap();
  AccountModel? _model;
  PlatformFormats? _formats;

  @override
  PlatformFormats? get formats => _formats;

  @override
  String? get restorationId => widget.restorationId;

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_saved, 'saved');

    if (_model == null) {
      _makeModel(_saved.value);
    }
  }

  void _makeModel(Map<Object?, Object?>? saved) {
    final platform = CanopyPlatform.instance;
    final formats = PlatformFormats(platform);
    final model = AccountModel(
      client: widget.client,
      options: widget.options,
      deviceLanguages: deviceLanguages(),
      system: PlatformFormSystem(platform),
      localeFormats: formats,
      onOutcome: (outcome) => widget.onOutcome(outcome),
      onSave: (saved) {
        if (mounted) {
          _saved.value = saved?.toMap();
        }
      },
      restored: saved == null ? null : SavedAccount.fromMap(saved),
    );

    _formats = formats;
    _model = model;
    unawaited(model.load());
    model.followSession();
  }

  @override
  void didUpdateWidget(CanopyAccount old) {
    super.didUpdateWidget(old);

    final model = _model;

    if (model == null) {
      return;
    }

    if (!identical(old.client, widget.client)) {
      _finish(model);
      _model = null;
      forgetShown();
      _makeModel(null);

      return;
    }

    model.options = widget.options;

    if (old.options.language != widget.options.language) {
      unawaited(model.changeLanguage(widget.options.language));
    }
  }

  @override
  void dispose() {
    final model = _model;

    if (model != null) {
      _finish(model);
    }

    _saved.dispose();
    super.dispose();
  }

  /// Ends [model] for good: nothing more is told or saved, and the proof of
  /// who the person is that the client holds is dropped, so the next form
  /// starts fresh.
  void _finish(AccountModel model) {
    model.dispose();
    unawaited(
      model.client.clearStepUp().catchError((Object _) {
        // A client that cannot drop it now holds no proof to drop.
      }),
    );
  }

  void _open(String url) {
    final system = _model?.system;

    if (system != null) {
      unawaited(system.openUrl(url));
    }
  }

  @override
  Widget build(BuildContext context) => buildForm(context);

  @override
  Widget drawForm(BuildContext context) {
    final model = _model;

    if (model == null) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: model,
      builder: (context, _) => withSystemBack(
        model.backAction,
        model.perform,
        _drawn(context, model),
      ),
    );
  }

  Widget _drawn(BuildContext context, AccountModel model) {
    final theme = model.theme;
    final appearance = appearanceOf(context, widget.appearance);
    final dark = darkOf(context, theme, appearance);
    final Widget drawn;

    switch (model.phase) {
      case FormFailed(:final failure) when theme == null:
        drawn = PlainStatusView(
          dark: dark,
          failure: failure.message,
          retryLabel: failure.retry,
          retry: () => model.perform(FormCommand.retryLoad),
        );
      case FormLoading():
        final shown = held;

        drawn = shown == null || theme == null
            ? plainStatus(dark)
            : _screen(model, shown, theme, appearance, dark);
      case FormFailed() || FormReady():
        final content = current(model.content);

        drawn = content == null || theme == null
            ? plainStatus(dark)
            : _screen(model, content, theme, appearance, dark);
    }

    return inDirection(context, model.words, drawn);
  }

  Widget _screen(
    AccountModel model,
    ScreenContent content,
    CanopyDirectAuthTheme theme,
    CanopyFormAppearance appearance,
    bool dark,
  ) => ScreenView(
    content: content,
    theme: theme,
    appearance: appearance,
    dark: dark,
    fields: model.fields,
    focusRequest: model.focusRequest,
    edit: model.edit,
    perform: model.perform,
    open: _open,
    layout: widget.layout,
    avoidsInsets: widget.avoidsInsets,
  );
}
