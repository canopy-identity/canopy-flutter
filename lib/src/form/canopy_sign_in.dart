import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';

import '../direct_api_types.dart';
import '../direct_client.dart';
import '../platform.dart';
import 'appearance.dart';
import 'form_action.dart';
import 'form_fields.dart';
import 'platform_hand_offs.dart';
import 'resolved_theme.dart';
import 'saved_sign_in.dart';
import 'screen_content.dart';
import 'screen_view.dart';
import 'sign_in_model.dart';
import 'sign_in_types.dart';

/// Canopy's sign-in form, drawn in the app's own screen in the Environment's
/// look: signing in by password, emailed code, passkey, social and single
/// sign-on, signing up, verifying the address, resetting the password,
/// second factors and their set-up, and accepting invitations, as the
/// Environment allows them, in the Environment's languages.
///
/// It fills the space it is given, draws its own background, scrolls, and
/// keeps its content clear of the system's bars and above the keyboard. It
/// never closes itself: it tells [onOutcome] how it ended, and the app
/// decides what comes next.
///
/// ```dart
/// CanopySignIn(
///   client: client,
///   options: const CanopySignInOptions(returnUrl: 'com.example.app:/sso'),
///   onOutcome: (outcome) {
///     if (outcome is CanopySignInOutcomeSignedIn) {
///       Navigator.of(context).pop();
///     }
///   },
/// )
/// ```
///
/// The form keeps its screen as the app rebuilds it, as the device turns,
/// and while the app is in the background. Give it a [restorationId], under
/// an app that restores its state (`restorationScopeId` on its
/// `MaterialApp`, `CupertinoApp` or `WidgetsApp`), and it also opens where
/// the person was after the system ended the app's process: on the same
/// screen, with the address and names typed. A password or a code is never
/// kept.
///
/// It works in a `MaterialApp`, a `CupertinoApp` or a bare `WidgetsApp`,
/// supplying what its text fields need where the app does not.
class CanopySignIn extends StatefulWidget {
  /// A form over [client], opening at [start].
  const CanopySignIn({
    super.key,
    required this.client,
    this.start = CanopySignInStart.signIn,
    this.options = const CanopySignInOptions(),
    this.appearance,
    required this.onOutcome,
    this.layout = CanopySignInLayout.automatic,
    this.avoidsInsets = true,
    this.restorationId,
  });

  /// The client every request goes through.
  final CanopyDirectClient client;

  /// Where the form opens: signing in, signing up, or the screen an emailed
  /// link leads to. A new value opens the form there anew.
  final CanopySignInStart start;

  /// How the form signs people in, beyond what the Environment sets.
  final CanopySignInOptions options;

  /// What the app lays over the Environment's look: each value it sets
  /// first, then each value the nearest [CanopyFormAppearanceScope] sets,
  /// then the Environment's own.
  final CanopyFormAppearance? appearance;

  /// Told how the form ended: signed in, cancelled, or failed.
  final void Function(CanopySignInOutcome outcome) onOutcome;

  /// A card on the background, no card, or as the width decides, as the
  /// hosted pages do.
  final CanopySignInLayout layout;

  /// The form keeps its content clear of the system's bars, the display
  /// cutout and the keyboard. Set it to `false` where the app already keeps
  /// the form clear of them.
  final bool avoidsInsets;

  /// Under which the form saves its screen for state restoration; `null` to
  /// keep it only while the app's process lives.
  final String? restorationId;

  @override
  State<CanopySignIn> createState() => _CanopySignInState();
}

class _CanopySignInState extends State<CanopySignIn> with RestorationMixin {
  final _RestorableSaved _saved = _RestorableSaved();
  SignInModel? _model;
  PlatformFormats? _formats;
  ScreenContent? _shown;
  bool _reading = false;
  late final OverlayEntry _ownOverlay = OverlayEntry(builder: _form);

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
    final model = SignInModel(
      client: widget.client,
      start: widget.start,
      options: widget.options,
      deviceLanguages: [
        for (final locale in PlatformDispatcher.instance.locales)
          locale.toLanguageTag(),
      ],
      onMissingReturnUrl: debugPrint,
      system: PlatformFormSystem(platform),
      localeFormats: formats,
      onOutcome: (outcome) => widget.onOutcome(outcome),
      onSave: (saved) {
        if (mounted) {
          _saved.value = saved?.toMap();
        }
      },
      restored: saved == null ? null : SavedSignIn.fromMap(saved),
    );

    _formats = formats;
    _model = model;
    unawaited(model.begin(widget.start));
    model.followSession();
  }

  @override
  void didUpdateWidget(CanopySignIn old) {
    super.didUpdateWidget(old);

    final model = _model;

    if (model == null) {
      return;
    }

    if (!identical(old.client, widget.client)) {
      model.dispose();
      _model = null;
      _shown = null;
      _makeModel(null);

      return;
    }

    model.options = widget.options;

    if (old.start != widget.start) {
      _shown = null;
      unawaited(model.begin(widget.start));
    }
  }

  @override
  void dispose() {
    _model?.dispose();
    _saved.dispose();
    super.dispose();
  }

  /// Reads the device's formats a screen asked for, then draws it.
  void _readFormats() {
    final formats = _formats;

    if (_reading || formats == null) {
      return;
    }

    _reading = true;
    unawaited(
      formats.read().whenComplete(() {
        _reading = false;

        if (mounted) {
          setState(() {});
        }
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
  Widget build(BuildContext context) {
    if (Overlay.maybeOf(context, rootOverlay: true) != null) {
      return _form(context);
    }

    // With no overlay above it, the form brings one for its menus and its
    // text fields' handles, and draws itself in it.
    _ownOverlay.markNeedsBuild();

    return Overlay(initialEntries: [_ownOverlay]);
  }

  Widget _form(BuildContext context) {
    final model = _model;

    if (model == null) {
      return const SizedBox.shrink();
    }

    // Every text style the form draws is its own, never the app's default.
    return DefaultTextStyle(
      style: const TextStyle(),
      child: ListenableBuilder(
        listenable: model,
        builder: (context, _) => _drawn(context, model),
      ),
    );
  }

  Widget _drawn(BuildContext context, SignInModel model) {
    final theme = model.theme;
    final appearance = _appearance(context);
    final dark = _dark(context, theme, appearance);
    final direction = switch (model.words?.text.direction) {
      CanopyTextDirection.rtl => TextDirection.rtl,
      null => Directionality.maybeOf(context) ?? TextDirection.ltr,
      _ => TextDirection.ltr,
    };
    final Widget drawn;

    switch (model.phase) {
      case FormLoading():
        drawn = _held(model, appearance, dark) ?? PlainStatusView(dark: dark);
      case FormFailed(:final failure) when theme == null:
        drawn = PlainStatusView(
          dark: dark,
          failure: failure.message,
          retryLabel: failure.retry,
          retry: () => model.perform(FormCommand.retryLoad),
          cancelLabel: model.options.showsCancel ? failure.cancel : null,
          cancel: () => model.perform(FormCommand.cancel),
        );
      case FormFailed() || FormReady():
        final content = model.content;

        // A screen whose values the device writes waits for them, so it is
        // never drawn first with values written another way.
        if (content == null || (_formats?.wanting ?? false)) {
          _readFormats();
          drawn = _held(model, appearance, dark) ?? PlainStatusView(dark: dark);
        } else {
          _shown = content;
          drawn = _screen(model, content, appearance, dark);
        }
    }

    return Directionality(textDirection: direction, child: drawn);
  }

  /// The screen drawn last, while the next one waits for its values.
  Widget? _held(SignInModel model, CanopyFormAppearance appearance, bool dark) {
    final shown = _shown;

    return shown == null || model.theme == null
        ? null
        : _screen(model, shown, appearance, dark);
  }

  Widget _screen(
    SignInModel model,
    ScreenContent content,
    CanopyFormAppearance appearance,
    bool dark,
  ) => ScreenView(
    content: content,
    theme: model.theme!,
    appearance: appearance,
    dark: dark,
    fields: model.phase is FormReady ? model.fields : const FormFields(),
    focusRequest: model.focusRequest,
    edit: model.edit,
    perform: model.perform,
    open: _open,
    layout: widget.layout,
    avoidsInsets: widget.avoidsInsets,
  );

  /// The widget's appearance over the nearest scope's.
  CanopyFormAppearance _appearance(BuildContext context) =>
      (widget.appearance ?? const CanopyFormAppearance()).over(
        CanopyFormAppearanceScope.maybeOf(context),
      );

  /// Light or dark: the appearance's scheme, else the Environment's fixed
  /// scheme, else the device's setting.
  bool _dark(
    BuildContext context,
    CanopyDirectAuthTheme? theme,
    CanopyFormAppearance appearance,
  ) => ResolvedTheme.schemeIsDark(
    chosen: appearance.colorScheme,
    environment: theme?.colorScheme ?? CanopyColorScheme.system,
    deviceDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  );
}

/// What the form saves for state restoration: [SavedSignIn]'s map.
class _RestorableSaved extends RestorableValue<Map<Object?, Object?>?> {
  @override
  Map<Object?, Object?>? createDefaultValue() => null;

  @override
  void didUpdateValue(Map<Object?, Object?>? oldValue) => notifyListeners();

  @override
  Map<Object?, Object?>? fromPrimitives(Object? data) =>
      data is Map ? Map<Object?, Object?>.from(data) : null;

  @override
  Object? toPrimitives() => value;
}
