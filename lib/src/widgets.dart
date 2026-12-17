import 'dart:async';

import 'package:flutter/widgets.dart';

import 'client.dart';
import 'types.dart';

/// Hands a [CanopyClient] to the widgets below it, for [CanopyScope.of] and
/// the gates ([CanopySignedIn], [CanopySignedOut], [CanopyCan]).
///
/// It does not own the client: make the client once, for example in `main`,
/// and keep it for the app's lifetime.
class CanopyScope extends InheritedWidget {
  /// Provides [client] to [child] and everything below it.
  const CanopyScope({super.key, required this.client, required super.child});

  /// The client the widgets below use.
  final CanopyClient client;

  /// The client of the nearest [CanopyScope] above [context]. Throws when
  /// there is none.
  static CanopyClient of(BuildContext context) {
    final client = maybeOf(context);

    if (client == null) {
      throw FlutterError(
        'CanopyScope.of() was called with a context that has no CanopyScope '
        'above it. Put a CanopyScope above the widgets that use the client.',
      );
    }

    return client;
  }

  /// The client of the nearest [CanopyScope] above [context], or `null`.
  static CanopyClient? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CanopyScope>()?.client;

  @override
  bool updateShouldNotify(CanopyScope oldWidget) => client != oldWidget.client;
}

/// Rebuilds when the session's status changes, from the snapshot the client
/// holds. It asks the native side nothing.
abstract class _SessionGateState<T extends StatefulWidget> extends State<T> {
  CanopyClient? _client;
  StreamSubscription<CanopySessionSnapshot>? _changes;
  CanopySessionStatus _status = CanopySessionStatus.loading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final client = CanopyScope.of(context);

    if (client == _client) {
      return;
    }

    unawaited(_changes?.cancel());
    _client = client;
    _status = client.snapshot.status;
    _changes = client.changes.listen((snapshot) {
      if (snapshot.status != _status) {
        setState(() {
          _status = snapshot.status;
        });
      }
    });
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }
}

/// Shows [child] only while someone is signed in, and [fallback] otherwise,
/// including while the session loads.
class CanopySignedIn extends StatefulWidget {
  /// Shows [child] while signed in, else [fallback].
  const CanopySignedIn({
    super.key,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  /// Shown while someone is signed in.
  final Widget child;

  /// Shown otherwise.
  final Widget fallback;

  @override
  State<CanopySignedIn> createState() => _CanopySignedInState();
}

class _CanopySignedInState extends _SessionGateState<CanopySignedIn> {
  @override
  Widget build(BuildContext context) =>
      _status == CanopySessionStatus.signedIn ? widget.child : widget.fallback;
}

/// Shows [child] only once nobody is known to be signed in: never while the
/// session loads, so a sign-in button does not flash.
class CanopySignedOut extends StatefulWidget {
  /// Shows [child] while signed out, else [fallback].
  const CanopySignedOut({
    super.key,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  /// Shown while nobody is signed in.
  final Widget child;

  /// Shown otherwise, including while the session loads.
  final Widget fallback;

  @override
  State<CanopySignedOut> createState() => _CanopySignedOutState();
}

class _CanopySignedOutState extends _SessionGateState<CanopySignedOut> {
  @override
  Widget build(BuildContext context) =>
      _status == CanopySessionStatus.signedOut ? widget.child : widget.fallback;
}

/// Shows [child] when the signed-in person holds [permission], at [nodeId] or
/// anywhere in the Environment without one, and [fallback] otherwise: while
/// the answer loads, on a denial and on a failure. It decides what the screen
/// shows; your API still authorizes every request.
///
/// It asks when it is first built and when its permission or node changes,
/// and again only when the client reports a change; a rebuild asks nothing.
/// The checks of every gate built in one frame cross to the native SDK in one
/// message, and those the access token cannot answer leave in one request.
class CanopyCan extends StatefulWidget {
  /// Shows [child] when the person holds [permission] at [nodeId].
  const CanopyCan({
    super.key,
    required this.permission,
    this.nodeId,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  /// The permission key, for example `deals.write`.
  final String permission;

  /// The node to ask at, walking its ancestors; without one, anywhere in the
  /// Environment.
  final String? nodeId;

  /// Shown when the person holds the permission.
  final Widget child;

  /// Shown while the answer loads, on a denial and on a failure.
  final Widget fallback;

  @override
  State<CanopyCan> createState() => _CanopyCanState();
}

class _CanopyCanState extends State<CanopyCan> {
  CanopyClient? _client;
  StreamSubscription<CanopySessionSnapshot>? _changes;
  _Holder? _holder;
  bool _allowed = false;
  int _asked = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final client = CanopyScope.of(context);

    if (client == _client) {
      return;
    }

    unawaited(_changes?.cancel());
    _client = client;
    _holder = _holderOf(client.snapshot);
    _changes = client.changes.listen(_changed);
    // A build follows, which shows the fallback until the new client answers.
    _allowed = false;
    _ask();
  }

  /// Asks again on every change. A change of whose session it is (signed
  /// in or out, another person, another organization) hides the child until
  /// the new answer; a refresh or an answer arriving for the same person in
  /// the same organization keeps it, and its state, while the answer is
  /// asked for again.
  void _changed(CanopySessionSnapshot snapshot) {
    final holder = _holderOf(snapshot);

    if (holder != _holder) {
      _holder = holder;
      _forget();
    }

    _ask();
  }

  /// Shows the fallback until the next answer: the last one was for
  /// someone else.
  void _forget() {
    if (_allowed && mounted) {
      setState(() => _allowed = false);
    }
  }

  @override
  void didUpdateWidget(CanopyCan oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.permission != oldWidget.permission ||
        widget.nodeId != oldWidget.nodeId) {
      // didUpdateWidget is followed by a build, which shows the fallback.
      _allowed = false;
      _ask();
    }
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  /// Ask the client, and show the latest answer asked for. A failure hides
  /// the child, as a denial does.
  void _ask() {
    final client = _client;

    if (client == null) {
      return;
    }

    final ticket = ++_asked;

    unawaited(
      client
          .checkPermission(widget.permission, nodeId: widget.nodeId)
          .then(
            (allowed) => _show(ticket, allowed),
            onError: (Object _) => _show(ticket, false),
          ),
    );
  }

  void _show(int ticket, bool allowed) {
    if (!mounted || ticket != _asked || allowed == _allowed) {
      return;
    }

    setState(() {
      _allowed = allowed;
    });
  }

  @override
  Widget build(BuildContext context) =>
      _allowed ? widget.child : widget.fallback;
}

/// Whose session an answer is for: its status, the person and the
/// organization. A refresh that keeps all three changes none of it.
typedef _Holder = (CanopySessionStatus, String?, String?);

_Holder _holderOf(CanopySessionSnapshot snapshot) => (
  snapshot.status,
  snapshot.claims?.subject,
  snapshot.claims?.organizationId,
);
