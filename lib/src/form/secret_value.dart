import 'package:flutter/widgets.dart';

/// Whether a secret is on the screen: [report] is told `true` when the first
/// one is drawn and `false` when the last one goes.
class SecretsShown {
  /// Reports to [report].
  SecretsShown(this.report);

  /// Told each time a secret comes on the screen or the last one leaves it.
  final void Function(bool shown) report;

  int _shown = 0;

  void _add() {
    _shown += 1;

    if (_shown == 1) {
      report(true);
    }
  }

  void _remove() {
    _shown -= 1;

    if (_shown == 0) {
      report(false);
    }
  }
}

/// Where the secrets drawn below it are counted, which a form puts above
/// its screens.
class SecretsScope extends InheritedWidget {
  /// Counts the secrets below in [secrets].
  const SecretsScope({super.key, required this.secrets, required super.child});

  /// The count.
  final SecretsShown secrets;

  /// The count above [context], if any.
  static SecretsShown? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SecretsScope>()?.secrets;

  @override
  bool updateShouldNotify(SecretsScope oldWidget) =>
      !identical(secrets, oldWidget.secrets);
}

/// A secret value (recovery codes, an authenticator app's key), drawn clear
/// while the app is not active, in the same place, so nothing around it
/// moves and the picture of the screen the system keeps for its app switcher
/// or Recents does not show it. Screenshots and recording are left alone: a
/// person may keep a picture of their own codes. While it is drawn, the
/// nearest [SecretsScope] counts it, so the native side can keep that
/// picture clear even before a frame drawn without it is on the screen.
class SecretValue extends StatefulWidget {
  /// [child], hidden while the app is not active.
  const SecretValue({super.key, required this.child});

  /// The value.
  final Widget child;

  @override
  State<SecretValue> createState() => _SecretValueState();
}

class _SecretValueState extends State<SecretValue> with WidgetsBindingObserver {
  late bool _hidden = _hides(WidgetsBinding.instance.lifecycleState);
  SecretsShown? _counted;

  /// Hidden from the moment the app stops being active; shown while the
  /// state is not known yet.
  static bool _hides(AppLifecycleState? state) =>
      state != null && state != AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final secrets = SecretsScope.maybeOf(context);

    if (!identical(secrets, _counted)) {
      _counted?._remove();
      _counted = secrets?.._add();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hidden = _hides(state);

    if (hidden != _hidden) {
      setState(() => _hidden = hidden);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _counted?._remove();
    _counted = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Opacity(opacity: _hidden ? 0 : 1, child: widget.child);
}
