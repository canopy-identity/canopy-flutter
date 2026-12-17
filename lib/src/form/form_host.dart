import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../direct_api_types.dart';
import '../platform.dart';
import 'appearance.dart';
import 'form_action.dart';
import 'form_menu.dart';
import 'platform_hand_offs.dart';
import 'resolved_theme.dart';
import 'screen_content.dart';
import 'screen_view.dart';
import 'secret_value.dart';
import 'words.dart';

/// The device's languages, in its order of preference.
List<String> deviceLanguages() => [
  for (final locale in PlatformDispatcher.instance.locales)
    locale.toLanguageTag(),
];

/// What a form widget does around the screen its model describes, the same
/// for the sign-in form and the account form: an overlay where the app has
/// none, its own text style, the appearance over the nearest scope's, light
/// or dark, the words' direction, and a screen whose values the device
/// writes held back until it has written them, the system's back, and the
/// native side told while a secret is on the screen.
mixin FormHostState<T extends StatefulWidget> on State<T> {
  late final OverlayEntry _ownOverlay = OverlayEntry(builder: _styled);
  final OpenMenus _menus = OpenMenus();
  late final SecretsShown _secrets = SecretsShown(
    (shown) => unawaited(
      PlatformFormSystem(CanopyPlatform.instance).showingSecret(shown),
    ),
  );
  ScreenContent? _shown;
  bool _reading = false;

  /// The device's formats the screens ask for.
  PlatformFormats? get formats;

  /// The form as the model has it now.
  Widget drawForm(BuildContext context);

  /// The screen drawn last, held while the form loads anew.
  ScreenContent? get held => _shown;

  /// Forgets the screen drawn last, for a form opened anew.
  void forgetShown() => _shown = null;

  /// The form, in an overlay of its own where the app has none above it.
  Widget buildForm(BuildContext context) {
    if (Overlay.maybeOf(context, rootOverlay: true) != null) {
      return _styled(context);
    }

    // With no overlay above it, the form brings one for its menus and its
    // text fields' handles, and draws itself in it.
    _ownOverlay.markNeedsBuild();

    return Overlay(initialEntries: [_ownOverlay]);
  }

  // Every text style the form draws is its own, never the app's default.
  Widget _styled(BuildContext context) =>
      DefaultTextStyle(style: const TextStyle(), child: drawForm(context));

  /// [content], or the screen drawn last while the device writes the values
  /// [content] asks for, so it is never drawn first with values written
  /// another way; `null` while there is neither.
  ScreenContent? current(ScreenContent? content) {
    if (content == null || (formats?.wanting ?? false)) {
      _readFormats();

      return _shown;
    }

    _shown = content;

    return content;
  }

  /// Reads the device's formats a screen asked for, then draws it.
  void _readFormats() {
    final formats = this.formats;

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

  /// [given] over the nearest scope's appearance.
  CanopyFormAppearance appearanceOf(
    BuildContext context,
    CanopyFormAppearance? given,
  ) => (given ?? const CanopyFormAppearance()).over(
    CanopyFormAppearanceScope.maybeOf(context),
  );

  /// Light or dark: the appearance's scheme, else the Environment's fixed
  /// scheme, else the device's setting.
  bool darkOf(
    BuildContext context,
    CanopyDirectAuthTheme? theme,
    CanopyFormAppearance appearance,
  ) => ResolvedTheme.schemeIsDark(
    chosen: appearance.colorScheme,
    environment: theme?.colorScheme ?? CanopyColorScheme.system,
    deviceDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  );

  /// [drawn] in the direction [words] read in, else the app's.
  Widget inDirection(BuildContext context, Words? words, Widget drawn) =>
      Directionality(
        textDirection: switch (words?.text.direction) {
          CanopyTextDirection.rtl => TextDirection.rtl,
          null => Directionality.maybeOf(context) ?? TextDirection.ltr,
          _ => TextDirection.ltr,
        },
        child: drawn,
      );

  /// [drawn] under the system's back. On Android, while the screen shows a
  /// way back ([action]), Back runs it through [perform] as pressing the link
  /// does, once no menu is open: a Back that closes a menu does only that.
  /// With no way back, and on every other platform (the iPhone's edge swipe
  /// included), Back is the app's.
  Widget withSystemBack(
    FormAction? action,
    void Function(FormAction action) perform,
    Widget drawn,
  ) {
    final scoped = OpenMenusScope(
      menus: _menus,
      child: SecretsScope(secrets: _secrets, child: drawn),
    );

    if (defaultTargetPlatform != TargetPlatform.android) {
      return scoped;
    }

    return PopScope<Object?>(
      canPop: action == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && action != null && !_menus.any) {
          perform(action);
        }
      },
      child: scoped,
    );
  }

  /// A plain screen while nothing of the Environment's look is read.
  Widget plainStatus(bool dark) => PlainStatusView(dark: dark);
}

/// What a form saves for state restoration: its saved state's map.
class RestorableFormMap extends RestorableValue<Map<Object?, Object?>?> {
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
